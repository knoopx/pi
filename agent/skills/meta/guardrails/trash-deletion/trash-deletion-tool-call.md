---
name: trash-deletion-tool-call
type: hook
event: tool_call
command: ./hook.nu
timeout: 15000
description: "Blocks `rm`-based file deletion in `bash`; on a hit the call is blocked with a correction naming `trash` for recoverable deletion. Use when guarding file removal."
keywords: [rm, trash, deletion, recoverable, guardrails, hook, tool_call]
category: Guardrails
subcategory: Deletion
related:
  - protect-paths-tool-call
---
Blocks `rm` in `bash` tool calls — command-position `rm` (including `&&`/`;`/`|`-wrapped segments), path-prefixed `/bin/rm` forms, and `bash -c` arguments starting with `rm`. It guards `bash` commands that delete files outright; on a hit the call is blocked with a correction naming `trash` (recoverable, freedesktop trash) as the deletion command. `rm` at argument position of another command (`git rm`) passes.
