#!/usr/bin/env nu

def load-tts-enabled [] {

    try {
        (open ~/.pi/agent/settings.json | get -o notification | get -o tts) | default false
    } catch {
        false
    }
}

def send-tts [msg: string] {
    let escaped = $msg | str replace "'" "'\\''"
    ^sh -c $"nohup tts '($escaped)' >/dev/null 2>&1 &" | ignore
}

def send-notify-send [msg: string] {
    let default_err = "notify-send failed. Is notify-send installed and available in PATH?"
    if (which notify-send | is-empty) {
        {
            content: [
                {
                    type: "text"
                    text: $"Failed to send notification: ($default_err)"
                }
            ]
            details: {
                status: "failed"
                exit_code: 127
                stdout: ""
                stderr: "notify-send: command not found"
            }
        }
    } else {
        let r = (^notify-send $msg | complete)
        if $r.exit_code != 0 {
            let err = ($r.stderr? | default "") | str trim
            let msg = if ($err | is-empty) { $default_err } else { $err }
            {
                content: [
                    {
                        type: "text"
                        text: $"Failed to send notification: ($msg)"
                    }
                ]
                details: {
                    status: "failed"
                    exit_code: $r.exit_code
                    stdout: ($r.stdout? | default "")
                    stderr: ($r.stderr? | default "")
                }
            }
        } else {
            {
                content: [
                    {type: "text", text: "Notification sent successfully"}
                ]
                details: {
                    status: "ok"
                    exit_code: $r.exit_code
                    stdout: ($r.stdout? | default "")
                    stderr: ($r.stderr? | default "")
                }
            }
        }
    }
}

def main [] {
let payload = (try { ^cat | from json } catch { {} })
let message = ($payload | get params? | get message? | default "" | into string)

try {
    let result = if (load-tts-enabled) {
        send-tts $message
        {
            content: [
                {type: "text", text: "Notification sent via TTS"}
            ]
            details: {status: "ok"}
        }
    } else {
        send-notify-send $message
    }

    print ($result | to json)
} catch {
    print ("{\"content\":[{\"type\":\"text\",\"text\":\"notify: unexpected error\"}],\"details\":{\"status\":\"failed\",\"exit_code\":1}}")
    exit 1
}
}
