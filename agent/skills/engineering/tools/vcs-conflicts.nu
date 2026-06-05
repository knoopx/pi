#!/usr/bin/env nu

const LIB = path self | path dirname | path join ".." "lib"
const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($LIB | path join "find-repo.nu")
source ($LIB | path join "clean-json-safe.nu")
source ($ROOT_LIB | path join "bridge-core.nu")

def conflicted-revisions [root: string, revset: string] {
    let template = 'change_id.short() ++ "\t" ++ commit_id.short() ++ "\n"'
    let saved_cwd = (pwd)
    cd $root
    let out = jj log --no-graph -T $template -r $revset | complete
    cd $saved_cwd
    if $out.exit_code != 0 {
        let err = (
            if ($out.stderr | str trim | is-empty) { ($out.stdout | str trim) } else { ($out.stderr | str trim) }
        )
        {
            ok: false
            revisions: []
            error: (
                "jj log failed (exit " + ($out.exit_code | into string) + "): " + (clean-json-safe $err)
            )
        }
    } else {
        let lines = (
            $out.stdout
            | str trim
            | split row "\n"
            | where {|l| ($l | str length) > 0 }
        )
        let revisions = ($lines | each {|l|
            let f = $l | split row "\t"
            { change: (clean-json-safe ($f | get 0? | default "")), commit: (clean-json-safe ($f | get 1? | default "")) }
        })
        {ok: true, revisions: $revisions, error: ""}
    }
}

def wc-change [root: string] {
    let saved_cwd = (pwd)
    cd $root
    let out = jj log --no-graph -T 'change_id.short() ++ "\n"' -r '@' | complete
    cd $saved_cwd
    if $out.exit_code != 0 { return "" }
    (
        $out.stdout
        | str trim
        | split row "\n"
        | first
        | str trim
        | into string
    )
}

def revision-conflicts [root: string, change: string] {
    let saved_cwd = (pwd)
    cd $root
    let out = jj resolve --list -r $change | complete
    cd $saved_cwd
    if $out.exit_code != 0 {
        return {
            ok: false
            files: []
            error: (
                "jj resolve --list failed (exit " + ($out.exit_code | into string) + ")"
            )
        }
    }
    let files = ($out.stdout | str trim | split row "\n" | where {|l| ($l | str trim | str length) > 0 } | each {|l|
        let tokens = $l | str trim | split row " " | where {|t| ($t | str length) > 0 }
        if ($tokens | is-empty) { return { path: "", sides: "" } }
        let path = clean-json-safe ($tokens | first)
        let sides = clean-json-safe (($tokens | skip 1 | str join " "))
        { path: $path, sides: $sides }
    })
    {ok: true, files: $files, error: ""}
}

def main [] {
    let p = (read-payload)

    let rev = clean-json-safe ($p.rev? | default "")
    let start = clean-json-safe ($p.path? | default "")

    let found = (
        if ($start | str length) > 0 { (find-repo $start) } else { (find-repo (pwd)) }
    )
    let res = (
        if ($found.root | is-empty) {
            { ok: false, text: ("not a jj repo — run `jj git init` to initialize the jj repo (jj is git-compatible)"), details: { vcs: "", rev: $rev, status: "unsupported", conflict_count: 0, file_count: 0, error: "not a jj repo — run `jj git init` to initialize the jj repo (jj is git-compatible)" } }
        } else {
            let revset = if ($rev | str length) > 0 { $rev + "::conflicts()" } else { "@ & conflicts()" }
            let r = (conflicted-revisions $found.root $revset)
            if (not $r.ok) {
                { ok: false, text: ("" + (clean-json-safe $r.error)), details: { vcs: "jj", rev: $rev, status: "failed", conflict_count: 0, file_count: 0, error: (clean-json-safe $r.error) } }
            } else if ($r.revisions | is-empty) {
                { ok: true, text: (
                    (
                        { vcs: "jj", rev: (if ($rev | str length) > 0 { $rev } else { "@" }), status: "none" }
                        | to md
                    ) + "\n\nno conflicts found"
                ), details: { vcs: "jj", rev: $rev, status: "none", conflict_count: 0, file_count: 0, error: "" } }
            } else {
                let wc = (wc-change $found.root)
                let scope = if ($rev | str length) > 0 { $rev } else { "@" }
                mut rows = []
                mut file_errors = []
                for r2 in ($r.revisions | first 25) {
                    let is_wc = ($r2.change == $wc)
                    let dc = (revision-conflicts $found.root $r2.change)
                    if (not $dc.ok) {
                        $file_errors = ($file_errors | append (clean-json-safe $dc.error))
                    } else {
                        for f in $dc.files {
                            $rows = ($rows | append { rev: $scope, change: $r2.change, commit: $r2.commit, path: $f.path, sides: $f.sides, status: (if $is_wc { "working-copy" } else { "commit" }) })
                        }
                    }
                }
                let table = $rows | to md
                let extra = if ($file_errors | length) > 0 { ("\n\n" + (($file_errors | str join "; "))) } else { "" }
                { ok: true, text: (
                    (
                        { vcs: "jj", rev: $scope, status: "ok" }
                        | to md
                    ) + "\n\n" + $table + $extra
                ), details: { vcs: "jj", rev: $rev, status: "ok", conflict_count: ($r.revisions | length), file_count: ($rows | length), error: "" } }
            }
        }
    )

    emit-result (build-result $res.text ($res.details | default {status: "failed"}))
}
