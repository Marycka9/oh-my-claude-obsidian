---
name: obsidian-topic
description: Save a deep, verbatim topic document for a feature, plan, or ongoing effort - a living doc that grows with dated History entries, cross-linked to sessions and decisions, ending with a hot.md refresh. Use when significant progress was made on a feature, after a planning or design discussion worth preserving in full, or when asked to "save topic". Do not use for daily logs (obsidian-session), single architectural choices (obsidian-decision), or how-to instructions (guides/).
---

# obsidian-topic

Writes the **detailed deep document** for a feature or effort. It is the opposite of `obsidian-session`:

| | `/obsidian-session` | `/obsidian-topic` |
|---|---|---|
| Filename | by date | by topic name |
| Length | brief overview | full verbatim |
| Sections | bullets and links | plan, history, files touched, results |
| When | end of session | when significant progress on a feature |

A typical session creates 1 session file + appends to 2-5 topic files.

Shared references: [config-resolution](../_shared/config-resolution.md), [vault-structure](../_shared/vault-structure.md), [obsidian-format](../_shared/obsidian-format.md), [hot-md](../_shared/hot-md.md), [handoff](../_shared/handoff.md), [self-check](../_shared/self-check.md).

## Verbatim preservation rule

Topics preserve the CLI discussion 1:1 without simplification. This is the whole point.

- KEEP user's wording, specific numbers, version flags, library names, tool names
- KEEP "why this and not that" reasoning even if it seems obvious now
- KEEP rejected alternatives and the reason for rejection
- KEEP side discussions that informed the decision
- DO NOT collapse 5 bullets into 2
- DO NOT replace "JSONB column on users.preferences with GIN index" with "indexed field on users"
- DO NOT skip nuance because it feels redundant — future-you will need it

If the discussion was 3000 words, the topic file can be 3000 words. Length is not a problem; lost context is.

## Files vs code rule

- INCLUDE: names of files that were changed, with one-line description per file
- INCLUDE: short snippets (<=10 lines) only when the snippet itself is the point of discussion
- DO NOT INCLUDE: full file content, large diffs, generated code
- For full code: write `(see git history of <file>)` or `(see commit <hash>)` if known

## Step 1 — Resolve configuration

Per [config-resolution](../_shared/config-resolution.md). Not initialized -> stop: `Run /obsidian-init first.` Never read or write the code repo's CLAUDE.md.

## Step 2 — Determine the topic name and file

Topic name comes from the arguments:

- `/obsidian-topic TTS Migration` -> `topics/TTS Migration.md`
- `/obsidian-topic Auth refactor v2` -> `topics/Auth refactor v2.md`

If no argument, ask: "What is the topic? (short descriptive name, will become the filename)"

Filename: keep the human-readable name as-is (Title Case with spaces). Obsidian wikilinks work cleanly with spaces.

Path: `{base_path}/topics/{Topic Name}.md`.

## Step 3 — Decide append vs new

1. If the file does NOT exist -> create new (Step 4a).
2. If the file EXISTS -> read it, count lines, decide append vs split:
   - < 500 lines -> APPEND (Step 4b).
   - >= 500 lines -> ask the user:

     ```
     {Topic Name}.md is {N} lines. Three options:
     1. Append (file grows)
     2. Archive current -> start fresh: move to topics/_archive/{name}.md, create new {name}.md
     3. New file with link: create topics/{name} v2.md, link back to original
     ```

     Default suggestion depends on context:
     - Same scope (continuation, bugfix on same feature) -> option 1 or 2
     - Different scope (next major version, replacement design) -> option 3

If the user passed a hint after the name (like `/obsidian-topic TTS Migration -- new architecture`), suggest option 3.

## Step 4a — Create new topic file

Render from `../_shared/templates/obsidian/topic.md`, substituting Templater placeholders with concrete values. Frontmatter:

```yaml
---
type: topic
title: "{Topic Name}"
status: active
created: YYYY-MM-DD
updated: YYYY-MM-DD
tags:
  - topic
related: []
sessions: ["[[YYYY-MM-DD]]"]
decisions: []
---
```

Body sections (in `language`):

```markdown
# {Topic Name}

## Context
{Verbatim from CLI: what problem prompted this topic. Do not summarize.}

## Plan
{Verbatim plan as discussed. Use checkboxes for actionable items.}
- [ ] Step 1
- [ ] Step 2

## History

### YYYY-MM-DD — {Stage name, e.g. "Initial plan", "Implementation", "Bugfix"}

{Verbatim discussion from this session.}

**Files touched:**
- `path/to/file.ext` — what changed (one line)

**Result:**
{What worked, what did not, what is still open}
```

If the source CLI discussion has multiple distinct phases in one session (e.g., planned, then implemented, then debugged), you may use multiple `### date — phase` sub-sections.

## Step 4b — Append to existing topic file

1. Read the existing file fully.
2. Update frontmatter:
   - `updated` -> today
   - `sessions` -> add `"[[YYYY-MM-DD]]"` if not present
   - If the user mentioned a status change in the arguments or chat, update `status` (active -> shipped, etc.)
3. Find the `## History` section. Append a new dated sub-section AT THE BOTTOM of History (chronological order, oldest first):

   ```markdown

   ### YYYY-MM-DD — {Stage name}

   {Verbatim discussion from this session.}

   **Files touched:**
   - `path/to/file.ext` — what changed

   **Result:**
   {outcome}
   ```

4. If the existing file lacks a `## History` section (was hand-written without it), DO NOT restructure. Add one at the bottom:

   ```
   ## History

   ### YYYY-MM-DD — {Stage}
   ...
   ```

5. Do not edit existing history entries. They are immutable.

## Step 5 — Cross-link

Update related notes to maintain bidirectional links:

1. **sessions/{today}.md** — if it exists, ensure its frontmatter `topics:` includes `"[[{Topic Name}]]"`. If today's session does not exist yet, that is fine — `obsidian-session` will pick it up.
2. **topics/_index.md** — if the topic is new, prepend a row at the top of the items table:

   ```
   | YYYY-MM-DD | [[{Topic Name}]] | {status} |
   ```

   If the topic exists, update its row's date and status if they changed.
3. **decisions** — if any decision wikilinks were mentioned in this work, ensure those decisions list this topic in their `related:` frontmatter.

## Step 6 — Refresh hot.md

Full rewrite per [hot-md](../_shared/hot-md.md). Specific to this skill:

- `## Last updated` -> `{HH:MM}. Worked on [[{Topic Name}]]: {one-line summary}`
- `## Active threads` -> ensure this topic is listed if status is `active`
- `## Open questions` -> pull any unresolved items from this topic's latest history entry

## Step 7 — Report

```
Saved topic: {base_path}/topics/{Topic Name}.md
  Action: created | appended (file is now {N} lines)
  Status: {status}
  Sessions linked: {count}

Updated:
  topics/_index.md
  hot.md
  {if applicable: linked back to today's session}
```

Then the [handoff](../_shared/handoff.md) block and [self-check](../_shared/self-check.md) line.

## Style rules

- Verbatim, full detail. Length is fine. Lost context is not.
- Formatting per [obsidian-format](../_shared/obsidian-format.md); content in `language`, frontmatter field names in English.
- File paths as inline code: `` `src/api/handlers.py` ``.
- Each `### YYYY-MM-DD — Stage` sub-section must have a date in the heading. This is what enables Bases queries by date later.
