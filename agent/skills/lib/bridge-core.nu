#!/usr/bin/env nu

const BROWSER_UA = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"


export def read-payload [] {
    let raw = (try { ^cat | from json } catch { {} })
    let rec = (if ($raw | describe | str starts-with "record") { $raw } else { {} })
    (if ($rec.params? == null) { $rec } else { $rec.params })
}

export def read-payload-strict [] {
    let raw = (^cat)
    if ($raw | str trim | is-empty) {
        error make {msg: "read-payload-strict: empty stdin (no JSON payload)"}
    }
    let parsed = ($raw | from json)
    if ($parsed | describe | str starts-with "record") == false {
        error make {msg: $"read-payload-strict: stdin is not a JSON object (got ($parsed | describe))"}
    }
    $parsed
}

export def read-stdin-json [] {
    let raw = (try { ^cat | from json } catch { {} })
    (if ($raw | describe | str starts-with "record") { $raw } else { {} })
}

export def read-payload-full [] {
    let raw = (try { ^cat | from json } catch { {} })
    (if ($raw | describe | str starts-with "record") { $raw } else { {} })
}

export def read-payload-raw [] {
    let raw = (try { ^cat | from json } catch { null })
    (if ($raw | describe | str starts-with "record") { $raw } else { null })
}


# Guardrail block envelope (consolidated from guardrail-block-result.nu)
export def guardrail-block-result [reason: string] {
    {block: true, reason: $reason} | to json | print
}

export def build-result [text: string, details: record = {}] {
    {
        content: [
            { type: "text", text: $text }
        ]
        details: $details
    }
}

export def ok-result [text: string, details: record = {}] {
    (build-result $text ({ status: "ok" } | merge $details))
}

export def err-result [error: string, details: record = {}] {
    (build-result $error ({ status: "failed", exit_code: 1, error: $error } | merge $details))
}

export def emit-result [envelope: record] {
    ($envelope | to json)
}

export def tool-result-builder-json [res: record, details: record = {}] {
    if $res.ok {
        {
            content: [
                {type: "text", text: $res.text}
            ]
            details: (
                {
                    status: ($res.status? | default "ok")
                    note: $res.note?
                }
                | merge $details
            )
        } | to json
    } else {
        {
            content: [
                {type: "text", text: $res.text}
            ]
            details: ({exit_code: 1, error: $res.error} | merge $details)
        } | to json
    }
}


export def http-get [url: string, ua: string = ""] {
    (http get $url --headers { "User-Agent": (if ($ua | is-empty) { $BROWSER_UA } else { $ua }) })
}

export def http-post [url: string, body: string, ua: string = ""] {
    (http post $url $body --headers { "User-Agent": (if ($ua | is-empty) { $BROWSER_UA } else { $ua }) })
}

export def capture-check [r: record, label: string = ""] {
    if $r.exit_code != 0 {
        let code = ($r.exit_code | into string)
        let stderr = ($r.stderr | str trim)
        error make {msg: $"($label) failed with exit_code=($code): ($stderr)"}
    }
    $r
}


export def truncate-string [s: string, max: int] {
    let m = [$max, 1] | math max
    (
        if ($s | str length) > $m { ($s | str substring 0..($m - 1)) + "…" } else { $s }
    )
}


export def error-raw [p] {
    (try {
        $p
        | get event?.content?
        | default []
        | if ($in | describe | str starts-with "record") { [$in] } else { $in }
        | where {|b| ($b | describe | str starts-with "record")}
        | each {|b| $b.text? }
        | where {|t| ($t | describe) == "string"}
        | str join "\n"
    } catch { "" })
}
