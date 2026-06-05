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

def jj-file-split [
    root: string
    rev: string
    files: list
    message: string
] {
    let out = (^jj -R $root split -r $rev ...($files) -m $message | complete)
    if $out.exit_code != 0 {
        let err = (
            if ($out.stderr | str trim | is-empty) { ($out.stdout | str trim) } else { ($out.stderr | str trim) }
        )
        {
            status: "failed"
            selected: {git: "", change: ""}
            remaining: {git: "", change: ""}
            error: (
                "jj split failed (exit " + ($out.exit_code | into string) + "): " + $err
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
                error: "could not parse the selected/remaining change identities from jj split output"
            }
        } else if $warned {
            {
                status: "empty-selected"
                selected: $sel
                remaining: $rem
                error: "empty selection: none of the named files have changes in this revision, so the selected commit is empty — verify the file names/paths against the revision's changes"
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
    let out = (^jj -R $root rebase -r $remaining_change --insert-after $insert_after | complete)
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

def parse-file-entries [files_raw: any] {
    let raw = if ($files_raw | describe) == "string" {
        [($files_raw | str trim)]
    } else if (($files_raw | describe) | str starts-with "list") {
        ($files_raw | each {|f| (clean-json-safe ($f | into string) | str trim) })
    } else {
        []
    }
    $raw
    | where {|f| ($f | str length) > 0 }
}

def base-details [
    rev: string
    git: string
    change: string
    files: string
    insert_after: string
] {
    {
        rev: (clean-json-safe $rev)
        git: (clean-json-safe $git)
        change: (clean-json-safe $change)
        files: (clean-json-safe $files)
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
    files: string
    insert_after: string
] {
    let sel = (vcs-jj-resolve-ids $root $r.selected.change)
    mut rem = (vcs-jj-resolve-ids $root $r.remaining.change)
    if (($sel.git | str length) == 0) or (($rem.git | str length) == 0) {
        let d = ((base-details $rev $git $change $files $insert_after)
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

    let d = ((base-details $rev $git $change $files $insert_after)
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
    files: string
    files_list: list
    message: string
    insert_after: string
] {
    let r = (jj-file-split $root $rev $files_list $message)
    if ($r.status == "failed") {
        let d = ((base-details $rev $git $change $files $insert_after) | upsert error (clean-json-safe $r.error))
        return (fail-rec (clean-json-safe $r.error) $d)
    }
    if ($r.status == "empty-selected") {
        let d = ((base-details $rev $git $change $files $insert_after)
            | upsert selected_git (clean-json-safe $r.selected.git)
            | upsert selected_change (clean-json-safe $r.selected.change)
            | upsert remaining_git (clean-json-safe $r.remaining.git)
            | upsert remaining_change (clean-json-safe $r.remaining.change)
            | upsert status "empty-selected"
            | upsert error (clean-json-safe $r.error))
        return (fail-rec (clean-json-safe $r.error) $d)
    }
    (finalize-split $root $r $rev $git $change $files $insert_after)
}

def main [] {
    let p = (read-payload)

    let res = (try {
        let rev = clean-json-safe ($p.rev? | default "")
        let message = clean-json-safe ($p.message? | default "")
        let insert_after = clean-json-safe ($p.insertAfter? | default "")
        let entries = (parse-file-entries ($p.files? | default []))
        let files_label = ($entries | str join ", ")

        if ($rev | is-empty) {
            (fail-rec "missing required parameter: rev" (base-details "" "" "" "" ""))
        } else if ($message | is-empty) {
            (fail-rec "missing required parameter: message" (base-details $rev "" "" $files_label $insert_after))
        } else if (($entries | length) == 0) {
            (fail-rec "no valid file entries (each must be a non-empty file path or fileset)" (base-details $rev "" "" $files_label $insert_after))
        } else {
            let found = (find-repo (pwd))
            if ($found.root | is-empty) {
                let msg = "not a jj repo — run `jj git init` to initialize the jj repo (jj is git-compatible)"
                (fail-rec $msg ((base-details $rev "" "" $files_label $insert_after) | upsert status "unsupported"))
            } else {
                let prev = (vcs-jj-resolve-ids $found.root $rev)
                let git = $prev.git? | default ""
                let change = $prev.change? | default ""
                if (($git | str length) == 0) {
                    let msg = ("cannot resolve revision " + $rev)
                    (fail-rec $msg (base-details $rev "" "" $files_label $insert_after))
                } else {
                    (run-split $found.root $rev $git $change $files_label $entries $message $insert_after)
                }
            }
        }
    } catch {|e|
        (fail-rec ("vcs-file-split failed: " + $e.msg) (base-details "" "" "" "" ""))
    })

    emit-result (build-result $res.text ($res.details | default {status: "failed"}))
}
