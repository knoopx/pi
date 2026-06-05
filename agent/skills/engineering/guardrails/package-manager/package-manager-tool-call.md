---
name: package-manager-tool-call
type: hook
event: tool_call
command: ./hook.nu
timeout: 15000
description: "Guards `bash` commands that reach for a foreign or global package manager; on a hit the call is blocked with a correction naming the local Bun equivalent. Use when guarding package installation and package running."
keywords: [bun, npm, npx, bunx, packages, install, guardrails, hook, tool_call]
category: Guardrails
subcategory: Packages
related:
  - npm-fetch
---
Blocks global and cross-tool package commands in `bash` tool calls: `npm`, `npx`, `bun add -g`, `bun install -g`, `bunx -g`, and `bun pm trust`. Guards `bash` commands that reach for a foreign or global package manager; on a hit the call is blocked with a correction naming the local Bun equivalent — `bun add` for local installs, `bunx <package>` for running a package, and user-managed trust. Rule set: `rules.yaml` (same directory).
