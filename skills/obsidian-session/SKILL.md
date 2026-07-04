---
name: obsidian-session
description: Save a daily session log to the Obsidian vault - what was done, wikilinks to topics and decisions touched, then refresh hot.md. Appends on re-run within the same day. Use at end of day, after finishing a work chunk, after commits, or before clearing context. Do not use for deep feature docs (obsidian-topic) or architectural decisions (obsidian-decision).
---

# obsidian-session

Writes the dated diary entry for today: short, scannable, linked to deeper docs. Intentionally NOT verbatim — verbatim preservation belongs to `obsidian-topic` and `obsidian-decision`.

Shared references: [config-resolution](../_shared/config-resolution.md), [obsidian-format](../_shared/obsidian-format.md), [hot-md](../_shared/hot-md.md), [handoff](../_shared/handoff.md), [self-check](../_shared/self-check.md).

## Arguments

Optional focus hint: `/obsidian-session finished TTS, started queues`.

## Step 1 — Resolve configuration

Per [config-resolution](../_shared/config-resolution.md). Not initialized -> stop: `Run /obsidian-init first.`

## Step 2 — Target file

`{base_path}/sessions/{YYYY-MM-DD}.md`.

- Exists -> READ it first; we APPEND a new block, never overwrite.
- Missing -> create from the `session.md` template (`../_shared/templates/obsidian/session.md`), substituting Templater placeholders with concrete values.

## Step 3 — Write the entry

Frontmatter (new file):

```yaml
---
type: session
date: YYYY-MM-DD
project: "{project}"
created: YYYY-MM-DD
updated: YYYY-MM-DD
tags: [session]
topics: ["[[Topic A]]"]
decisions: ["[[YYYY-MM-DD-slug]]"]
---
```

Body sections (in `language`): `# YYYY-MM-DD`, `## Focus` (1-2 sentences), `## What was done` (concrete bullets), `## Topics worked on` (wikilinks + 1 line each), `## Decisions` (wikilinks + 1 line), `## Left for later` (checkboxes, written for yourself after a 2-week break — specific).

Existing file -> update frontmatter (`updated`, merge `topics`/`decisions` without duplicates) and append:

```
-----

## Continued — {HH:MM}
### Focus / What was done / Topics worked on / Decisions / Left for later
```

Only what is new since the previous block — no repetition.

## Step 4 — Cross-link backlinks

For every topic/decision referenced: open its file (skip silently if missing), ensure its frontmatter `sessions:` includes `"[[YYYY-MM-DD]]"`, update its `updated:`. This creates the bidirectional links for graph view and Bases.

## Step 5 — Update sessions/_index.md

Prepend today's row if absent: `| {date} | [[{date}]] | {focus} |`. Update index frontmatter `updated:`.

## Step 6 — Refresh hot.md

Full rewrite per [hot-md](../_shared/hot-md.md).

## Step 7 — Report

```
Saved session: sessions/{YYYY-MM-DD}.md
Topics linked: {n} ({list})    Decisions linked: {n} ({list})
hot.md refreshed
```

Then the [handoff](../_shared/handoff.md) block and [self-check](../_shared/self-check.md) line.

## Style rules

- Brief and scannable: a diary, not a report. One-line descriptions per topic/decision.
- Concrete: file names, function names, error messages.
- Formatting per [obsidian-format](../_shared/obsidian-format.md); content in `language`.
- Empty session with nothing to record -> ask for a hint rather than writing filler.
