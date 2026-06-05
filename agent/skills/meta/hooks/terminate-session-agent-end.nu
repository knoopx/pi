#!/usr/bin/env nu

# Payload parsing is the cost driver of this hook: an agent_end payload carries
# the whole run transcript (tens of MB on long sessions), and holding that in a
# nushell string and running `from json` on it is what blows the time budget.
# Instead stdin is streamed straight into jq, which walks the stream once with
# O(1) memory and emits only the two fields this hook actually consumes:
#   0: context.sessionManager.sessionId
#   1: stopReason of the last assistant message (reduced while streaming)
# The transcript is never materialized in nushell at all.
def jq-fields-query [] {
    '(reduce (.event.messages // [])[] as $x (""; if ($x | type) == "object" and $x.role == "assistant" then ($x.stopReason // "") else . end)) as $sr | [( .context.sessionManager.sessionId // "" ), $sr] | @tsv'
}

def jq-available [] { (which jq | is-not-empty) }

def fields-via-jq [] {
    let out = (try { ^jq -r (jq-fields-query) } catch { "" })
    if ($out | is-empty) { null } else {
        let parts = ($out | str trim | split row "\t")
        {
            sid: ($parts | get 0? | default "" | into string | str trim),
            stop: ($parts | get 1? | default "" | into string | str trim),
        }
    }
}

# Fallback for a host without jq: only ever taken for small payloads, since
# parsing a multi-megabyte transcript is what this rewrite exists to avoid.
def fields-via-nu [raw] {
    let p = (try { $raw | from json } catch { {} })
    if ($p | is-empty) { null } else {
        {
            sid: ($p | get context? | default {} | get sessionManager? | default {} | get sessionId? | default "" | into string | str trim),
            stop: ($p | get event? | default {} | get messages? | default [] | last 10 | where {|m| ($m | get role? | default "" | into string) == "assistant"} | last | default {} | get stopReason? | default "" | into string | str trim),
        }
    }
}

def env-gated [] {
    let v = ($env | get TERMINATE_SESSION? | default "" | into string | str trim)
    ($v | str length) > 0
}

def state-root [] {
    let xdg = (try { $env.XDG_STATE_HOME | into string } catch { null })
    if $xdg == null or ($xdg | is-empty) {
        $env.HOME | path join ".local" "state"
    } else { $xdg }
}

def open-subtasks [sid] {
    if ($sid | is-empty) { null } else {
        let f = ((state-root) | path join "pi" $sid "subtasks.json")
        if not ($f | path exists) { null } else {
            let doc = (try { open $f } catch { null })
            if $doc == null { null } else {
                (
                    ($doc | get subtasks? | default [])
                    | where {|t|
                        let s = ($t.status? | default "" | into string | str trim)
                        ($s == "pending") or ($s == "in_progress")
                    }
                )
            }
        }
    }
}

def build-reminder [open] {
    let lines = (
        $open
        | each {|t|
            let s = ($t.status? | default "?" | into string | str trim)
            let c = ($t.content? | default "" | into string | str trim)
            $"- [($s)] ($c)"
        }
    )
    {
        customType: "subtask-reminder"
        content: [{ type: "text", text: ($lines | str join "\n") }]
        display: true
    }
}

def decide [f] {
    if $f == null { null } else if not (env-gated) { null } else if ($f.stop | default "" | str trim) != "stop" { null } else {
        let open = (open-subtasks $f.sid)
        if ($open | is-not-empty) { { sendMessage: (build-reminder $open) } } else { { terminateSession: true } }
    }
}

def render [value] {
    if $value == null { null } else { $value | to json --raw | print }
}

# Gate order is deliberate: the env check is a string test and it is what keeps
# this hook a no-op in the orchestrator's own session, so it runs before stdin
# or the filesystem are touched at all.
def main [] {
    if not (env-gated) { null } else if (jq-available) { render (decide (fields-via-jq)) } else { render (decide (fields-via-nu (try { ^cat } catch { "" }))) }
}
