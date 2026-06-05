#!/usr/bin/env nu

const LIB = path self | path dirname | path join ".." "lib"
const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($ROOT_LIB | path join "bridge-core.nu")
source ($LIB | path join "sessions.nu")


def trunc60 [s: string] {
    let collapsed = ($s | str replace -a "\n" " " | str replace -a "\r" " " | str replace -a "\t" " " | str trim)
    if ($collapsed | str length) > 60 {
        ($collapsed | str substring 0..59) + "…"
    } else {
        $collapsed
    }
}

def rel-time-label [start] {
    let now = (date now)
    let delta = ($now - $start)
    let ns = ($delta | into int)
    let secs = ($ns / 1000000000.0)
    if $secs < 60 {
        let v = ($secs | math round)
        $"($v)s ago"
    } else if $secs < 3600 {
        let v = ($secs / 60.0 | math round)
        $"($v)m ago"
    } else if $secs < 86400 {
        let v = ($secs / 3600.0 | math round)
        $"($v)h ago"
    } else if $secs < 2592000 {
        let v = ($secs / 86400.0 | math round)
        $"($v)d ago"
    } else {
        let v = ($secs / 2592000.0 | math round)
        $"($v)mo ago"
    }
}

def first-user-msg-text [f: string] {
    let entries = (session-jsonl-messages $f)
    let first_user = ($entries | where {|e| $e.message?.role? == "user"} | first)
    if $first_user == null {
        ""
    } else {
        let content = ($first_user.message?.content? | default [])
        let raw = (
            $content
            | each {|b|
                if ($b | describe) == "string" { $b } else { ($b.text? | default "") | into string }
            }
            | where {|t| ($t | str trim | str length) > 0}
            | first
            | default ""
        )
        (trunc60 (clean-task-text $raw))
    }
}

def render-row [row] {
    let uuid_cell = ($row.uuid? | default "")
    let rel = ($row.time? | default "")
    let task = ($row.task? | default "")
    let agent = ($row.agent? | default "")
    let segs = (
        [
            $uuid_cell
            $agent
            $task
            (if ($rel | str length) > 0 { $rel } else { "" })
        ]
        | where {|s| ($s | str length) > 0}
    )
    ($segs | str join " · ")
}

def session-key [f: string] {
    try {
        (session-id $f)
    } catch {
        (filename-uuid $f)
    }
}

def subagent-rows [uuid: string, prefix: string] {
    let files = (subagent-files $uuid)
    let file_count = ($files | length)

    if $file_count == 0 {
        []
    } else {
        let sorted = ($files | sort-by {|f| ($f | path basename)})
        let count = ($sorted | length)

        $sorted
        | enumerate
        | each {|item|
            let idx = $item.index
            let f = $item.item
            let is_last = ($idx == ($count - 1))

            let sub_key = (session-key $f)
            let uuid12 = ($sub_key | str substring 0..11)

            let st = (file-start-time $f)
            let rel = (rel-time-label $st)
            let task = (first-user-msg-text $f)
            let agent = (delegation-agent $f)

            let connector = (if $is_last { "└─ " } else { "├─ " })
            let next_prefix = (if $is_last { ($prefix + "  ") } else { ($prefix + "│ ") })
            let uuid_cell = ($prefix + $connector + $uuid12)

            let this_row = {
                uuid: $uuid_cell
                time: $rel
                task: $task
                agent: $agent
            }

            let children = (subagent-rows $sub_key $next_prefix)

            [$this_row] | append $children
        }
        | flatten
    }
}


def main [] {
try {
    let payload = (^cat | from json)
    let p = ($payload | get params? | default {})

    let limit = ($p | get limit? | default 25 | into int)
    let offset_raw = ($p | get offset? | default 0 | into int)
    let offset = (if $offset_raw < 0 { 0 } else { $offset_raw })
    let sessions_raw = ($p | get sessions? | default "" | into string | str trim)

    let main_files = (
        if ($sessions_raw | is-empty) {
            (glob ($nu.home-dir | path join ".pi" "agent" "sessions" "*" "*.jsonl") | default [])
        } else {
            $sessions_raw
            | split row ','
            | each {|t| $t | str trim | str replace -a '~' ($nu.home-dir)}
            | where {|t| ($t | str length) > 0}
            | each {|g| (glob $g | default [])}
            | flatten
            | uniq
        }
    )

    let main_entries = (
        $main_files
        | each {|f|
            let st = (file-start-time $f)
            let key = (session-key $f)
            { file: $f, start: $st, key: $key }
        }
        | uniq-by key
        | sort-by start --reverse
        | skip $offset
        | first $limit
    )

    let main_count = ($main_entries | length)

    let all_rows = (
        $main_entries
        | each {|entry|
            let f = $entry.file
            let uuid = $entry.key
            let uuid12 = ($uuid | str substring 0..11)
            let rel = (rel-time-label $entry.start)
            let task = (first-user-msg-text $f)

            let main_row = {
                uuid: $uuid12
                time: $rel
                task: $task
                agent: ""
            }
            let children = (subagent-rows $uuid " ")
            [$main_row] | append $children
        }
        | flatten
    )

    let total_nodes = ($all_rows | length)
    let tree_text = (
        if ($all_rows | is-empty) {
            "(no sessions)"
        } else {
            $all_rows | each {|r| render-row $r} | str join "\n"
        }
    )

    (build-result $"```\n($tree_text)\n```" {
        status: "ok"
        main_count: $main_count
        total_nodes: $total_nodes
        limit: $limit
    }) | to json
} catch {|err|
    (build-result $"session-list error: ($err.rendered)" {
        status: "error"
        error: $err.rendered
    }) | to json
}
}
