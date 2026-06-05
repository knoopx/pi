#!/usr/bin/env nu

const LIB = path self | path dirname | path join ".." "lib"
source ($LIB | path join "file-extension.nu")
source ($LIB | path join "hook-file-paths.nu")

def to-line-col [file: string, offset: int] {
    try {
        let c = (open --raw $file)
        let lines = ($c | split row (char nl))
        let count = ($lines | length)
        mut pos = 0
        for i in (0..($count - 1)) {
            let ll = (($lines | get $i | str length) + 1)
            if ($offset < ($pos + $ll)) {
                return $"($i + 1):($offset - $pos + 1)"
            }
            $pos = $pos + $ll
        }
        $"($count):1"
    } catch {
        $offset | into string
    }
}

def main [] {
try {
    let payload = (^cat | from json)
    let tool = $payload.event?.toolName?
    if ($tool != null) and ($tool in ["write" "edit"]) {
        let paths = extract-path $payload.event
        for file in $paths {
            let ext = (file-extension $file)
            if $ext == "nu" {
                let r = (^timeout 5s nu --ide-check 10 $file) | complete
                let output = if $r.stderr != "" { $r.stdout + "\n" + $r.stderr } else { $r.stdout }
                let diags = ($output | lines) | where {|l| $l | str contains '"diagnostic"' }
                if ($diags | length) > 0 {
                    let fmt = $diags | each {|l|
                        let d = ($l | from json)
                        let sev = ($d.severity? | default "Unknown")
                        let mssg = ($d.message? | default "")
                        let offset = ($d | get -o span.start | default 0)
                        let loc = (to-line-col $file $offset)
                        $sev + ": " + $mssg + " [" + $file + ":" + $loc + "]"
                    }
                    let msg = $fmt | str join "\n"
                    {
                        content: [
                            {type: "text", text: $msg}
                        ]
                        isError: true
                    } | to json | print
                }
            }
        }
    }
} catch { null }
}
