#!/usr/bin/env nu

const LIB = path self | path dirname | path join ".." "lib"
source ($LIB | path join "file-extension.nu")
source ($LIB | path join "hook-file-paths.nu")

def main [] {
try {
    let payload = (^cat | from json)
    let tool = $payload.event?.toolName?
    if ($tool != null) and ($tool in ["write" "edit"]) {
        let cwd = $payload.context?.cwd?
        if $cwd != null {
            let has_config = ls $cwd | where name =~ '(/|^)eslint-config\.' | default []
            if ($has_config | length) > 0 {
                cd $cwd
                let paths = extract-path $payload.event
                let exts = ["js" "jsx" "ts" "tsx"]
                mut targets = []
                for file in $paths {
                    let ext = (file-extension $file)
                    if $ext in $exts {
                        $targets = ($targets | append $file)
                    }
                }
                for file in $targets {
                    let r = (^timeout 120s bunx eslint $file) | complete
                    if $r.exit_code != 0 {
                        let lines = ($r.stdout + "\n" + $r.stderr) | lines | uniq | first 50
                        if ($lines | length) > 0 {
                            let msg = $lines | str join "\n"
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
    }
} catch { null }
}
