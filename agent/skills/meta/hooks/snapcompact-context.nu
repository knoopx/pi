#!/usr/bin/env nu

const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($ROOT_LIB | path join "bridge-core.nu")

def find-snapcompact-frames [session_file: string] {
    let lines = (try { open --raw $session_file | lines } catch { return null })
    if $lines == null { return null }

    $lines | each {|line|
        let entry = (try { $line | from json } catch { null })
        if $entry == null { return null }
        if ($entry.type? | default "") != "compaction" { return null }
        $entry.details?.snapcompact?.frames?
    } | where {|f| $f != null and (($f | length) > 0)} | last
}

def decide [p] {
    let messages = $p.event?.messages?
    if ($messages | is-empty) { return {} }

    let session_file = $p.context?.sessionManager?.sessionFile?
    if ($session_file | is-empty) { return {} }

    let frames = (find-snapcompact-frames $session_file)
    if $frames == null { return {} }

    # pi AgentMessage image blocks are flat ImageContent:
    # {type: "image", data: <base64>, mimeType: "image/png"}
    let image_blocks = $frames | each {|b64|
        {type: "image" data: $b64 mimeType: "image/png"}
    }

    let label = "Session history archived as bitmap frames below"
    let text_block = {type: "text" text: $label}
    let content = [$text_block] | append $image_blocks
    let injection = {role: "user" content: $content}
    let result = [$injection] | append $messages

    {messages: $result}
}

def render [value] {
    $value | to json --raw | print
}

def main [] {
render (decide (read-payload-raw))
}
