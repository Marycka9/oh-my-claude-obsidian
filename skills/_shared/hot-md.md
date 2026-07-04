# hot.md Specification

`{base_path}/hot.md` is the project's warm-context cache: the first file read at session start, the last file refreshed by every writing skill. One spec, one format — every skill that touches hot.md follows this file.

## Contract

- **It is a cache: overwrite, never append.** Full rewrite on every update.
- **~500 words maximum.** If content does not fit, drop the oldest "Recent changes" entries first.
- Rewritten by: `obsidian-session`, `obsidian-status`, `obsidian-topic`, `obsidian-decision`, `obsidian-hot` (manual refresh), `obsidian-init` (initial stub).
- Read (never written) by: `obsidian-load` and any skill needing quick orientation.

## Format

```markdown
---
type: hot
project: "{project name}"
updated: YYYY-MM-DD HH:MM
tags:
  - hot
---

# Recent Context

## Last updated
{YYYY-MM-DD HH:MM}. {What triggered the update, 1 sentence.}

## Key recent facts
- {Most important takeaway}
- {Second}
- {Third — optional}

## Recent changes
- Created: {new files, as wikilinks}
- Updated: {modified files, as wikilinks}

## Active threads
- {[[Topic Name]] — current state, 1 line}

## Open questions
- {Unresolved items — pulled from recent sessions' "Left for later"}
```

## Content rules

- Active threads come from topics with `status: active` that were touched recently; state is one line each.
- Open questions are pulled from the "Left for later" sections of the last 2-3 sessions; drop items that were completed since.
- Concrete over generic: file names, feature names, error messages — not "worked on improvements".
- Write in the project's `language`.
