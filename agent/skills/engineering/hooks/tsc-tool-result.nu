#!/usr/bin/env nu

const LIB = (path self | path dirname | path join ".." "lib")
source ($LIB | path join "file-extension.nu")
source ($LIB | path join "hook-file-paths.nu")

def main [] {
try {
    let payload = (^cat | from json)
    let tool = $payload.event?.toolName?
    if ($tool != null) and ($tool in ["write" "edit"]) {
        let cwd = $payload.context?.cwd?
        if $cwd != null {
            let has_tsconfig = ($cwd + "/tsconfig.json") | path exists
            if $has_tsconfig {
                let paths = extract-path $payload.event
                let exts = ["ts" "tsx" "js" "jsx"]
                mut targets = []
                for file in $paths {
                    let ext = (file-extension $file)
                    if $ext in $exts {
                        $targets = ($targets | append $file)
                    }
                }
                if ($targets | length) > 0 {
                    cd $cwd
                    let r = (^timeout 60s bunx tsc --noEmit) | complete
                    if $r.exit_code != 0 {
                        let lines = ($r.stdout + "\n" + $r.stderr) | lines | uniq
                        for file in $targets {
                            let base = $file | path split | last
                            let matched = $lines | where {|l| ($l | str contains $file) or ($l | str contains $base) }
                            let report = if ($matched | length) > 0 { $matched } else { ($lines | first 30) }
                            if ($report | length) > 0 {
                                let msg = $report | str join "\n"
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
    }
} catch { null }
}
