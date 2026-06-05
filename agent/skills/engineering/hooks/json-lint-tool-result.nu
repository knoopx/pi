#!/usr/bin/env nu

const LIB = path self | path dirname | path join ".." "lib"
source ($LIB | path join "file-extension.nu")
source ($LIB | path join "hook-file-paths.nu")

def main [] {
try {
    let payload = (^cat | from json)
    let tool = $payload.event?.toolName?
    if ($tool != null) and ($tool in ["write" "edit"]) {
        let paths = extract-path $payload.event
        for file in $paths {
            let ext = (file-extension $file)
            if $ext in ["json" "jsonl" "ndjson"] {
                let r = (^timeout 5s jq empty $file) | complete
                if $r.exit_code != 0 {
                    let lines = ($r.stderr + "\n" + $r.stdout) | lines | uniq | first 50
                    if ($lines | length) > 0 {
                        let msg = "json-lint for " + $file + ":\n" + ($lines | str join "\n")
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
    }
} catch { null }
}
