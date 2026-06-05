#!/usr/bin/env nu

const ROOT_LIB = path self | path dirname | path join ".." ".." ".." "lib"
const RULES = path self | path dirname | path join "rules.yaml"
source ($ROOT_LIB | path join "bridge-core.nu")

def main [] {
try {
    let payload = (^cat | from json)
    let tool = $payload.event?.toolName?
    let command = $payload.event?.input?.command?
    if ($tool == "bash") and (($command | describe) == "string") {
        let rules = (
            open --raw $RULES
        )
        let out = $command | ^ast-grep scan --json --inline-rules=($rules) --stdin
        let hits = $out | from json | where ruleId != null
        if ($hits | length) > 0 {
            let joined = $hits | get message | str join "\n"
            let reason = 'blocked(nushell-invocation): ' + $joined
            guardrail-block-result $reason
        }
    }
} catch { null }
}
