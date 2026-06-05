---
name: eslint-tool-result
type: hook
event: tool_result
timeout: 130000
command: ./eslint-tool-result.nu

description: Lints edited JavaScript/TypeScript files and surfaces lint failures in the tool result.
category: Engineering
subcategory: Linting
keywords: eslint, lint, tool_result, write, edit, javascript, typescript
related: tsc, prettier
---
Runs the project's ESLint check over the JavaScript and TypeScript files that the write and edit tools just touched.

After a JavaScript, JSX, TypeScript, or TSX file is written or edited, it runs the project's ESLint check when the project carries an ESLint configuration and reports the findings; edits to any other file type are ignored, and a clean run stays silent.

When a checked file has lint problems, the ESLint diagnostics are added to that tool's result as an error, so the specific violations show up in the result the agent already holds. A file that lints clean adds nothing and the tool result comes back unchanged.

This surfaces lint violations in the same turn the code is written, so unused variables, config-driven rule violations, and other issues are caught before the agent moves on instead of only later in a manual lint pass.