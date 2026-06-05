---
name: nohup-tool-call
type: hook
event: tool_call
command: ./hook.nu
timeout: 15000
description: "Blocks `nohup` background jobs in `bash` tool calls; on a hit the call is blocked with a correction to run the command in the foreground. Use when guarding against detached background work."
keywords: [nohup, background, foreground, detach, guardrails, hook, tool_call]
category: Guardrails
subcategory: Bash
related:
  - trash-deletion-tool-call
  - pi-tool-usage-tool-call
---
Blocks `nohup` in `bash` tool calls — the command-head form with arguments (`nohup ./train.sh`), the zero-argument head form (`nohup`), `sudo`-prefixed forms, and `nohup` in any command position reached by `&&`, `;`, or a pipe. It guards `bash` commands that detach work into the background so it survives the session; on a hit the call is blocked with a correction to run the command in the foreground instead. `nohup` as an argument of another command (`echo nohup`, `grep nohup file`) passes.
