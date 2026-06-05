---
name: vcs-hunk-split
type: tool
command: ./vcs-hunk-split.nu
description: "Splits a revision in a jujutsu repo at hunk granularity: the target revision is rewritten in place — it keeps its change ID and position, retains only the selected hunks, and takes the given message; the unselected hunks move to a new child commit (new change ID, stacked on top) that keeps the original description. Parameters: `rev` (the revision to split), `hunks` (array of `file=hunk-id` entries), `message` (commit message for the extracted-hunks commit), and optional `insertAfter` (place the new child commit after a given revision). WRITE operation — mutates VCS state; only run when the user explicitly requests the change. Works only inside a jujutsu repo. Use when extracting specific hunks into their own commit."
category: Engineering
subcategory: VCS
keywords: vcs, jj, jujutsu, hunk, split, partial-commit, hunk-id, change-id, write
related:
  - vcs-hunk-list
  - vcs-describe
parameters:
  rev:
    type: string
    required: true
    description: Revision to split — a jj change ID, jj commit ID, or revset (e.g. @, @-).
  hunks:
    type: array
    required: true
    description: >-
      Each entry is `file=hunk-id`, where `file` is repo-relative and `hunk-id`
      is the full content-addressed hunk ID (hunk- + 64 hex) from vcs-hunk-list.
      Entries are grouped per file into the split spec.
  message:
    type: string
    required: true
    description: Commit message for the extracted-hunks (selected) commit.
  insertAfter:
    type: string
    required: false
    description: >-
      Optional. Place the new child commit (the unselected `remaining` hunks) after this
      revision in the history — a jj change ID, jj commit ID, or revset. When omitted, the
      child commit is stacked directly on top of the target.
---
# VCS Hunk Split

Splits a single revision in a jujutsu repository at **hunk granularity**. The tool abstracts the hunk CLI away: you supply a revision, the hunks to extract (as `file=hunk-id` entries), and a message — no jj-hunk flag is ever exposed. The selected hunks stay in the change with the given message; the unselected hunks move to a new child commit (new change ID, stacked on top) that keeps the original description.

After a successful split, both post-state identities surface — the rewritten target, which keeps its change ID and position, carries only the selected hunks, and gets the given message (`selected`), and the new child commit (new change ID) that carries the unselected hunks and keeps the original description (`remaining`).

The repo root is inferred by walking up (10 levels) from the working directory to the first directory with a `.jj/` marker. The tool is jj-only: a location without a `.jj/` marker yields status `unsupported` with the error ``not a jj repo — run `jj git init` to initialize the jj repo (jj is git-compatible)``. No other VCS is ever read or executed; git is forbidden and no git command is run. The revision may be a jj change ID, a jj commit ID, or a revset (e.g. `@`, `@-`).

**Parameters:**
- `rev` (required) — the revision to split: a jj change ID, jj commit ID, or revset (e.g. `@`, `@-`).
- `hunks` (required) — an array of `file=hunk-id` entries. `file` is repo-relative; `hunk-id` is the full content-addressed hunk ID (`hunk-` + 64 hex) exactly as vcs-hunk-list returns it. Entries are grouped per file into the spec.
- `message` (required) — the description for the extracted-hunks (selected) commit.
- `insertAfter` (optional) — place the new child commit (the unselected `remaining` hunks) after this revision in the history: a jj change ID, jj commit ID, or revset. When omitted, the child commit is stacked directly on top of the target.

**Examples:**
```
# list → select → split: map the hunks of a mixed commit, then extract one group
vcs-hunk-list(rev="@-")                          # inspect, note the hunk ids
vcs-hunk-split(rev="@-", hunks=["a.txt=hunk-97fb..."], message="test: tweak line 8")
vcs-hunk-split(rev="ztnqrkto", hunks=["a.txt=hunk-5a9e...", "b.c=hunk-fd7c..."], message="feat(x): group A")
vcs-hunk-split(rev="ztnqrkto", hunks=["a.txt=hunk-5a9e..."], message="feat(x): group A", insertAfter="abc123")   # place the new child commit after abc123
```

**Output:** a markdown status block — header `rev  git  change  status` plus one data row carrying the RESOLVED pre-state identities of the revision (the short commit hash read via jj's `commit_id` template keyword — a jj data column, not git tooling — and the short jj change ID, not the raw `rev` you supplied) — then the post-state role rows with header `role  git  change` (one row for `selected`, one for `remaining`), then a short confirmation line. `details` keys: `rev`, `git`, `change`, `selected_git`, `selected_change`, `remaining_git`, `remaining_change`, `insert_after`, `status` (`"ok"` | `"failed"` | `"unsupported"`), `error` (empty on success).

**Rules:**
- **WRITE operation — explicit user request only.** Per the read-only VCS policy in `version-control-with-jujutsu`, the agent runs no VCS write command on its own initiative; this tool is invoked ONLY when the user explicitly asks to split a revision at hunk granularity. Never run it speculatively or as part of a workflow.
- **List first.** Discover the hunk IDs with `vcs-hunk-list(rev=...)` before calling this tool; the `hunk` column there is the full content-addressed ID to put in `hunks`.
- **Empty-selection guard.** An empty `hunks` array (or one with no `file=hunk-id` entries) fails with status `failed` before touching the repo — never let an empty selection create an empty commit.
- **`insertAfter` rebase.** When `insertAfter` is set, after the split the new child commit (`remaining`) is rebased with `jj rebase -r <remaining> --insert-after <insertAfter>` so it is placed after that revision instead of stacked on top of the target. The `remaining` change ID is stable across the rebase; only its git hash may shift.
- **Manual rollback, not this tool.** A wrong split is undone by editing the affected files back to the correct content with the edit and write tools — never by rewriting commits with VCS.
- Domain failures (missing/invalid params, no jj repo, unresolvable revision, empty selection) emit a plain error line in the result text with no table header, and the status in `details`; the tool always returns a well-formed result.
- A location without a `.jj/` marker yields status `unsupported` with the `jj git init` error.

**Use when** the user explicitly asks to split a jujutsu revision, keeping the selected hunks in the rewritten target (which gets the given message) and moving the unselected hunks to a new child commit that keeps the original description — separating one semantic group from the rest of a mixed commit. For read-only inspection of the individual hunks of a revision, use `vcs-hunk-list` first.