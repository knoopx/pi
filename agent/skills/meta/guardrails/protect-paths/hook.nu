#!/usr/bin/env nu

const ROOT_LIB = path self | path dirname | path join ".." ".." ".." "lib"
source ($ROOT_LIB | path join "bridge-core.nu")

def vcs-dir [p: string, prefix: string] {
    let lim = ($prefix | str length) + 1
    ($p | str starts-with ($prefix + "/")) and (($p | str length) > $lim)
}

def under [p: string, prefix: string] {
    (($p == $prefix) or ($p | str starts-with ($prefix + "/")))
}

def pp-block [msg: string] {
    let reason = 'blocked(protect-paths): ' + $msg
    guardrail-block-result $reason
    exit 0
}

def main [] {
try {
    let payload = (^cat | from json)
    let path = $payload.event?.input?.path?
    if ($path | describe) == "string" {
        if (vcs-dir $path ".git") {
            pp-block "Use git/jj commands to modify version control data"
        }
        if (vcs-dir $path ".jj") {
            pp-block "Use git/jj commands to modify version control data"
        }

        if (under $path "~/.config") {
            pp-block "System config directory — use `nh home switch` or `nh os switch` to manage config through Nix. For application configs, check the upstream docs for the correct config path"
        }
        if (under $path "~/.local") and not (under $path "~/.local/state/pi") {
            pp-block "System local data directory — managed by Nix. Use `nh home switch` or `nh os switch` to add packages, not direct file edits"
        }

        let creds = [
            "~/.cache/huggingface/token"
            "~/.ssh/id_rsa"
            "~/.ssh/config"
            "~/.git-credentials"
            "~/.gitconfig"
            "~/.psql_history"
        ]
        if ($creds | any {|c| $path == $c }) {
            pp-block "Handle credentials through environment variables or secret managers, not file reads"
        }
    }
} catch {
    print -e "blocked(protect-paths): hook error (fail-open)"
}
}
