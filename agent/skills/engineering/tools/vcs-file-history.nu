#!/usr/bin/env nu

const DEFAULT_LIMIT = 20
const JJ_TEMPLATE = 'concat(commit_id.short(), "\t", change_id.short(), "\t", author.email(), "\t", format_timestamp(author.timestamp()), "\t", description.first_line(), "\n")'
const LIB = path self | path dirname | path join ".." "lib"
const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($LIB | path join "find-repo.nu")
source ($ROOT_LIB | path join "bridge-core.nu")


def path-revset [path: string] {
    let is_id = (($path | parse -r '(?P<id>^[0-9a-f]{7,64}$)' | length) > 0
        or ($path | parse -r '(?P<id>^[0-9a-z]{7,}$)' | length) > 0)
    if $is_id {
        $path
    } else {
        'files(root:' + '"' + $path + '"' + ')'
    }
}

def jj-rows [root: string, path: string, limit: int, offset: int = 0] {
    let revset = (path-revset (vcs-rel-path $root $path))
    let out = (^jj -R $root log --no-graph -n ($limit + $offset) -r $revset -T $JJ_TEMPLATE | complete)
    if $out.exit_code != 0 {
        let code = $out.exit_code | into string
        let err = ($out.stderr + $out.stdout) | str trim
        {
            vcs: "jj"
            rows: []
            error: ("jj log failed (exit " + $code + "): " + $err)
        }
    } else {
        let rows = (($out.stdout | lines | where {|l| ($l | str trim | str length) > 0 }
            | each {|l|
                let f = $l | split row "\t"
                { hash: ($f | get 0), change: ($f | get 1), author: ($f | get 2), date: ($f | get 3), subject: ($f | get 4) }
            }) | skip $offset)
        {vcs: "jj", rows: $rows, error: ""}
    }
}

def main [] {
    let p = (read-payload)

    let res = (try {
        if ($p.path? == null) {
            { ok: false, text: "missing required parameter: path", details: { status: "failed", error: "missing required parameter: path" } }
        } else {
            let path = $p.path
            let limit = ($p.limit? | default $DEFAULT_LIMIT) | into int
            let offset_raw = ($p.offset? | default 0 | into int)
            let offset = (if $offset_raw < 0 { 0 } else { $offset_raw })
            let found = (vcs-infer-root $path)
            if ($found.root | str length) == 0 {
                { ok: false, text: "not a jj repo — run `jj git init` to initialize the jj repo (jj is git-compatible)", details: { status: "unsupported", error: "not a jj repo — run `jj git init` to initialize the jj repo (jj is git-compatible)" } }
            } else {
                let section = (jj-rows $found.root $path $limit $offset)
                if ($section.error != "") {
                    { ok: false, text: ("" + $section.error), details: { status: "failed", error: $section.error } }
                } else if ($section.rows | length) == 0 {
                    { ok: true, text: ("no commits touch " + $path), details: { status: "empty" } }
                } else {
                    let md = ($section.rows | enumerate | each {|r|
                        {
                            "#": ($r.index + 1 | into string)
                            hash: $r.item.hash
                            change: $r.item.change
                            author: $r.item.author
                            date: $r.item.date
                            subject: $r.item.subject
                        }
                    } | to md)
                    { ok: true, text: $md, details: { status: "ok" } }
                }
            }
        }
    } catch {|e|
        { ok: false, text: ("vcs-file-history failed: " + $e.msg), details: { status: "failed", error: "missing required parameter: path" } }
    })

    emit-result (build-result $res.text ($res.details | default (if $res.ok { {} } else { {status: "failed"} })))
}
