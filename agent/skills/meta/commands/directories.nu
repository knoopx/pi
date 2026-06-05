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

def dir-parent [rel: string] {
    (
        if ($rel | str contains "/") { (
            $rel
            | str reverse
            | split row "/"
            | skip 1
            | str join "/"
            | str reverse
        ) } else { "." }
    )
}

def build-dirs [cwd: string, args: string] {
    let raw = (
        try {
            ^rg --files --hidden -g '!node_modules' -g '!.git' $cwd
            | into string
            | str trim
            | split row "\n"
            | where $in != ""
        } catch { null }
    )
    let rg_ok = (not ($raw == null))
    let lines = (if $rg_ok { $raw } else { [] })
    let query = $args | str trim | str lowercase
    let prefix = ($cwd + "/")
    let rels = (
        $lines
        | each {|l| (if ($l | str starts-with $prefix) { ($l | str replace $prefix "") } else { (if ($l | str starts-with "./") { ($l | str replace "./" "") } else { $l }) }) }
    )
    let dirs = (
        $rels
        | each {|rel| (dir-parent $rel) }
        | uniq
        | where {|d| $d != "." }
        | sort
    )
    let items = ($dirs
        | where {|d| ($query | is-empty) or (($d | str lowercase | str contains $query)) }
        | each {|d| { id: $d label: $d path: ($cwd | path join $d) } })
    {
        status: (if $rg_ok { "ok" } else { "error" })
        items: $items
    }
}

def build-text [count: int] {
    "Directories: " + ($count | into string)
}

def decide [p] {
    let cwd_raw = (ctx-cwd $p)
    let cwd = (
        if ($cwd_raw | is-empty) { "" } else { ($cwd_raw | str trim --right --char "/") }
    )
    let has_cwd = not ($cwd | is-empty)
    let dd = (
        if $has_cwd { (build-dirs $cwd (cmd-args $p)) } else { {
            status: "error"
            items: []
        } }
    )
    let count = $dd.items | length
    let text = (build-text $count)
    if (ctx-tui $p) {
        {
            content: [
                {type: "text", text: $text}
            ]
            pick: {title: "Directories", items: $dd.items}
            details: {status: $dd.status, count: $count}
        }
    } else {
        {
            content: [
                {type: "text", text: $text}
            ]
            details: {status: $dd.status, count: $count}
        }
    }
}

def main [] {
let p = (read-stdin-json)
(decide $p | to json)
}
