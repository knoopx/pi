---
name: nu-check-tool-result
type: hook
event: tool_result
timeout: 10000
command: ./nu-check-tool-result.nu

description: After a file write or edit, runs the Nushell parser check on the changed .nu file; on a parse error the correction names the offending line.
category: Engineering
subcategory: Nushell
keywords: nu-check, nushell, syntax, tool_result, write, edit, nu
related: prettier, shfmt, alejandra
---
Syntax-checks the Nushell files that the write and edit tools just changed.

The check activates when the changed file has a .nu extension. It checks the script's syntax and reports the Nushell diagnostics it finds.

When a script has syntax errors, the correction names the offending line and the issue. A script that parses cleanly surfaces nothing.

This surfaces Nushell syntax mistakes, such as a broken pipeline, an unterminated block, or a malformed def, immediately after the script is edited, so a broken .nu file is flagged before it is run.