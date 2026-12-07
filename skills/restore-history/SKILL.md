---
name: restore-history
description: Backfill the vault from past Claude Code session transcripts - a node script pre-extracts ~/.claude/projects JSONL into a compact catalog (zero LLM tokens on raw transcripts), then sessions worth importing become retroactive sessions/YYYY-MM-DD.md entries marked restored, with topic suggestions for recurring themes. Resumable via a progress file. Use when a project has history that predates the vault, "restore history", "import past sessions", or after adopting this plugin on an ongoing repo. Do not use for logging the current session (obsidian-session) or loading context (obsidian-load).
---

# restore-history

Reconstructs the project's journal from transcripts in `~/.claude/projects/<sanitized-cwd>/*.jsonl`. Only Claude Code transcripts are supported: under Antigravity the skill works the same way (it reads the Claude Code history on disk), but Antigravity's own conversations are not imported yet — say so if the user expects them. Two-phase by design:

1. **Mechanical pre-extraction** — [scripts/preextract.mjs](scripts/preextract.mjs) (node stdlib only) parses the JSONL and emits a compact catalog. The LLM never reads raw transcripts wholesale.
2. **Judged import** — the skill reads the catalog in batches, decides which sessions deserve a note, and writes retroactive session entries.

Restored entries are historical records, deliberately thinner than live `/obsidian-session` notes: date, focus reconstructed from the first user message and title, files touched, commits. **hot.md is NOT refreshed** — backfilled history is old context and must not displace the warm cache.

Shared references: [config-resolution](../_shared/config-resolution.md), [vault-structure](../_shared/vault-structure.md), [obsidian-format](../_shared/obsidian-format.md), [handoff](../_shared/handoff.md), [self-check](../_shared/self-check.md).

## Arguments

```
/restore-history                     (all sessions for the current project's repo)
/restore-history from 2026-01-01    (date range: from/to)
/restore-history recent 20          (N most recent)
```

## Step 1 — Resolve configuration

Per [config-resolution](../_shared/config-resolution.md). Not initialized -> stop: `Run /obsidian-init first.` Needed: `base_path`, `language`, and the repo root from the registry's `Repo` column (it locates the transcript directory). Multiple repos listed -> run the extraction once per repo.

## Step 2 — Check for previous progress

Read `{base_path}/_data/.restore-progress.json` if it exists:

```json
{
  "schema": "obsidian-project-skills/restore-progress/v1",
  "scope": "<human description of the scope>",
  "startedAt": "ISO", "updatedAt": "ISO",
  "totalSessions": 0,
  "processedSessions": ["<session-id>"],
  "skippedSessions": [{"id": "<session-id>", "reason": "empty | trivial | duplicate"}],
  "writtenFiles": ["sessions/YYYY-MM-DD.md"],
  "status": "in_progress | completed"
}
```

- `in_progress` -> offer to resume (skip everything in `processedSessions`/`skippedSessions`) or start over.
- `completed` -> a re-run processes only sessions not in the file (new transcripts since last run).

## Step 3 — Pre-extract the catalog

```bash
node "${CLAUDE_PLUGIN_ROOT}/skills/restore-history/scripts/preextract.mjs" "<repo-root>" \
  --out "{base_path}/_data/session-catalog.json" [--from YYYY-MM-DD] [--to YYYY-MM-DD] [--recent N]
```

(If `CLAUDE_PLUGIN_ROOT` is unset — always the case under Antigravity — resolve the script relative to this SKILL.md's directory: `<this-skill-dir>/scripts/preextract.mjs`.)

The script derives the transcript directory by sanitizing the repo path (every non-alphanumeric char -> `-`); if that directory does not exist (the sanitization is lossy), it scans all project dirs and filters by each session's recorded `cwd`. Per session it emits: `id`, `date`, `startTime`/`endTime`, `title` (Claude Code's AI title when present), `firstUserMessage`/`lastUserMessage` (trimmed), `userMessageCount`, `assistantTurnCount`, `toolsUsed`, `filesTouched`, `commitCommands` (git commit/push/merge/... invocations), `isEmpty`. Subagent traffic and injected meta content are excluded mechanically.

