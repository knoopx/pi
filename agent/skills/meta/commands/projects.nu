#!/usr/bin/env nu

const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($ROOT_LIB | path join "bridge-core.nu")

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

def home-relative [p: string] {
    let home = $nu.home-dir | into string
    if ($p | str starts-with $home) {
        ($p | str replace $home "~")
    } else {
        $p
    }
}

def rel-time [mtime] {
    let dt = $mtime | into datetime
    let diff = (date now) - $dt
    let secs = ($diff / 1sec) | into int
    if $secs < 60 {
        $"($secs)s"
    } else {
        if $secs < 3600 {
            $"($secs / 60 | math round)m"
        } else {
            if $secs < 86400 {
                $"($secs / 3600 | math round)h"
            } else {
                $"($secs / 86400 | math round)d"
            }
        }
    }
}

def has-visible-entries [dir: string] {
    if not ($dir | path exists) {
        false
    } else {
        ((ls $dir | length) > 0)
    }
}

def visible-subdirs [dir: string] {
    if not ($dir | path exists) {
        []
    } else {
        (
            ls $dir
            | where type == "dir"
            | where {|entry| not (($entry.name | path basename) | str starts-with ".") }
            | where {|entry| has-visible-entries $entry.name }
            | get name
        )
    }
}

def list-projects [] {
    let projects_dir = $nu.home-dir | path join "Projects"
    if not ($projects_dir | path exists) {
        []
    } else {
        let orgs = (visible-subdirs $projects_dir)
        let repos = (
            $orgs
            | each {|org|
                visible-subdirs $org
            }
            | flatten
        )
        $repos
        | each {|path|
            {
                path: $path
                mtime: (ls $path | get modified | first)
            }
        }
        | sort-by mtime --reverse
    }
}

def first-user-msg [jsonl_file: string] {
    if ($jsonl_file | is-empty) {
        ""
    } else if not ($jsonl_file | path exists) {
        ""
    } else {
        (try {
            let lines = open --raw $jsonl_file | lines
            let match = ($lines | where {|l| ($l | str contains '"type":"message"') and ($l | str contains '"role":"user"') } | first | default "")
            if ($match | is-empty) {
                ""
            } else {
                let parsed = $match | from json
                let content = $parsed | get message? | default {} | get content? | default []
                let text = $content | where {|c| ($c | get type? | default "") == "text" } | first | get text? | default ""
                ($text | str trim)
            }
        } catch { "" })
    }
}

def decode-session-dir [dir: string] {
    (
        "/" + (
            $dir
            | str trim --left --char "-"
            | str trim --right --char "-"
            | split row "-"
            | str join "/"
        )
    )
}

def list-project-sessions [project_path: string] {
    let sessions_dir = (
        $nu.home-dir
        | path join ".pi"
        | path join "agent"
        | path join "sessions"
    )
    if not ($sessions_dir | path exists) {
        []
    } else {
        let jsonl_files = (^find $sessions_dir -name "*.jsonl" | lines)
        $jsonl_files
        | each {|f|
            try {
                let first_line = open --raw $f | lines | first | default ""
                if ($first_line | is-empty) {
                    null
                } else {
                    let parsed = $first_line | from json
                    let cwd = ($parsed | get cwd? | default "") | into string
                    let matches = ($cwd == $project_path) or ($cwd | str starts-with ($project_path + "/"))
                    if $matches {
                        let session_dir_name = $f | path dirname | path basename
                        let cwd_final = if ($cwd | is-empty) {
                            (decode-session-dir $session_dir_name)
                        } else {
                            $cwd
                        }
                        let mtime = ls $f | get modified | first
                        {
                            id: ($f | path basename | str replace -r '\.jsonl$' '')
                            label: (first-user-msg $f)
                            rel_time: (rel-time $mtime)
                            project_root: (home-relative $cwd_final)
                            mtime: $mtime
                        }
                    } else {
                        null
                    }
                }
            } catch { null }
        }
        | where {|x| $x != null }
        | sort-by mtime --reverse
        | first 25
    }
}

