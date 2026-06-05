#!/usr/bin/env nu

def ctx-tui [p] {
    (
        $p
        | default {}
        | get context?
        | default {}
        | get tui?
        | default false
    )
}

def ctx-cwd [p] {
    (
        $p
        | default {}
        | get context?
        | default {}
        | get cwd?
        | default ""
        | into string
    )
}

def cmd-args [p] {
    (
        $p
        | default {}
        | get params?
        | default {}
        | get args?
        | default ""
        | into string
    )
}

const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($ROOT_LIB | path join "bridge-core.nu")

def build-args [q: string, cwd: string] {
    let base = [
        "--json"
        "--no-heading"
        "--line-number"
        "--column"
        "-n"
        "-g", "!node_modules"
        "-g", "!.git"
        "-g", "!.next"
        "-g", "!dist"
        "-g", "!build"
    ]
    let pat = (
        if ($q | str starts-with "fixed:") { ($q | str replace "fixed:" "") } else { (
            if ($q | str starts-with "regex:") { ($q | str replace "regex:" "") } else { $q }
        ) }
    )
    let is_fixed = $q | str starts-with "fixed:"
    if $is_fixed { ($base | append "-F" $pat $cwd) } else { ($base | append $pat $cwd) }
}

def step [st: record, rec: record] {
    let p_text = (
        $rec
        | get data?
        | get path?
        | get text?
    )
    let new_current = if $p_text == null { $st.current } else { ($p_text | into string) }
    let line = $rec | get data? | get line_number?
    let subs = $rec | get data? | get submatches?
    let sub_start = (if $subs == null { 0 } else { (
        $subs
        | first
        | get start?
        | default 0
    ) })
    let rec_type = $rec | get type?
    let is_match = ($rec_type == "match")
    let has_data = (($line != null) and ((
        $rec
        | get data?
        | get lines?
        | get text?
    ) != null))
    let entry = (
        if $is_match and $has_data and ($new_current != null) { {
            abs: $new_current
            line: ($line | into int)
            col: ($sub_start | into int)
        } } else { null }
    )
    let new_results = if $entry == null { $st.results } else { ($st.results | append $entry) }
    {current: $new_current, results: $new_results}
}

def build-search [cwd: string, args: string] {
    let query = $args | str trim
    let is_blank = $query | is-empty
    if $is_blank {
        {
            status: "empty-query"
            items: []
            query: ""
        }
    } else {
        let rg_args = (build-args $query $cwd)
        let out = (
            try { (^rg ...$rg_args | complete) } catch { {exit_code: 2, stdout: ""} }
        )
        let status = (if $out.exit_code == 2 { "error" } else { "ok" })
        let lines = (
            $out.stdout
            | into string
            | split row "\n"
            | where {|l| ($l | str trim) != "" }
        )
        let records = (
            $lines
            | each {|l| (try { ($l | from json) } catch { null }) }
            | where {|r| $r != null }
        )
        let st = $records | reduce -f { current: null results: [] } {|r, a| (step $a $r)}
        let prefix = ($cwd + "/")
        let items = (
            $st.results
            | each {|m| let abs = $m.abs; let rel = (if ($abs | str starts-with $prefix) { ($abs | str replace $prefix "") } else { (if ($abs | str starts-with "./") { ($abs | str replace "./" "") } else { $abs }) }); let id = ($rel + ":" + ($m.line | into string) + ":" + ($m.col | into string)); let label = ($rel + ":" + ($m.line | into string)); { id: $id label: $label line: $m.line rel: $rel path: $abs } }
        )
        {status: $status, items: $items, query: $query}
    }
}

def build-text [count: int, status: string] {
    if $status == "empty-query" { "Search: query required" } else { ("Search: " + ($count | into string) + " matches") }
}

def decide [p] {
    let cwd_raw = (ctx-cwd $p)
    let cwd = (
        if ($cwd_raw | is-empty) { "" } else { ($cwd_raw | str trim --right --char "/") }
    )
    let has_cwd = not ($cwd | is-empty)
    let sr = (
        if $has_cwd { (build-search $cwd (cmd-args $p)) } else { {
            status: "error"
            items: []
            query: ""
        } }
    )
    let count = $sr.items | length
    let text = (build-text $count $sr.status)
    if (ctx-tui $p) {
        {
            content: [
                {type: "text", text: $text}
            ]
            pick: {title: "Search", items: $sr.items, open: true}
            details: {status: $sr.status, count: $count, query: $sr.query}
        }
    } else {
        {
            content: [
                {type: "text", text: $text}
            ]
            details: {status: $sr.status, count: $count, query: $sr.query}
        }
    }
}

def main [] {
let p = (read-stdin-json)
(decide $p | to json)
}
