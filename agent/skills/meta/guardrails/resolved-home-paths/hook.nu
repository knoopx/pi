#!/usr/bin/env nu

const ROOT_LIB = path self | path dirname | path join ".." ".." ".." "lib"
source ($ROOT_LIB | path join "bridge-core.nu")

def line-evidence [text: string] {
    let hits = (
        $text
        | lines
        | enumerate
        | where {|r| ($r.item | str contains $env.HOME) }
    )
    if ($hits | is-empty) { "" } else {
        let r = $hits | first
        $"line ($r.index + 1): ($r.item | str trim)"
    }
}

def rh-block [msg: string] {
    let reason = 'blocked(resolved-home-paths): ' + $msg
    guardrail-block-result $reason
    exit 0
}

def resolve-target-path [raw_path: string, home: string, cwd: string] {
    if ($raw_path | str starts-with "/") {
        $raw_path
    } else if ($raw_path | str starts-with "~") {
        $home + ($raw_path | str substring 1..)
    } else {
        $cwd + "/" + $raw_path
    }
}

def main [] {
try {
    let payload = (^cat | from json)
    let tool = $payload.event?.toolName?
    let home = $env.HOME?
    if (($home | describe) == "string") and ($tool == "write" or $tool == "edit") {
        let raw_path = $payload.event?.input?.path?
        let cwd = $payload.context?.cwd?
        if (($raw_path | describe) == "string") and (($cwd | describe) == "string") {
            let resolved = (resolve-target-path $raw_path $home $cwd)
            let skills_root = $home + "/.pi/agent/skills/"
            if not ($resolved | str starts-with $skills_root) { exit 0 }
        }

        let text = if $tool == "write" { $payload.event?.input?.content? } else { $payload.event?.input?.newText? }
        if (($text | describe) == "string") and ($text | str contains $home) {
            let ev = (line-evidence $text)
            rh-block (
                $ev + ' — remove the hardcoded absolute path to the home directory; use a relative path or a $HOME reference instead'
            )
        }
    }
} catch {
    print -e "blocked(resolved-home-paths): hook error (fail-open)"
}
}
