#!/usr/bin/env nu

def main [] {
try {
    let payload = (^cat | from json)
    let tool = $payload.event?.toolName?
    let command = $payload.event?.input?.command?
    let cwd = $payload.context?.cwd? | default ""
    let is_jj_repo = (
      if $cwd == "" {
          false
      } else {
          (try { (ls ($cwd | path join ".jj") | length) > 0 } catch { false })
      }
  )
    if ($tool == "bash") and (($command | describe) == "string") {
        let segments = (
        $command
        | split row "&&"
        | split row ";"
        | split row "||"
        | split row "|"
        | flatten
    )
        let allowed = (
        $segments
        | each { |seg|
            let st = $seg | str trim | split row " "
            ($st.0? == "jj"
                and ($st.1? in ["squash", "split", "describe", "desc", "commit"])
                and ("-m" in $st))
          }
        | any {|b| $b }
    )
        if $allowed { exit 0 }
        let rules_raw = (open --raw ~/.pi/agent/skills/engineering/guardrails/jj/rules.yaml)
        let gated_ids = [
            jj-git-add
            jj-git-commit
            jj-git-status
            jj-git-push
            jj-git-pull
            jj-git-merge
            jj-git-branch
            jj-git-checkout
            jj-git-reset
            jj-git-revert
            jj-git-stash
            jj-git-tag
            jj-git-init
            jj-git-config
            jj-git-remote
            jj-git-fetch
            jj-git-rebase
            jj-git-restore
            jj-git-worktree
            jj-git-clean
        ]
        let rules_text = (
        if $is_jj_repo {
            $rules_raw
        } else {
            ($rules_raw
              | split row "\n---\n"
              | where {|doc| not ($gated_ids | any {|id| ($doc | str contains $"id: ($id)\n") }) }
              | str join "\n---\n"
            )
        }
    )
        let out = $command | ^ast-grep scan --json --inline-rules=($rules_text) --stdin
        let hits = $out | from json | where ruleId != null
        if ($hits | length) > 0 {
            let joined = (
                $hits
                | get message
                | uniq
                | str join "\n"
            )
            let reason = 'blocked(jj): ' + $joined
            {block: true, reason: $reason} | to json | print
        }
    }
} catch { null }
}
