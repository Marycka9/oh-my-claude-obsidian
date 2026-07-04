---
name: obsidian-status
description: Update or create the project status.md - the high-level dashboard of current focus, features, blockers, priority TODO, and recent sessions - then refresh hot.md and touch the master index. Use when the project state shifted (feature shipped, new blocker, focus change), periodically to keep the dashboard fresh, or when asked to "update status". Do not use for deep feature detail (obsidian-topic), decisions (obsidian-decision), or daily logs (obsidian-session).
---

# obsidian-status

Keeps `status.md` fresh — the one file that answers "where is this project right now?" at a glance.

It is high-level. Detail belongs in `obsidian-topic`, decisions in `obsidian-decision`, daily work in `obsidian-session`. Status is the dashboard.

If the arguments contain additional context (e.g., `/obsidian-status added TTS worker`), use it as a focus hint for what changed.

Shared references: [config-resolution](../_shared/config-resolution.md), [obsidian-format](../_shared/obsidian-format.md), [hot-md](../_shared/hot-md.md), [handoff](../_shared/handoff.md), [self-check](../_shared/self-check.md).

## Step 1 — Resolve configuration

Per [config-resolution](../_shared/config-resolution.md). Not initialized -> stop: `Run /obsidian-init first.` Never read or write the code repo's CLAUDE.md.

Status file: `{base_path}/status.md`.

## Step 2 — Read existing status (if any)

If `status.md` exists, read it fully. We will UPDATE in place — preserve existing structure, merge new info, never discard rows the user might have added manually.

If `status.md` does not exist, render a fresh one from `../_shared/templates/obsidian/status.md`, substituting Templater placeholders with concrete values.

## Step 3 — Gather signal

To populate or update status, scan recent activity:

1. List the last 5 session files in `{base_path}/sessions/` (sorted by date desc). Read their frontmatter and "Focus" / "What was done" sections.
2. List active topics in `{base_path}/topics/` (frontmatter `status: active`). Read their latest history entry.
3. List recent decisions in `{base_path}/decisions/` (last 30 days). Read frontmatter.
4. Read the existing `status.md` (if present) to preserve manually-added context.

This signal feeds the update.

## Step 4 — Update status.md

Write/update with this structure (in `language`):

```markdown
---
type: status
project: "{Project name}"
created: {existing or today}
updated: YYYY-MM-DD
tags:
  - status
---

# {Project} — Status

**Last updated:** YYYY-MM-DD

## Current focus
{1-3 sentences. What is being worked on RIGHT NOW. If the arguments gave a hint, use it.}

## Features

| Feature | Status | Notes |
|---|---|---|
| {Feature A} | done | {short note} |
| {Feature B} | in-progress | {short note, link to [[topic]] if relevant} |
| {Feature C} | planned | {short note} |
| {Feature D} | blocked | {what blocks, link to [[decision]] if relevant} |

## Blockers
- {Concrete blocker, with link to topic/decision/external}

## TODO (priority)
- [ ] {Highest priority item, with context}
- [ ] {Next}
- [ ] ...

## Recent sessions
- [[YYYY-MM-DD]] — {short summary of what was done}
- [[YYYY-MM-DD]] — ...
- [[YYYY-MM-DD]] — ...
```

### Update rules

- **Features table** — PRESERVE all existing rows. Only update Status and Notes columns based on new signal. If a feature has shipped, change its row to `done`. Add new rows at the bottom for newly-introduced features.
- **TODO** — keep existing checkboxes. Mark as `[x]` if completed (signal from sessions). Add new items at the appropriate priority position. Cap at 10 items: if longer, prune the lowest-priority done items.
- **Recent sessions** — overwrite this section. Show the 5 most recent session files (date desc). Each line is a wikilink to the session + a short summary pulled from its Focus.
- **Current focus** — overwrite based on the most recent session's Focus and any active topics.
- **Blockers** — sync from active topics with status `blocked` and from sessions that mention blockers.

### What NOT to overwrite

- Do not delete manually-added sections (the user might have added e.g., `## Stakeholders` or `## Links`).
- Do not delete TODO items the user wrote unless they are clearly done.
- Do not change the `created` date.

## Step 5 — Refresh hot.md

Full rewrite per [hot-md](../_shared/hot-md.md). Specific to this skill:

- `## Last updated` -> `{HH:MM}. Status updated. Focus: {current focus, 1 line}`
- `## Key recent facts` -> top 2-3 items from updated status (current focus + 1-2 highest-priority TODOs)
- `## Active threads` -> mirror "in-progress" features from status
- `## Open questions` -> mirror "blocked" features

## Step 6 — Update master index

Update `{vault_path}/_Claude_Projects.md` (the registry, per [config-resolution](../_shared/config-resolution.md) Step 2):

- Find the row for this project (by `obsidian_path`).
- Update the `Last touched` column to today.

If the row is missing, do NOT auto-add (init handles that). Just log a warning: "Project not in master index. Run `/obsidian-init` to register."

## Step 7 — Report

```
Updated status: {base_path}/status.md
  Current focus: {one line}
  Features: {X done, Y in-progress, Z planned, W blocked}
  TODOs: {N} ({M} new, {K} completed)
  Recent sessions: {count} listed

hot.md refreshed
Master index touched
```

Then the [handoff](../_shared/handoff.md) block and [self-check](../_shared/self-check.md) line.

## Style rules

- High-level. No deep detail (that goes in topics/decisions).
- Formatting per [obsidian-format](../_shared/obsidian-format.md); content in `language`, frontmatter field names in English.
- Wikilinks for cross-references: `[[YYYY-MM-DD]]`, `[[Topic Name]]`, `[[YYYY-MM-DD-decision-slug]]`.
- Status values stay English: `done`, `in-progress`, `planned`, `blocked`.
- TODO items written so future-you understands them after a 2-week break: include context, file names, what specifically.
