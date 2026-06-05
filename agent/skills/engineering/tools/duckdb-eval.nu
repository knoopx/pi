#!/usr/bin/env nu

const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($ROOT_LIB | path join "bridge-core.nu")
source ($ROOT_LIB | path join "eval-subprocess.nu")

def main [] {
let payload = (read-payload)

emit-result (
(try {
    let code = $payload.command
    let r = (capture-external "duckdb" [":memory:", "-no-init", "-markdown", "-c", $code])
    eval-subprocess-result $r
} catch {|e|
    build-result "" {error: ($e.msg)}
})
)
}
