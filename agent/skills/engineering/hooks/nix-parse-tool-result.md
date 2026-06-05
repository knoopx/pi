---
name: nix-parse-tool-result
type: hook
event: tool_result
timeout: 40000
command: ./nix-parse-tool-result.nu

description: Parse-checks edited Nix files and surfaces parse failures in the tool result.
category: Engineering
subcategory: Nix
keywords: nix-parse, nix, parse, tool_result, write, edit
related:
  - nix-eval
  - alejandra-tool-result
---
Parse-checks the Nix files that the write and edit tools just changed.

The hook fires on the tool_result event and acts when the changed file has a .nix extension. It checks that the file parses as valid Nix; it does not evaluate the expressions.

When a file fails to parse, the Nix parse error is added to the tool result as an error. Files that parse cleanly add nothing to the result.

This catches Nix syntax mistakes, such as unbalanced parentheses, missing quotes, or a malformed attribute set, the moment a .nix file is edited, before a build or evaluation trips over the same problem.