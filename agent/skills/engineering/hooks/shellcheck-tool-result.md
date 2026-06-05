---
name: shellcheck-tool-result
type: hook
event: tool_result
timeout: 15000
command: ./shellcheck-tool-result.nu
description: After a shell script is written or edited, runs `shellcheck` on the file and reports the issues.
category: Engineering
subcategory: Linting
keywords: shellcheck, lint, tool_result, write, edit, bash, shell, sh
related: eslint, nu-check, nix-parse, tsc, shfmt
---
Lints the shell scripts that the write and edit tools just changed.

The check activates when the changed file is a .sh script. It reports only findings at error severity, so minor stylistic warnings do not surface.

When a script has error-level findings, the correction names the issues. A script that passes, or an edit that touched no shell files, surfaces nothing.

This catches real shell bugs, such as an unquoted variable that breaks on spaces, an undefined variable, or a broken test expression, the moment a .sh file is edited, before it is executed.