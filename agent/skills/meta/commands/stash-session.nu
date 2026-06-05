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

def ctx-id [p] {
    $p | default {} | get context? | default {} | get sessionId? | default "" | into string | str trim
}

def ctx-file [p] {
    $p | default {} | get context? | default {} | get sessionFile? | default "" | into string | str trim
}

def ctx-cwd [p] {
    $p | default {} | get context? | default {} | get cwd? | default "" | into string | str trim
}

def now-iso-utc [] {
    (
        do { ^date -u +%Y-%m-%dT%H:%M:%SZ }
        | complete
        | get stdout
        | str trim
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

def decide [p] {
    let sid = (ctx-id $p)
    if ($sid | is-empty) {
        {
            content: [
                {type: "text", text: "No session id in the payload; nothing stashed (details status: no-session)"}
            ]
            details: {status: "no-session"}
        }
    } else {
        let file = (ctx-file $p)
        let cwd = (ctx-cwd $p)
        let ts = (now-iso-utc)
        let list = (read-list (stashed-file))
        let upserted = ($list | where {|e| ($e.sessionId | into string) != $sid }
            | append { sessionId: $sid
                sessionFile: $file
                cwd: $cwd
                stashedAt: $ts })
        (write-list (stashed-file) $upserted)
        {
            content: [
                {
                    type: "text"
                    text: $"Session ($sid) stashed in ~/.pi/agent/stashed-sessions.json — session terminated; restore later with /unstash-session"
                }
            ]
            details: {status: "ok", sessionId: $sid, sessionFile: $file}
            terminateSession: true
        }
    }
}

def main [] {
let p = (read-stdin-json)
(decide $p | to json)
}
