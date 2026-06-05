#!/usr/bin/env nu

const JJ_IDENTITY_TEMPLATE = 'commit_id.short() ++ "\t" ++ change_id.short() ++ "\t" ++ description.first_line()'
const LIB = path self | path dirname | path join ".." "lib"
const ROOT_LIB = path self | path dirname | path join ".." ".." "lib"
source ($LIB | path join "find-repo.nu")
source ($LIB | path join "clean-json-safe.nu")
source ($ROOT_LIB | path join "bridge-core.nu")


def jj-describe [
    root: string
    rev: string
    message: string
    prev_change: string
] {
    let saved_cwd = (pwd)
    cd $root
    let out = (^jj describe -r $rev -m $message | complete)
    cd $saved_cwd
    if $out.exit_code != 0 {
        let err = ($out.stderr + $out.stdout) | str trim
        {
            vcs: "jj"
            status: "failed"
            post: {commit: "", change: "", message: ""}
            error: (
                "jj describe failed (exit " + ($out.exit_code | into string) + "): " + $err
            )
        }
    } else {
        mut post = (vcs-jj-identity $root $rev $JJ_IDENTITY_TEMPLATE)
        if (($post.commit | str length) == 0) and (($prev_change | str length) > 0) {
            $post = (vcs-jj-identity $root $prev_change $JJ_IDENTITY_TEMPLATE)
        }
        {
            vcs: "jj"
            status: "ok"
            post: $post
            error: ""
        }
    }
}

def main [] {
    let p = (read-payload)

    let res = (try {
        let hash = $p.hash? | default ""
        let message = $p.message? | default ""
        let hash = (clean-json-safe $hash)
        let message = (clean-json-safe $message)

        if ($hash | is-empty) {
            { ok: false, text: "missing required parameter: hash", details: { commit: "", change: "", previous_commit: "", previous_change: "", status: "failed", error: "missing required parameter: hash" } }
        } else if ($message | is-empty) {
            { ok: false, text: "missing required parameter: message", details: { commit: "", change: "", previous_commit: "", previous_change: "", status: "failed", error: "missing required parameter: message" } }
        } else {
            let found = (find-repo (pwd))
            if ($found.root | is-empty) {
                { ok: false, text: (clean-json-safe ("not a jj repo — run `jj git init` to initialize the jj repo (jj is git-compatible)")), details: { commit: "", change: "", previous_commit: "", previous_change: "", status: "unsupported", error: "not a jj repo — run `jj git init` to initialize the jj repo (jj is git-compatible)" } }
            } else {
                let prev = (vcs-jj-identity $found.root $hash $JJ_IDENTITY_TEMPLATE)
                if (($prev.commit | str length) == 0) {
                    { ok: false, text: ("cannot resolve revision " + $hash + " in " + $found.root), details: { commit: "", change: "", previous_commit: "", previous_change: "", status: "failed", error: ("cannot resolve revision " + $hash) } }
                } else {
                    let r = (jj-describe $found.root $hash $message $prev.change)
                    if ($r.status == "failed") {
                        { ok: false, text: ("" + $r.error), details: { commit: "", change: "", previous_commit: $prev.commit, previous_change: $prev.change, status: "failed", error: $r.error } }
                    } else {
                        let post = $r.post
                        let text = { commit: $post.commit, change: $post.change, message: (clean-json-safe $post.message), status: $r.status } | to md
                        { ok: true, text: $text, details: { commit: $post.commit, change: $post.change, previous_commit: $prev.commit, previous_change: $prev.change, status: $r.status, error: $r.error } }
                    }
                }
            }
        }
    } catch {|e|
        { ok: false, text: ("vcs-describe failed: " + $e.msg), details: { commit: "", change: "", previous_commit: "", previous_change: "", status: "failed", error: $e.msg } }
    })

    emit-result (build-result $res.text ($res.details | default {status: "failed"}))
}
