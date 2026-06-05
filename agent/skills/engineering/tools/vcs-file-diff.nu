#!/usr/bin/env nu

const LIB = path self | path dirname | path join ".." "lib"
const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($LIB | path join "find-repo.nu")
source ($LIB | path join "clean-json-safe.nu")
source ($ROOT_LIB | path join "markdown.nu")
source ($ROOT_LIB | path join "bridge-core.nu")


def filter-path [full: string, path: string] {
    if ($path | is-empty) or ($path == "*") { return $full }
    let lines = $full | lines
    mut sections = []
    mut current = []
    for $l in $lines {
        if ($l | str starts-with "diff --git ") {
            if ($current | length) > 0 { $sections = ($sections | append (($current | str join "\n"))) }
            $current = [$l]
        } else {
            $current = ($current | append $l)
        }
    }
    if ($current | length) > 0 { $sections = ($sections | append (($current | str join "\n"))) }
    let kept = ($sections | where {|s|
        (($s | lines | first | default "") | str contains $path)
    })
    $kept | str join "\n"
}

def jj-diff [
    root: string
    path: string
    from: string
    to: string
] {
    let rel = (vcs-rel-path $root $path)
    let out = (if ($to | is-empty) {
        ^jj -R $root diff --git -r $from | complete
    } else {
        ^jj -R $root diff --git --from $from --to $to | complete
    })
    if $out.exit_code != 0 {
        let err = $out.stderr + $out.stdout | str trim
        {
            vcs: "jj"
            status: "failed"
            body: ""
            diff_line_count: 0
            error: (
                "jj diff failed (exit " + ($out.exit_code | into string) + "): " + $err
            )
        }
    } else {
        let body = (filter-path $out.stdout $rel)
        let count = if ($body | is-empty) { 0 } else { ($body | lines | length) }
        {
            vcs: "jj"
            status: (if ($count == 0) { "empty" } else { "ok" })
            body: $body
            diff_line_count: $count
            error: ""
        }
    }
}


def jj-parent-rev [root: string, from: string] {
    let out = (
        ^jj -R $root log -r ($from + '-') -T 'change_id.short()' --no-graph
        | complete
    )
    if $out.exit_code != 0 { return "" }
    $out.stdout | str trim | lines | first | default ""
}

def assemble-diff-result [
    r: record
    path: string
    from: string
    to: string
    ids: record
] {
    let p = (clean-json-safe $path)
    let f = (clean-json-safe $from)
    let t = (clean-json-safe $to)
    let body = (clean-json-safe $r.body)
    let error = (clean-json-safe $r.error)
    let f_git = markdown-cell-safe ($ids.from.git? | default "")
    let f_change = markdown-cell-safe ($ids.from.change? | default "")
    let t_git = markdown-cell-safe ($ids.to.git? | default "")
    let t_change = markdown-cell-safe ($ids.to.change? | default "")
    let path_label = (if ($p | is-empty) or ($p == "*") { "*" } else { $p })
    let to_label = if ($t | is-empty) { "working copy" } else { $t }
    let text_body = (if ($r.status == "failed") {
        ("" + $error)
    } else if ($r.status == "empty") {
        ("no changes for " + $path_label + " between " + $f + " and " + $to_label)
    } else {
        $body
    })
    let table = (
        [
            {
                from_git: $f_git
                from_change: $f_change
                to_git: $t_git
                to_change: $t_change
                path: (markdown-cell-safe $p)
                status: $r.status
            }
        ]
        | to md
    )
    let text = (if ($r.status == "failed") {
        $text_body
    } else {
        ($table + (char nl) + (char nl) + $text_body)
    })
    let details = {
        from: $f
        to: $t
        path: $p
        status: $r.status
        diff_line_count: $r.diff_line_count
        error: $error
    }
    let details = (
        $details
        | insert from_git $f_git
        | insert from_change $f_change
        | insert to_git $t_git
        | insert to_change $t_change
    )
    {
        ok: ($r.status != "failed")
        text: $text
        details: $details
    }
}

def main [] {
    let p = (read-payload)

    let res = (try {
        let path = $p.path? | default ""
        let from = $p.from? | default ""
        let to = $p.to? | default ""
        let path = (clean-json-safe $path)
        let from = (clean-json-safe $from)
        let to = (clean-json-safe $to)

        if ($from | is-empty) {
            { ok: false, text: "missing required parameter: from", details: { from: "", to: $to, path: $path, status: "failed", diff_line_count: 0, error: "missing required parameter: from" } }
        } else {
            let found = (vcs-infer-root $path)
            if ($found.root | is-empty) {
                { ok: false, text: "not a jj repo — run `jj git init` to initialize the jj repo (jj is git-compatible)", details: { from: $from, to: $to, path: $path, status: "unsupported", diff_line_count: 0, error: "not a jj repo — run `jj git init` to initialize the jj repo (jj is git-compatible)" } }
            } else {
                let to_eff = if ($to | is-empty) { (jj-parent-rev $found.root $from) } else { $to }
                let ids = { from: (vcs-jj-resolve-ids $found.root $from), to: (vcs-jj-resolve-ids $found.root $to_eff) }
                let r = (jj-diff $found.root $path $from $to)
                (assemble-diff-result $r $path $from $to $ids)
            }
        }
    } catch {|e|
        { ok: false, text: ("vcs-file-diff failed: " + $e.msg), details: { from: "", to: "", path: "", status: "failed", diff_line_count: 0, error: $e.msg } }
    })

    emit-result (build-result $res.text ($res.details | default {status: "failed"}))
}
