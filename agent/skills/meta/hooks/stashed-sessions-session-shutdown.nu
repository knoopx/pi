#!/usr/bin/env nu

def stashed-file [] {
    (
        $nu.home-dir
        | path join ".pi"
        | path join "agent"
        | path join "stashed-sessions.json"
    )
}

def read-payload [] {
    let raw = (^cat | from json)
    if ($raw | describe | str starts-with "record") { $raw } else { error make {msg: $"stashed-sessions: malformed payload: expected a record, got ($raw | describe)"} }
}

def ctx-id [p] {
    let nested = (
        $p
        | default {}
        | get context?
        | default {}
        | get sessionManager?
        | default {}
        | get sessionId?
        | default null
    )
    if $nested != null {
        $nested | into string | str trim
    } else {
        (
            $p
            | default {}
            | get context?
            | default {}
            | get sessionId?
            | default ""
            | into string
            | str trim
        )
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

def write-list [file: string, list: list<any>] {
    let dir = $file | path dirname
    let tmp = $dir | path join "stashed-sessions.json.tmp"
    (try {
        mkdir $dir
        $list | to json | save $tmp
        mv $tmp $file
        true
    } catch { false })
}

def prune-stale [list: list<any>] {
    $list | where { |e|
        let sf = $e.sessionFile | into string
        if ($sf | is-empty) { true } else { ($sf | path exists) }
    }
}

def handle [p] {
    let etype = (
        $p
        | default {}
        | get event?
        | default {}
        | get type?
        | default ""
        | into string
        | str trim
    )
    let sid = (ctx-id $p)
    if $etype == "session_shutdown" {
        if ($sid | is-empty) {
            error make {msg: "stashed-sessions: missing session id in payload (context.sessionManager.sessionId)"}
        } else {
            let old = (read-list (stashed-file))
            let pruned = (prune-stale $old)
            if ($pruned | length) != ($old | length) {
                (write-list (stashed-file) $pruned)
            }
            null
        }
    } else if $etype == "session_start" {
        if ($sid | is-empty) {
            error make {msg: "stashed-sessions: missing session id in payload (context.sessionManager.sessionId)"}
        } else {
            let old = (read-list (stashed-file))
            let removed = $old | where {|e| ($e.sessionId | into string) != $sid }
            if ($removed | length) != ($old | length) {
                (write-list (stashed-file) $removed)
            }
            null
        }
    } else {
        null
    }
}

def main [] {
let p = (read-payload)
(handle $p)
}
