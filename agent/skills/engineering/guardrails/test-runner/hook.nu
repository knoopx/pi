#!/usr/bin/env nu

def main [] {
try {
    let payload = (^cat | from json)
    let tool = $payload.event?.toolName?
    let command = $payload.event?.input?.command?
    if ($tool == "bash") and (($command | describe) == "string") {
        let toks = $command | str trim | split words
        if (($toks.0? == "vitest" and $toks.1? == "run")
        or ($toks.0? == "bun" and $toks.1? == "vitest" and $toks.2? == "run")) {
            exit 0
        }
        let rules = (
            open --raw ~/.pi/agent/skills/engineering/guardrails/test-runner/rules.yaml
        )
        let out = $command | ^ast-grep scan --json --inline-rules=($rules) --stdin
        let hits = $out | from json | where ruleId != null
        if ($hits | length) > 0 {
            let joined = (
                $hits
                | get message
                | uniq
                | str join "\n"
            )
            let reason = 'blocked(test-runner): ' + $joined
            {block: true, reason: $reason} | to json | print
        }
    }
} catch { null }
}
