---
name: guardrails-fixture-update
type: tool
command: ./guardrails-fixture-update.nu
description: >-
  Creates, updates, and deletes guardrails hook fixtures in a domain's fixtures.json file.
  Use when adding true-positive (block-*) or false-positive (ok-*) fixtures for a
  guardrails hook, updating existing fixtures, or removing stale ones.
category: Guardrails
subcategory: hook-fixtures
parameters:
  domain:
    type: string
    required: true
    description: >-
      Guardrails hook domain name (e.g. trash-deletion); its fixtures.json file is
      resolved by recursive discovery under the owning topic's guardrails/ dir
      (nested at <topic>/guardrails/<domain>/fixtures.json).
  fixtures:
    type: array
    required: false
    items:
      type: object
    description: "Batch of fixture objects to upsert. Each object: id (unique kebab-case identifier, e.g. block-rm-file or ok-uv-run), event (the tool_call event under test), expected (block plus optional reason_contains/note), optional context, optional domain (defaults to bash)."
  delete:
    type: array
    required: false
    items:
      type: string
    description: >-
      Fixture ids to delete from the domain's fixtures.json (e.g. ["stale-shape"]).
keywords: guardrails, hooks, fixtures, update, create, delete
related: guardrails-test, author-guardrails-hook-rules

---
Create, update, or delete guardrails hook fixtures in a domain's `fixtures.json` file, resolved by recursive discovery of the domain's `type: hook` skill — each domain is a directory under its owning topic's `guardrails/` dir (e.g. `<topic>/guardrails/<domain>/`), with the fixture suite in a `fixtures.json` file inside it.

## Parameters

- `domain` (required) — guardrails hook domain name (e.g. `trash-deletion`); its `fixtures.json` file is resolved by recursive discovery under the owning topic's `guardrails/` dir (e.g. `meta/guardrails/trash-deletion/fixtures.json`).
- `fixtures` — batch of fixture objects to upsert. Each object carries:
  - `id` — unique kebab-case identifier (e.g. `block-rm-file`, `ok-uv-run`); existing ids are updated, new ids are appended
  - `event` — the tool_call event under test (`input.command`, `toolName`, `type`, optional `toolCallId`)
  - `expected` — `block` (boolean) plus optional `reason_contains` and `note`
  - `context` — optional; defaults to the standard context
  - `domain` — optional fixture domain label; defaults to `"bash"`
- `delete` — fixture ids to delete from the domain's `fixtures.json` (e.g. `["stale-shape"]`).

## Usage

`guardrails-fixture-update(domain="trash-deletion", fixtures=[{"id": "ok-rm-as-argument", "event": {"input": {"command": "git rm file.txt"}, "toolName": "bash", "type": "tool_call"}, "expected": {"block": false, "note": "rm at argument position of another command"}}])` — add a false-positive fixture

`guardrails-fixture-update(domain="trash-deletion", fixtures=[{...}], delete=["stale-shape"])` — upsert fixtures and remove a stale one in one pass

`guardrails-fixture-update(domain="trash-deletion", delete=["ok-stale"])` — remove a fixture by id only

## Output

A markdown table with columns `op`, `id`, `status`, `detail` (op is `write` or `delete`), plus a final `written=<n> deleted=<n> failed=<n> file=<path>` summary line. `detail` is empty on success; on a per-entry failure it carries the reason.

## When to use

- After changing a guardrails hook handler or rules file, to add the true-positive and false-positive fixtures the change requires (author one of each for every new rule or behavior change — read skill: author-guardrails-hook-rules).
- To remove stale fixtures that no longer reflect a rule's behavior.
