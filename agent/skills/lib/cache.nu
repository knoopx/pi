#!/usr/bin/env nu

def now-ms [] {
    ((date now | into int) / 1_000_000) | into int
}

def cache-path [source: string] {
    (
        $env.HOME
        | path join ".cache" "pi" "webfetch"
        | path join ($source | hash sha256)
    )
}

export def cache-get [source: string] {
    let path = (cache-path $source)
    if not ($path | path exists) {
        null
    } else {
        let entry = (
            try {
                open --raw $path | from json
            } catch { null }
        )
        if $entry == null {
            null
        } else if $entry.timestamp? == null {
            null
        } else if (now-ms) - $entry.timestamp > 86_400_000 {
            null
        } else {
            $entry.content
        }
    }
}

export def cache-set [source: string, content: string] {
    mkdir ($env.HOME | path join ".cache" "pi" "webfetch")
    {
        timestamp: (now-ms)
        content: $content
    } | to json | save (cache-path $source) --force
}
