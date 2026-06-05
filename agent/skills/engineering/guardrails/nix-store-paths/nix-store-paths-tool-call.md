---
name: nix-store-paths-tool-call
type: hook
event: tool_call
command: ./hook.nu
timeout: 15000
description: "Guards `write` and `edit` tool calls whose content hardcodes a Nix store path (/nix/store/...); on a hit the call is blocked with a correction naming the `nix run` / `nix shell` alternative. Use when guarding content writes against hardcoded Nix store paths."
keywords: [nix-store-paths, guardrails, hook, tool_call, nix, store-path]
category: Guardrails
subcategory: Paths
related:
  - nix-tool-call
---
Guards `write` and `edit` tool calls whose content hardcodes a Nix store path (`/nix/store/...`); on a hit the call is blocked with a correction quoting the first offending line and naming the correct Nix idiom — `nix run nixpkgs#<package>` or `nix shell` for tool resolution. Store hashes change on every Nix update, making hardcoded paths stale and non-portable. Use it to stop Nix store paths leaking into files through write/edit content.
