---
name: astgrep-comments-tool-result
type: hook
event: tool_result
timeout: 15000
command: ./astgrep-comments-tool-result.nu

description: After a file is written or edited, strips all comments from .js/.ts/.tsx files in place with ast-grep and stays silent on success.
category: Engineering
subcategory: Comment Removal
keywords: ast-grep, astgrep, comments, strip, remove, tool_result, write, edit, javascript, typescript, tsx
related: prettier, tsc, eslint
---
Strips every comment from the JavaScript and TypeScript files that the write and edit tools just touched, in place.

After a `.js`, `.ts`, or `.tsx` file is written or edited, it runs ast-grep's in-place comment removal for the file's language (javascript for `.js`, typescript for `.ts`, tsx for `.tsx`) and collapses the blank and whitespace-only lines the removal leaves behind; edits to any other file type are ignored. This is the per-file subset of the remove-all-comments-astgrep intent record: it locates the real ast-grep binary (the nix `sg` on PATH is a group wrapper, so the binary at /run/current-system/sw/bin/ast-grep is used), relies on the `comment` node kind that covers both `//` and `/* */` in the TS/TSX grammars, and strips with `ast-grep run -k comment -r '' --lang <lang> --update-all`. The intent's whole-directory blank-line collapse and compile-verify steps are for interactive codebase runs, not for a per-file hook.

The only observable effect is the edited file on disk now carrying no comment nodes; nothing is emitted to the tool result and no error is reported, so a failed strip (missing binary, unparseable file) is a silent no-op.

This keeps comment-free code consistent without the agent having to run ast-grep by hand, so comments do not accumulate across successive edits.
