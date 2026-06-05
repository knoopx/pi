#!/usr/bin/env nu

const LIB_DIR = (path self | path dirname)
source ($LIB_DIR | path join "bridge-core.nu")

export def http-status-from-msg [msg: string] {
    if ($msg | str contains "HTTP Error ") {
        let rest = $msg | split row "HTTP Error "
        let first = (
            $rest
            | get 1
            | default ""
            | into string
        )
        let code_str = (
            try {
                ($first | split row " ") | get 0
            } catch { "" }
        )
        (
            try {
                $code_str | into int
            } catch { null }
        )
    } else {
        null
    }
}

export def http-status-text [code: int] {
    let map = {
        "400": "Bad Request"
        "401": "Unauthorized"
        "403": "Forbidden"
        "404": "Not Found"
        "408": "Request Timeout"
        "429": "Too Many Requests"
        "500": "Internal Server Error"
        "502": "Bad Gateway"
        "503": "Service Unavailable"
        "504": "Gateway Timeout"
    }
    $map | get ($code | into string) | default $"HTTP ($code)"
}

export def http-get-text [url: string, api: string] {
    const MAX_RETRIES = 2
    mut result: any = null
    mut found = false
    for attempt in 0..$MAX_RETRIES {
        if $found { break }
        try {
            $result = (http get --raw
        -H { User-Agent: $BROWSER_UA, Accept: "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8", Accept-Language: "en-US,en;q=0.9" }
        $url)
            $found = true
        } catch {|e|
            let msg = $e.msg
            let code = (http-status-from-msg $msg)
            if $code == null {
                if ($msg | str contains "Aborted") { error make {msg: $msg} }
                if $attempt >= $MAX_RETRIES { error make {msg: $"($api) request failed: ($msg)"} }
            } else if $code < 500 {
                error make {msg: $"($api) API ($code): (http-status-text $code)"}
            } else if $attempt >= $MAX_RETRIES {
                error make {msg: $"($api) API ($code): (http-status-text $code)"}
            }
            let delay = 500ms * (2 ** $attempt)
            if $delay > 5sec { sleep 5sec } else { sleep $delay }
        }
    }
    if $found {
        $result
    } else {
        error make {msg: $"($api) request failed"}
    }
}

# POST a JSON body and parse the JSON response. Single-shot, no retries: any
# failure (refused, timeout, 4xx, 5xx) propagates to the caller, which maps
# it to a silent no-op. When $api_key is non-empty a bearer token is sent.
export def http-post-json [url: string, body: string, api: string, api_key: string = "", timeout: duration = 5sec] {
    let headers = (
        if ($api_key | is-not-empty) {
            { User-Agent: $BROWSER_UA, Authorization: $"bearer ($api_key)" }
        } else {
            { User-Agent: $BROWSER_UA }
        }
    )
    let result = (
        http post $url $body
        --raw
        --content-type application/json
        --max-time $timeout
        --headers $headers
    )
    (
        try {
            $result | from json
        } catch {|e|
            error make {msg: $"($api) response is not valid JSON: ($e.msg)"}
        }
    )
}

export def str-coerce [v] {
    if $v == null { "" } else {
        $v | into string
    }
}
