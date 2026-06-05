---
name: sleep-tool-call
type: hook
event: tool_call
command: ./hook.nu
timeout: 15000
description: "Blocks `sleep` timed waits in `bash` tool calls; on a hit the call is blocked with a correction to run the dependent command directly or poll the real condition instead. Use when guarding against idle waiting."
keywords: [sleep, wait, poll, timed-wait, guardrails, hook, tool_call]
category: Guardrails
subcategory: Bash
related:
  - nohup-tool-call
  - trash-deletion-tool-call
---
Blocks `sleep` in `bash` tool calls — the command-head form (`sleep 5`, `sleep 0.5`), the zero-argument head form (`sleep`), and `sleep` in every other command position: `&&`/`;`/`|` segments, subshells (`(sleep 3)`), command substitutions (`$(sleep 2; cat f)`), and loop bodies (`for i in 1 2; do sleep 1; done`). It guards commands that burn session time on timed guesses; on a hit the call is blocked with a correction to run the dependent command directly or poll the real condition instead. `sleep` as an argument of another command (`echo sleep`, `grep sleep file`, `pkill -f sleep`) and words that merely contain it (`sleepy`) pass.
