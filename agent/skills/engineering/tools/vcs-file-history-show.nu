#!/usr/bin/env nu

const LIB = path self | path dirname | path join ".." "lib"
const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($LIB | path join "find-repo.nu")
source ($LIB | path join "clean-json-safe.nu")
source ($ROOT_LIB | path join "markdown.nu")
source ($ROOT_LIB | path join "bridge-core.nu")


def is-binary [s: string] {
    (
        ($s | str contains "\x00") or ($s | parse -r '(?s)[\x01-\x08\x0B\x0C\x0E-\x1F]' | length) > 0
    )
}

def jj-show [root: string, path: string, hash: string] {
    let rel = (vcs-rel-path $root $path)
    let saved_cwd = (pwd)
    cd $root
    let out = (^jj file show --revision $hash -- $rel | complete)
    cd $saved_cwd
    if $out.exit_code != 0 {
        let combined = ($out.stderr + $out.stdout)
        if ($combined | str contains "unknown subcommand") or ($combined | str contains "unknown argument") {
            let fb = (^jj show -r $hash --format markdown -- $rel | complete)
            if $fb.exit_code != 0 {
                let ferr = ($fb.stderr + $fb.stdout) | str trim
                {
                    vcs: "jj"
                    status: "failed"
                    body: ""
                    lines: 0
                    binary: false
                    error: (
                        "jj lacks `file show` support and the fallback failed (exit " + ($fb.exit_code | into string) + "): " + $ferr
                    )
                }
            } else {
                let body = $fb.stdout
                let bin = (is-binary $body)
                let count = if ($body | is-empty) { 0 } else { ($body | lines | length) }
                {
                    vcs: "jj"
                    status: (
                        if $bin { "binary" } else { (if ($count == 0) { "empty" } else { "ok" }) }
                    )
                    body: (if $bin { "" } else { $body })
                    lines: $count
                    binary: $bin
                    error: ""
                }
            }
        } else {
            let err = ($out.stderr + $out.stdout) | str trim
            {
                vcs: "jj"
                status: "failed"
                body: ""
                lines: 0
                binary: false
                error: (
                    "jj file show failed (exit " + ($out.exit_code | into string) + "): " + $err
                )
            }
        }
    } else {
        let body = $out.stdout
        let bin = (is-binary $body)
        let count = if ($body | is-empty) { 0 } else { ($body | lines | length) }
        {
            vcs: "jj"
            status: (
                if $bin { "binary" } else { (if ($count == 0) { "empty" } else { "ok" }) }
            )
            body: (if $bin { "" } else { $body })
            lines: $count
            binary: $bin
            error: ""
        }
    }
}



def assemble-show-result [
    r: record
    path: string
    hash: string
    ids: record
] {
    let p = (clean-json-safe $path)
    let h = (clean-json-safe $hash)
    let body = (clean-json-safe $r.body)
    let error = (clean-json-safe $r.error)
    let commit_hash = (clean-json-safe $ids.git)
    let jj_change = (clean-json-safe $ids.change)
    let text_body = (if ($r.status == "failed") {
        ("" + $error)
    } else if ($r.status == "binary") {
        ("binary content for " + $p + " at " + $h + " (not shown)")
    } else if ($r.status == "empty") {
        ("no content for " + $p + " at " + $h)
    } else {
        $body
    })
    let table = (
        [
            {
                hash: (markdown-cell-safe $commit_hash)
                change: (markdown-cell-safe $jj_change)
                path: (markdown-cell-safe $p)
                status: $r.status
                lines: ($r.lines | into string)
            }
        ]
        | to md
    )
    let text = (if ($r.status == "failed") {
        $text_body
    } else {
        ($table + (char nl) + (char nl) + $text_body)
    })
    {
        ok: ($r.status != "failed")
        text: $text
        details: {
            hash: $commit_hash
            change: $jj_change
            path: $p
            status: $r.status
            lines: $r.lines
            error: $error
        }
    }
}

def main [] {
    let p = (read-payload)

    let res = (try {
        let path = $p.path? | default ""
        let hash = $p.hash? | default ""
        let path = (clean-json-safe $path)
        let hash = (clean-json-safe $hash)

        if ($path | is-empty) {
            { ok: false, text: "missing required parameter: path", details: { hash: $hash, path: "", status: "failed", lines: 0, error: "missing required parameter: path" } }
        } else if ($hash | is-empty) {
            { ok: false, text: "missing required parameter: hash", details: { hash: "", path: $path, status: "failed", lines: 0, error: "missing required parameter: hash" } }
        } else {
            let found = (vcs-infer-root $path)
            if ($found.root | is-empty) {
                { ok: false, text: "not a jj repo — run `jj git init` to initialize the jj repo (jj is git-compatible)", details: { hash: $hash, path: $path, status: "unsupported", lines: 0, error: "not a jj repo — run `jj git init` to initialize the jj repo (jj is git-compatible)" } }
            } else {
                let r2 = (vcs-jj-resolve-ids-noguard $found.root $hash)
                let ids = { git: $r2.git, change: $r2.change }
                let r = (jj-show $found.root $path $hash)
                (assemble-show-result $r $path $hash $ids)
            }
        }
    } catch {|e|
        { ok: false, text: ("vcs-file-history-show failed: " + $e.msg), details: { hash: "", path: "", status: "failed", lines: 0, error: $e.msg } }
    })

    emit-result (build-result $res.text ($res.details | default {status: "failed"}))
}
