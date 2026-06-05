#!/usr/bin/env nu

const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($ROOT_LIB | path join "bridge-core.nu")

# ---- Upstream @oh-my-pi/snapcompact serializeConversation defaults ----
# The corpus is the serialized conversation: user/assistant text, assistant
# thinking, and tool calls with their (dimmed, capped) results merged in.
const TOOL_RESULT_MAX_CHARS = 2000
const TOOL_ARG_MAX_CHARS = 500
const TOOL_CALL_MAX_CHARS = 2000
const TRUNCATE_HEAD_RATIO = 0.6
const DIM_ON = "\u{000e}"
const DIM_OFF = "\u{000f}"
const INTENT_FIELD = "i"

# Keep the head and tail of text, eliding the middle beyond max-chars (upstream
# truncateForSummary): the tail is where command errors and test failures land.
def sc-truncate [text: string, max_chars: int, head_ratio: float] {
    let len = ($text | str length)
    if $len <= $max_chars {
        return $text
    }
    let ratio = ([( [ $head_ratio, 1.0 ] | math min), 0.0 ] | math max)
    let head_chars = (($max_chars * $ratio) | math round | into int)
    let tail_chars = $max_chars - $head_chars
    let elided = ($len - $max_chars) | into string
    let head = (if $head_chars > 0 { ($text | str substring 0..($head_chars - 1)) } else { "" })
    let tail = (if $tail_chars > 0 { ($text | str substring ($len - $tail_chars)..) } else { "" })
    $head + " […" + $elided + "ch elided…] " + $tail
}

# Strip zero-width dim ink toggles so raw content cannot forge dim spans.
def sc-strip-dim [text: string] {
    ($text | str replace --all --regex '[\u{000e}\u{000f}]' '')
}

# Collapse inline base64 data URLs to a metadata placeholder (upstream
# elideDataUrls, common-case port) so a char cap cannot slice a payload into a
# recognizable-but-undecodable image reference. Consumes an adjacent markdown
# ![..](..) / [..](..) wrapper. DOCUMENTED DEVIATION from upstream: the
# placeholder drops the exact base64 char count (nushell regex replace cannot
# compute it) and does not heal pre-sliced "archive" payloads (the pi hook
# never re-folds previous archives).
def sc-elide-data-urls [text: string] {
    if ($text | str contains ';base64,') == false {
        return $text
    }
    ($text | str replace --all --regex '(!?\[[^\]\n]*\]\()?(data:([A-Za-z][\w.+-]*/[\w.+-]+));base64,[A-Za-z0-9+/=]+(\))?' '[data URL omitted: ${3}]')
}

# Compact JSON for a tool-argument value (matches upstream JSON.stringify).
def sc-to-json [v] {
    ($v | to json --raw)
}

# Wrap a raw tool-result body in a dimmed, truncated block (upstream
# renderResultBlock): a newline, the dimmed (or plain) body, a newline.
def sc-result-block [raw: string, dim: bool] {
    let body = (sc-truncate (sc-elide-data-urls (sc-strip-dim $raw)) $TOOL_RESULT_MAX_CHARS $TRUNCATE_HEAD_RATIO)
    let ink = (if $dim { $DIM_ON + $body + $DIM_OFF } else { $body })
    "\n" + $ink + "\n"
}

# Look up a tool result's text by call id in the pre-built result map.
def sc-lookup-result [result_map, cid: string] {
    let row = ($result_map | where {|r| ($r.id? == $cid)} | first)
    (if ($row == null) { null } else { ($row.text? | default "") })
}

