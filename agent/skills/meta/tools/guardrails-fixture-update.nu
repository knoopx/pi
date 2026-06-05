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

def fixtures-file [d: string] {
    let recs = discover-guardrail-domains | where {|r| $r.name == $d}
    if ($recs | length) == 0 { "" } else { ($recs | first | get fixtures) }
}

def valid-id [id: string] {
    let ok = (not ($id | str contains "/")) and (not ($id | str contains "..")) and (not ($id | is-empty))
    $ok
}

def default-context [] {
    {
        cwd: $env.HOME
        hasSignal: false
        hasUI: true
        mode: "default"
    }
}

def load-fixtures [path: string] {
    try {
        if ($path | path exists) {
            ($path | open)
        } else {
            []
        }
    } catch { [] }
}

# Filter out fixtures with matching id


# (using where != to avoid type mismatch on empty lists)

def filter-by-id [fixtures: list, fid: string] {
    ($fixtures | where {|r| (($r | get id? | into string) != $fid) or (($r | get id?) | is-empty) }
    | where {|r| (($r | get id?) | into string) != $fid })
}

def keep-all-but [fixtures: list, fid: string] {
    ($fixtures | where {|r| (($r | get id?) | into string) != $fid })
}

def save-fixtures [path: string, fixtures: list] {
    try {
        ($fixtures | to json --raw | save --force $path)
        {status: "OK", detail: ""}
    } catch {|err| {
        status: "FAIL"
        detail: $"write failed: ($err.rendered)"
    } }
}

def process-write-fixture [fx, fpath: string, existing: list] {
    if not ($fx | describe | str starts-with "record") {
        {
            op: "write"
            id: "(unnamed)"
            status: "FAIL"
            detail: "fixture entry is not a JSON object"
            outcome: "failed"
        }
    } else {
        let fid = ($fx | get id?) | into string | str trim
        if not (valid-id $fid) {
            {
                op: "write"
                id: $fid
                status: "FAIL"
                detail: "invalid or missing fixture id (must be non-empty, no slashes)"
                outcome: "failed"
            }
        } else if not (($fx | get event?) | describe | str starts-with "record") {
            {
                op: "write"
                id: $fid
                status: "FAIL"
                detail: "missing event (record)"
                outcome: "failed"
            }
        } else {
            let expected = $fx | get expected?
            if not ($expected | describe | str starts-with "record") or not (($expected | get block?) | describe | str starts-with "bool") {
                {
                    op: "write"
                    id: $fid
                    status: "FAIL"
                    detail: "missing expected.block (boolean)"
                    outcome: "failed"
                }
            } else {
                let fctx = $fx | get context?
                let rec = {
                    id: $fid
                    context: (
                        if (($fctx | describe) == "nothing") { (default-context) } else { $fctx }
                    )
                    domain: (($fx | get domain?) | default "bash")
                    event: ($fx | get event)
                    expected: $expected
                }
                # Upsert: replace existing entry with same id, or append
                let updated = (keep-all-but $existing $fid)
                let newlist = $updated | append $rec
                let wr = save-fixtures $fpath $newlist
                if $wr.status == "OK" {
                    {
                        op: "write"
                        id: $fid
                        status: "OK"
                        detail: ""
                        outcome: "written"
                    }
                } else {
                    {
                        op: "write"
                        id: $fid
                        status: "FAIL"
                        detail: $wr.detail
                        outcome: "failed"
                    }
                }
            }
        }
    }
}

def process-delete-fixture [id: string, fpath: string, existing: list] {
    let n = $id | into string | str trim
    if not (valid-id $n) {
        {
            op: "delete"
            id: $n
            status: "FAIL"
            detail: "invalid fixture id"
            outcome: "failed"
        }
    } else if (($existing | where {|r| ($r | get id?) == $n}) | length) == 0 {
        {
            op: "delete"
            id: $n
            status: "FAIL"
            detail: "fixture not found (nothing deleted)"
            outcome: "failed"
        }
    } else {
        let remaining = (keep-all-but $existing $n)
        let dr = save-fixtures $fpath $remaining
        if $dr.status == "OK" {
            {
                op: "delete"
                id: $n
                status: "OK"
                detail: ""
                outcome: "deleted"
            }
        } else {
            {
                op: "delete"
                id: $n
                status: "FAIL"
                detail: $dr.detail
                outcome: "failed"
            }
        }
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

def handle-params [p: record] {
    let domain = ($p | get domain? | default "") | into string | str trim
    let fixtures = ($p | get fixtures?) | default []
    let deletions = ($p | get delete?) | default []

    if ($domain | is-empty) {
        (
            tool-result "guardrails-fixture-update: domain is required" {error: "domain is required"}
        )
    } else if ($domain | str contains "/") or ($domain | str contains "..") {
        (
            tool-result $"guardrails-fixture-update: invalid domain name: ($domain)" {error: $"invalid domain name: ($domain)"}
        )
    } else if ($fixtures | length) == 0 and ($deletions | length) == 0 {
        (
            tool-result "guardrails-fixture-update: nothing to do (provide fixtures and/or delete)" {error: "nothing to do"}
        )
    } else {
        let fpath = (fixtures-file $domain)
        if ($fpath | str length) == 0 {
            (
                tool-result $"guardrails-fixture-update: domain not found: ($domain)" {error: $"domain not found: ($domain)"}
            )
        } else {
            let existing = (load-fixtures $fpath)
            let write_rows = $fixtures | each {|fx| process-write-fixture $fx $fpath (load-fixtures $fpath) }
            let delete_rows = $deletions | each {|n| process-delete-fixture $n $fpath (load-fixtures $fpath) }
            let all_rows = $write_rows | append $delete_rows
            let rows = $all_rows | select op id status detail
            let written = (
                $all_rows
                | where {|r| $r.outcome? == "written" }
                | get id?
                | compact
            )
            let deleted = (
                $all_rows
                | where {|r| $r.outcome? == "deleted" }
                | get id?
                | compact
            )
            let failed = (
                $all_rows
                | where {|r| $r.outcome? == "failed" }
                | get id?
                | compact
            )
            let md = if ($rows | is-empty) { "" } else { ($rows | to md) }
            let wc = $written | length
            let dc = $deleted | length
            let fc = $failed | length
            let summary = $"written=($wc) deleted=($dc) failed=($fc) file=($fpath)"
            (
                tool-result (
                    if ($md | is-empty) { $summary } else { $md + (char nl) + $summary }
                ) {
                    written: $written
                    deleted: $deleted
                    failed: $failed
                    file: $fpath
                }
            )
        }
    }
}

def main [] {
(try {
  let payload = (^cat | from json)
  if ($payload | describe | str starts-with "record") {
    (handle-params ($payload | get params? | default {}))
  } else {
    (tool-result "guardrails-fixture-update: invalid stdin payload (expected a JSON object)" { error: "invalid payload" })
  }
} catch {|err|
  (tool-result $"guardrails-fixture-update: ($err.rendered)" { error: "script error" })
}) | to json --raw | print
}
