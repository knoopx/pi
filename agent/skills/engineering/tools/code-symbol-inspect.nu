#!/usr/bin/env nu

const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($ROOT_LIB | path join "bridge-core.nu")
source ($ROOT_LIB | path join "eval-subprocess.nu")

def main [] {
    let payload = (read-payload)
    let target = ($payload | get path? | default "") | str trim
    mut root = ($payload | get root? | default "") | str trim
    if $target == "" {
        print (emit-result (err-result "Missing required parameter: path"))
    } else {
        if $root == "" { $root = "." }
        let r = (^sh -c $"cd ($root) && timeout 60 bunx cm inspect ($target)" | complete)
        print (eval-subprocess-result $r | to json)
    }
}
