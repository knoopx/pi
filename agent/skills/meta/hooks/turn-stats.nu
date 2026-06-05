#!/usr/bin/env nu

const ROOT_LIB = (path self | path dirname | path join ".." ".." "lib")
source ($ROOT_LIB | path join "bridge-core.nu")

use ../lib/turn-stats.nu *

def main [event?: string] {
    let ev = $event | default "MISSING"
    let payload = (read-stdin-json)
    let line = (
        try {
            if ($ev == "turn_end") {
                (compute-turn-end $payload)
            } else if ($ev == "agent_end") {
                (compute-agent-end $payload)
            } else {
                null
            }
        } catch {
            null
        }
    )
    if $line != null {
        {
            notify: {message: $line, persistent: true}
        } | to json --raw | print
    }
}
