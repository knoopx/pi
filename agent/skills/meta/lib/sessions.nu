#!/usr/bin/env nu

def session-jsonl-messages [path: string] {
    (
        try {
            open --raw $path | lines
        } catch { [] }
    )
    | each {|l| try { $l | from json } catch { null } }
    | where {|e| $e.type? == "message"}
    | each {|e| $e | upsert session_id ($path | path basename | str replace -a '.jsonl' '')}
}

def session-mtime-cutoff [days: int] {
    (if $days > 0 { (date now) - ($days * 24hr) } else { null })
}

export def session-file-from-payload [payload] {
    let sf = (
        $payload
        | get context?
        | default {}
        | get sessionManager?
        | default {}
        | get sessionFile?
        | default ""
    )
    if ($sf | str length) > 0 { $sf } else { ($env.PI_SESSION_FILE? | default "") }
}

def session-query-dedup-keys [session_file: string, tool_name: string, row_key_index: int] {
    if ($session_file | str length) == 0 {
        []
    } else {
        let lines = (
            try {
                open --raw $session_file | lines
            } catch { [] }
        )
        $lines
        | each {|l|
            try {
                let o = $l | from json
                if ($o.type? == "message"
                    and ($o.message.role? == "toolResult")
                    and ($o.message.toolName? == $tool_name)) {
                    ($o.message.content? | get 0? | get text? | default "")
                } else { "" }
            } catch { "" }
        }
        | where {|t| ($t | str length) > 0}
        | each {|text|
            $text | lines
            | skip 2
            | where {|l| ($l | str trim | str starts-with "|")}
            | each {|row|
                let cells = $row | split row "|"
                if ($cells | length) > ($row_key_index + 1) {
                    ($cells | get ($row_key_index + 1) | str trim)
                } else { "" }
            }
        }
        | flatten
        | where {|v| ($v | str length) > 0}
        | uniq
    }
}

def session-id [f: string] {
    let first = (open --raw $f | lines | first)
    let rec = ($first | from json)
    let id = ($rec | get id? | default "" | into string)
    if ($id | str length) == 0 {
        let msg = ("session ID missing in first record of " + $f)
        error make {msg: $msg}
    }
    $id
}

def subagent-files [parent_key: string] {
    let state_root = ($env.XDG_STATE_HOME? | default ($nu.home-dir | path join ".local" "state"))
    let dir = ($state_root | path join "pi" $parent_key "sessions")
    (glob ($dir | path join "*.jsonl") | default [])
    | each {|f|
        let has_user = (open --raw $f | lines | where {|l| $l | str contains '"role":"user"'} | length)
        if ($has_user > 0) { $f } else { null }
    }
    | where {|f| $f != null}
}

def clean-task-text [raw: string] {
    $raw
    | lines
    | each {|l| $l | str trim}
    | where {|l| ($l | str length) > 0}
    | where {|l| $l != "## Delegation Chain"}
    | where {|l| $l != "Delegation Chain:"}
    | where {|l| ($l | str contains " -> ") == false}
    | where {|l| $l != "## Task"}
    | where {|l| $l != "Task:"}
    | where {|l| ($l | str starts-with "You are a delegated") == false}
    | first
    | default ""
}

def parse-fs-ts [stem: string] {
    let ts_str = ($stem | split row '_' | get 0)
    if ($ts_str | str length) < 20 {
        null
    } else {
        let date_part = ($ts_str | str substring 0..9)
        let time_str = ($ts_str | str substring 11..)
        let hh = ($time_str | str substring 0..1)
        let mm = ($time_str | str substring 3..4)
        let ss = ($time_str | str substring 6..7)
        let mss = ($time_str | str substring 9..11)
        try {
            (($date_part) + "T" + ($hh) + ":" + ($mm) + ":" + ($ss) + "." + ($mss) + "Z") | into datetime
        } catch {
            null
        }
    }
}

def file-start-time [f: string] {
    let stem = ($f | path basename | str replace -a ".jsonl" "")
    let parsed = (parse-fs-ts $stem)
    if $parsed == null {
        (ls $f | get 0.modified | default (date now))
    } else {
        $parsed
    }
}

def delegation-agent [f: string] {
    let entries = (session-jsonl-messages $f)
    let first_user = ($entries | where {|e| $e.message?.role? == "user"} | first)
    if $first_user == null {
        let msg = ("no user message in " + $f)
        error make {msg: $msg}
    }
    let full = (
        ($first_user.message?.content? | default [])
        | each {|b| if ($b | describe) == "string" { $b } else { ($b.text? | default "") | into string } }
        | str join " "
    )
    let chain_line = (
        $full | lines | each {|l| $l | str trim} | where {|l| ($l | str contains " -> ")} | first | default ""
    )
    if ($chain_line | str length) == 0 {
        return "-"
    }
    let tokens = (
        $chain_line | split row " -> " | each {|t| $t | str trim} | where {|t| ($t | str length) > 0}
    )
    let last_tok = ($tokens | last | default "")
    if not (($last_tok | str lowercase) | str starts-with "you") {
        let msg = ("delegation chain in " + $f + " does not end with 'you': " + $chain_line)
        return "-"
    }
    let count = ($tokens | length)
    if $count < 2 {
        let msg = ("delegation chain in " + $f + " too short: " + $chain_line)
        return "-"
    }
    let agent_tok = ($tokens | get ($count - 2))
    let agent_name = (if ($agent_tok | str contains "(") { ($agent_tok | split row "(" | first | str trim) } else { $agent_tok })
    if ($agent_name | str lowercase) in ["root", "you", ""] {
        let msg = ("delegation chain in " + $f + " has no agent name: " + $chain_line)
        return "-"
    }
    $agent_name
}

def filename-uuid [f: string] {
    ($f | path basename | str replace -a ".jsonl" "" | split row '_' | last)
}
