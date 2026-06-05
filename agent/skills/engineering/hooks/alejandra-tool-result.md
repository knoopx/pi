---
name: alejandra-tool-result
type: hook
event: tool_result
timeout: 10000
command: ./alejandra-tool-result.nu

description: Formats edited Nix files with `alejandra` in place; silent on success.
category: Engineering
subcategory: Nix
keywords: alejandra, nix, format, tool_result, write, edit
related: nix-parse, prettier, shfmt
---
After a Nix file is written or edited, it is reformatted in place with `alejandra`; a clean format run stays silent.

## Behavior

- Activates for extension: `nix`
- The changed file is rewritten in place with canonical `alejandra` formatting; stays silent on success.

## Contract

alejandra shares the silent formatter hook contract. Call `meta-query(terms="post-tool-result hook contract")` to read it.
