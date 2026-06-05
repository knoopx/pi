---
name: vcs-file-history-show
type: tool
command: ./vcs-file-history-show.nu
description: Shows the content of a file at a given revision in a jujutsu repo; the repo root is inferred by walking up to the first directory with a `.jj/` marker (jj-only). A location without a `.jj/` marker yields status `unsupported` with a `jj git init` error. Accepts jj change IDs, jj commit IDs, or revsets. Returns a markdown status table (columns `hash  change  path  status  lines`, where `hash` is the resolved commit hash read via jj's `commit_id` template keyword — a jj data column, not git tooling — and `change` is the jj change ID) followed by the raw file content; `details` carries `hash`, `change`, `path`, `status`, `lines`, `error`. Use when recovering or inspecting a file's content at a specific revision.
category: Engineering
subcategory: VCS
keywords: vcs, jj, jujutsu, file-content, revision, blob, show, change-id
related:
  - vcs-file-history
  - vcs-file-diff
parameters:
  path:
    type: string
    required: true
    description: File path (absolute or relative to the working directory); the repo root is inferred by walking up from it.
  hash:
    type: string
    required: true
    description: The revision — a jj change ID, jj commit ID, or revset (e.g. from `vcs-file-history` output).
---
# VCS File History Show

Shows the exact content of a file at a given revision in a jujutsu repository. The repo root is inferred by resolving `path` (absolute, or relative to the working directory) and walking up (10 levels) from its parent directory to the first directory with a `.jj/` marker; if that walk finds nothing, it falls back to the working directory. The tool is jj-only: a location without a `.jj/` marker yields status `unsupported` with the error ``not a jj repo — run `jj git init` to initialize the jj repo (jj is git-compatible)``. No other VCS is ever read or executed; git is forbidden and no git command is run.

**Parameters:**
- `path` (required) — file path (absolute, or relative to the working directory); the repo root is inferred by walking up from it.
- `hash` (required) — the revision: a jj change ID, jj commit ID, or revset (e.g. from `vcs-file-history(path=...)` output).

**Examples:**
```
vcs-file-history-show(path="agent/SYSTEM.md", hash="xtwxympwummn")   # jj change ID
vcs-file-history-show(path="agent/SYSTEM.md", hash="70477d8fe2")     # jj commit hash
vcs-file-history-show(path="/home/knoopx/Projects/knoopx/cmdkit/README.md", hash="xtwxympwummn")
```

**Output:** a markdown status table — columns `hash  change  path  status  lines` with one data row — followed by a blank line and the raw file content verbatim. `hash` is the resolved commit hash (read via jj's `commit_id` template keyword — a jj data column, not git tooling); `change` is the jj change ID. On a domain failure the text is the error message (no table). `details` keys: `hash`, `change`, `path`, `status`, `lines`, `error`.

**Rules:**
- Read-only: the repository is never mutated. Per the read-only VCS policy in `version-control-with-jujutsu`, the agent reads VCS state only through the vcs-tools and never runs direct jj commands; the agent writes VCS state only when the user explicitly requests it.
- A wrong change is rolled back MANUALLY by editing the affected files back to the correct content — never by reverting, undoing, restoring, or rewriting commits.
- Binary files (non-printable content) → status `binary`; the content is not dumped into the text.
- Empty file at that revision → status `empty` and the text says `no content for <path> at <hash>`.
- An unresolvable revision degrades to empty identity fields instead of failing the whole result.
- A location without a `.jj/` marker yields status `unsupported` with the `jj git init` error.

**Use when** you need the file content at a past revision (e.g. to review what a file looked like at a specific commit or change), read through the vcs-tools per the read-only VCS policy in `version-control-with-jujutsu`.

