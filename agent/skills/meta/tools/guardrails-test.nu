#!/usr/bin/env nu

const LIB = path self | path dirname | path join ".." "lib"
source ($LIB | path join "skill-frontmatter.nu")

def discover-guardrail-domains [] {
    let root = $nu.home-dir | path join ".pi" "agent" "skills"
    let files = glob ($root | path join "**" "*.md")
    ($files
    | where {|p|
        not (($p | path relative-to $root | split row "/" | any {|c| $c == "node_modules" or $c == ".git" or ($c | str starts-with ".") }))
      }
    | each {|f|
        let base = $f | path basename
        let t = (guardrails-fixture-frontmatter $f)
        if $t == "hook" {
          let d = $f | path dirname
          let dbase = $d | path basename
          let name = if $dbase == "guardrails" { ($base | str substring 0..(($base | str length) - 4)) } else { $dbase }
          let handler = if (($d | path join "hook.nu") | path exists) { ($d | path join "hook.nu") } else { ($d | path join ($name + ".nu")) }
          let rules = if (($d | path join "rules.yaml") | path exists) { ($d | path join "rules.yaml") } else { ($d | path join ($name + "-rules.yaml")) }
          let fixtures = if (($d | path join "fixtures.json") | path exists) { ($d | path join "fixtures.json") } else { ($d | path join $name "fixtures.json") }
          { name: $name, dir: $d, handler: $handler, rules: $rules, fixtures: $fixtures }
        } else { null }
      }
    | compact
    | where {|r| ($r.fixtures | path exists) }
    | sort-by name)
}

def handler-exec [h: string] {
    ((^test -x $h | complete).exit_code == 0)
}

def domain-error [d: string] {
    let rec = discover-guardrail-domains | where {|r| $r.name == $d} | first
    if ($rec | describe) == "nothing" {
        $"domain not found: ($d)"
    } else if not ($rec.handler | path exists) {
        $"handler not found: ($rec.handler)"
    } else if not (handler-exec $rec.handler) {
        $"handler not executable: ($rec.handler)"
    } else if not ($rec.fixtures | path exists) {
        $"no fixtures file: ($rec.fixtures)"
    } else {
        null
    }
}

def run-handler [payload: string, handler: string] {
    let nuexe = (
        try {
            which nu | first | get path
        } catch { "nu" }
    )
    let done = $payload | ^timeout 30 $nuexe $handler | complete
    if $done.exit_code == 124 {
        {
            got_block: false
            reason: ""
            detail: $"handler timed out (30s hard cap)"
        }
    } else if $done.exit_code != 0 {
        {
            got_block: false
            reason: ""
            detail: $"handler exit ($done.exit_code)"
        }
    } else {
        let out = $done.stdout | str trim
        if ($out | is-empty) {
            {got_block: false, reason: "", detail: ""}
        } else {
            try {
                let parsed = $out | from json
                if ($parsed | describe | str starts-with "record") {
                    {
                        got_block: ($parsed | get block? | default false)
                        reason: ($parsed | get reason? | default "")
                        detail: ""
                    }
                } else {
                    {got_block: false, reason: "", detail: ""}
                }
            } catch {
                let short = if ($out | str length) > 120 { ($out | str substring 0..119) } else { $out }
                {
                    got_block: false
                    reason: ""
                    detail: $"handler emitted invalid JSON: ($short)"
                }
            }
        }
    }
}

def run-one-fixture [
    d: string
    fx: record
    handler: string
] {
    let fxname = ($fx | get id?) | into string
    let want = ($fx | get expected?.block?) | default false
    let rc = ($fx | get expected?.reason_contains?) | default ""
    let payloadrec = {
        context: ($fx | get context?)
        domain: ($fx | get domain?)
        event: ($fx | get event?)
    }
    let res = run-handler ($payloadrec | to json --raw) $handler
    let got = $res.got_block
    let reasonok = if ($rc | str trim | is-empty) { true } else {
        (
        ($res.reason | describe) == "string" and ($res.reason | str contains $rc)
    )
    }
    let ok = if $want { ($got and $reasonok) } else { not $got }
    let status = (if $ok { "PASS" } else { "FAIL" })
    let detail = if $ok {
        ""
    } else if $res.detail != "" {
        $res.detail
    } else if $want {
        (
            if $got { $"reason does not contain '($rc)'" } else { "want.block=true but handler did not block" }
        )
    } else {
        $"want.block=false but handler blocked: ($res.reason)"
    }
    {
        row: {
            domain: $d
            fixture: $fxname
            want_block: $want
            got_block: $got
            status: $status
            detail: $detail
        }
        ok: $ok
    }
}

def tool-result [text: string, details] {
    {
        content: [
            {type: "text", text: $text}
        ]
        details: $details
    }
}

def run-all [candidates: list<string>, fixture: string] {
    let domains = (discover-guardrail-domains)
    let fx0 = (
        $domains
        | where {|r| $r.name == $candidates.0 }
        | first
        | get fixtures
    )
    if $fixture != "" and not ($fx0 | path exists) {
        (
            tool-result $"guardrails-test: fixture file not found: ($fx0)" {error: $"fixture file not found: ($fx0)"}
        )
    } else {
        let results = ($candidates
      | each {|d|
          let rec = $domains | where {|r| $r.name == $d} | first
          let fxfile = $rec.fixtures
          let handler = $rec.handler
          let allfx = try { ($fxfile | open) } catch { [] }
          let fxs = if $fixture != "" { ($allfx | where {|r| ($r | get id?) == $fixture}) } else { $allfx }
          ($fxs | each {|fx| run-one-fixture $d $fx $handler })
        }
      | flatten)
        let rows = $results | get row
        let pass = $results | where {|r| $r.ok } | length
        let fail = $results | where {|r| not $r.ok } | length
        let total = $rows | length
        let md = if ($rows | is-empty) { "" } else { ($rows | to md) }
        let summary = $"pass=($pass) fail=($fail) total=($total)"
        let text = if ($md | is-empty) { $summary } else { $md + (char nl) + $summary }
        (
            tool-result $text {
                pass: $pass
                fail: $fail
                total: $total
                domains: $candidates
            }
        )
    }
}

def handle-params [p: record] {
    let domain = ($p | get domain? | default "") | into string | str trim
    let fixture = ($p | get fixture? | default "") | into string | str trim

    if $fixture != "" and $domain == "" {
        (
            tool-result "guardrails-test: fixture requires domain" {error: "fixture requires domain"}
        )
    } else {
        let domainerr = (if $domain == "" { null } else { (domain-error $domain) })
        if $domainerr != null {
            (
                tool-result $"guardrails-test: ($domainerr)" {error: $domainerr}
            )
        } else {
            let candidates = if $domain == "" {
                (discover-guardrail-domains | get name)
            } else {
                [$domain]
            }
            if ($candidates | length) == 0 {
                (
                    tool-result "guardrails-test: no guardrail domains discovered" {error: "no guardrail domains discovered"}
                )
            } else {
                (run-all $candidates $fixture)
            }
        }
    }
}

def main [] {
(try {
  let payload = (^cat | from json)
  if ($payload | describe | str starts-with "record") {
    (handle-params ($payload | get params? | default {}))
  } else {
    (tool-result "guardrails-test: invalid stdin payload (expected a JSON object)" { error: "invalid payload" })
  }
} catch {|err|
  (tool-result $"guardrails-test: ($err.rendered)" { error: "script error" })
}) | to json --raw | print
}
