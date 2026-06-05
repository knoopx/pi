#!/usr/bin/env nu

export def capture-external [name: string, args: list = []] {
  try { ^$name ...$args | complete } catch {|e| { exit_code: 127, stdout: "", stderr: ("command not found: " + $name) } }
}

def strip-control-chars [s: string] {
    $s | str replace -r -a '[\x01-\x08\x0B\x0C\x0E-\x1F\x7F]' ''
}

export def eval-subprocess-result [res] {
    let out = strip-control-chars ((($res.stdout? | default "") + ($res.stderr? | default "")) | str trim)
    if ($res.exit_code? | default 1) != 0 {
        {
            content: [
                {type: "text", text: $out}
            ]
            details: {
                status: "failed"
                exit_code: ($res.exit_code? | default 1)
                stdout: (strip-control-chars ($res.stdout? | default ""))
                stderr: (strip-control-chars ($res.stderr? | default ""))
            }
        }
    } else {
        {
            content: [
                {type: "text", text: $out}
            ]
            details: {
                status: "ok"
                exit_code: ($res.exit_code? | default 0)
            }
        }
    }
}
