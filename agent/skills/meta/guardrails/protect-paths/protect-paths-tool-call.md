---
name: protect-paths-tool-call
type: hook
event: tool_call
command: ./hook.nu
timeout: 15000
description: "Blocks path-based tool calls touching protected paths (VCS internals, Nix-managed directories, credential files); on a hit the call is blocked with a correction naming the protected path and the correct alternative. Use when guarding path-based tool usage."
keywords: [protect-paths, guardrails, hook, tool_call]
category: Guardrails
subcategory: Paths
related:
  - resolved-home-paths-tool-call
---
The `protect-paths` guardrail blocks path-based tool calls that touch protected paths. It guards file operations (read, write, edit) whose target path touches protected locations; reads, writes, and edits are all checked, not just `bash`. It protects the version-control internals (the `.git/` and `.jj/` directories), the Nix-managed config and local-data directories, and credential files. When a rule hits, the block reason names the correct alternative for reaching that path — a `git`/`jj` command for version-control state, `nh home switch` or `nh os switch` for Nix-managed directories, or environment variables and secret managers for credentials. Use it to stop accidental edits to files the system manages outside the working tree.