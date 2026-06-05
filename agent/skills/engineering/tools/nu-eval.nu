#!/usr/bin/env nu

def main [] {
let payload = (^cat | from json)
let code = $payload.params.command
let r = (^nu -c $code | complete)
let out = ($r.stdout | default "") + ($r.stderr | default "")
let text = if $out == "" { "(no output)" } else { $out }

if $r.exit_code != 0 {
    let status = $"Command exited with code ($r.exit_code)"
    {
        content: [
            {type: "text", text: ($text + "\n\n" + $status)}
        ]
        details: {status: "failed", exit_code: $r.exit_code}
    } | to json | print
    exit $r.exit_code
} else {
    {
        content: [
            {type: "text", text: $text}
        ]
        details: {status: "ok", exit_code: 0}
    } | to json | print
}
}
