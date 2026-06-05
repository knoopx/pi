#!/usr/bin/env nu

const ROOT_LIB = path self | path dirname | path join ".." ".." ".." "lib"
source ($ROOT_LIB | path join "bridge-core.nu")

def nu-tokens [cmd: string] {
    $cmd | split row --regex '\s+' | where $it != ""
}

def nu-block [msg: string] {
    let reason = 'blocked(nushell): ' + $msg
    guardrail-block-result $reason
    exit 0
}

def nu-c [stream: string, pat: string] {
    $stream | str contains (" " + $pat + " ")
}


def nu-ls-r [t: list<string>] {
    (($t | length) >= 2 and $t.0 == "ls" and $t.1 == "-R")
}

def nu-ls-lower-r [t: list<string>] {
    (($t | length) >= 2 and $t.0 == "ls" and $t.1 == "-r")
}

def nu-str-split [t: list<string>] {
    let n = $t | length
    if $n < 2 { return false }
    let i = (
        $t
        | enumerate
        | where item == "str"
        | get index
        | first
    )
    if ($i | describe) == "nothing" { return false }
    if ($t | get ($i + 1)) != "split" { return false }
    if $i + 2 < $n and (($t | get ($i + 2)) == "row" or ($t | get ($i + 2)) == "column") {
        return false
    }
    true
}

def nu-str-lpad [t: list<string>] {
    let n = $t | length
    if $n < 2 { return false }
    let i = (
        $t
        | enumerate
        | where item == "str"
        | get index
        | first
    )
    if ($i | describe) == "nothing" { return false }
    (($t | get ($i + 1)) == "lpad")
}

def main [] {
try {
    let payload = (^cat | from json)
    let tool = $payload.event?.toolName?
    let command = $payload.event?.input?.command?

    if ($tool == "nu-eval") and (($command | describe) == "string") {
        for s in ($command | split row "|" | each {|x| $x | str trim }) {
            let raw = (nu-tokens $s)
            let low = $raw | each {|w| $w | str lowercase }
            if (nu-ls-r $raw) {
                nu-block "Use `ls **` glob for recursive listing in Nushell (read skill: nu)"
            }
            if (nu-ls-lower-r $low) {
                nu-block "Use `ls **` glob for recursive listing in Nushell (read skill: nu)"
            }
            if (nu-str-split $low) {
                nu-block "Use `split row 'delimiter'`, `split column 'delimiter'`, or `split chars` for string splitting (read skill: nu)"
            }
            if (nu-str-lpad $low) {
                nu-block "Use `fill -a left -c '0' -w 4` for left-padding in Nushell (read skill: nu)"
            }
        }

        let words = (nu-tokens $command)
        let low = $words | each {|w| $w | str lowercase }
        let stream = " " + ($low | str join " ") + " "

        if (nu-c $stream "str substring --start") {
            nu-block "Use closed range syntax: `str substring 0..4` — not `--start`/`--end` flags (read skill: nu)"
        }
        if (nu-c $stream "str match -r") {
            nu-block "Use `=~` operator for regex matching: `\"text\" =~ \"pattern\"` (read skill: nu)"
        }
        if (nu-c $stream "str pad") {
            nu-block "Use `fill -a left -c '0' -w 5` for left-padding or `fill -a right` for right-padding (read skill: nu)"
        }
        if (nu-c $stream "parse --pattern") {
            nu-block "Use positional regex: `parse 'v{major}.{minor}'` for pattern matching (read skill: nu)"
        }
        if (nu-c $stream "parse html") {
            nu-block "Use `from xml` for HTML/XML parsing (read skill: nu)"
        }
        if (nu-c $stream "fetch") {
            nu-block "Use `http get <url>` for HTTP requests (read skill: nu)"
        }
        if (nu-c $stream "http get -raw") {
            nu-block "Use `http get --raw` (long form) for raw bytes (read skill: nu)"
        }
        if (nu-c $stream "http get -a") {
            nu-block "Use `http get --headers {Authorization: 'Bearer token'}` for auth headers (read skill: nu)"
        }
        if (nu-c $stream "save --csv") {
            nu-block "Use `to csv | save <file>` to write CSV files (read skill: nu)"
        }
        if (nu-c $stream "str replace --pattern") {
            nu-block "Use positional args: `str replace 'pattern' 'replacement'` (read skill: nu)"
        }
        if (nu-c $stream "str glob-replace") {
            nu-block "Use `str replace --regex '\\.' '_'` for regex replacement (read skill: nu)"
        }
        if (nu-c $stream "str help") {
            nu-block "Use `help str` to get help on string commands (read skill: nu)"
        }
        if (nu-c $stream "query db") {
            nu-block "Use `open <db>` to access SQLite tables as record fields (read skill: nu)"
        }

        let refs = (
            $command
            | parse --regex '\$(?<n>[A-Z_][A-Z0-9_]*)'
            | get n?
            | default []
            | uniq
        )
        let declared = (
            $command
            | parse --regex '(?<k>let|const|mut)\s+(?<n>[A-Z_][A-Z0-9_]*)'
            | get n?
            | default []
            | uniq
        )
        if ($refs | any {|r| not ($r in $declared) }) {
            nu-block "Use `\$env.VAR` for environment variables in Nushell. Examples: `\$env.PATH`, `\$env.HOME`"
        }
    }
} catch { null }
}
