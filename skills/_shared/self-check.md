# Structural Self-Check

Before reporting completion, a writing skill re-reads its own output **from disk** (not from memory of what it intended to write) and verifies it against the skill's named checklist. This catches truncated writes, missed frontmatter fields, and broken links at the moment they are cheapest to fix.

## Procedure

1. Read back every file the skill created or modified.
2. Walk the skill's checklist (each skill defines its own; typical items below).
3. Fix any failure immediately, then re-check.
4. Report one line in the handoff: `Self-check: {N}/{M} pass`.

## Typical checklist items

- Frontmatter parses as YAML and contains the required fields for its `type`.
- Every `[[wikilink]]` written points at a file that exists (or is an intentional forward reference — say so).
- Backlinks were added on both sides (session <-> topic, topic <-> decision).
- `_index.md` of the touched folder has the new row.
- `hot.md` was rewritten and is under ~500 words.
- Formatting canon respected: pipe tables, no HTML, ASCII arrows (see `obsidian-format.md`).
- Mermaid blocks parse (balanced quotes, no stray angle brackets in labels).

## Heavy verifiers replace the self-check

Skills that already end with a dedicated verification phase (`code-review` phase 3, `task-verification`, `plan-critic`) do not additionally run this checklist — the verifier IS the self-check. Everything else runs it.
