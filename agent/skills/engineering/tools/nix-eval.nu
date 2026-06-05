#!/usr/bin/env nu

const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($ROOT_LIB | path join "bridge-core.nu")
source ($ROOT_LIB | path join "eval-subprocess.nu")

def main [] {
let payload = (read-payload)
let expr = $payload | get expr? | default ""
let raw = $payload | get raw? | default true

emit-result (
if $expr == "" {
    build-result "" {status: "failed", exit_code: 1, error: "expr is required (a Nix expression to evaluate)"}
} else {
    let args = ([ "eval" ] | append (if $raw { ["--raw"] } else { [] }) | append [ "--expr", $expr ])
    let r = (capture-external "nix" $args)
    eval-subprocess-result $r
})
}
