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

def parse-args [p] {
    let raw = (
        $p
        | default {}
        | get params?
        | default {}
        | get args?
        | default ""
        | into string
    )
    let dry = $raw | str contains "--dry-run"
    let all = $raw | str contains "--all"
    let id = (
        $raw
        | str replace "--dry-run" ""
        | str replace "--all" ""
        | str trim
    )
    {id: $id, dry: $dry, all: $all}
}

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

def match-id [list: list<any>, prefix: string] {
    let trimmed = $prefix | str trim
    if ($trimmed | is-empty) {
        $list
    } else if $trimmed =~ '^\d+$' {
        let idx = ($trimmed | into int) - 1
        if ($idx >= 0) and ($idx < ($list | length)) {
            ($list | slice $idx..$idx)
        } else {
            []
        }
    } else {
        $list | where {|e| ($e.sessionId | into string | str starts-with $trimmed) }
    }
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

def has-session-file [entry] {
    (($entry | get sessionFile? | default "") | str trim) != ""
}

def build-launch [entry] {
    let sessionId = $entry | get sessionId? | default "(unknown)"
    let cwd = $entry | get cwd? | default ""
    let file = $entry | get sessionFile? | default ""
    let quotedFile = $file | str replace "'" "'\\''"
    let shCmd = $"pi --session '($quotedFile)'"
    {
        display: $"kitten @ launch --type=os-window --title \"pi ($sessionId)\" --cwd ($cwd) -- sh -c \"($shCmd)\""
        args: [
            "@"
            "launch"
            "--type=os-window"
            "--title" $"pi ($sessionId)"
            "--cwd" $cwd
            "--" "sh"
            "-c" $shCmd
        ]
    }
}

def summary-text [
    restored_n: int
    skipped_n: int
    dry: bool
    cmds_text: string
] {
    if $dry {
        (
            "[dry-run] would restore " + ($restored_n | into string) + " session(s); skipped " + ($skipped_n | into string) + (char newline) + $cmds_text
        )
    } else {
        (
            "Restored " + ($restored_n | into string) + " session(s); skipped " + ($skipped_n | into string)
        )
    }
}

def partial-summary-text [
    launched_n: int
    total_n: int
    failed_n: int
    skipped_n: int
    failtext: string
] {
    (
        "Launched " + ($launched_n | into string) + "/" + ($total_n | into string) + " session(s); " + ($failed_n | into string) + " failed: " + $failtext + "; skipped " + ($skipped_n | into string)
    )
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
                ($text | str trim | str substring 0..199)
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

def rel-time [stashedAt: string] {
    try {
        if ($stashedAt | is-empty) {
            ""
        } else {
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
    } catch { "" }
}

def hint-short [msg: string] {
    $msg
}

def build-pick-items [entries: list<any>] {
    $entries | each { |e|
        let file = $e | get sessionFile? | default "" | into string
        let cwd = $e | get cwd? | default "" | into string
        {
            id: ($e | get sessionId? | default "(unknown)" | into string)
            label: (hint-short (first-user-msg $file))
            project_root: (project-root $cwd (session-dir $file))
            rel_time: (rel-time ($e | get stashedAt? | default "" | into string))
        }
    }
}

def restore-entries [restorable: list<any>, skipped: list<any>, dry: bool] {
    let restorable_n = $restorable | length
    let skipped_n = $skipped | length
    if $dry {
        let cmds_text = (
            $restorable
            | each {|e| build-launch $e | get display }
            | str join (char newline)
        )
        {
            content: [
                {
                    type: "text"
                    text: (summary-text $restorable_n $skipped_n $dry $cmds_text)
                }
            ]
            details: {status: "dry-run", restored: $restorable_n, skipped: $skipped_n}
        }
    } else {
        let results = ($restorable | each { |e|
            let l = (build-launch $e)
            let r = do { ^kitten ...$l.args } | complete
            {
                sessionId: ($e | get sessionId? | default "(unknown)")
                ok: ($r.exit_code == 0)
                error: (if ($r.stderr | str trim | is-empty) { "exit " + ($r.exit_code | into string) } else { ($r.stderr | str trim) })
            }
        })
        let launched_n = $results | where {|r| $r.ok } | length
        let failures = $results | where {|r| (not $r.ok) }
        let failed_n = $failures | length
        if $failed_n == 0 {
            {
                content: [
                    {
                        type: "text"
                        text: (summary-text $launched_n $skipped_n $dry "")
                    }
                ]
                details: {status: "ok", launched: $launched_n, skipped: $skipped_n}
            }
        } else {
            let failtext = (
                $failures
                | each {|r| $r.sessionId + ": " + $r.error }
                | str join "; "
            )
            {
                content: [
                    {
                        type: "text"
                        text: (
                            (partial-summary-text
                                $launched_n
                                $restorable_n
                                $failed_n
                                $skipped_n
                                $failtext
                            )
                        )
                    }
                ]
                details: {
                    status: "partial"
                    launched: $launched_n
                    failed: $failed_n
                    skipped: $skipped_n
                    failures: (
                  $failures | each {|r| { sessionId: $r.sessionId error: $r.error } }
              )
                }
            }
        }
    }
}

def find-on-disk-session [id: string] {
    let trimmed = $id | str trim
    if ($trimmed | is-empty) {
        []
    } else {
        let root = (
            $nu.home-dir
            | path join ".pi"
            | path join "agent"
            | path join "sessions"
        )
        if ($root | path exists) {
            (
                ^find ($root | into string) -name "*.jsonl"
                | lines
                | where {|p| ([$p] | path parse | get stem | first | str contains $trimmed) }
            )
        } else {
            []
        }
    }
}

def session-header-cwd [jsonl: string] {
    (try {
        (open --raw $jsonl | lines | first | from json | get cwd? | default "" | into string | str trim)
    } catch { "" })
}

def session-file-uuid [file: string] {
    let stem = (
        [$file]
        | path parse
        | get stem
        | first
    )
    if ($stem | str contains "_") {
        ($stem | split row "_" | last)
    } else {
        $stem
    }
}

def on-disk-fallback [id: string, parsed] {
    let trimmed = $id | str trim
    let hits = (find-on-disk-session $trimmed)
    let n = $hits | length
    if $n == 1 {
        let file = $hits | first
        let cwd = (session-header-cwd $file)
        if ($cwd | is-empty) {
            {
                content: [
                    {
                        type: "text"
                        text: $"On-disk session '($file)' carries no cwd in its header; no launch"
                    }
                ]
                details: {
                    status: "hard-fail"
                    id: $trimmed
                    source: "on-disk"
                    file: $file
                }
            }
        } else {
            let entry = {
                sessionId: (session-file-uuid $file)
                sessionFile: $file
                cwd: $cwd
                stashedAt: ""
            }
            let note = $"Not in the stash list; on-disk session: ($file)"
            let result = (restore-entries [$entry] [] $parsed.dry)
            let content = ($result.content | each { |c|
                if ($c | get type? | default "") == "text" {
                    ($c | upsert text ($note + (char newline) + ($c.text | into string)))
                } else {
                    $c
                }
            })
            let details = $result.details | upsert source "on-disk"
            {content: $content, details: $details}
        }
    } else if $n > 1 {
        {
            content: [
                {
                    type: "text"
                    text: (
                        $"On-disk session id '($trimmed)' is ambiguous; " + ($n | into string) + " candidates, no launch: " + ($hits | str join (char newline))
                    )
                }
            ]
            details: {
                status: "ambiguous"
                id: $trimmed
                source: "on-disk"
                candidates: $hits
            }
        }
    } else {
        {
            content: [
                {
                    type: "text"
                    text: $"No stashed session matches id '($trimmed)'; no on-disk session file carries that id either"
                }
            ]
            details: {status: "not-found", id: $trimmed}
        }
    }
}

def decide [p] {
    let parsed = (parse-args $p)
    let list = (
        read-list (stashed-file)
        | each {|e| $e | upsert stashedAt ($e.stashedAt? | default "") }
        | sort-by stashedAt --reverse
    )
    let filtered = (match-id $list $parsed.id)
    if ($parsed.id | str trim | is-not-empty) and ($filtered | is-empty) {
        (on-disk-fallback $parsed.id $parsed)
    } else if ($filtered | is-empty) {
        {
            content: [
                {type: "text", text: "No stashed sessions found (stashed-sessions.json missing or empty)"}
            ]
            details: {status: "no-stashed-sessions"}
        }
    } else {
        let restorable = $filtered | where {|e| has-session-file $e }
        let skipped = $filtered | where {|e| not (has-session-file $e) }
        let restored_n = $restorable | length
        let skipped_n = $skipped | length
        if (ctx-tui $p) and ($parsed.id | is-empty) and (not $parsed.dry) and (not $parsed.all) and (not ($restorable | is-empty)) {
            {
                content: [
                    {
                        type: "text"
                        text: (
                            "Stashed sessions: " + ($restored_n | into string) + "; pick one to restore (--all restores all)"
                        )
                    }
                ]
                pick: {
                    title: "Unstash session"
                    items: (build-pick-items $restorable)
                }
                details: {status: "pick", count: $restored_n}
            }
        } else {
            (restore-entries $restorable $skipped $parsed.dry)
        }
    }
}

def main [] {
let p = (read-stdin-json)
(decide $p | to json)
}
