#!/usr/bin/env nu

const LIB = (path self | path dirname | path join ".." "lib")
source ($LIB | path join "file-extension.nu")
source ($LIB | path join "hook-file-paths.nu")

def find-ast-grep [] {
    for candidate in ["/run/current-system/sw/bin/ast-grep"] {
        if ($candidate | path exists) { return $candidate }
    }
    "ast-grep"
}

def main [] {
try {
    let payload = (^cat | from json)
    let tool = $payload.event?.toolName?
    if ($tool != null) and ($tool in ["write" "edit"]) {
        let details = $payload.event?.details?
        mut paths = extract-path $payload.event
        if ($paths | length) == 0 {
            $paths = extract-paths $details
        }
        let cwd = $payload.context?.cwd?
        if ($cwd != null) and ($cwd | path exists) { cd $cwd }
        let sg = find-ast-grep
        for file in $paths {
            let ext = (file-extension $file)
            let lang = if $ext == "js" { "javascript" } else if $ext == "ts" { "typescript" } else if $ext == "tsx" { "tsx" } else { null }
            if $lang != null {
                # Strip all comment nodes in place (both // and /* */ parse to kind `comment`)
                ^timeout 10s $sg run -k comment -r '' --lang $lang --update-all $file | complete | ignore
            }
        }
    }
} catch { null }
}
