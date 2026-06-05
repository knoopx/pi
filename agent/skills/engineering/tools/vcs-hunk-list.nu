#!/usr/bin/env nu

const LIB = path self | path dirname | path join ".." "lib"
const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($LIB | path join "find-repo.nu")
source ($LIB | path join "clean-json-safe.nu")
source ($ROOT_LIB | path join "bridge-core.nu")


def jj-hunk-rows [root: string, rev: string, files: string] {
    let inc_args = (
        $files
        | split row ","
        | each {|g| $g | str trim }
        | where {|g| ($g | str length) > 0 }
        | each {|g| ["-i", $g] }
        | flatten
    )
    let saved_cwd = (pwd)
    cd $root
    let out = (if ($inc_args | length) == 0 {
        ^jj-hunk list -r $rev --format json | complete
    } else {
        ^jj-hunk list -r $rev --format json ...$inc_args | complete
    })
    cd $saved_cwd
    if $out.exit_code != 0 {
        let err = (
            if ($out.stderr | str trim | is-empty) { ($out.stdout | str trim) } else { ($out.stderr | str trim) }
        )
        {
            status: "failed"
            rows: []
            error: (
                "jj-hunk list failed (exit " + ($out.exit_code | into string) + "): " + $err
            )
        }
    } else {
        let parsed = (
            try {
                $out.stdout | from json
            } catch {|_e| null }
        )
        if $parsed == null {
            {
                status: "failed"
                rows: []
                error: "invalid JSON from jj-hunk list"
            }
        } else {
            let rows = (($parsed.files? | default [] | each { |f|
                let file = clean-json-safe ($f.path? | default "")
                $f.hunks? | default [] | each { |h|
                    let hid = clean-json-safe ($h.id? | default "")
                    let b_start = $h.before? | default {} | get start? | default 0
                    let b_lines = $h.before? | default {} | get lines? | default 0
                    let a_start = $h.after? | default {} | get start? | default 0
                    let a_lines = $h.after? | default {} | get lines? | default 0
                    { file: $file, hunk: $hid, type: (clean-json-safe ($h.type? | default "")), before: (($b_start | into string) + "-" + ($b_lines | into string)), after: (($a_start | into string) + "-" + ($a_lines | into string)) }
                }
            }) | flatten)
            {
                status: (if ($rows | length) == 0 { "empty" } else { "ok" })
                rows: $rows
                error: ""
            }
        }
    }
}

def main [] {
    let p = (read-payload)

    let res = (try {
        let rev = clean-json-safe ($p.rev? | default "")
        let files = clean-json-safe ($p.files? | default "")

        if ($rev | is-empty) {
            { ok: false, text: "missing required parameter: rev", details: { rev: "", git: "", change: "", status: "failed", hunk_count: 0, error: "missing required parameter: rev" } }
        } else {
            let found = (find-repo (pwd))
            if ($found.root | is-empty) {
                { ok: false, text: "not a jj repo — run `jj git init` to initialize the jj repo (jj is git-compatible)", details: { rev: $rev, git: "", change: "", status: "unsupported", hunk_count: 0, error: "not a jj repo — run `jj git init` to initialize the jj repo (jj is git-compatible)" } }
            } else {
                let ids = (vcs-jj-resolve-ids $found.root $rev)
                let git = $ids.git? | default ""
                let change = $ids.change? | default ""
                if (($git | str length) == 0) {
                    { ok: false, text: ("cannot resolve revision " + $rev), details: { rev: $rev, git: "", change: "", status: "failed", hunk_count: 0, error: ("cannot resolve revision " + $rev) } }
                } else {
                    let r = (jj-hunk-rows $found.root $rev $files)
                    if ($r.status == "failed") {
                        { ok: false, text: ("" + (clean-json-safe $r.error)), details: { rev: $rev, git: $git, change: $change, status: "failed", hunk_count: 0, error: (clean-json-safe $r.error) } }
                    } else {
                        let table = (if ($r.rows | length) > 0 {
                            ($r.rows | to md)
                        } else { "" })
                        let body = (if ($r.status == "empty") { ("no hunks for " + $rev) } else { $table })
                        let status_md = { rev: $rev, git: (clean-json-safe $git), change: (clean-json-safe $change), status: $r.status } | to md
                        let text = ($status_md + "\n\n" + $body)
                        { ok: true, text: $text, details: { rev: $rev, git: $git, change: $change, status: $r.status, hunk_count: ($r.rows | length), error: "" } }
                    }
                }
            }
        }
    } catch {|e|
        { ok: false, text: ("vcs-hunk-list failed: " + $e.msg), details: { rev: "", git: "", change: "", status: "failed", hunk_count: 0, error: $e.msg } }
    })

    emit-result (build-result $res.text ($res.details | default {status: "failed"}))
}
