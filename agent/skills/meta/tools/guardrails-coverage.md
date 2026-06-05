---
name: guardrails-coverage
type: tool
command: ./guardrails-coverage.nu
description: >-
  Reports which guardrail domains never triggered (no observed block reason) in a
  recent mtime window of session JSONL, listing block count, last-trigger time,
  and a never-triggered flag per domain. Use to find guardrail domains that never
  triggered in recent sessions.
category: Meta
subcategory: Guardrails
parameters:
  days:
    type: number
    required: false
    description: >-
      Days mtime window (default 7). Only session files modified within the last N
      days are scanned; 0 = all sessions (no mtime filter)
  sessions:
    type: string
    required: false
    description: >-
      Glob of session JSONL files to scan (~ is expanded). Defaults to
      ~/.pi/agent/sessions/**/*.jsonl
keywords: guardrails, hook, coverage, trigger, session, jsonl, duckdb, never-triggered
related: session-list, guardrails-test

---
Reports which guardrail domains never triggered in a recent window of session logs, listing each domain's observed block count, its last-trigger time, and a never-triggered flag. It takes `days` as the mtime window (the default is 7, and 0 scans every session) and `sessions` as a glob of the session JSONL files to scan. The universe of guardrail domains is discovered recursively across the skills tree — every `type: hook` frontmatter file whose fixtures directory exists — in the per-topic `guardrails/` domain directories (e.g. `meta/guardrails/trash-deletion/`). It returns a markdown table with `domain`, `source`, `blocks`, `last`, and `never` columns (rendered via `to md`), preceded by a short summary, and it reports any domain that blocked but is absent from the discovered universe as a legacy row. Use it to find guardrail domains that have not fired in recent sessions.

`guardrails-coverage()`
`guardrails-coverage(days=0)`
