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

def render-row [uuid: string, task: string, rel: string] {
    let segs = (
        [$uuid, $task, $rel]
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

    let lines = (
        $main_entries
        | each {|entry|
            let rel = (rel-time-label $entry.start)
            let task = (first-user-msg-text $entry.file)
            render-row ($entry.key | str substring 0..11) $task $rel
        }
    )

    let list_text = (
        if ($lines | is-empty) {
            "(no sessions)"
        } else {
            $lines | str join "\n"
        }
    )

    (build-result $"```\n($list_text)\n```" {
        status: "ok"
        main_count: $main_count
        limit: $limit
    }) | to json
} catch {|err|
    (build-result $"session-list error: ($err.rendered)" {
        status: "error"
        error: $err.rendered
    }) | to json
}
}