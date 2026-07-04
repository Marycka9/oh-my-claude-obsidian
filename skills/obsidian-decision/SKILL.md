---
name: obsidian-decision
description: Record an architectural decision as a MADR-structured ADR with verbatim preservation of the full CLI discussion, gated by a blast-radius worthiness check - small decisions become lightweight notes inside the relevant topic instead. Use after choosing X over Y (library, architecture, storage shape, contract), after rejecting an approach worth remembering, or when asked to "save decision" / "record ADR". Do not use for feature progress docs (obsidian-topic) or daily logs (obsidian-session).
---

# obsidian-decision

Records a single architectural decision: why we chose X over Y, what we tried, what we ruled out, and what changes downstream. Designed for full preservation: if the discussion was long, the file is long.

Shared references: [config-resolution](../_shared/config-resolution.md), [obsidian-format](../_shared/obsidian-format.md), [hot-md](../_shared/hot-md.md), [handoff](../_shared/handoff.md), [self-check](../_shared/self-check.md).

## Verbatim preservation rule

- KEEP the user's exact wording where it captures intent
- KEEP specific names, versions, flags, library names, numbers
- KEEP the reasoning chain — "we considered X but rejected because Y"
- KEEP rejected alternatives with the rationale for rejection
- KEEP side discussions that fed into the decision
- DO NOT collapse 5 reasons into 2
- DO NOT abstract specifics into generalities
- DO NOT skip nuance because it feels redundant

If the discussion in CLI was 2000 words, the ADR file can be 2000 words. The MADR structure below adds structure AROUND the verbatim content — it never compresses it.

## Files vs code rule

- INCLUDE: file paths that were changed, with one-line description per file
- INCLUDE: short snippets (<=10 lines) ONLY when the snippet itself is the artifact of the decision (e.g., a config block we are committing to)
- DO NOT INCLUDE: full file content, large diffs
- For full code: write `(see git: <commit-hash or file path>)`

## Step 1 — Resolve configuration

Per [config-resolution](../_shared/config-resolution.md). Not initialized -> stop: `Run /obsidian-init first.` Never read or write the code repo's CLAUDE.md.

## Step 2 — Blast-radius worthiness gate

Not every decision deserves a full ADR. Before writing, score the decision against three criteria:

1. **Irreversible** — if we picked a different option three months from now, would the rework take >= 3 days? Fires for storage shape, sync vs async coupling, ID strategy, auth model, partition keys. Does NOT fire for an equivalent library swap, a config value, or naming.
2. **Multi-module contract** — does this decision change a contract seen by >= 2 modules/services? Fires for event schemas, shared error-code namespaces, pagination conventions, migrations other modules read. Does NOT fire for an internal function name or a private method signature.
3. **Legitimate alternatives existed** — will a reader six months from now ask "why not X?" where X is a real, non-strawman alternative? Excludes decisions where the alternative is obviously worse or ruled out by an existing constraint.

Verdict:

- **2 of 3 or more -> full ADR** (continue to Step 3).
- **Fewer than 2 ->** tell the user which criteria fired and offer to record a **lightweight decision note** inside the relevant topic instead:

  ```
  This decision scores {N}/3 on the blast-radius gate ({criteria that fired}).
  1. Record as a lightweight decision note inside [[{Topic Name}]] (recommended)
  2. Full ADR anyway
  ```

  The user can always override and get a full ADR. If they choose the lightweight note, go to Step 4b.

## Step 3 — Determine title and slug (full ADR path)

The title names the DECISION, not the problem — decision-form, ideally imperative:

- Good: "Use a sliding-window counter for rate limiting", "Priority TTS Queue"
- Bad: "Rate limiting strategy", "TTS discussion"

If the user's argument names the problem, propose a decision-form rewording (keep their wording if they insist).

If no argument, ask: "What is the decision called? (short title that names the choice, e.g., 'Priority TTS Queue')"

Slug for filename: lowercase, replace spaces and special chars with hyphens, strip non-ASCII.

- "Priority TTS Queue" -> `priority-tts-queue`
- "Gemini Flash vs Neural2" -> `gemini-flash-vs-neural2`

Filename: `{YYYY-MM-DD}-{slug}.md`. Path: `{base_path}/decisions/{YYYY-MM-DD}-{slug}.md`.

### Check for duplicates

Before creating, glob `{base_path}/decisions/*-{slug}.md`:

- Same slug, today's date -> READ it. Ask: "ADR for today already exists. Update it (replace) or append a continuation block?"
- Same slug, different date -> ask:

  ```
  Older ADR `{filename}` exists with same title. Three options:
  1. Create new (today's date prefix; mark the old one status: superseded with superseded_by link)
  2. Update the existing one (status change, new info)
  3. Cancel
  ```

  Default suggestion: option 1 if substantive new decision, option 2 if just updating status. If option 1 is chosen, update the old ADR's frontmatter: `status: superseded`, `superseded_by: "[[YYYY-MM-DD-slug]]"`.

## Step 4a — Create the decision file (full ADR)

Structure below is authoritative (it supersedes the older `../_shared/templates/obsidian/decision.md` body). Frontmatter:

```yaml
---
type: decision
title: "{Title}"
status: proposed | accepted | rejected | superseded
superseded_by: ""            # wikilink "[[YYYY-MM-DD-slug]]" when status: superseded, else empty
date: YYYY-MM-DD
created: YYYY-MM-DD
updated: YYYY-MM-DD
tags:
  - decision
related: ["[[Topic Name]]"]
sessions: ["[[YYYY-MM-DD]]"]
---
```

