
export def find-repo [cwd] {
    let dir = $cwd | path expand
    mut cur = $dir
    for i in (0..9) {
        if ($cur | path join ".jj" | path exists) { return {root: $cur, vcs: "jj"} }
        let up = $cur | path dirname
        if $up == $cur { break }
        $cur = $up
    }
    {root: "", vcs: ""}
}


export def vcs-infer-root [path: string] {
    if ($path | is-empty) or ($path == "*") {
        find-repo (pwd)
    } else {
        let from = ($path | path expand) | path dirname
        let found = (find-repo $from)
        if ($found.root | str length) > 0 { $found } else { find-repo (pwd) }
    }
}

export def vcs-rel-path [root: string, path: string] {
    if ($path | str starts-with "/") {
        let r = ($root | path expand)
        let p = ($path | path expand)
        if $p == $r {
            "."
        } else {
            if ($p | str starts-with ($r + "/")) { $p | str replace ($r + "/") "" } else { $path }
        }
    } else {
        $path
    }
}

export def vcs-jj-resolve-ids [root: string, rev: string] {
    if ($rev | is-empty) {
        {git: "", change: ""}
    } else {
        let out = (
            ^jj -R $root log -r $rev -T 'commit_id.short() ++ "\t" ++ change_id.short()' --no-graph
            | complete
        )
        if $out.exit_code != 0 or (($out.stdout | str trim | is-empty)) {
            {git: "", change: ""}
        } else {
            let f = $out.stdout | str trim | split row "\t"
            {
                git: ($f | get 0)
                change: ($f | get 1)
            }
        }
    }
}

export def vcs-jj-resolve-ids-noguard [root: string, rev: string] {
    let out = (
        ^jj -R $root log -r $rev -T 'commit_id.short() ++ "\t" ++ change_id.short()' --no-graph
        | complete
    )
    if $out.exit_code != 0 or (($out.stdout | str trim | is-empty)) {
        {git: "", change: ""}
    } else {
        let f = $out.stdout | str trim | split row "\t"
        {
            git: ($f | get 0)
            change: ($f | get 1)
        }
    }
}

export def vcs-jj-identity [root: string, rev: string, template: string] {
    if ($rev | is-empty) {
        {commit: "", change: "", message: ""}
    } else {
        let out = (^jj -R $root log -r $rev -T $template --no-graph | complete)
        if $out.exit_code != 0 or (($out.stdout | str trim | is-empty)) {
            {commit: "", change: "", message: ""}
        } else {
            let f = (
                $out.stdout
                | str trim
                | lines
                | first
                | default ""
                | split row "\t"
            )
            let msg = (
                if ($f | length) > 2 { $f | get 2 } else { "" }
            )
            {
                commit: ($f | get 0)
                change: ($f | get 1)
                message: $msg
            }
        }
    }
}
