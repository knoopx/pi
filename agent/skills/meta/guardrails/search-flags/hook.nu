#!/usr/bin/env nu

const ROOT_LIB = path self | path dirname | path join ".." ".." ".." "lib"
source ($ROOT_LIB | path join "bridge-core.nu")

def main [] {
try {
    let payload = (^cat | from json)
    let tool = $payload.event?.toolName?
    let dollar_home = ('$' + 'HOME')
    let root_reason = 'blocked(search-flags): Blocked root/home search — do not search within /, /home, or ' + $dollar_home
    let sys_reason = 'blocked(search-flags): Blocked system-root search — do not search within /usr, /etc, /var, or /tmp'

    let command = $payload.event?.input?.command?
    if ($tool == "bash") and (($command | describe) == "string") {
        let rules = (open --raw ~/.pi/agent/skills/meta/guardrails/search-flags/rules.yaml)
        let out = $command | ^ast-grep scan --json --inline-rules=($rules) --stdin
        let hits = $out | from json | where ruleId != null
        if ($hits | length) > 0 {
            let joined = (
                $hits
                | get message
                | uniq
                | str join "\n"
            )
            let final = $joined | str replace DOLLAR_HOME $dollar_home
            let reason = 'blocked(search-flags): ' + $final
            guardrail-block-result $reason
        }
    }

    let path = $payload.event?.input?.path?
    if (($tool == "find") or ($tool == "grep")) and (($path | describe) == "string") {
        let roots = [
            "/"
            "/home"
            "/home/"
            "/home/knoopx"
            "/home/knoopx/"
            $dollar_home
            "~"
            "~/"
        ]
        let sys_roots = [
            "/usr"
            "/usr/"
            "/etc"
            "/etc/"
            "/var"
            "/var/"
            "/tmp"
            "/tmp/"
        ]
        if ($roots | any {|x| $x == $path}) {
            guardrail-block-result $root_reason
        }
        if ($sys_roots | any {|x| $x == $path}) {
            guardrail-block-result $sys_reason
        }
    }
} catch { null }
}
