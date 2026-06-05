---
name: duckdb-tool-call
type: hook
event: tool_call
command: ./hook.nu
timeout: 15000
description: "Guards `duckdb-eval` calls: when a SQL query targets Postgres-only syntax, an unsupported function name, or a duckdb CLI invocation, the call is blocked with a correction naming the correct DuckDB idiom to use instead."
keywords: [duckdb, sql, duckdb-eval, read_csv_auto, unnest, guardrails, hook, tool_call]
category: Guardrails
subcategory: DuckDB
related:
  - duckdb-eval
---
Blocks non-idiomatic DuckDB SQL in `duckdb-eval` tool calls. Guards `duckdb-eval` calls: when a SQL query targets Postgres-only syntax, an unsupported function name, or a duckdb CLI invocation, the call is blocked with a correction naming the offending construct and the correct DuckDB idiom to use instead. Protects against SQL that will fail at parse or runtime because it borrows syntax from Postgres or Python, and against unnecessary CLI round-trips. Full rule set: `rules.yaml` (same directory).