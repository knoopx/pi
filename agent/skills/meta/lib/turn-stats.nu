

use ../../lib/bridge-core.nu *
use ./sessions.nu *

const TURNS_ICON = 0x[E2 86 BB] | decode utf-8
const DUR_ICON = 0x[EF 80 97] | decode utf-8
const TOK_ICON = 0x[EF 83 A7] | decode utf-8
const UP = 0x[E2 86 91] | decode utf-8
const DOWN = 0x[E2 86 93] | decode utf-8
const DOT = 0x[C2 B7] | decode utf-8


export def f1 [x: float] {
    let i = $x * 10.0 | math round | into int
    let ip = $i / 10 | into int
    let fp = ($i mod 10)
    ($ip | into string) + "." + ($fp | into string)
}

export def pad2 [n: int] {
    let s = $n | into string
    if ($s | str length) < 2 { "0" + $s } else { $s }
}

export def f2 [x: float] {
    let i = $x * 100.0 | math round | into int
    let ip = $i / 100 | into int
    let fp = (pad2 ($i mod 100))
    ($ip | into string) + "." + $fp
}

export def format-duration [ms: int] {
    let h = $ms / 3600000 | into int
    let m = ($ms mod 3600000) / 60000 | into int
    let s = (($ms mod 3600000) mod 60000) / 1000 | into int
    if $h > 0 {
        ($h | into string) + "h " + ($m | into string) + "m " + ($s | into string) + "s"
    } else if $m > 0 {
        ($m | into string) + "m " + ($s | into string) + "s"
    } else if $s < 1 {
        (f2 ($ms / 1000.0)) + "s"
    } else {
        ($s | into string) + "s"
    }
}

export def format-tokens [t] {
    if $t == null {
        null
    } else if $t >= 1000000 {
        (f1 ($t / 1000000.0)) + "M"
    } else if $t >= 1000 {
        (f1 ($t / 1000.0)) + "K"
    } else {
        ($t | into string)
    }
}

export def format-inout [input, output] {
    let is = (format-tokens $input)
    let os = (format-tokens $output)
    if $is != null and $os != null {
        [
            ($UP + $is)
            ($DOWN + $os)
        ] | str join " "
    } else if $os != null {
        $DOWN + $os
    } else if $is != null {
        $UP + $is
    } else {
        ""
    }
}

export def format-cost [usage] {
    let total = (
        $usage
        | default null
        | get cost?
        | default {}
        | get total?
        | default null
    )
    if $total == null or $total < 0.005 {
        ""
    } else {
        "$" + (f2 $total)
    }
}

export def format-aggregate-cost [total] {
    if $total == null or $total < 0.005 {
        ""
    } else {
        "$" + (f2 $total)
    }
}

export def format-tok-s [t, genMs] {
    if $t == null or $genMs == null {
        ""
    } else if $genMs <= 0 {
        "—"
    } else {
        (f1 ($t / ($genMs / 1000.0))) + " tok/s"
    }
}

export def format-simple [
    output
    durMs: int
    usage
    tpsOutput
    tpsGenMs
] {
    let outputStr = (format-tokens $output)
    let durationStr = (format-duration $durMs)
    let tps = (format-tok-s $tpsOutput $tpsGenMs)
    let cost = (format-cost $usage)
    let parts = (
        [
            (if $outputStr != null { $DOWN + $outputStr } else { null })
            ($DUR_ICON + " " + $durationStr)
            (if ($tps != "") { $TOK_ICON + " " + $tps } else { null })
            (if ($cost != "") { $cost } else { null })
        ] | compact
    )
    ($parts | str join " | ")
}

export def format-aggregate [stats: record, durMs: int] {
    let turns = (
        $stats
        | get turns?
        | default 0
        | into int
    )
    let word = (if $turns == 1 { "turn" } else { "turns" })
    let turnsStr = $TURNS_ICON + " " + ($turns | into string) + " " + $word
    let tin = $stats | get totalInputTokens? | default null
    let tout = $stats | get totalOutputTokens? | default null
    let tokensStr = (format-inout $tin $tout)
    let durationStr = (format-duration $durMs)
    let tps = format-tok-s ($stats | get tpsOutput? | default null) ($stats | get tpsGenMs? | default null)
    let cost = (
        format-aggregate-cost (
            $stats
            | get totalCost?
            | default {}
            | get total?
            | default null
        )
    )
    let parts = (
        [
            $turnsStr
            (if ($tokensStr != "") { $tokensStr } else { null })
            ($DUR_ICON + " " + $durationStr)
            (if ($tps != "") { $TOK_ICON + " " + $tps } else { null })
            (if ($cost != "") { $cost } else { null })
        ] | compact
    )
    ($parts | str join (" " + $DOT + " "))
}



