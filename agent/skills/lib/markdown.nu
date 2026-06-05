#!/usr/bin/env nu

export def markdown-cell-safe [s] {
    (
        $s
        | default ""
        | into string
        | str replace -a "\n" ' '
        | str replace -a "\r" ' '
        | str replace -a "\t" ' '
        | str trim
    )
}

export def ranked-markdown-table [rows: list<any>] {
    $rows | enumerate | each {|r| ({ rank: ($r.index + 1) } | merge $r.item) } | to md
}

export def keyvalue-markdown-table [rec] {
    $rec | transpose | rename field value | to md
}
