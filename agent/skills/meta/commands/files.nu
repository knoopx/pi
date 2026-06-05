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

def binary-extensions [] {
    [
        png
        jpg
        jpeg
        gif
        webp
        bmp
        svg
        ico
        cur
        tif
        tiff
        exr
        hdr
        pdf
        psd
        ai
        eps
        mp3
        ogg
        wav
        flac
        aac
        mp4
        avi
        mkv
        mov
        wmv
        webm
        zip
        tar
        gz
        bz2
        xz
        7z
        rar
        exe
        dll
        so
        dylib
        bin
        o
        a
        woff
        woff2
        ttf
        otf
    ]
}

def file-mtime [abs: string] {
    (
        try {
            ls $abs
            | get modified
            | first
            | into int
        } catch { 0 }
    )
}

def file-extension [rel: string] {
    (
        $rel
        | split row "."
        | last
        | str lowercase
    )
}

def is-binary [binset: list<any>, rel: string] {
    ($binset | any {|e| $e == (file-extension $rel) })
}

def build-files [cwd: string, args: string] {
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
    let binset = (binary-extensions)
    let prefix = ($cwd + "/")
    let rels = (
        $lines
        | each {|l| (if ($l | str starts-with $prefix) { ($l | str replace $prefix "") } else { (if ($l | str starts-with "./") { ($l | str replace "./" "") } else { $l }) }) }
    )
    let items = ($rels
        | par-each {|rel| let abs = ($cwd | path join $rel); { rel: $rel abs: $abs mtime: (file-mtime $abs) } }
        | where {|r| not (is-binary $binset $r.rel) }
        | where {|r| ($query | is-empty) or (($r.rel | str lowercase | str contains $query)) }
        | sort-by mtime --reverse
        | each {|r| { id: $r.rel label: $r.rel path: $r.abs } })
    {
        status: (if $rg_ok { "ok" } else { "error" })
        items: $items
    }
}

def build-text [count: int] {
    "Files: " + ($count | into string)
}

def decide [p] {
    let cwd_raw = (ctx-cwd $p)
    let cwd = (
        if ($cwd_raw | is-empty) { "" } else { ($cwd_raw | str trim --right --char "/") }
    )
    let has_cwd = not ($cwd | is-empty)
    let ff = (
        if $has_cwd { (build-files $cwd (cmd-args $p)) } else { {
            status: "error"
            items: []
        } }
    )
    let count = $ff.items | length
    let text = (build-text $count)
    if (ctx-tui $p) {
        {
            content: [
                {type: "text", text: $text}
            ]
            pick: {title: "Files", items: $ff.items}
            details: {status: $ff.status, count: $count}
        }
    } else {
        {
            content: [
                {type: "text", text: $text}
            ]
            details: {status: $ff.status, count: $count}
        }
    }
}

def main [] {
let p = (read-stdin-json)
(decide $p | to json)
}