def session-file [p] {
    let flat = ($p | get context? | default {} | get sessionFile? | default "" | str trim)
    if ($flat | str length) > 0 {
        return $flat
    }
    let shared = (session-file-from-payload $p)
    if ($shared | str length) > 0 {
        return $shared
    }
    session-file-disk-fallback $p
}

def session-file-disk-fallback [p] {
    let sid = ($p | get context? | default {} | get sessionId? | default "" | str trim)
    if ($sid | str length) == 0 {
        return ""
    }
    let root = $env.HOME | path join ".pi" "agent" "sessions"
    let a = try { glob ($root | path join "**" ($sid + ".jsonl")) } catch { [] }
    let b = (try { glob ($root | path join "**" ("*_" + $sid + ".jsonl")) } catch { [] })
    let all = ($a | append $b)
    if ($all | length) > 0 {
        return ($all | first)
    }
    return ""
}

const JSONL_LINE_CAP = 25_000


def stream-jsonl [file: string] {
    if $file != "" and ($file | path exists) {
        (
            ^tail -n $JSONL_LINE_CAP $file
            | lines
            | where {|l| ($l | str trim | str length) > 0}
            | each {|l| (try { $l | from json } catch { null })}
            | compact
        )
    } else { [] }
}


def stream-jsonl-aggregate [file: string] {
    if $file != "" and ($file | path exists) {
        (
            ^tail -n $JSONL_LINE_CAP $file
            | lines
            | where {|l| ($l | str trim | str length) > 0}
            | each {|l| (try { $l | from json } catch { null })}
            | compact
            | reduce --fold {} {|e, acc|
                let isMsg = ($e.type? == "message")
                let isAsst = ($isMsg and (($e.message? | default {}) | get role? | default "") == "assistant")
                                let entryMs = (
                    if $isAsst and ($e.timestamp? | default "") != "" {
                        (($e.timestamp | into datetime | into int) / 1_000_000) | into int
                    } else { 0 }
                )
                let msgTs = ($e.message? | default {} | get timestamp? | default null)
                let tinAdd = (if $isAsst { ($e.message? | default {} | get usage? | default {} | get input? | default 0 | into int) } else { 0 })
                let toutAdd = (if $isAsst { ($e.message? | default {} | get usage? | default {} | get output? | default 0 | into int) } else { 0 })
                let costAdd = (if $isAsst { ($e.message? | default {} | get usage? | default {} | get cost? | default {} | get total? | default 0 | into float) } else { 0.0 })
                let genAdd = (if ($msgTs != null and $entryMs - $msgTs > 0) { $entryMs - $msgTs } else { 0 })
                {
                    turns: (if $isAsst { (($acc.turns? | default 0) + 1) } else { ($acc.turns? | default 0) })
                    tin: (($acc.tin? | default 0) + $tinAdd)
                    tout: (($acc.tout? | default 0) + $toutAdd)
                    tcost: (($acc.tcost? | default 0.0) + $costAdd)
                    genMs: (($acc.genMs? | default 0) + $genAdd)
                    sessionTs: (if ($e.type? == "session") { ($e.timestamp? | default "") } else { ($acc.sessionTs? | default "") })
                    firstMsgTs: (
                        if ($isMsg and ($acc.firstMsgTs? | default "") == "") { ($e.timestamp? | default "") } else { ($acc.firstMsgTs? | default "") }
                    )
                    lastMsgTs: (if $isMsg { ($e.timestamp? | default "") } else { ($acc.lastMsgTs? | default "") })
                    lastAsstOutput: (if $isAsst { ($e.message? | default {} | get usage? | default {} | get output? | default 0 | into int) } else { ($acc.lastAsstOutput? | default 0) })
                    lastAsstGenMs: (if $isAsst { $genAdd } else { ($acc.lastAsstGenMs? | default 0) })
                }
            }
        )
    } else {
        {}
    }
}

def ms-between [a: string, b: string] {
    ((($b | into datetime) - ($a | into datetime) | into int) / 1_000_000) | into int
}


