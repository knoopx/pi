---
name: nix-eval
type: tool
command: ./nix-eval.nu
description: "Evaluates a Nix expression with `nix eval` and returns the value as raw text, for value extraction and URL pinning. Use when resolving Nix expression values, fetching hashes for flake inputs, or checking package versions from nixpkgs."
category: Engineering
subcategory: Nix
keywords: nix, eval, expression, fetchurl, pinning, attribute
related:
  - nix-parse-tool-result
  - nix-tool-call
parameters:
  expr:
    type: string
    required: true
    description: The Nix expression to evaluate, e.g. `builtins.fetchurl { url = "..."; }` or `nixpkgs.python3Packages.requests.__version__`.
  raw:
    type: boolean
    required: false
    default: true
    description: Pass `--raw` so values print as raw strings without Nix value prefixes. Set false to keep Nix's default value rendering.
---
# Nix Eval

Evaluates a Nix expression and returns the evaluated value as raw text. Use for value extraction, `fetchurl` URL pinning, and attribute inspection.

**Parameters:**
- `expr` (required) — the complete Nix expression to evaluate (quote strings inside it as Nix requires)
- `raw` — raw text output, on by default; set `raw: false` to get Nix's default value rendering

**Examples:**
```
nix-eval(expr="1 + 1")
nix-eval(expr='builtins.fetchurl { url = "https://github.com/owner/repo/archive/refs/tags/v1.2.3.tar.gz"; sha256 = "<hash>"; }')
nix-eval(expr='(import <nixpkgs> {}).system')
```

**When to use which tool:**
- Package search or metadata (does a package exist, what version, description, homepage) → use the `nh` CLI package search covered by `search-nixpkgs` and `check-nixpkgs-availability`. This tool is for expressions, not package lookups.
- Evaluating an arbitrary Nix expression → this tool. `nh` has no eval subcommand, so `nix-eval(expr=...)` is the way to run expressions, extract values, and pin `fetchurl` hashes.

**Output:** the evaluated value as text; on failure, the `nix eval` error text with status `failed`.

**Rules:**
- Expressions that fetch from the network (`builtins.fetchurl`, `fetchTarball`) may be slow and can time out.

**References:**
- `search-nixpkgs` — search NixOS and Home Manager packages/options via the `nh` CLI
- `check-nixpkgs-availability` — verify a package is available before pinning
- `prefer-nixpkgs-packages-over-git-flake-inputs` — nixpkgs-provided packages (via `nh`) are the canonical build inputs; no ad-hoc git+/fetchgit flake inputs for deps nixpkgs already ships