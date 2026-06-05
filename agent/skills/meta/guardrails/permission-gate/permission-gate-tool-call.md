---
name: permission-gate-tool-call
type: hook
event: tool_call
command: ./hook.nu
timeout: 15000
description: "Blocks `sudo`, destructive disk writes, and permissive or recursive permission changes in `bash`; on a hit the call is blocked with a correction naming the non-sudo approach. Use when guarding privileged and destructive bash commands."
keywords: [sudo, dd, mkfs, chmod, chown, guardrails, hook, tool_call]
category: Guardrails
subcategory: Bash
related:
  - pi-tool-usage-tool-call
---
The `permission-gate` guardrail blocks `sudo`, destructive disk writes, and permissive or recursive permission changes in `bash` commands. It guards any `bash` command that escalates privileges with `sudo`, writes raw to a block device with `dd`, formats a filesystem with `mkfs`, or loosens file permissions with `chmod` or `chown`. When a rule hits, the block reason states the specific verification needed before the command may run — confirming that root access is actually needed, that the target device is correct, and that the permission change and its scope are intended. Use it to catch privileged or destructive operations that deserve an explicit check rather than running silently.