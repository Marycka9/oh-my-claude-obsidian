---
name: obsidian-lint
description: Health check of the vault - find orphan topics and guides, dead wikilinks, stale active items, one-way links, frontmatter gaps, stale hot.md, unlinked review reports, and unlinked project skills. Produces an actionable report; does NOT fix automatically. Use periodically, after heavy note-writing weeks, or when asked to "check the vault" / "lint notes". Do not use to write or restructure notes - it only reports (auto-fix of safe metadata is opt-in).
---

# obsidian-lint

Finds drift before it compounds: orphans, dead links, stale statuses, missing cross-references.

Does NOT fix issues automatically — produces an actionable report for user review.

Shared references: [config-resolution](../_shared/config-resolution.md), [vault-structure](../_shared/vault-structure.md), [obsidian-format](../_shared/obsidian-format.md), [handoff](../_shared/handoff.md).

## Arguments

Optional project name:

- With name: lint only that project (`/obsidian-lint acme`)
- Without: lint all projects listed in the master index

## Step 1 — Resolve scope

1. Get `vault_path` per [config-resolution](../_shared/config-resolution.md) Step 1.
2. Determine scope:
   - Argument provided: resolve the project per [config-resolution](../_shared/config-resolution.md) Step 3 -> `{base_path}`.
   - No argument: read `{vault_path}/_Claude_Projects.md`, iterate over all registered projects.
3. Also include `{vault_path}/knowledge/` in the scan (if it exists).

This skill is read-only: it never modifies the registry or any note unless the user explicitly opts into auto-fix (Step 4).

## Step 2 — Run checks

Run each check against the scope. Collect findings.

### Check 1: Orphan topics

Topics that no other note links to via wikilinks.

For each file in `topics/`:

- Search the vault for `[[<Topic Name>]]` references (in sessions, decisions, other topics, status.md, hot.md)
- If zero incoming references (excluding self-reference): orphan

```
Orphan topics:
  - [[TTS Migration]] — no incoming links (created 2024-12-01)
    -> verify still relevant; if not, move to topics/_archive/
```

### Check 2: Dead wikilinks

Wikilinks where the target note does not exist.

For each note in scope:

- Extract all `[[<Name>]]` references
- For each, check if a `.md` file with that name exists in the expected location
- If not found: dead link

```
Dead wikilinks:
  - sessions/2025-01-15.md references [[Outdated Topic]] — target not found
    -> fix the link or create the missing note
```

### Check 3: Stale active items

Items with `status: active` in frontmatter but no activity for 30+ days.

For each topic/decision with `status: active`:

- Read the `updated:` frontmatter field
- If gap from today > 30 days: stale

```
Stale active items:
  - [[Auth Refactor]] — active, last updated 2024-11-12 (90+ days ago)
    -> update status or add session note explaining the pause
```

### Check 4: Missing cross-references (one-way links)

Bidirectional linking gaps.

For each session that lists topics in `topics:` frontmatter:

- Check that each referenced topic's `sessions:` frontmatter includes this session date
- Flag one-way links

For each topic that references decisions:

- Check the decision's `related:` includes this topic
- Flag one-way links

```
One-way links:
  - sessions/2025-02-10.md references [[TTS Migration]]
    but [[TTS Migration]] sessions field doesn't include 2025-02-10
    -> add backlink to topic frontmatter
```

### Check 5: Inconsistent frontmatter

Notes missing required fields:

- `type:` — should be one of the canonical types (see [vault-structure](../_shared/vault-structure.md)): session / topic / decision / status / hot / about / guide / review / knowledge
- `created:` — should be a date
- `updated:` — should be a date

Flag malformed or missing entries. Do NOT flag manually added custom fields as errors.

### Check 6: hot.md freshness

- When was `hot.md` last updated? (from frontmatter `updated:`)
- When was the most recent session / topic / decision updated?
- If hot.md is older than the latest activity: stale

```
Stale hot.md:
  - hot.md last updated 2025-03-01
  - Latest session: 2025-03-15
    -> run /obsidian-hot to refresh
```

### Check 7: status.md vs reality

- Features listed in status.md with status "in-progress" — do matching active topics exist?
- TODO items in status.md — cross-check with topic statuses
- Flag mismatches

### Check 8: Decisions without related topics

Decisions with empty `related:` frontmatter.

ADRs without context (linked topics) are hard to find and understand later. Also: decisions with `status: superseded` but an empty `superseded_by:` field.

```
Unlinked decisions:
  - decisions/2025-02-14-cache-strategy.md — no related topics
    -> add related topic links to frontmatter
```

### Check 9: Large topics (>500 lines)

Topics exceeding the ~500 line guideline. These may need splitting or archiving of older history.

```
Large topics:
  - [[API Migration Plan]] — 742 lines
    -> consider splitting into sub-topics or archiving old history sections
```

### Check 10: Knowledge deps dangling

