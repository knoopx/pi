#!/usr/bin/env nu

const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($ROOT_LIB | path join "bridge-core.nu")
source ($ROOT_LIB | path join "eval-subprocess.nu")

def main [] {
    let payload = (read-payload)
    let sym = ($payload | get symbol? | default "") | str trim
    mut dir = ($payload | get path? | default "") | str trim
    let show_body = ($payload | get show_body? | default false) | into bool
    if $sym == "" {
        print (emit-result (err-result "Missing required parameter: symbol"))
    } else {
        if $dir == "" { $dir = "." }
        mut cmd = $"cd ($dir) && timeout 60 bunx cm query ($sym)"
        if $show_body { $cmd = $cmd + " --show-body" }
        let r = (^sh -c $cmd | complete)
        print (eval-subprocess-result $r | to json)
    }
}
