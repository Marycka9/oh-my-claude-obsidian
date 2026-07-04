---
name: sequences
description: Add Mermaid sequence diagrams (happy path + key error paths) for critical runtime flows into a SAD's Runtime view, or into a feature topic when no SAD exists. Identifies candidate flows from the plan/SAD, proposes the list, generates after confirmation. Use when asked to "draw the flows", "sequence diagram for X", "document the runtime view", or after /design left the Runtime view as a placeholder. Do not use for static structure (C4 diagrams belong to /design) or for saving discussion notes (obsidian-topic).
---

# sequences

Draws the **runtime view**: one Mermaid `sequenceDiagram` per critical flow — happy path plus the error branches that matter — written into the SAD's Runtime view section, or into a feature topic under `## Runtime flows` when no SAD exists. Additive: existing flow blocks are never rewritten.

Shared references: [config-resolution](../_shared/config-resolution.md), [obsidian-format](../_shared/obsidian-format.md), [hot-md](../_shared/hot-md.md), [handoff](../_shared/handoff.md), [self-check](../_shared/self-check.md). Scaffold: [templates/sequence.md](templates/sequence.md).

## Arguments

```
/sequences "Payment Retries"         (feature; finds its SAD or topic)
/sequences "Payment Retries" auto    (autonomous: generate all proposed flows, review after)
```

## Step 1 — Resolve configuration

Per [config-resolution](../_shared/config-resolution.md). Not initialized -> stop: `Run /obsidian-init first.`

## Step 2 — Locate the target (soft prerequisite)

1. `topics/{Feature} — SAD.md` exists -> target its `## Runtime view` section. Read the Building block view first — it names the participants.
2. No SAD, but a feature topic (plan topic from `/task-planning` or an `obsidian-topic` doc) exists -> warn: `No SAD found — flows will go into the topic itself; consider /design "{Feature}" first.` On consent, target `## Runtime flows` in that topic (create the section at the end if absent).
3. Neither exists but the user described the feature -> offer to create a minimal feature topic (frontmatter per `../_shared/templates/obsidian/topic.md`, Context = the user's brief) and target it.
4. Nothing at all — no SAD, no topic, no plan, no description: **stop.** Sequence diagrams of an unknown system are fiction; ask for a brief or point at `/task-planning` / `/design`.

## Step 3 — Identify candidate flows

Source: the plan topic's scenarios/acceptance criteria, the SAD's Context + Building block sections, `topics/Architecture Overview.md`, and (when needed) the code repo. A flow is a candidate when the interaction **crosses a module/service boundary** — UI -> service, service -> service, service -> external system, anything through a queue/webhook/scheduled job. A call chain living inside one module is not a flow worth a diagram.

Propose the list before drawing anything: flow name + one line + the error branches it needs + sync/async. Include flows already present in the target (marked `exists — untouched`). Confirm with the user; in autonomous mode present the list and proceed unless the brief already pinned the flows.

## Step 4 — Map participants

Participant names come from the SAD's Building block view (real container/module names), else from the Architecture Overview modules. Only with no source at all, fall back to the generic vocabulary: `Client`, `UI`, `Service`, `Store`, `External`, `Queue`. Never invent a concrete component the sources do not name. A flow needing a participant the SAD never declared is drawn anyway, with a flag in the report: `flow needs {X} — not in the SAD's building blocks; reconcile via /design`.

## Step 5 — Draft each flow

From [templates/sequence.md](templates/sequence.md):

- A precondition note, verb-first semantic messages ("saves draft", not raw SQL), an `alt`/`else` block per required error branch, a postcondition note. Concrete endpoint/function names are welcome when they exist in the codebase — never invented.
- **Async flows** (webhook, queue/event step, scheduled job, third-party callback): first handler step is an idempotency check, plus a retry note (`Note over ...: retry N times with backoff`) and a dead-letter/give-up branch after exhausted retries.
- One diagram per flow under its own `### {Flow name}` heading — no mega-diagram; a cross-cutting flow gets `### Cross-cutting: {name}`.

## Step 6 — Write, validate, confirm

Per [obsidian-format](../_shared/obsidian-format.md) Diagrams — write first, prose after:

1. Write the block into the target section (ordered to match the plan's scenario order; existing blocks untouched).
2. Validate it (checklist below); fix before presenting — never confirm a broken diagram.
3. Describe it in prose: the happy path as a sentence, then *every* `alt`/`else` branch in words. Never paste raw `sequenceDiagram` source as the question.
4. Interactive: confirm per flow, apply fixes to that one block, re-validate. Autonomous: one-line summary per flow, all summaries in the report.

Validation checklist per block:

- First token is `sequenceDiagram`; every name used in a message is declared as `participant X as ...` / `actor X` (or is a bare declared alias).
- `alt`/`else`/`opt`/`loop`/`par` blocks balanced — every opener has its `end`.
- No `;` inside message or `Note` text (Mermaid treats it as a statement separator); no Unicode arrows in text; no trailing `%%` comment on a message line.
- No leftover `{placeholder}` text; balanced quotes/brackets.
- Real parse when available: `npx -y @mermaid-js/mermaid-cli -i "{target file}" -o /tmp/_mmd_check.md` — non-zero exit means a block is broken; otherwise the structural checklist stands.

## Step 7 — Coverage check

Before finishing, map every confirmed candidate flow (Step 3) to a diagram, a branch inside one, or an explicit skip agreed with the user. Nothing silently uncovered. Decisions that surfaced while drawing (sync-vs-async choice, retry strategy, idempotency key shape) are **flagged** in the report as `/obsidian-decision` candidates — this skill never writes ADRs itself.

## Step 8 — Cross-link and report

- Update the target file's frontmatter `updated:`; if a new topic was created, add its `topics/_index.md` row.
- Refresh `hot.md` per [hot-md](../_shared/hot-md.md).
- Report: flows added (names only), flags (missing participants, ADR candidates), one prose line per diagram. Then the [handoff](../_shared/handoff.md) block and [self-check](../_shared/self-check.md).

Self-check items (read the target back from disk):

- Every new `sequenceDiagram` block passes the Step 6 checklist.
- Each flow has >=1 error branch, or an explicit note why the happy path is the only path.
- Every async flow has idempotency + retry + dead-letter/give-up.
- Pre-existing blocks byte-identical; headings unique; frontmatter `updated:` bumped; hot.md refreshed, under ~500 words.

## Rules

- Additive only — editing an existing flow is a deliberate user request, never a side effect.
- Happy-path-only diagrams are the anti-pattern this skill exists to prevent; the error branches are the value.
- Prose and flow names in the project's `language`; Mermaid keywords and code-level participant names stay English.
- Diagrams live in the vault file; chat gets prose summaries only.