`{base_path}/_about.md` frontmatter declares `knowledge_deps` but the module directory doesn't exist under `{vault_path}/knowledge/`. Legacy: a `## Knowledge dependencies` section in the repo's CLAUDE.md — honor it for this check, but flag it for migration to `_about.md` (skills no longer maintain the repo CLAUDE.md).

```
Dangling knowledge deps:
  - Project "NewClient" declares knowledge/tech/spark/ — not found
    -> run /tech-stack-primer spark to create, or remove from _about.md
```

### Check 11: Guides drift

For each file in `guides/` (excluding `_index.md`):

- **Missing from index** — no row in `guides/_index.md` -> flag
- **Orphan guide** — no incoming `[[wikilink]]` from anywhere in the project AND no `_index.md` row -> flag (a guide only reachable by folder browsing will be forgotten)

```
Guides drift:
  - guides/deploy-runbook.md — not listed in guides/_index.md
    -> add an index row
  - [[review-profile]] — no incoming links and not in the index
    -> link it from _about.md or the index
```

### Check 12: Unlinked review reports

For each report in `research/reviews/` (naming: `PR-<ref>-YYYY-MM-DD.md`, `verify-<slug>-YYYY-MM-DD.md`):

- Search topics and sessions for a wikilink to it
- If zero incoming links: flag — a review report nobody links to is invisible history

```
Unlinked review reports:
  - research/reviews/PR-142-2025-06-20.md — not linked from any topic or session
    -> link it from the feature topic or the session of that day
```

### Check 13: Project skills without symlinks

For each skill directory in `{base_path}/_skills/`:

- Check whether a symlink to it exists in the user-level skills directory of the current host (`~/.claude/skills/` in Claude Code, `~/.gemini/config/skills/` in Antigravity — see [runtime](../_shared/runtime.md))
- If not: report only — never create symlinks (that is a user action; include the ready `ln -s` command in the finding)

```
Unlinked project skills:
  - _skills/acme-review-profile/ — no symlink in <user-skills-dir>
    -> ln -s "{base_path}/_skills/acme-review-profile" <user-skills-dir>/acme-review-profile
```

## Step 3 — Compile report

```markdown
# Vault Lint Report

Scope: <project name or "all projects">
Date: YYYY-MM-DD

## Summary

| Check | Findings |
|---|---|
| Orphan topics | <N> |
| Dead wikilinks | <N> |
| Stale active items | <N> |
| One-way links | <N> |
| Inconsistent frontmatter | <N> |
| Stale hot.md | <N> |
| Status/reality mismatch | <N> |
| Unlinked decisions | <N> |
| Large topics | <N> |
| Dangling knowledge deps | <N> |
| Guides drift | <N> |
| Unlinked review reports | <N> |
| Unlinked project skills | <N> |

Total issues: <sum>

## Fix Now (affects productivity)
<high-impact issues — dead links, stale hot.md, status mismatches>

## Fix When You Have Time
<medium issues — orphans, one-way links, frontmatter gaps, guides drift, unlinked reports/skills>

## Review and Decide
<items requiring judgment — large topics, stale items to archive or update>

## Detailed Findings
<per-check sections with individual items as shown above>
```

If a check finds more than 10 items, show the top 10 and note: `"... and <N> more. Run with --verbose for full list."` (the --verbose flag is conceptual — just show all if the user asks).

## Step 4 — Offer actions

After showing the report:

```
Actions:
  1. Save report to research/lint-<YYYY-MM-DD>.md
  2. Auto-fix safe issues (missing frontmatter dates, add updated: field)
  3. Walk through items interactively
  4. Done
```

### Auto-fix scope (option 2)

Only fix clearly safe things:

- Add missing `updated:` field (set to file modification date or today)
- Add missing `type:` field (infer from file location: sessions/ -> session, topics/ -> topic, guides/ -> guide, research/reviews/ -> review, etc.)
- Add missing `tags:` field (infer from type)

**Never auto-fix:**

- Do not delete files
- Do not archive topics
- Do not rewrite content
- Do not remove wikilinks
- Do not change status values
- Do not create symlinks for `_skills/`

## Step 5 — Report

End with the [handoff](../_shared/handoff.md) block (Review: the saved report if any; Next: the highest-impact fix, e.g. `/obsidian-hot` for a stale cache). No self-check line — this skill is read-only unless auto-fix was opted into.

## Rules

- **Suggest, don't fix.** The report tells the user what's wrong. The user decides what to do. Auto-fix is opt-in and limited to safe metadata updates.
- **Read-only by default.** The entire lint runs without writing anything unless the user explicitly chooses an action. Never modify the registry.
- **Respect user content.** Manually added sections, custom frontmatter fields, personal notes — these are not "inconsistencies." Only flag missing standard fields.
- **Don't spam.** Cap each check at 10 items in the report. Large vaults shouldn't produce 200-line reports.
- **Fast for single project.** Single project lint should complete quickly. Full vault lint may take longer — that's acceptable.
- **No false urgency.** Neutral language, per [obsidian-format](../_shared/obsidian-format.md) canon. "Orphan topic" is an observation, not an emergency. The user may have a perfectly good reason for an unlinked topic.
