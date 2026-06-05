#!/usr/bin/env nu

const LIB = path self | path dirname | path join ".." "lib"
const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($LIB | path join "find-repo.nu")
source ($LIB | path join "clean-json-safe.nu")
source ($ROOT_LIB | path join "bridge-core.nu")

def jj-revset [rev: string, bookmark: string] {
    [
        (if ($rev | str length) > 0 { $rev } else { "" })
        (
            if ($bookmark | str length) > 0 { "bookmarks(" + $bookmark + ")" } else { "" }
        )
    ] | where {|p| ($p | str length) > 0 } | str join " & "
}

def jj-log-rows [
    root: string
    revset: string
    limit: int
    oldest_first: bool
    full: bool
    offset: int = 0
] {
    let fields = 'change_id.short() ++ "\t" ++ commit_id.short() ++ "\t" ++ author.email() ++ "\t" ++ format_timestamp(author.timestamp()) ++ "\t" ++ description.first_line()'
    let compact_template = ($fields + ' ++ "\n"')
    let full_template = (
        $fields + ' ++ "\t" ++ bookmarks.join(", ") ++ "\t" ++ tags.join(", ") ++ "\t" ++ diff.files().map(|f| f.path()).join(", ") ++ "\n"'
    )
    let log_args = [
        log
        --no-graph
        -n
        (($limit + $offset) | into string)
        -T
        (if $full { $full_template } else { $compact_template })
    ]
    let with_revset = if ($revset | str length) > 0 { [-r, $revset] } else { [] }
    let args = (
        if $oldest_first { ($log_args | append $with_revset | append [--reversed]) } else { ($log_args | append $with_revset) }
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
        let rows = (($lines | each {|l|
            let f = $l | split row "\t"
            (if $full {
                {
                    change: (clean-json-safe ($f | get 0? | default ""))
                    commit: (clean-json-safe ($f | get 1? | default ""))
                    author: (clean-json-safe ($f | get 2? | default ""))
                    date: (clean-json-safe ($f | get 3? | default ""))
                    description: (clean-json-safe ($f | get 4? | default ""))
                    bookmarks: (clean-json-safe ($f | get 5? | default ""))
                    tags: (clean-json-safe ($f | get 6? | default ""))
                    files: (clean-json-safe ($f | get 7? | default ""))
                }
            } else {
                {
                    change: (clean-json-safe ($f | get 0? | default ""))
                    commit: (clean-json-safe ($f | get 1? | default ""))
                    author: (clean-json-safe ($f | get 2? | default ""))
                    date: (clean-json-safe ($f | get 3? | default ""))
                    description: (clean-json-safe (($f | skip 4 | str join "\t")))
                }
            })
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

    let rev = clean-json-safe ($p.rev? | default "")
    let bookmark = clean-json-safe ($p.bookmark? | default "")
    let oldest_first = $p.oldest_first? | default false
    let limit = $p.limit? | default 25 | into int
    let offset_raw = ($p.offset? | default 0 | into int)
    let offset = (if $offset_raw < 0 { 0 } else { $offset_raw })
    let full = ($p.format? | default "compact") == "full"

    let found = (find-repo (pwd))
    let res = (
        if ($found.root | is-empty) {
            { ok: false, text: "not a jj repo — run `jj git init` to initialize the jj repo (jj is git-compatible)", details: { vcs: "", rev: $rev, status: "unsupported", commit_count: 0, error: "not a jj repo — run `jj git init` to initialize the jj repo (jj is git-compatible)" } }
        } else {
            let revset = (jj-revset $rev $bookmark)
            let r = (jj-log-rows $found.root $revset $limit $oldest_first $full $offset)
            if ($r.status == "failed") {
                { ok: false, text: ("" + (clean-json-safe $r.error)), details: { vcs: "jj", rev: $rev, status: "failed", commit_count: 0, error: (clean-json-safe $r.error) } }
            } else {
                let table = if ($r.rows | length) > 0 { ($r.rows | to md) } else { "" }
                let body = if ($r.status == "empty") { ("no commits match " + (if ($revset | str length) > 0 { $revset } else { "the log" })) } else { $table }
                let status_md = { vcs: "jj", rev: (if ($revset | str length) > 0 { $revset } else { "(all)" }), status: $r.status } | to md
                { ok: true, text: ($status_md + "\n\n" + $body), details: { vcs: "jj", rev: $rev, status: $r.status, commit_count: ($r.rows | length), error: "" } }
            }
        }
    )

    emit-result (build-result $res.text ($res.details | default {status: "failed"}))
}