Read only the summary fields first (`totalSessions`, `emptySessions`) — not the whole catalog.

## Step 4 — Propose the batch plan, get explicit confirmation

Worth-importing judgment (applied per session, from catalog data only):

- Skip `isEmpty` sessions and trivial ones (< 3 user messages AND no files touched AND no commits).
- Skip sessions already in `processedSessions`, and dates whose `sessions/YYYY-MM-DD.md` already contains that session id (check the file's `session_ids` frontmatter).
- Everything else is a candidate.

Show the plan and **wait for explicit confirmation before writing anything**:

```
Found {N} sessions ({date range}); {S} skipped (empty/trivial/already processed).
Will import {K} sessions in {B} batches of <=10, writing/appending {D} dated session files.
Sample: {3 lines: date — title/first message}
Proceed? (yes / adjust scope / catalog only)
```

"Catalog only" -> stop here; the catalog stays in `_data/` for a later run.

## Step 5 — Batch import loop (max 10 sessions per batch)

For each batch, read the relevant catalog entries (a few KB each) and write notes. Multiple sessions on one date share one file.

Target `{base_path}/sessions/{YYYY-MM-DD}.md`:

- **Missing** -> create with frontmatter:

  ```yaml
  ---
  type: session
  date: YYYY-MM-DD
  project: "{project}"
  created: YYYY-MM-DD
  updated: {today}
  restored: true
  source: claude-code-transcript
  session_ids: ["<session-id>"]
  tags: [session, restored]
  topics: []
  ---
  ```

- **Exists** (a live note, or an earlier restored one) -> APPEND, never overwrite: merge `session_ids`, add `restored: true` only if the whole file is restored content, update `updated`.

Per-session body block (in `language`; concrete over generic):

```markdown
## Restored session — {HH:MM}

**Focus:** {1-2 lines judged from title + first/last user message}

- Files touched: {top files as inline code, grouped by area; "n more" if long}
- Commits: {the git commit subjects, if any}
- {1-3 bullets of what evidently happened — only what the catalog supports; no invention}
```

Honesty rule: the catalog is metadata, not a transcript. Write only what it supports; when the focus is unclear, say `Focus unclear from metadata` rather than inventing a narrative.

After each batch: update `sessions/_index.md` (one row per new date, marked `(restored)` in the focus column) and rewrite the progress file (`status: in_progress`). This makes an interrupted run resumable at batch granularity.

## Step 6 — Suggest topics for recurring themes

While batching, track recurring themes (same feature/files across 3+ sessions). After the last batch, **suggest** — do not auto-create:

```
Recurring themes worth a topic:
  - {theme} — seen in {n} sessions ({dates}) -> /obsidian-topic "{Theme}"
```

## Step 7 — Finalize

- Progress file -> `status: completed` (keep the file — it is what makes re-runs incremental).
- Do NOT rewrite hot.md; do not touch the registry beyond `Last touched`.
- Report: sessions imported/skipped (with reasons), files written, topic suggestions. Then the [handoff](../_shared/handoff.md) block (Next: `/obsidian-topic` for a suggested theme, or `/obsidian-lint`) and the [self-check](../_shared/self-check.md) line.

Self-check items: every written file has valid frontmatter with `restored: true` and `session_ids`; appends did not clobber existing content (re-read and confirm prior sections survive); `_index.md` rows present; progress file parses and its `writtenFiles` all exist.

## Rules

- Never read raw `.jsonl` transcripts wholesale into context — the catalog is the interface. (Peeking at one specific transcript to resolve a genuine ambiguity is allowed, sparingly.)
- Never overwrite an existing session note; append only.
- No writes before the Step 4 confirmation.
- Batches of at most 10 sessions; update the progress file after every batch, not just at the end.
- Restored notes are honest metadata summaries, not fabricated diaries.
