#!/usr/bin/env nu

const LIB = path self | path dirname | path join ".." "lib"
const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($LIB | path join "find-repo.nu")
source ($LIB | path join "clean-json-safe.nu")
source ($ROOT_LIB | path join "bridge-core.nu")


def parse-split-line [line: string] {
    let rest = (
        $line
        | str trim
        | str replace -r '^(Selected|Remaining) changes ?\s*:\s*' ''
        | split row " "
        | where {|x| ($x | str length) > 0 }
    )
    {
        change: ($rest | get 0 | default "")
        git: ($rest | get 1 | default "")
    }
}

def build-spec [entries: list<any>] {
    let files = $entries | get file | uniq
    ('{"files":{' + ($files | each { |f|
        let ids = $entries | where {|r| $r.file == $f } | get hunk | each {|h| '"' + $h + '"' } | str join ","
        '"' + $f + '":{"ids":[' + $ids + ']}'
    } | str join ",") + '},"default":"reset"}')
}

def jj-hunk-split [
    root: string
    rev: string
    spec: string
    message: string
] {
    let saved_cwd = (pwd)
    cd $root
    let out = (^jj-hunk split -r $rev $spec $message | complete)
    cd $saved_cwd
    if $out.exit_code != 0 {
        let err = (
            if ($out.stderr | str trim | is-empty) { ($out.stdout | str trim) } else { ($out.stderr | str trim) }
        )
        {
            status: "failed"
            selected: {git: "", change: ""}
            remaining: {git: "", change: ""}
            error: (
                "jj-hunk split failed (exit " + ($out.exit_code | into string) + "): " + $err
            )
        }
    } else {
        let lines = ($out.stdout + "\n" + $out.stderr) | lines
        mut sel = {git: "", change: ""}
        mut rem = {git: "", change: ""}
        for $l in $lines {
            let t = $l | str trim
            if ($t | str starts-with "Selected changes") { $sel = (parse-split-line $l) }
            if ($t | str starts-with "Remaining changes") { $rem = (parse-split-line $l) }
        }
        let warned = ($lines | str join "\n") | str contains "No changes have been selected"
        if ($sel.change | is-empty) or ($rem.change | is-empty) {
            {
                status: "failed"
                selected: $sel
                remaining: $rem
                error: "could not parse the selected/remaining change identities from jj-hunk split output"
            }
        } else if $warned {
            {
                status: "empty-selected"
                selected: $sel
                remaining: $rem
                error: "empty selection: no hunk ids matched, so the selected commit is empty (stale or wrong hunk id) — verify the ids via vcs-hunk-list"
            }
        } else {
            {
                status: "ok"
                selected: $sel
                remaining: $rem
                error: ""
            }
        }
    }
}

def rebase-remaining [
    root: string
    remaining_change: string
    insert_after: string
] {
    let saved_cwd = (pwd)
    cd $root
    let out = (^jj rebase -r $remaining_change --insert-after $insert_after | complete)
    cd $saved_cwd
    if $out.exit_code != 0 {
        let err = (
            if ($out.stderr | str trim | is-empty) { ($out.stdout | str trim) } else { ($out.stderr | str trim) }
        )
        {
            status: "failed"
            error: ("jj rebase failed (exit " + ($out.exit_code | into string) + "): " + $err)
        }
    } else {
        {
            status: "ok"
            error: ""
        }
    }
}

def parse-hunk-entries [hunks_raw: any] {
    let raw = if ($hunks_raw | describe) == "string" {
        [(clean-json-safe $hunks_raw)]
    } else {
        ($hunks_raw | each {|h| (clean-json-safe ($h | into string)) })
    }
    $raw
    | each { |e|
        let pos = $e | str index-of "="
        if ($pos < 0) {
            { file: "", hunk: "" }
        } else {
            { file: (clean-json-safe ($e | str substring 0..($pos - 1))), hunk: (clean-json-safe ($e | str substring ($pos + 1)..)) }
        }
    }
    | where {|r| (($r.file | str length) > 0) and (($r.hunk | str length) > 0) }
}

def base-details [
    rev: string
    git: string
    change: string
    insert_after: string
] {
    {
        rev: (clean-json-safe $rev)
        git: (clean-json-safe $git)
        change: (clean-json-safe $change)
        selected_git: ""
        selected_change: ""
        remaining_git: ""
        remaining_change: ""
        insert_after: (clean-json-safe $insert_after)
        status: "failed"
        error: ""
    }
}

def fail-rec [text: string, details: record] {
    { ok: false, text: $text, details: $details }
}

