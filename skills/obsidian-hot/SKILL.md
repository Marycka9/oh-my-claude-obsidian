---
name: obsidian-hot
description: Manually refresh the project's hot.md - the ~500 word recent-context cache that future sessions read first - by synthesizing recent sessions, active topics, decisions, and status. Use when auto-update missed something, when returning after a long pause, or to manually curate what is "hot" before context-heavy work. Do not use for routine saves - obsidian-session/topic/decision/status refresh hot.md automatically.
---

# obsidian-hot

`hot.md` is a CACHE, not a journal. It exists so a brand-new Claude session (or you, after a 2-week break) can get the project's recent state in one cheap file read.

It is auto-updated after every `obsidian-session`, `obsidian-topic`, `obsidian-decision`, and `obsidian-status`. Use this skill only when:

- Auto-update missed something
- You want to manually curate what is "hot" right now
- You opened the project after a long pause and want a fresh snapshot before working

Shared references: [config-resolution](../_shared/config-resolution.md), [hot-md](../_shared/hot-md.md), [obsidian-format](../_shared/obsidian-format.md), [handoff](../_shared/handoff.md), [self-check](../_shared/self-check.md).

## Step 1 — Resolve configuration

Per [config-resolution](../_shared/config-resolution.md). Not initialized -> stop: `Run /obsidian-init first.` Never read or write the code repo's CLAUDE.md.

Hot file: `{base_path}/hot.md`.

## Step 2 — Gather signal

Read in this order:

1. **Last 3 sessions** in `{base_path}/sessions/` (date desc). Read frontmatter and Focus + Left for later sections.
2. **Active topics** in `{base_path}/topics/` (frontmatter `status: active`). Read the latest history entry of each.
3. **Last 5 decisions** in `{base_path}/decisions/` (date desc). Read frontmatter and Decision section.
4. **Current status** at `{base_path}/status.md`. Read Current focus, Blockers, top 3 TODOs.

If the arguments contain a hint (e.g., `/obsidian-hot focus on TTS work`), prioritize that thread when synthesizing.

## Step 3 — Write hot.md

Full rewrite per the contract and format in [hot-md](../_shared/hot-md.md): overwrite completely, never append, ~500 words maximum.

Sizing rules on top of the shared spec:

- Aim for 300-500 words total
- Maximum 3 items per bullet section
- Each bullet is one line, not a paragraph
- If you have more than 3 candidates per section, pick the most recent + most important

## Step 4 — Report

```
Refreshed hot.md
  Source signal: {N} sessions, {M} active topics, {K} recent decisions, status.md
  Length: {word count} words
  Active threads: {count}
  Open questions: {count}
```

Then the [handoff](../_shared/handoff.md) block and [self-check](../_shared/self-check.md) line.

## Style rules

- Cache, not journal. Overwrite every time.
- Formatting per [obsidian-format](../_shared/obsidian-format.md); content in `language`.
- Wikilinks for every reference.
- Be specific in "Active threads" — not "working on backend" but "[[TTS Migration]] — waiting on Gemini API quota raise".
- Open questions should be ACTIONABLE: not "what about caching?" but "decide whether to cache TTS output by user_id or by text_hash (see [[TTS Migration]])".