def build-project-lines [rows: list<record>, count: int] {
    let index_width = $count | into string | str length
    let time_width = (
        $rows
        | each {|r| (rel-time $r.mtime) | str length }
        | math max
    )
    $rows
    | enumerate
    | each {|e|
        let idx = ($e.index + 1) | into string | fill -a right -w $index_width
        let hr = home-relative ($e.item.path | into string)
        let rel = (rel-time $e.item.mtime) | fill -a right -w $time_width
        $idx + " " + $hr + " · " + $rel
    }
    | str join (char newline)
}

def build-session-lines [rows: list<record>, count: int] {
    $rows
    | enumerate
    | each {|e|
        let idx = ($e.index + 1) | into string
        let id = $e.item.id | into string
        let rel = $e.item.rel_time | into string
        let label = $e.item.label | into string
        $idx + " " + $id + " · " + $rel + "  " + $label
    }
    | str join (char newline)
}

def decide [p] {
    let args = (
        $p
        | get params?
        | default {}
        | get args?
        | default ""
    ) | into string
    let projects_dir = $nu.home-dir | path join "Projects"

    let resolved = if ($args | str starts-with "~") {
        ($args | path expand)
    } else {
        $args
    }
    let is_mode2 = (not ($args | is-empty)) and ($resolved | str starts-with $projects_dir) and ($resolved | path exists)

    if $is_mode2 {

        let rows = (list-project-sessions $resolved)
        let count = $rows | length
        let project_hr = (home-relative $resolved)

        if $count == 0 {
            {
                content: [
                    {
                        type: "text"
                        text: $"no sessions for ($project_hr)"
                    }
                ]
                details: {status: "no-sessions", project: $resolved}
            }
        } else {
            let lines_text = (build-session-lines $rows $count)
            let text = $"($lines_text)(char newline)(char newline)Recent sessions for ($project_hr): ($count)"
            if (ctx-tui $p) {
                {
                    content: [
                        {type: "text", text: $text}
                    ]
                    pick: {
                        title: $"Recent sessions — ($project_hr)"
                        items: (
                            $rows
                            | each {|r|
                                {
                                    id: ($r.id | into string)
                                    label: ($r.label | into string)
                                    rel_time: ($r.rel_time | into string)
                                    project_root: ($r.project_root | into string)
                                }
                            }
                        )
                        actions: [
                            {
                                key: "enter"
                                effect: "paste"
                                text: "{id}"
                                label: "open"
                            }
                        ]
                    }
                    details: {
                        status: "ok"
                        count: $count
                        project: $resolved
                        sessions: $rows
                    }
                }
            } else {
                {
                    content: [
                        {type: "text", text: $text}
                    ]
                    details: {
                        status: "ok"
                        count: $count
                        project: $resolved
                        sessions: $rows
                    }
                }
            }
        }
    } else {
        let rows = (list-projects)
        let count = $rows | length

        if $count == 0 {
            {
                content: [
                    {type: "text", text: "No projects found under ~/Projects"}
                ]
                details: {status: "no-projects"}
            }
        } else {
            let lines_text = (build-project-lines $rows $count)
            let text = $"($lines_text)(char newline)(char newline)Projects: ($count)"
            if (ctx-tui $p) {
                {
                    content: [
                        {type: "text", text: $text}
                    ]
                    pick: {
                        title: "Projects"
                        items: (
                            $rows
                            | each {|r|
                                {
                                    id: ($r.path | into string)
                                    label: (home-relative ($r.path | into string))
                                    rel_time: (rel-time $r.mtime)
                                }
                            }
                        )
                        actions: [
                            {
                                key: "enter"
                                effect: "run"
                                args: "{id}"
                                label: "sessions"
                            }
                            {
                                key: "j"
                                effect: "paste"
                                text: "kitten @ launch --type=tab --cwd {id} pi"
                                label: "open in kitty"
                            }
                        ]
                    }
                    details: {status: "ok", count: $count, projects: $rows}
                }
            } else {
                {
                    content: [
                        {type: "text", text: $text}
                    ]
                    details: {status: "ok", count: $count, projects: $rows}
                }
            }
        }
    }
}

def main [] {
let p = (read-stdin-json)
(decide $p | to json)
}
