---
name: prettier-tool-result
type: hook
event: tool_result
timeout: 10000
command: ./prettier-tool-result.nu

description: After a file is written or edited, reformats it with Prettier in place and stays silent on success.
category: Engineering
subcategory: Formatting
keywords: prettier, format, tool_result, write, edit, javascript, typescript, json, css, markdown
related: shfmt, alejandra, nu-check
---
Auto-formats the files that the write and edit tools just changed, using the project's Prettier settings.

After a file is written or edited, it reformats the Prettier-formattable file types — JavaScript and TypeScript in their various module forms, JSON, CSS and its preprocessor variants, HTML, Markdown and MDX, YAML, GraphQL, Vue, and Handlebars. Unlike the lint hooks, this one never writes into the tool result: it rewrites the file in place and stays completely silent; a formatting problem never blocks the tool call.

The only observable effect is the edited file on disk now matching the project's Prettier style; nothing is emitted to the result and no error is reported.

This keeps formatting consistent without the agent having to run a formatter by hand, so style drift does not accumulate across successive edits.