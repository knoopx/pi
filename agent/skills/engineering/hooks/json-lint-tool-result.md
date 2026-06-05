---
name: json-lint-tool-result
type: hook
event: tool_result
timeout: 10000
command: ./json-lint-tool-result.nu

description: Lints edited JSON files; parse failures are surfaced as an error naming the file and the problem location.
category: Engineering
subcategory: JSON
keywords: json-lint, json, ndjson, lint, tool_result, write, edit
related: nix-parse, nu-check, prettier
---
Validates the JSON, JSONL, and NDJSON files that the write and edit tools just changed.

After a file write or edit, validates the changed .json, .jsonl, or .ndjson file and reports parse issues; a clean file surfaces nothing. Each line of a JSONL or NDJSON file is checked, so a single malformed line among valid ones is still caught.

When a file fails to parse, the parse diagnostic — naming the file and where the problem is — is reported as an error; files that parse cleanly surface nothing.

This flags malformed data files, such as a trailing comma, an unquoted key, or a broken line in a stream, immediately after they are written, so a corrupt file is noticed before anything downstream relies on it.