export def compute-turn-end [p] {
    let file = (session-file $p)
    let parsed = (stream-jsonl $file)
    if ($parsed | length) == 0 {
        null
    } else {
        let msgs = $parsed | where {|e| ($e.type? == "message")}
        let lastAsst = (
            $msgs
            | where {|m| ($m.message.role? == "assistant") and (($m.message.usage? | default null) != null)}
            | last
        )
        if $lastAsst == null {
            null
        } else {
            let lastAsstTs = $lastAsst | get timestamp? | default ""
            let lastUser = (
                $msgs
                | where {|m| ($m.message.role? == "user") and (($m | get timestamp? | default "") < $lastAsstTs)}
                | last
            )
            let session = ($parsed | where {|e| ($e.type? == "session")} | first)
            let sessionTs = ($session | get timestamp? | default "")
            let lastUserTs = (if $lastUser == null { "" } else { ($lastUser | get timestamp? | default "") })
            let firstMsgTs = (($msgs | first | get timestamp? | default "") | default "")
            let turnStartTs = (
                if ($lastUserTs | str length) > 0 { $lastUserTs }
                else if ($sessionTs | str length) > 0 { $sessionTs }
                else { $firstMsgTs }
            )
            let turnAsst = (
                $msgs
                | where {|m| ($m.message.role? == "assistant") and (($m | get timestamp? | default "") >= $turnStartTs) and (($m | get timestamp? | default "") <= $lastAsstTs)}
            )
            let output = (
                $turnAsst
                | each {|m| ($m | get message? | default {} | get usage? | default {} | get output? | default 0)}
                | math sum
            )
            let tcost = (
                $turnAsst
                | each {|m| ($m | get message? | default {} | get usage? | default {} | get cost? | default {} | get total? | default 0)}
                | math sum
            )
            let usage = {
                cost: {total: $tcost}
            }
            let d = (ms-between $turnStartTs $lastAsstTs)
            let dur = (if $d < 0 { 0 } else { $d })
            let lastMsg = ($turnAsst | last)
            let tpsEntryTs = ($lastMsg | default {} | get timestamp? | default "")
            let tpsMsgTs = ($lastMsg | default {} | get message? | default {} | get timestamp? | default null)
            let tpsOutput = (
                $lastMsg
                | default {}
                | get message? | default {}
                | get usage? | default {}
                | get output? | default 0
            )
            let tpsGenMs = (
                if $tpsEntryTs != "" and $tpsMsgTs != null {
                    let entryMs = (try { (($tpsEntryTs | into datetime | into int) / 1_000_000) | into int } catch { 0 })
                    let gd = $entryMs - $tpsMsgTs
                    if $gd > 0 { $gd } else { 0 }
                } else { 0 }
            )
            (format-simple $output $dur $usage $tpsOutput $tpsGenMs)
        }
    }
}

export def compute-agent-end [p] {
    let file = (session-file $p)
    let agg = (stream-jsonl-aggregate $file)
    if ($agg.turns? | default 0) == 0 {
        null
    } else {
        let d1 = (
            if ($agg.sessionTs? | default "") != "" and ($agg.lastMsgTs? | default "") != "" { (ms-between ($agg.sessionTs? | default "") ($agg.lastMsgTs? | default "")) } else { 0 }
        )
        let dur1 = (if $d1 < 0 { 0 } else { $d1 })
        let d2 = (
            if ($agg.firstMsgTs? | default "") != "" and ($agg.lastMsgTs? | default "") != "" { (ms-between ($agg.firstMsgTs? | default "") ($agg.lastMsgTs? | default "")) } else { 0 }
        )
        let dur2 = (if $d2 < 0 { 0 } else { $d2 })
        let dur = (
            if ($agg.sessionTs? | default "") != "" { $dur1 }
            else { $dur2 }
        )
        let stats = {
            turns: ($agg.turns? | default 0)
            totalInputTokens: ($agg.tin? | default 0)
            totalOutputTokens: ($agg.tout? | default 0)
            totalCacheReadTokens: 0
            totalCacheWriteTokens: 0
            totalTokens: (($agg.tin? | default 0) + ($agg.tout? | default 0))
            totalCost: {
                input: 0
                output: 0
                cacheRead: 0
                cacheWrite: 0
                total: ($agg.tcost? | default 0.0)
            }
            totalGenerationMs: ($agg.genMs? | default 0)
            tpsOutput: ($agg.lastAsstOutput? | default 0)
            tpsGenMs: ($agg.lastAsstGenMs? | default 0)
        }
        (format-aggregate $stats $dur)
    }
}


export def main [event?: string] {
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
