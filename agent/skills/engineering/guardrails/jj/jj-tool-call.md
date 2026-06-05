---
name: jj-tool-call
type: hook
event: tool_call
command: ./hook.nu
timeout: 15000
description: "Guards `bash` commands that drive a jujutsu repo (jj commands); on a hit the call is blocked with a correction naming the built-in vcs-* tool (or the correct jj idiom). Use when guarding jj or git commands in a jj repo."
keywords: [jj, jujutsu, jj-hunk, git, guardrails, hook, tool_call]
category: Guardrails
subcategory: Bash
related: [vcs-log, vcs-oplog, vcs-file-diff, vcs-file-history, vcs-file-history-show, vcs-hunk-list]
---
Guards `bash` commands that drive a jujutsu repo (jj commands): non-idiomatic jj usage, git plumbing commands, legacy jj subcommands, and interactive modes that break automation. On a hit the call is blocked with a correction naming the built-in vcs-* tool (or the correct jj idiom) to use instead.

## JJ-repo gate

A `git status` in a plain git repo is not a jj-idiom violation. In a jj session, `cd plain-repo && git status` is still blocked: the guard applies to the session's working directory. `jj git push` always gets a confirmation block.

## Known gaps

- a flag placed mid-string inside a QUOTED argument can falsely trigger a block.
- a `|jj …` inside a QUOTED string (e.g. `echo "|jj merge -i"`) can falsely trigger the interactive-mode block.
- a bare `jj` (no arguments) is blocked; a single-word argument like `echo "jj cat"` passes.