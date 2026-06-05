#!/usr/bin/env nu

const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($ROOT_LIB | path join "bridge-core.nu")
source ($ROOT_LIB | path join "eval-subprocess.nu")

def main [] {
    let payload = (read-payload)
    let sym = ($payload | get symbol? | default "") | str trim
    mut dir = ($payload | get path? | default "") | str trim
    if $sym == "" {
        print (emit-result (err-result "Missing required parameter: symbol"))
    } else {
        if $dir == "" { $dir = "." }
        let r = (
            ^sh -c $"cd ($dir) && timeout 60 bunx cm callers ($sym) && echo --- && timeout 60 bunx cm callees ($sym)"
            | complete
        )
        print (eval-subprocess-result $r | to json)
    }
}
