#!/usr/bin/env nu

const ROOT_LIB = path self | path dirname | path join ".." ".." ".." "lib"
source ($ROOT_LIB | path join "bridge-core.nu")

def main [] {
try {
    let payload = (^cat | from json)
    let tool = $payload.event?.toolName?
    let command = $payload.event?.input?.command?

    if ($tool == "duckdb-eval") and (($command | describe) == "string") {
        let rules = (
            open --raw ~/.pi/agent/skills/engineering/guardrails/duckdb/rules.yaml
            | from yaml
        )

        let flat = (
            $command
            | split row --regex '\s+'
            | where $it != ""
            | str join " "
        )

        let stream = (
            " " + (
                $command
                | split row --regex '[^A-Za-z0-9_.@%$-]+'
                | where $it != ""
                | each {|w| $w | str lowercase }
                | str join " "
            ) + " "
        )

        for r in $rules {
            let hit = if $r.kind == "rg" {
                ($flat | ^rg --pcre2 -q -e $r.pattern | complete).exit_code == 0
            } else {
                $stream | str contains (" " + ($r.words | str lowercase) + " ")
            }
            if $hit {
                let reason = 'blocked(duckdb): ' + $r.message
                guardrail-block-result $reason
                exit 0
            }
        }
    }
} catch {
    print -e "blocked(duckdb): hook error (fail-open)"
}
}
