#!/usr/bin/env nu

def main [] {
try {
    let payload = (^cat | from json)

    if ($env | get TERMINATE_SESSION? | default "") == "1" { exit 0 }

    let prompt = $payload.event?.prompt?
    if $prompt == null or ($prompt | is-empty) { exit 0 }
    let win = $env.KITTY_WINDOW_ID?
    if $win == null { exit 0 }
    if (try { which kitten } catch { null }) == null { exit 0 }

    let title = (
        $prompt
        | str replace (char newline) " "
        | str trim
        | str substring 0..19 --grapheme-clusters
)
    if ($title | is-empty) { exit 0 }

    ^kitten "@" set-window-title --temporary --match $"id:($win)" $title | complete | ignore
} catch { null }
}
