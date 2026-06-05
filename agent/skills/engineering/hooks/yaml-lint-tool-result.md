---
name: yaml-lint-tool-result
type: hook
event: tool_result
timeout: 20000
command: ./yaml-lint-tool-result.nu

description: Lints edited YAML files; parse failures are surfaced with line and column.
category: Engineering
subcategory: YAML
keywords: yaml-lint, yaml, yml, lint, tool_result, write, edit
related: json-lint, nix-parse, nu-check
---
Lints the YAML files that the write and edit tools just changed.

After a file write or edit, validates the changed .yaml or .yml file and reports parse issues; a clean file surfaces nothing.

When a file fails to parse, the parse diagnostic, including the line and column of the problem, is reported as an error; files that parse cleanly surface nothing.

This catches YAML mistakes, such as a bad indentation level, a stray tab, or a malformed mapping, the moment a .yaml or .yml file is edited, so a broken configuration file is flagged before it is loaded.