#!/usr/bin/env nu

const LIB = path self | path dirname | path join ".." "lib"
source ($LIB | path join "sessions.nu")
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
          let fixtures = if (($d | path join "fixtures") | path exists) { ($d | path join "fixtures") } else { ($d | path join $name "fixtures") }
          { name: $name, dir: $d, handler: $handler, rules: $rules, fixtures: $fixtures }
        } else { null }
      }
    | compact
    | where {|r| ($r.fixtures | path exists) }
    | sort-by name)
}

def main [] {
try {
    let payload = (
        try {
            ^cat | from json
        } catch { null }
    )
    if ($payload | describe | str starts-with "record") {
        let p = $payload | get params? | default {}
        let days = (
            $p
            | get days?
            | default 7
            | into int
        )
        let sessions_param = (
            $p
            | get sessions?
            | default ""
            | into string
        )

        let g = if ($sessions_param | is-empty) {
            ($nu.home-dir | path join ".pi/agent/sessions/**/*.jsonl")
        } else {
            if ($sessions_param | str starts-with '~') {
                $sessions_param | path expand
            } else { $sessions_param }
        }

        let universe = (
            try {
                discover-guardrail-domains | get name
            } catch { [] }
        )

        let cutoff = (session-mtime-cutoff $days)
        let matched = glob $g | default [] | where {|f| $f | str ends-with ".jsonl"}
        let files = ($matched | par-each {|f|
            let mt = try { ls $f | get 0.modified } catch { null }
            let keep = (if ($cutoff == null) { true } else { ($mt != null) and ($mt >= $cutoff) })
            if $keep { $f } else { null }
        } | compact | sort)

        let re_sql = "'^blocked\\(([^)]+)\\)'"
        let like_sql = "'blocked(%):%'"
        let universe_values = (
            $universe
            | each {|d| "(" + "'" + ($d | str replace "'" "''") + "'" + ")" }
            | str join ","
        )
        let universe_clause = if ($universe | length) == 0 {
            "SELECT CAST(NULL AS VARCHAR) AS domain WHERE 1=0"
        } else {
            "SELECT domain FROM (VALUES " + $universe_values + ") u(domain)"
        }
        let file_filter = if $days > 0 {
            let path_values = (
                $files
                | each {|f| "(" + "'" + ($f | str replace "'" "''") + "'" + ")" }
                | str join ","
            )
            if ($path_values | is-empty) { "false AND" } else {
                "filename IN (VALUES " + $path_values + ") AND"
            }
        } else { "true AND" }
        let observed_body = if ($files | length) == 0 and $days > 0 {
            "SELECT CAST(NULL AS VARCHAR) AS domain, CAST(0 AS BIGINT) AS blocks, CAST(NULL AS BIGINT) AS last_ts WHERE 1=0"
        } else {
            let glob_esc = $g | str replace "'" "''"
            ("SELECT domain, COUNT(*) AS blocks, MAX(last_ts) AS last_ts FROM ("
              + "SELECT regexp_extract(json_extract_string(line, '$.message.content[0].text'), " + $re_sql + ", 1) AS domain, "
              + "CAST(json_extract(line, '$.message.timestamp') AS BIGINT) AS last_ts "
              + "FROM read_csv('" + $glob_esc + "', header=false, columns={line: 'VARCHAR'}, sep=chr(0), ignore_errors=true, max_line_size='4000000', filename=true) "
              + "WHERE " + $file_filter + " "
              + "json_extract_string(line, '$.type') = 'message' "
              + "AND json_extract_string(line, '$.message.role') = 'toolResult' "
              + "AND json_extract_string(line, '$.message.isError') = 'true' "
              + "AND json_extract_string(line, '$.message.content[0].text') LIKE " + $like_sql + " "
              + "AND regexp_extract(json_extract_string(line, '$.message.content[0].text'), " + $re_sql + ", 1) IS NOT NULL "
              + ") GROUP BY domain")
        }
        let query = "WITH universe AS (" + $universe_clause + "),
    observed AS (
      SELECT domain, SUM(blocks) AS blocks, MAX(last_ts) AS last_ts
      FROM (" + $observed_body + ") t
      GROUP BY domain
    )
    SELECT domain, source, blocks, last, never
    FROM (
      SELECT u.domain AS domain, 'universe' AS source,
             COALESCE(o.blocks, 0) AS blocks,
             CASE WHEN o.last_ts IS NOT NULL THEN strftime(to_timestamp(o.last_ts/1000.0), '%Y-%m-%dT%H:%M') ELSE '' END AS last,
             CASE WHEN COALESCE(o.blocks, 0) = 0 THEN 'yes' ELSE 'no' END AS never
      FROM universe u LEFT JOIN observed o USING (domain)
      UNION
      SELECT o.domain AS domain, 'legacy' AS source, o.blocks,
             strftime(to_timestamp(o.last_ts/1000.0), '%Y-%m-%dT%H:%M') AS last, 'no' AS never
      FROM observed o
      WHERE o.domain NOT IN (SELECT domain FROM universe)
    )
    ORDER BY never DESC, source, domain"

        let db_json = $query | ^duckdb -no-init -json

        let rows = (
            try {
                $db_json | from json
            } catch { [] }
        )
        let never_domains = (
            $rows
            | where {|r| $r.never? == "yes"}
            | get domain?
            | default []
        )
        let never_list = $never_domains | str join ", "
        let blocks_vals = (
            $rows
            | get blocks?
            | each {|b| (try { $b | into int } catch { 0 }) | default 0 }
        )
        let total_blocks = (
            if ($blocks_vals | is-empty) { 0 } else {
                $blocks_vals | math sum
            }
        )

        let u_count = $universe | length
        let f_count = $files | length
        let never_text = if ($never_list | is-empty) { "none (all " + ($u_count | into string) + " triggered)" } else { $never_list }
        let line1 = "Guardrail coverage: " + ($u_count | into string) + " universe domains · " + ($f_count | into string) + " session files"
        let days_part = (
            if $days > 0 { " · last " + ($days | into string) + " days" } else { "" }
        )
        let line2 = "Never triggered: " + $never_text
        let table = if ($rows | is-empty) { "" } else { ($rows | to md) }
        let text = (
            if ($table | is-empty) { $line1 + $days_part + (char nl) + $line2 } else { $line1 + $days_part + (char nl) + $line2 + (char nl) + (char nl) + $table }
        )

        {
            content: [
                {type: "text", text: $text}
            ]
            details: {
                days: $days
                files: $f_count
                universe: $universe
                never: $never_domains
                total_blocks: $total_blocks
            }
        } | to json
    } else {
        {
            content: [
                {type: "text", text: "guardrails-coverage: invalid stdin payload (expected a JSON object)"}
            ]
            details: {status: "error"}
        } | to json
    }
} catch {|err|
    {
        content: [
            {
                type: "text"
                text: $"guardrails-coverage error: ($err.rendered)"
            }
        ]
        details: {status: "error"}
    } | to json
}
}
