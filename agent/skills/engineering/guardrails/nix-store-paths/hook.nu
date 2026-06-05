#!/usr/bin/env nu

const ROOT_LIB = path self | path dirname | path join ".." ".." ".." "lib"
source ($ROOT_LIB | path join "bridge-core.nu")

def line-evidence [text: string, needle: string] {
    let hits = (
        $text
        | lines
        | enumerate
        | where {|r| ($r.item | str contains $needle) }
    )
    if ($hits | is-empty) { "" } else {
        let r = $hits | first
        $"line ($r.index + 1): ($r.item | str trim)"
    }
}

def ns-block [msg: string] {
    let reason = 'blocked(nix-store-paths): ' + $msg
    guardrail-block-result $reason
    exit 0
}

def main [] {
try {
    let payload = (^cat | from json)
    let tool = $payload.event?.toolName?
    if $tool == "write" or $tool == "edit" {
        let text = if $tool == "write" { $payload.event?.input?.content? } else { $payload.event?.input?.newText? }
        let needle = "/nix/store"
        if (($text | describe) == "string") and ($text | str contains $needle) {
            let ev = (line-evidence $text $needle)
            ns-block (
                $ev + ' — remove the hardcoded Nix store path; use `nix run nixpkgs#<package>` or `nix shell` for tool resolution instead'
            )
        }
    }
} catch {
    print -e "blocked(nix-store-paths): hook error (fail-open)"
}
}
