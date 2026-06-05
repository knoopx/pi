#!/usr/bin/env nu

const LIB = path self | path dirname | path join ".." "lib"
source ($LIB | path join "file-extension.nu")
source ($LIB | path join "hook-file-paths.nu")

def main [] {
try {
    let payload = (^cat | from json)
    let tool = $payload.event?.toolName?
    if ($tool != null) and ($tool in ["write" "edit"]) {
        let details = $payload.event?.details?
        let paths = extract-paths $details
        let exts = [
            "js"
            "jsx"
            "ts"
            "tsx"
            "mjs"
            "cjs"
            "json"
            "jsonc"
            "json5"
            "css"
            "scss"
            "less"
            "html"
            "md"
            "mdx"
            "yaml"
            "yml"
            "graphql"
            "gql"
            "vue"
            "hbs"
            "handlebars"
        ]
        for file in $paths {
            let ext = (file-extension $file)
            if $ext in $exts {
                ^timeout 5s bunx prettier --write $file | complete | ignore
            }
        }
    }
} catch { null }
}
