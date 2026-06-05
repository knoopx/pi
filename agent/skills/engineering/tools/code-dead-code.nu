#!/usr/bin/env nu

const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($ROOT_LIB | path join "bridge-core.nu")
source ($ROOT_LIB | path join "eval-subprocess.nu")

def main [] {
    let payload = (read-payload)
    let target = ($payload | get path? | default "") | str trim
    if $target == "" {
        print (emit-result (err-result "Missing required parameter: path"))
    } else {
        let r = (^sh -c $"cd ($target) && NO_COLOR=1 timeout 60 bunx fallow dead-code -f json" | complete)
        print (eval-subprocess-result $r | to json)
    }
}
