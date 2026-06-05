---
name: shfmt-tool-result
type: hook
event: tool_result
timeout: 10000
command: ./shfmt-tool-result.nu

description: After a shell script is written or edited, reformats it with `shfmt` in place and stays silent on success.
category: Engineering
subcategory: Shell
keywords: shfmt, shell, format, tool_result, write, edit, sh, bash
related: prettier, alejandra
---
Reformats edited shell scripts with `shfmt` in place, and stays silent on success.

## Behavior

- Activates for extensions: `sh bash`
- Reformats the changed file in place with `shfmt`.

## Contract

shfmt shares the silent formatter hook contract. Call `meta-query(terms="post-tool-result hook contract")` to read it.
