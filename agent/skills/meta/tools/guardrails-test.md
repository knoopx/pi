---
name: guardrails-test
type: tool
command: ./guardrails-test.nu
description: >-
  Runs the guardrails hook fixture suites against the domain handlers and reports
  PASS/FAIL per fixture, with a pass/fail/total summary. Use after changing a hook
  handler to confirm fixture suites pass.
category: Guardrails
subcategory: hook-testing
parameters:
  domain:
    type: string
    required: false
    description: >-
      Domain directory name to test (e.g. duckdb); empty runs every domain that has a
      fixtures.json file.
  fixture:
    type: string
    required: false
    description: >-
      Fixture id (the `id` field in the fixtures.json array) to restrict the run to that single fixture (requires domain).
keywords: guardrails, hooks, fixtures, test, handler, suite
related:
  - guardrails-coverage
  - guardrails-fixture-update

---
Run the guardrails hook fixture suites against the domain handlers and report per-fixture results.

## Parameters

- `domain` — domain directory name (e.g. `duckdb`). Empty runs every domain that has a `fixtures.json` file.
- `fixture` — fixture id (the `id` field in fixtures.json); restricts the run to that one fixture. Requires `domain`.

## Usage

`guardrails-test()` — run every fixture across all domains
`guardrails-test(domain="duckdb")` — run only the duckdb suite
`guardrails-test(domain="uv", fixture="ok-uv-run")` — run a single fixture (by id, no .json extension)

## Output

A markdown table with `domain`, `fixture` (id), `want_block`, `got_block`, `status`, and `detail` columns (rendered via `to md`), plus a final `pass=<n> fail=<n> total=<n>` summary line. `detail` is empty on PASS; on FAIL it carries a short reason (value mismatch or handler failure).

## Fixture format

Each domain carries a single `fixtures.json` file (array of fixture records). Each record has:
- `id` — unique kebab-case identifier (e.g. `block-rm-file`, `ok-uv-run`)
- `context` — execution context record
- `domain` — tool domain (e.g. `bash`)
- `event` — the tool_call event under test
- `expected` — `{block: bool, reason_contains?: string, note?: string}`

## When to use

- After changing a guardrails hook handler or its rules file, to confirm the domain's fixture suite still passes.
- Before shipping a new hook domain, to run its suite in isolation.
- To get a fast all-green signal (`pass=<total> fail=0`) across the whole guardrails suite.