# One assistant tool-call block -> the `¶call:` lines: `name(args)//intent`
# plus the merged dimmed result block when a paired result exists.
def sc-call-lines [b, rt, dim: bool] {
    let name = ($b.name? | default "" | into string)
    let args_raw = ($b.arguments? | default {})
    let args = (if (($args_raw | describe | str starts-with "record")) { $args_raw } else { {} })
    # key=value per arg (JSON value), excluding the intent field, joined ", ",
    # per-value cap then whole-list cap.
    let arg_parts = (
        $args
        | items {|k, v|
            if ($k == $INTENT_FIELD) { null } else {
                $k + "=" + (sc-truncate (sc-elide-data-urls (sc-to-json $v)) $TOOL_ARG_MAX_CHARS $TRUNCATE_HEAD_RATIO)
            }
        }
        | where {|x| $x != null}
        | str join ", "
    )
    let args_str = (sc-truncate $arg_parts $TOOL_CALL_MAX_CHARS $TRUNCATE_HEAD_RATIO)
    # intent: harness field, else the raw intent arg; whitespace-collapsed.
    let intent_raw = (
        if (($b.intent? | describe) == "string") {
            $b.intent?
        } else {
            let iv = ($args | get "i"?)
            (if (($iv | describe) == "string") { $iv } else { "" })
        }
    )
    let intent = (sc-strip-dim $intent_raw | str replace --all --regex '\s+' ' ' | str trim)
    let first_line = (
        if (($intent | str trim) != "") {
            $name + "(" + $args_str + ")" + "//" + $intent
        } else {
            $name + "(" + $args_str + ")"
        }
    )
    (if ($rt != null) { [$first_line, (sc-result-block $rt $dim)] } else { [$first_line] })
}

# pushPart: append a prefixed section, merging into the previous section when it
# shares the prefix (upstream pushPart) — a newline separator only when neither
# side already touches a newline.
def sc-push-part [prefix: string, content: string, st] {
    let parts = $st.parts
    let last_prefix = $st.last-prefix
    let merged = $st.merged-ids
    if (($parts | length) > 0 and $last_prefix == $prefix) {
        let last_idx = (($parts | length) - 1)
        let last = ($parts | get $last_idx)
        let sep = (if (($last | str ends-with "\n") or ($content | str starts-with "\n")) { "" } else { "\n" })
        let new_parts = ($parts | update $last_idx ($last + $sep + $content))
        {parts: $new_parts, last-prefix: $prefix, merged-ids: $merged}
    } else {
        {parts: ($parts | append ($prefix + $content)), last-prefix: $prefix, merged-ids: $merged}
    }
}

# Flush buffered thinking/text as `¶think:` / `¶ai:` sections (upstream
# flushAssistant), returning an empty buffer.
def sc-flush-assistant [a] {
    let st1 = (if (($a.pt | length) > 0) { (sc-push-part "¶think:" ($a.pt | str join "\n") $a.st) } else { $a.st })
    let st2 = (if (($a.ptx | length) > 0) { (sc-push-part "¶ai:" ($a.ptx | str join "\n") $st1) } else { $st1 })
    {st: $st2, pt: [], ptx: []}
}

# One assistant content block -> new accumulator (buffers thinking/text, emits a
# `¶call:` section per tool call after flushing, marks merged result ids).
def sc-assist-block [b, a, useless_ids, result_map] {
    let btype = ($b.type? | default "" | into string)
    if $btype == "text" {
        let text = (sc-strip-dim ($b.text? | default ""))
        if (($text | str trim) != "") {
            {st: $a.st, pt: $a.pt, ptx: ($a.ptx | append $text)}
        } else {
            $a
        }
    } else if $btype == "thinking" {
        let thinking = (sc-strip-dim ($b.thinking? | default ""))
        if (($thinking | str trim) != "") {
            {st: $a.st, pt: ($a.pt | append $thinking), ptx: $a.ptx}
        } else {
            $a
        }
    } else if ($btype == "toolCall" or $btype == "tool_use") {
        let cid = ($b.id? | into string)
        if ($cid in $useless_ids) {
            $a
        } else {
            let a2 = (sc-flush-assistant $a)
            let rt = (sc-lookup-result $result_map $cid)
            let lines = (sc-call-lines $b $rt true)
            let st1 = (sc-push-part "¶call:" ($lines | str join "\n") $a2.st)
            let st2 = (if ($rt != null) { {parts: $st1.parts, last-prefix: $st1.last-prefix, merged-ids: ($st1.merged-ids | append $cid)} } else { $st1 })
            {st: $st2, pt: [], ptx: []}
        }
    } else {
        $a
    }
}

# An assistant message: stream blocks in order, buffering thinking/text and
# flushing before each tool call (upstream assistant branch).
def sc-process-assistant [m, st, useless_ids, result_map] {
    let content_raw = ($m.content? | default [])
    let blocks = (if (($content_raw | describe) == "string") { [{ type: "text", text: $content_raw }] } else { $content_raw })
    let acc = (
        $blocks
        | reduce --fold {st: $st, pt: [], ptx: []} {|b, a|
            sc-assist-block $b $a $useless_ids $result_map
        }
    )
    (sc-flush-assistant $acc).st
}

