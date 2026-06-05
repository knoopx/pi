---
name: nix-tool-call
type: hook
event: tool_call
command: ./hook.nu
timeout: 15000
description: "Guards `bash` commands that reach for a foreign package or service manager, plus discouraged `nix`/`nh` idioms; on a hit the call is blocked with a correction naming the Nix equivalent. Use when guarding nix or NixOS usage."
keywords: [nix, nixos, nh, systemctl, apt, ldconfig, nixpkgs, guardrails, hook, tool_call]
category: Guardrails
subcategory: Bash
related:
  - nix-eval
---
Guards `bash` commands that reach for a foreign package or service manager (such as `apt` or `systemctl`) or for a discouraged `nix`/`nh` idiom that has a preferred Nix form. On a hit the call is blocked with a correction naming the Nix equivalent — most often declaring the option in a flake and applying it through `nh home switch` or `nh os switch`, or reaching for a package through `nix run nixpkgs#…` — so system changes flow through Nix rather than ad-hoc package or service managers. Use it when a session manages packages, services, or Nix store state.