---
name: duckdb-eval
type: tool
command: ./duckdb-eval.nu

description: Evaluate DuckDB SQL code inline. Use for quick SQL computation and querying local CSV/TSV/Parquet files directly.
category: Engineering
subcategory: DuckDB
keywords: duckdb, sql, eval
related: duckdb-tool-call
parameters:
  command:
    type: string
    required: true
    description: DuckDB SQL query to evaluate.
---
**Evaluate DuckDB SQL.**

Evaluates DuckDB SQL and returns the output. Each call runs against a fresh in-memory database — no state persists between calls, so read your inputs from files inside the query itself. Use for quick SQL computation and for querying local CSV/TSV/Parquet files directly with `read_csv`/`read_parquet`.

**Parameters:**
- `command` (required) — DuckDB SQL query to evaluate

**Examples:**
`duckdb-eval(command="select 1 + 1 as two")` runs an inline query. `duckdb-eval(command="select * from read_csv_auto('~/data/file.csv') limit 10")` queries a local CSV file directly.

**Output:** the result rows of the query. Returns `(no output)` when the query prints nothing; a failure note is appended when the query does not run to completion.