Status lifecycle (English values, for query consistency):

- `proposed` — discussed but not yet committed to (rare from a live CLI session; usually the decision was made synchronously)
- `accepted` — decided (whether or not code is written yet; implementation progress lives in topics and status.md)
- `rejected` — considered and discarded (still worth recording)
- `superseded` — replaced by a later ADR; `superseded_by` MUST carry the wikilink

Body sections (in `language`):

```markdown
# {Title}

**Date:** YYYY-MM-DD
**Status:** {status}{ — superseded by [[YYYY-MM-DD-slug]] if applicable}

## Context
{Verbatim from CLI: what problem we were solving. The situation, the constraints, what triggered the need to decide. Multiple paragraphs OK.}

## Decision drivers
{Bullets — the constraints and quality goals that pushed the choice: latency targets, cost limits, existing stack capabilities, team familiarity, client requirements. Pull from the actual discussion — do not invent drivers.}
- {driver}
- {driver}

## Options considered

| Option | Pros | Cons |
|---|---|---|
| {Option A name} | {pros, verbatim} | {cons, verbatim} |
| {Option B name} | ... | ... |
| {Option C name} | ... | ... |

For each option also include below the table any nuance from CLI that does not fit the cells:

**Option A — extra notes:**
{anything important that the table cell could not hold}

## Decision
{What we chose. Concrete: the exact name, version, flag, configuration. One short paragraph, citing the decision drivers it satisfies.}

## Why
{Verbatim reasoning from CLI. Multiple paragraphs allowed. List every reason that came up — cost, speed, simplicity, prior experience with the tool, team familiarity, integration with existing code. Do not collapse.}

## Consequences

**Positive**
- {what becomes easier downstream, which driver is satisfied}

**Negative**
- {what becomes harder, costs, complexity taken on}

**Neutral**
- {facts without valence — e.g. "switching to option B later is possible but needs a data backfill"}

{An honest consequence log fills Negative and Neutral too, not only Positive.}

## Files touched
- `path/to/file.ext` — what changed (one line, no code)
- `path/to/other.ext` — what changed

## Discussion
{If there were nuances worth preserving — full text 1:1 from CLI. Alternatives considered and rejected with reasoning. Side threads. Quotes from the user or model that captured the intent. If the discussion was straightforward and the above sections cover it fully, this section can be omitted.}
```

If no files have been touched yet, write under Files touched: `> Files: none yet (implementation not started)`.

Then continue with Step 5.

## Step 4b — Lightweight decision note (below the gate)

No new file in `decisions/`. Instead, append to the relevant topic's `## History` (per the `obsidian-topic` append rules — dated sub-section at the bottom, existing entries immutable):

```markdown
### YYYY-MM-DD — Decision: {title}

**Chosen:** {what, concrete — name, version, flag}
**Over:** {rejected alternative(s) + one-line reason each}
**Why:** {the reasoning, verbatim-preserving key wording — a few lines, not a compressed summary}
**Consequences:** {1-3 bullets}
```

Update the topic's frontmatter (`updated`, `sessions`). No `decisions/_index.md` row. Then skip to Step 6 (hot.md still gets refreshed, referencing the topic).

## Step 5 — Cross-link (full ADR path)

1. **sessions/{today}.md** — if it exists, ensure its frontmatter `decisions:` includes `"[[YYYY-MM-DD-slug]]"`. If today's session does not exist, that is fine — `obsidian-session` will pick it up.
2. **Related topics** — for each topic in `related:`, open it and ensure its `decisions:` frontmatter lists this ADR. Update its `updated:` field.
3. **decisions/_index.md** — prepend a row at the top of the items table:

   ```
   | YYYY-MM-DD | [[{YYYY-MM-DD-slug}]] | {status} |
   ```

4. **Superseded ADR** (if any) — verify its `status: superseded` + `superseded_by` wikilink were written, and update its row in `decisions/_index.md`.

## Step 6 — Refresh hot.md

Full rewrite per [hot-md](../_shared/hot-md.md). Specific to this skill:

- `## Last updated` -> `{HH:MM}. Decision recorded: [[YYYY-MM-DD-slug]] — {one-line summary}` (lightweight path: `Decision noted in [[Topic Name]]: {title}`)
- `## Key recent facts` -> add a line about the decision (it is significant by definition)
- `## Recent changes` -> add `Created: [[YYYY-MM-DD-slug]]` (lightweight path: `Updated: [[Topic Name]]`)
- `## Active threads` and `## Open questions` -> keep; update only if this decision resolves something

## Step 7 — Report

```
Saved decision: {base_path}/decisions/{YYYY-MM-DD-slug}.md   (or: noted in topics/{Topic Name}.md)
  Title: {title}
  Blast radius: {N}/3 ({criteria}) -> {full ADR | lightweight note}
  Status: {status}
  Length: {N} lines

Cross-links added to: {list of files}
hot.md refreshed
decisions/_index.md updated
```

Then the [handoff](../_shared/handoff.md) block and [self-check](../_shared/self-check.md) line.

## Style rules

- Verbatim — full preservation. Length is fine. MADR sections organize the content; they never replace it.
- Titles are decision-form: name the choice made, not the problem space.
- Formatting per [obsidian-format](../_shared/obsidian-format.md); content in `language`, frontmatter field names and status values in English.
- File paths as inline code; wikilinks for all cross-references.