def finalize-split [
    root: string
    r: record
    rev: string
    git: string
    change: string
    insert_after: string
] {
    let sel = (vcs-jj-resolve-ids $root $r.selected.change)
    mut rem = (vcs-jj-resolve-ids $root $r.remaining.change)
    if (($sel.git | str length) == 0) or (($rem.git | str length) == 0) {
        let d = ((base-details $rev $git $change $insert_after)
            | upsert selected_git ($sel.git | default "")
            | upsert selected_change ($sel.change | default "")
            | upsert remaining_git ($rem.git | default "")
            | upsert remaining_change ($rem.change | default "")
            | upsert error "post-state verification failed: could not re-resolve the selected/remaining change after the split")
        let msg = ("post-state verification failed: could not re-resolve the selected (" + $r.selected.change + ") or remaining (" + $r.remaining.change + ") change after the split")
        return (fail-rec $msg $d)
    }

    let sel_git = (clean-json-safe $sel.git)
    let sel_change = (clean-json-safe $sel.change)
    mut rem_git = (clean-json-safe $rem.git)
    mut rem_change = (clean-json-safe $rem.change)
    mut rb_error = ""
    if (($insert_after | str length) > 0) {
        let rb = (rebase-remaining $root $rem_change $insert_after)
        if ($rb.status == "failed") {
            $rb_error = (clean-json-safe $rb.error)
        } else {
            $rem = (vcs-jj-resolve-ids $root $rem_change)
            $rem_git = (clean-json-safe $rem.git)
            $rem_change = (clean-json-safe $rem.change)
        }
    }

    let d = ((base-details $rev $git $change $insert_after)
        | upsert selected_git $sel_git
        | upsert selected_change $sel_change
        | upsert remaining_git $rem_git
        | upsert remaining_change $rem_change)

    if ($rb_error | is-empty) {
        let status_md = { rev: $rev, git: (clean-json-safe $git), change: (clean-json-safe $change), status: "ok" } | to md
        let role_md = ([
            { role: "selected", git: $sel_git, change: $sel_change },
            { role: "remaining", git: $rem_git, change: $rem_change },
        ] | to md)
        let place = (if (($insert_after | str length) > 0) { ("; remaining placed after " + (clean-json-safe $insert_after)) } else { "" })
        let confirm = ("split of " + (clean-json-safe $change) + ": selected -> " + $sel_change + " (" + $sel_git + "), remaining -> " + $rem_change + " (" + $rem_git + ")" + $place)
        let text = ($status_md + "\n\n" + $role_md + "\n\n" + $confirm)
        return { ok: true, text: $text, details: ($d | upsert status "ok") }
    }

    return { ok: false, text: $rb_error, details: ($d | upsert status "failed" | upsert error $rb_error) }
}

def run-split [
    root: string
    rev: string
    git: string
    change: string
    spec: string
    message: string
    insert_after: string
] {
    let r = (jj-hunk-split $root $rev $spec $message)
    if ($r.status == "failed") {
        let d = ((base-details $rev $git $change $insert_after) | upsert error (clean-json-safe $r.error))
        return (fail-rec (clean-json-safe $r.error) $d)
    }
    if ($r.status == "empty-selected") {
        let d = ((base-details $rev $git $change $insert_after)
            | upsert selected_git (clean-json-safe $r.selected.git)
            | upsert selected_change (clean-json-safe $r.selected.change)
            | upsert remaining_git (clean-json-safe $r.remaining.git)
            | upsert remaining_change (clean-json-safe $r.remaining.change)
            | upsert error (clean-json-safe $r.error))
        return (fail-rec (clean-json-safe $r.error) $d)
    }
    (finalize-split $root $r $rev $git $change $insert_after)
}

def main [] {
    let p = (read-payload)

    let res = (try {
        let rev = clean-json-safe ($p.rev? | default "")
        let message = clean-json-safe ($p.message? | default "")
        let insert_after = clean-json-safe ($p.insertAfter? | default "")
        let entries = (parse-hunk-entries ($p.hunks? | default []))

        if ($rev | is-empty) {
            (fail-rec "missing required parameter: rev" (base-details "" "" "" ""))
        } else if ($message | is-empty) {
            (fail-rec "missing required parameter: message" (base-details $rev "" "" $insert_after))
        } else if (($entries | length) == 0) {
            (fail-rec "no valid hunk entries (each must be file=hunk-id)" (base-details $rev "" "" $insert_after))
        } else {
            let found = (find-repo (pwd))
            if ($found.root | is-empty) {
                let msg = "not a jj repo — run `jj git init` to initialize the jj repo (jj is git-compatible)"
                (fail-rec $msg ((base-details $rev "" "" $insert_after) | upsert status "unsupported"))
            } else {
                let prev = (vcs-jj-resolve-ids $found.root $rev)
                let git = $prev.git? | default ""
                let change = $prev.change? | default ""
                if (($git | str length) == 0) {
                    let msg = ("cannot resolve revision " + $rev)
                    (fail-rec $msg (base-details $rev "" "" $insert_after))
                } else {
                    let spec = (build-spec $entries)
                    (run-split $found.root $rev $git $change $spec $message $insert_after)
                }
            }
        }
    } catch {|e|
        (fail-rec ("vcs-hunk-split failed: " + $e.msg) (base-details "" "" "" ""))
    })

    emit-result (build-result $res.text ($res.details | default {status: "failed"}))
}
