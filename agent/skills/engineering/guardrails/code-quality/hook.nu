#!/usr/bin/env nu

const ROOT_LIB = path self | path dirname | path join ".." ".." ".." "lib"
source ($ROOT_LIB | path join "bridge-core.nu")

def line-evidence [text: string, lit: string] {
    let hits = (
        $text
        | lines
        | enumerate
        | where {|r| ($r.item | str contains $lit) }
    )
    if ($hits | is-empty) { "" } else {
        let r = $hits | first
        $"line ($r.index + 1): ($r.item | str trim)"
    }
}

def rg-line-evidence [text: string, pat: string] {
    let hits = $text | ^rg --pcre2 -n -e $pat | lines
    if ($hits | is-empty) { "" } else {
        let raw = $hits | first
        let num = $raw | split row ":" | first
        let content = $raw | str replace -r '^\d+:' '' | str trim
        $"line ($num): ($content)"
    }
}

def base-suffix [p: string, sufs: list<string>] {
    let b = $p | path basename
    $sufs | any {|s| $b | str ends-with $s }
}

def under-test-dir [p: string] {
    let n = if ($p | str ends-with "/") { ($p | str substring 0..(($p | str length) - 2)) } else { $p }
    (
        ($n | str starts-with "test/") or ($n | str contains "/test/") or ($n | str starts-with "tests/") or ($n | str contains "/tests/") or ($n | str starts-with "__tests__/") or ($n | str contains "/__tests__/")
    )
}

def cq-block [msg: string] {
    let reason = 'blocked(code-quality): ' + $msg
    guardrail-block-result $reason
    exit 0
}

def main [] {
try {
    let payload = (^cat | from json)
    let tool = $payload.event?.toolName?
    if $tool == "write" or $tool == "edit" {
        let text = if $tool == "write" { $payload.event?.input?.content? } else { $payload.event?.input?.newText? }
        let path = $payload.event?.input?.path?
        let has_text = ($text | describe) == "string"
        let has_path = ($path | describe) == "string"

        if $has_text {
            if ($text | str contains "eslint-disable") {
                let ev = (line-evidence $text "eslint-disable")
                cq-block (
                    $ev + " — remove the eslint-disable comment and fix the lint violation in the code"
                )
            }
            if ($text | str contains "@ts-ignore") {
                let ev = (line-evidence $text "@ts-ignore")
                cq-block (
                    $ev + " — remove the @ts-ignore and fix the underlying type so the code compiles without suppression"
                )
            }
            if ($text | str contains "@ts-expect-error") {
                let ev = (line-evidence $text "@ts-expect-error")
                cq-block (
                    $ev + " — remove the @ts-expect-error and fix the underlying type so the error is resolved"
                )
            }
            if ($text | str contains "noqa") {
                let ev = (line-evidence $text "noqa")
                cq-block (
                    $ev + " — remove the noqa comment and fix the underlying Python code"
                )
            }
        }

        if $has_path {
            let locks = [
                "package-lock.json"
                "bun.lockb"
                "yarn.lock"
                "pnpm-lock.yaml"
                "poetry.lock"
                "uv.lock"
                "Cargo.lock"
                "Gemfile.lock"
                "flake.lock"
            ]
            let base = $path | path basename
            if ($locks | any {|l| $base == $l }) {
                cq-block (
                    $path + " — do not edit the lock file; edit the manifest (package.json, pyproject.toml, Cargo.toml, Gemfile, flake.nix) and run the lock command (bun install, uv lock, cargo update, bundle install, nix flake lock --update)"
                )
            }
        }

        if $has_text {
            if ($text | str contains "fallow-ignore") {
                let ev = (line-evidence $text "fallow-ignore")
                cq-block (
                    $ev + " — remove the fallow-ignore comment and fix the underlying code quality issue"
                )
            }
        }

        if $has_text and $has_path {
            let test_file = (
                base-suffix $path [
                    ".test.ts"
                    ".test.js"
                    ".test.tsx"
                    ".test.jsx"
                    ".spec.ts"
                    ".spec.js"
                    ".spec.tsx"
                    ".spec.jsx"
                ]
            ) or (under-test-dir $path)
            if $test_file {
                let ev = (
                    rg-line-evidence $text '\.skip\b|\bdescribe\.skip\b|\bxdescribe\b|\bxit\('
                )
                if ($ev | str length) > 0 {
                    cq-block (
                        $ev + " — remove the skip marker and fix or delete the test; use `it.todo()` only for intentionally unimplemented tests"
                    )
                }
            }
        }

        if $has_path {
            if (base-suffix $path [".js"]) {
                let cwd = ($payload.context?.cwd? | default (pwd))
                let target = if ($path | str starts-with "/") { $path } else { ($cwd | into string | path join $path) }
                if not ($target | path exists) {
                    let parent = $target | path dirname
                    let ts_count = if ($parent | path exists) {
                        (ls $parent | where { |r| ($r.name | str ends-with ".ts") or ($r.name | str ends-with ".tsx") } | length)
                    } else { 0 }
                    if ($ts_count) > 0 {
                        cq-block (
                            $path + " — create a .ts file instead of a .js file; this directory uses TypeScript (existing .js files stay editable)"
                        )
                    }
                }
            }
        }
    }
} catch {
    print -e "blocked(code-quality): hook error (fail-open)"
}
}