# One message -> new corpus state (upstream serializeConversation per-role).
def sc-process-message [m, st, useless_ids, result_map] {
    let role = ($m.role? | default "" | into string)
    if $role == "user" {
        let content = (
            if (($m.content? | describe) == "string") {
                $m.content?
            } else {
                ($m.content? | where {|b| ($b.type? == "text")} | get text | str join "")
            }
        )
        if (($content | str trim) != "") {
            (sc-push-part "¶user:" (sc-strip-dim $content) $st)
        } else {
            $st
        }
    } else if $role == "assistant" {
        (sc-process-assistant $m $st $useless_ids $result_map)
    } else if $role == "toolResult" {
        # orphan result (its call was archived outside this window)
        let cid = ($m.toolCallId? | into string)
        if (($cid in $useless_ids) or ($cid in $st.merged-ids)) {
            $st
        } else {
            let rt = (sc-lookup-result $result_map $cid)
            if ($rt == null) {
                $st
            } else {
                (sc-push-part "¶call:" ("\n" + (sc-result-block $rt true)) $st)
            }
        }
    } else {
        # custom / developer / unknown roles are not archived
        $st
    }
}

# Serialize the messages-to-summarize into the snapcompact corpus (upstream
# serializeConversation, pi message shapes). Returns the joined section text.
def sc-serialize [messages] {
    let useless_ids = (
        $messages
        | where {|m| ($m.role? == "toolResult") and ($m.useless? == true) and ($m.isError? != true)}
        | get toolCallId
        | where {|x| $x != null}
    )
    let result_map = (
        $messages
        | where {|m| ($m.role? == "toolResult") and ($m.useless? != true)}
        | each {|m|
            {
                id: ($m.toolCallId? | into string)
                text: ((if (($m.content? | describe) == "string") { $m.content? } else { ($m.content? | where {|b| ($b.type? == "text")} | get text | str join "") }) | default "")
            }
        }
        | where {|r| ($r.text | str trim | is-not-empty)}
    )
    let state = (
        $messages
        | reduce --fold {parts: [], last-prefix: "", merged-ids: []} {|m, st|
            sc-process-message $m $st $useless_ids $result_map
        }
    )
    ($state.parts | str join "\n\n")
}

# Rasterize the corpus into a single pixel-font PNG frame (base64). One call,
# one image: the whole transcript is piped to snapcompact's stdin.
def run-snapcompact [text: string] {
    let b64 = ($text | ^snapcompact --shape 6x12-dim --size 1568 | ^base64 -w 0 | str trim)
    if $b64 == "" {
        "[snapcompact] snapcompact produced no output" | print -e
        exit 1
    }
    $b64
}

def build-compaction-result [text: string, first_kept: string, tokens_before, message_count] {
    let frames = (run-snapcompact $text)
    let msg_count = ($message_count | into string)
    let summary = $"Snapcompact: history archived as bitmap frames. ($msg_count) messages compacted."
    {
        cancel: false
        compaction: {
            summary: $summary
            firstKeptEntryId: $first_kept
            tokensBefore: $tokens_before
            details: {
                snapcompact: {
                    frames: [$frames]
                    shape: "6x12-dim"
                    messageCount: $message_count
                }
            }
        }
    }
}

def decide [p] {
    if $p == null {
        {cancel: false}
    } else {
        let preparation = ($p | get event?.preparation? | default {})
        # upstream compact() archives messagesToSummarize + the split-turn prefix
        let messages = (($preparation | get messagesToSummarize? | default []) ++ ($preparation | get turnPrefixMessages? | default []))
        let first_kept = (($preparation | get firstKeptEntryId? | default "") | into string)
        let tokens_before = ($preparation | get tokensBefore? | default 0)
        let message_count = (try { $messages | length } catch { 0 })
        if $message_count == 0 {
            {cancel: false}
        } else {
            let text = (sc-serialize $messages)
            (build-compaction-result $text $first_kept $tokens_before $message_count)
        }
    }
}

def render [value] {
    $value | to json --raw | print
}

def main [] {
    render (decide (read-payload-raw))
}
