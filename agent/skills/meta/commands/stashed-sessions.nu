#!/usr/bin/env nu

def stashed-file [] {
    (
        $nu.home-dir
        | path join ".pi"
        | path join "agent"
        | path join "stashed-sessions.json"
    )
}

const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($ROOT_LIB | path join "bridge-core.nu")

def ctx-tui [p] {
    (
        $p
        | default {}
        | get context?
        | default {}
        | get tui?
        | default false
    )
}

def read-list [file: string] {
    if not ($file | path exists) {
        []
    } else {
        (try {
            let raw = (open $file)
            if (($raw | describe | str starts-with "list") or ($raw | describe | str starts-with "table")) {
                ($raw | where {|x| ($x | describe | str starts-with "record") })
            } else {
                []
            }
        } catch { [] })
    }
}

def first-user-msg [jsonl_file: string] {
    if ($jsonl_file | is-empty) {
        ""
    } else if not ($jsonl_file | path exists) {
        ""
    } else {
        (try {
            let lines = open --raw $jsonl_file | lines
            let match = ($lines | where {|l| ($l | str contains '"type":"message"') and ($l | str contains '"role":"user"') } | first | default "")
            if ($match | is-empty) {
                ""
            } else {
                let parsed = $match | from json
                let content = $parsed | get message? | default {} | get content? | default []
                let text = $content | where {|c| ($c | get type? | default "") == "text" } | first | get text? | default ""
                ($text | str trim)
            }
        } catch { "" })
    }
}

def home-relative [p: string] {
    let home = $nu.home-dir | into string
    if ($p | str starts-with $home) {
        ($p | str replace $home "~")
    } else {
        $p
    }
}

def decode-session-dir [dir: string] {
    (
        "/" + (
            $dir
            | str trim --left --char "-"
            | str trim --right --char "-"
            | split row "-"
            | str join "/"
        )
    )
}

def session-dir [file: string] {
    if ($file | is-empty) {
        ""
    } else {
        ($file | path dirname | path basename)
    }
}

def project-root [cwd: string, session_dir: string] {
    if ($cwd | is-empty) {
        if ($session_dir | str starts-with "-") {
            (home-relative (decode-session-dir $session_dir))
        } else {
            "—"
        }
    } else {
        (home-relative $cwd)
    }
}

def build-row [entry] {
    let id = (
        $entry
        | get sessionId?
        | default ""
        | into string
    )
    let file = (
        $entry
        | get sessionFile?
        | default ""
        | into string
    )
    let date = (
        $entry
        | get stashedAt?
        | default ""
        | into string
    )
    let cwd = (
        $entry
        | get cwd?
        | default ""
        | into string
    )
    let session_dir = (session-dir $file)
    let msg = (first-user-msg $file)
    let root = (project-root $cwd $session_dir)
    {
        id: $id
        project_root: $root
        first_message: $msg
        date: $date
    }
}

def rel-time [stashedAt: string] {
    let diff = (date now) - ($stashedAt | into datetime)
    let secs = $diff / 1sec | into int
    if $secs < 60 {
        $"($secs)s"
    } else {
        if $secs < 3600 {
            $"($secs / 60 | math round)m"
        } else {
            if $secs < 86400 {
                $"($secs / 3600 | math round)h"
            } else {
                $"($secs / 86400 | math round)d"
            }
        }
    }
}

def hint [msg: string] {
    $msg
}

def hint-short [msg: string] {
    $msg
}

def build-line [
    n: int
    r
    index_width: int
    time_width: int
] {
    let idx = $n | into string | fill -a right -w $index_width
    let root = $r.project_root | into string
    let rel = rel-time ($r.date | into string) | fill -a right -w $time_width
    let msg = hint ($r.first_message | into string)
    $idx + " " + $root + " · " + $rel + " " + $msg
}

def build-text [count: int, lines_text: string] {
    $lines_text + (char newline) + (char newline) + "Stashed sessions: " + ($count | into string)
}

def build-pick-items [rows: list<any>] {
    $rows | each { |r|
        {
            id: ($r.id | into string)
            label: (hint-short ($r.first_message | into string))
            project_root: ($r.project_root | into string)
            rel_time: (rel-time ($r.date | into string))
        }
    }
}

def decide [p] {
    let list = (read-list (stashed-file))
    if ($list | is-empty) {
        {
            content: [
                {type: "text", text: "No stashed sessions found (stashed-sessions.json missing or empty)"}
            ]
            details: {status: "no-stashed-sessions"}
        }
    } else {
        let rows = $list | sort-by stashedAt --reverse | each {|e| build-row $e }
        let count = $rows | length
        let index_width = $count | into string | str length
        let time_width = (
            $rows
            | each {|r| (rel-time ($r.date | into string)) | str length }
            | math max
        )
        let lines_text = (
            $rows
            | enumerate
            | each {|e| build-line ($e.index + 1) $e.item $index_width $time_width }
            | str join (char newline)
        )
        if (ctx-tui $p) {
            {
                content: [
                    {
                        type: "text"
                        text: (build-text $count $lines_text)
                    }
                ]
                pick: {
                    title: "Stashed sessions"
                    items: (build-pick-items $rows)
                }
                details: {status: "ok", count: $count, sessions: $rows}
            }
        } else {
            {
                content: [
                    {
                        type: "text"
                        text: (build-text $count $lines_text)
                    }
                ]
                details: {status: "ok", count: $count, sessions: $rows}
            }
        }
    }
}

def main [] {
let p = (read-stdin-json)
(decide $p | to json)
}
