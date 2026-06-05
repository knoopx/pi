---
name: tsc-tool-result
type: hook
event: tool_result
timeout: 70000
command: ./tsc-tool-result.nu

description: Runs a TypeScript type-check after TS/JS edits and surfaces error lines mentioning the edited file.
category: Engineering
subcategory: TypeScript
keywords: tsc, typescript, typecheck, tool_result, write, edit, tsconfig, strict, noEmit
related: typescript-development, eslint, prettier
---
Runs a TypeScript type-check after the write and edit tools touch TypeScript or JavaScript files.

After a TypeScript, TSX, JavaScript, or JSX file is written or edited, it type-checks the working project when it contains a tsconfig.json; a clean type-check stays silent. The check is a pure read — nothing lands on disk.

When the type-check reports errors, the compiler lines that mention the file just edited are added to the tool result as an error, keeping the report scoped to what actually changed. A clean type-check adds nothing to the result.

This surfaces type regressions introduced by an edit, such as a wrong argument type, a missing property, or an incompatible assignment, in the same turn, rather than only when a full build later fails.