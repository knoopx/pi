#!/usr/bin/env nu

const ROOT_LIB = path self | path dirname | path join ".." ".." ".." "lib"
source ($ROOT_LIB | path join "bridge-core.nu")

def main [] {
try {
    let payload = (^cat | from json)
    let tool = $payload.event?.toolName?
    let command = $payload.event?.input?.command?
    if ($tool == "bash") and (($command | describe) == "string") {
        let rules = (open --raw ~/.pi/agent/skills/meta/guardrails/permission-gate/rules.yaml)
        let out = $command | ^ast-grep scan --json --inline-rules=($rules) --stdin
        let hits = $out | from json | where ruleId != null
        if ($hits | length) > 0 {
            let joined = (
                $hits
                | get message
                | uniq
                | str join "\n"
            )
            let reason = 'blocked(permission-gate): ' + $joined
            guardrail-block-result $reason
        }
    }
} catch { null }
}
