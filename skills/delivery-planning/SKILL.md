---
name: delivery-planning
description: Plan how to slice implementation work into PRs that fit client review preferences (size limit, sequence, tracker format from the project's _about.md), with pre-filled descriptions and an explicit dependency chain appended to the task topic. Use when a planned task needs to be sliced into PRs — after task-planning, before starting implementation, or when asked to split a task into PRs. Do not use for splitting an epic into stories (epic-breakdown) or for planning the task itself (task-planning).
---

# delivery-planning

Slices a planned task into focused, reviewable, independently mergeable PRs. Use after `task-planning`, before starting implementation.

Shared references: [config-resolution](../_shared/config-resolution.md), [obsidian-format](../_shared/obsidian-format.md), [handoff](../_shared/handoff.md).

## Arguments

`$ARGUMENTS` is the task name or topic reference: `/delivery-planning "Media section MVP"`, `/delivery-planning T-002`.

## Step 1 — Context Load

Resolve the project per [config-resolution](../_shared/config-resolution.md). Never read or write the code repo's CLAUDE.md.

### Load task and preferences

1. Read the task topic: `{base_path}/topics/<Task Name>.md`
   - If not found, stop: `"Topic not found: <name>. Run /task-planning first."`
   - Extract: Plan section, Iterations (if any), Test Plan, Files touched (if listed)
2. Read client preferences from the frontmatter of `{base_path}/_about.md` (per [config-resolution](../_shared/config-resolution.md) Step 4):
   - **`pr_size_limit`** — max authored lines per PR; default ~400 if not set
   - **`review_style`** — `strict` (small, focused PRs) / `relaxed` (larger PRs OK)
   - **`pr_sequence`** — `backend-first` / `frontend-first` / `vertical-slice` / no preference
   - **`tracker_format`** — client task tracker reference format (ClickUp ID prefix, Jira key pattern, etc.)
   - A PR description template, if the `_about.md` body or a guide in `guides/` specifies one

If no preferences are set, use strict defaults:
- Size limit: ~400 authored lines
- Style: strict (assume small PRs are better)
- Sequence: no preference (optimize for dependency order)

## Step 2 — Analyze Plan

From the plan, extract:

1. **Files that will be created or modified** — list explicitly. If the plan doesn't list files, infer from the described changes and the project structure.
2. **Dependencies between changes** — what must exist before something else can work. Map as a directed graph.
3. **Risk hotspots** — complex changes that benefit from being in their own PR (easier to review, easier to revert).
4. **Feature toggle potential** — can parts be merged behind a flag before the full feature is ready?
5. **Test groupings** — which tests belong with which code changes?

If the task has Iterations from task-planning, those often map directly to PRs or PR groups.

## Step 3 — Generate PR Split

Apply these slicing heuristics in order:

### Hard constraints
- Each PR must stay within the **size limit** (authored lines)
- Each PR must be **mergeable independently** — it should not break the build or existing functionality when merged alone
- Each PR must have a **clear single concern** — don't mix refactoring with new features

### Soft preferences
- **Dependency order** — PRs that others depend on come first
- **Risk isolation** — risky changes (migrations, API changes) in their own PR
- **Reviewability** — a reviewer should understand the PR's purpose from the diff alone
- **Test inclusion** — tests go in the same PR as the code they test

### For each PR, specify:

```markdown
### PR N: <scope — 1 sentence what it delivers>
**Size:** ~<N> authored lines
**Dependencies:** PR <M> (or "none")
**Files:**
- `<file>` — <what changes>
- `<file>` — <what changes>
**Tests included:**
- <test name or description>
**Description:**
<Pre-filled PR description, following the project template if one exists. Include:
  - What this PR does
  - Why
  - How to test
  - Client tracker reference formatted per tracker_format, if configured>
```

**Internal-ID rule:** pre-filled PR descriptions (and suggested PR titles/commit messages) must NEVER contain vault-internal IDs — no T-NNN task IDs, no S-N story IDs, no vault wikilinks. If `tracker_format` is configured, reference the client's tracker ID in that format; otherwise omit tracker references entirely. Vault IDs live only in the vault.

## Step 4 — Present and Confirm

Show the proposed split to the user. Offer options:

```
Delivery plan for: <task name>
Client size limit: ~<N> lines

PR 1: <scope> (~<N> lines)
PR 2: <scope> (~<N> lines, depends on PR 1)
PR 3: <scope> (~<N> lines, parallel to PR 2)
...

Total: <K> PRs

Options:
  1. Accept as-is
  2. Merge PRs <X> and <Y> (specify which)
  3. Split PR <X> further
  4. Reorder
  5. Change approach
```

Wait for user confirmation before saving.

## Step 5 — Write to Topic

Append a `## Delivery Plan` section to the topic via the `obsidian-topic` skill (append mode). Formatting per [obsidian-format](../_shared/obsidian-format.md).

```markdown
## Delivery Plan

Client PR size limit: ~<N> lines
Total PRs: <K>
Dependency chain: PR 1 -> PR 2 -> PR 3 (or parallel notation)

### PR 1: <scope>
**Size:** ~<N> lines
**Dependencies:** none
**Files:**
- `<file>` — <what>
**Tests:**
- <test>
**Description:**
> <pre-filled>

### PR 2: <scope>
**Size:** ~<N> lines
**Dependencies:** PR 1
**Files:**
- `<file>` — <what>
**Tests:**
- <test>
**Description:**
> <pre-filled>
```

Log the session via the `obsidian-session` skill, noting that delivery planning was completed.

## Step 6 — Report

```
Delivery plan saved: <task name>

PRs: <K> total
  PR 1: <scope> (~<N> lines)
  PR 2: <scope> (~<N> lines)
  ...

Dependency chain: <summary>
Appended to: topics/<Task Name>.md
```

Then the [handoff](../_shared/handoff.md) block. Typical "Next": start implementation with PR 1.

## Edge cases

- **Task is small enough for 1 PR:** still create a delivery plan section, but with a single PR entry. Confirm with the user: `"This fits in a single PR (~<N> lines). Create delivery plan with 1 PR? (y/n)"`
- **No preferences set in `_about.md`:** use defaults (400 lines, strict). Note: `"No client preferences found. Using defaults. Add pr_size_limit / review_style / pr_sequence / tracker_format to the frontmatter of _about.md to customize."`
- **Plan has no file list:** infer from described changes. Note which files are inferred vs explicitly listed.
- **Iterations exist:** map iterations to PR groups. Each iteration may produce 1-3 PRs depending on size.

## Rules

- **Respect size limits strictly.** This addresses a specific pain point — large PRs rejected by clients, requiring rework to split them after the fact. Splitting upfront is much cheaper.
- **No vault-internal IDs in PR artifacts.** T-NNN and S-N identifiers, and vault wikilinks, never appear in PR titles, descriptions, or commit messages. Use client tracker references per `tracker_format`, or none.
- **Preferences come from the vault, never the repo.** All client preferences live in `_about.md` frontmatter; the code repo's CLAUDE.md is never read or written.
- **No generic advice.** Base PR splits on the actual files and changes in the plan. "Put backend in one PR and frontend in another" is too vague — list specific files.
- **Ask before finalizing.** Show the proposed split and get confirmation. 1-2 clarifying questions are fine.
- **Output goes in the topic via the `obsidian-topic` skill (append).** Do not write to vault files directly.
- **Pre-fill descriptions.** Each PR should have a ready-to-use description. The user can edit later, but starting from a filled template saves time.
- **Track dependencies explicitly.** If PR 2 cannot be submitted until PR 1 is merged, say so. Don't leave it implicit.
