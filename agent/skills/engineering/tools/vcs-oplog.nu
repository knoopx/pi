#!/usr/bin/env nu

const LIB = path self | path dirname | path join ".." "lib"
const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($LIB | path join "find-repo.nu")
source ($LIB | path join "clean-json-safe.nu")
source ($ROOT_LIB | path join "bridge-core.nu")

def truncate [s: string, max: int] {
    if ($s | str length) > $max { ($s | str substring (0..$max)) + "…" } else { $s }
}

def jj-oplog-rows [
    root: string
    limit: int
    oldest_first: bool
    full: bool
    offset: int = 0
] {
    let template = 'id ++ "\t" ++ time ++ "\t" ++ description.trim_end() ++ "\n"'
    let op_args = [
        op
        log
        --no-graph
        -n
        (($limit + $offset) | into string)
        -T
        $template
    ]
    let args = (
        if $oldest_first {
            $op_args | append [--reversed]
        } else { $op_args }
    )
    let out = (^jj -R $root ...$args | complete)
    if $out.exit_code != 0 {
        let err = (
            if ($out.stderr | str trim | is-empty) { ($out.stdout | str trim) } else { ($out.stderr | str trim) }
        )
        {
            status: "failed"
            rows: []
            error: (
                "jj op log failed (exit " + ($out.exit_code | into string) + "): " + (clean-json-safe $err)
            )
        }
    } else {
        let lines = (
            $out.stdout
            | str trim
            | split row "\n"
            | where {|l| ($l | str length) > 0 }
        )
        let rows = (($lines | each {|l|
            let f = $l | split row "\t"
            let desc = clean-json-safe (($f | skip 2 | str join "\t"))
            let op = clean-json-safe ($f | get 0? | default "")
            { op: (if $full { $op } else { (truncate $op 12) }), time: (clean-json-safe ($f | get 1? | default "")), description: (if $full { $desc } else { (truncate $desc 120) }) }
        }) | skip $offset)
        {
            status: (if ($rows | length) == 0 { "empty" } else { "ok" })
            rows: $rows
            error: ""
        }
    }
}

def main [] {
    let p = (read-payload)

    let limit = $p.limit? | default 25 | into int
    let offset_raw = ($p.offset? | default 0 | into int)
    let offset = (if $offset_raw < 0 { 0 } else { $offset_raw })
    let oldest_first = $p.oldest_first? | default false
    let full = ($p.format? | default "compact") == "full"

    let found = (find-repo (pwd))
    let res = (
        if ($found.root | is-empty) {
            { ok: false, text: ("not a jj repo — run `jj git init` to initialize the jj repo (jj is git-compatible)"), details: { vcs: "", status: "unsupported", op_count: 0, error: "not a jj repo — run `jj git init` to initialize the jj repo (jj is git-compatible)" } }
        } else {
            let r = (jj-oplog-rows $found.root $limit $oldest_first $full $offset)
            if ($r.status == "failed") {
                { ok: false, text: ("" + (clean-json-safe $r.error)), details: { vcs: "jj", status: "failed", op_count: 0, error: (clean-json-safe $r.error) } }
            } else {
                let table = if ($r.rows | length) > 0 { ($r.rows | to md) } else { "" }
                let body = (if ($r.status == "empty") { "no operations in the op log" } else { $table })
                let status_md = { vcs: "jj", status: $r.status } | to md
                { ok: true, text: ($status_md + "\n\n" + $body), details: { vcs: "jj", status: $r.status, op_count: ($r.rows | length), error: "" } }
            }
        }
    )

    emit-result (build-result $res.text ($res.details | default {status: "failed"}))
}
