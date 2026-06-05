---
name: vcs-file-split
type: tool
command: ./vcs-file-split.nu
description: "Splits a revision in a jujutsu repo at file granularity: the named files (filesets) go to the FIRST/bottom commit, which gets the given `message`, and the remaining files go to a SECOND/top commit that keeps the original description. Parameters: `rev` (the revision to split), `files` (array of file paths/filesets; globs pass literally to jj), `message` (description for the selected/bottom commit), and optional `insertAfter` (place the remaining/top commit after this revision). WRITE operation — mutates VCS state; only run when the user explicitly requests the change. Works only inside a jujutsu repo. Use when separating a group of files from the rest of a mixed commit."
category: Engineering
subcategory: VCS
keywords: vcs, jj, jujutsu, file, split, partial-commit, fileset, change-id, write
related:
  - vcs-file-diff
  - vcs-describe
  - vcs-hunk-split
parameters:
  rev:
    type: string
    required: true
    description: The revision to split — a jj change ID, jj commit ID, or revset (e.g. @, @-).
  files:
    type: array
    required: true
    description: >-
      File paths / filesets to extract. Globs are passed literally to jj and matched by jj; the
      named files are grouped as the selected files (they go to the FIRST/bottom commit).
  message:
    type: string
    required: true
    description: Description for the selected/bottom commit (the one carrying the named files).
  insertAfter:
    type: string
    required: false
    description: >-
      Optional. Place the remaining/top commit (the files NOT named) after this revision in the
      history — a jj change ID, jj commit ID, or revset. When set, the remaining commit is rebased
      with `jj rebase -r <remaining> --insert-after <insertAfter>`; when omitted, it stays stacked
      directly on top of the target.
---
# VCS File Split

Splits a single revision in a jujutsu repository at **file granularity**. The tool drives the native jj file-split: you supply a revision, the files to extract (as file paths / filesets), and a message — no jj flag is ever exposed. The named files go to the **FIRST/bottom commit**, which gets the given `message`; the **remaining files** go to a **SECOND/top commit** that keeps the original description. Globs are passed literally to jj and matched by jj.

After a successful split, both post-state identities surface. jj prints two lines — `Selected changes : <change> <git> <desc>` and `Remaining changes: <change> <git> <desc>` — and the tool parses both: the bottom commit carrying the named files and taking the given message (`selected`), and the top commit carrying the remaining files and keeping the original description (`remaining`).

If the selection is empty (none of the named files have changes in the revision), jj warns `No changes have been selected, so the new revision will be empty.` and creates an empty selected commit; the tool maps this to status `empty-selected`.

The repo root is inferred by walking up (10 levels) from the working directory to the first directory with a `.jj/` marker. The tool is jj-only: a location without a `.jj/` marker yields status `unsupported` with the error ``not a jj repo — run `jj git init` to initialize the jj repo (jj is git-compatible)``. No other VCS is ever read or executed; git is forbidden and no git command is run. The revision may be a jj change ID, a jj commit ID, or revset (e.g. `@`, `@-`).

**Parameters:**
- `rev` (required) — the revision to split: a jj change ID, jj commit ID, or revset (e.g. `@`, `@-`).
- `files` (required) — an array of file paths / filesets. Globs are passed literally to jj and matched by jj; the named files are grouped as the selected files (they go to the first/bottom commit).
- `message` (required) — the description for the selected/bottom commit (the one carrying the named files).
- `insertAfter` (optional) — place the remaining/top commit (the files NOT named) after this revision in the history: a jj change ID, jj commit ID, or revset. When set, the remaining commit is rebased with `jj rebase -r <remaining> --insert-after <insertAfter>`; when omitted, it stays stacked directly on top of the target.

**Examples:**
```
# inspect → select → split: map the changed files of a mixed commit, then extract one group
vcs-file-split(rev="@-", files=["a.txt"], message="extract a")
vcs-file-split(rev="ztnqrkto", files=["a.txt", "src/**/*.c"], message="feat(x): group A")
vcs-file-split(rev="ztnqrkto", files=["a.txt"], message="feat(x): group A", insertAfter="abc123")   # place the remaining commit after abc123
```

**Output:** a markdown status table (header `rev  git  change  status`) plus one data row carrying the RESOLVED pre-state identities of the revision (the short commit hash read via jj's `commit_id` template keyword — a jj data column, not git tooling — and the short jj change ID, not the raw `rev` you supplied) — then the post-state role table with header `role  git  change` (one row for `selected`, one for `remaining`), then a short confirmation line. On a domain failure (missing/invalid params, no jj repo, unresolvable revision, empty selection, jj CLI failure) the text is a plain error line with no table. `details` keys: `rev`, `git`, `change`, `files`, `selected_git`, `selected_change`, `remaining_git`, `remaining_change`, `insert_after`, `status` (`"ok"` | `"failed"` | `"unsupported"` | `"empty-selected"`), `error` (empty on success).

**Rules:**
- **WRITE operation — explicit user request only.** Per the read-only VCS policy in `version-control-with-jujutsu`, the agent runs no VCS write command on its own initiative; this tool is invoked ONLY when the user explicitly asks to split a revision at file granularity. Never run it speculatively or as part of a workflow.
- **Diff first.** Inspect the revision's changed files (e.g. via `jj diff --name-only` / `vcs-file-diff`) before calling; the `files` array names the files to extract into the bottom commit.
- **Empty-selection guard.** If none of the named files have changes in the revision, jj creates an empty selected commit and warns `No changes have been selected`; the tool maps this to status `empty-selected` with an explanatory error. Verify the file names/paths against the revision's changes.
- **`insertAfter` rebase.** When `insertAfter` is set, after the split the remaining/top commit (`remaining`) is rebased with `jj rebase -r <remaining> --insert-after <insertAfter>` so it is placed after that revision instead of stacked on top of the target. The `remaining` change ID is stable across the rebase; only its git hash may shift.
- **Manual rollback, not this tool.** A wrong split is undone by editing the affected files back to the correct content with the edit and write tools — never by rewriting commits with VCS.
- Domain failures (missing/invalid params, no jj repo, unresolvable revision, empty selection) emit a plain error line in the result text with no table header, and the status in `details`; the tool always returns a well-formed result.
- A location without a `.jj/` marker yields status `unsupported` with the `jj git init` error.

**Use when** the user explicitly asks to split a jujutsu revision, keeping the named files in the FIRST/bottom commit (which gets the given message) and moving the remaining files to a SECOND/top commit that keeps the original description — separating one group of files from the rest of a mixed commit. For hunk-level granularity use `vcs-hunk-split`; for read-only inspection of file changes use `vcs-file-diff`.
