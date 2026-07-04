---
name: epic-breakdown
description: Break down a large task (epic) into multiple self-contained story topics, each with full context, its own test plan, acceptance criteria, and explicit dependencies. Use when task-planning reveals a scope too large for a single implementation pass, or when asked to split an epic into stories. Do not use for planning a single task from scratch (task-planning) or slicing one story into PRs (delivery-planning).
---

# epic-breakdown

Splits an epic topic into 2+ story topics that can each be implemented independently. Every story is self-contained: reading only the story topic gives enough context to start implementation.

Shared references: [config-resolution](../_shared/config-resolution.md), [obsidian-format](../_shared/obsidian-format.md), [handoff](../_shared/handoff.md).

## Arguments

`$ARGUMENTS` is the epic topic name or reference: `/epic-breakdown "Media section"`, `/epic-breakdown "API Migration"`.

The epic topic must already exist in `topics/` with at least a Plan section (from `task-planning`).

## Step 1 — Load Epic

Resolve the project per [config-resolution](../_shared/config-resolution.md).

Read `{base_path}/topics/<Epic Name>.md`. Extract:

- **Plan section** — the full implementation plan
- **Iterations section** — if task-planning did an iteration breakdown, these are starting points for stories
- **Test Plan section** — tests to distribute across stories
- **Pre-mortem section** — risks to assign to relevant stories
- **Linked decisions** — from the frontmatter `decisions:` field

If the topic has no Plan section, stop: `"No plan found in topic. Run /task-planning first."`

## Step 2 — Identify Story Boundaries

### If iterations already exist in the epic

Each iteration from task-planning is a natural story candidate. For each, verify:
- Is it independently deliverable? (can it be merged and demoed on its own?)
- Does it have clear acceptance criteria? (what does "done" mean?)
- Can it be tested in isolation? (tests don't depend on later iterations)

If yes: use iterations as story starting points.
If an iteration is too large or not independent: split further.

### If no iterations exist

Identify natural split points by analyzing the plan:

- **By layer:** backend changes / frontend changes / integration layer
- **By flow:** setup & scaffolding / main flow / edge cases & error handling / monitoring & observability
- **By component:** service A changes / service B changes / shared library changes
- **By user-facing milestone:** each milestone the user can see or demo

### Present proposed breakdown

```
Proposed breakdown for: <Epic Name>

Story 1: <scope — 1 sentence>
  Size: <S/M/L>
  Delivers: <user-visible or developer-visible outcome>
  Dependencies: none

Story 2: <scope>
  Size: <S/M/L>
  Dependencies: Story 1

Story 3: <scope>
  Size: <S/M/L>
  Dependencies: Story 1 (parallel to Story 2)

Accept / Modify / Different approach?
```

Wait for user confirmation before creating topics.

## Step 3 — Generate Story Topics

For each confirmed story, create a new topic via the `obsidian-topic` skill.

### Naming convention

`<Epic Name>: S-<N> <Story Name>`

Examples:
- `Media Section: S-1 Backend Foundation`
- `Media Section: S-2 Taddy Integration`
- `API Migration: S-1 Auth Module`

### Story topic structure

Each story topic must be **self-contained** — reading only this topic should give enough context to start implementation without reading the epic. Formatting per [obsidian-format](../_shared/obsidian-format.md); content in the project's `language`.

```markdown
---
type: topic
title: "<Epic Name>: S-<N> <Story Name>"
status: planned
created: YYYY-MM-DD
updated: YYYY-MM-DD
task_type: <from epic>
tags:
  - topic
  - story
  - <epic-slug>
related:
  - "[[<Epic Name>]]"
  - "[[<other story if dependency>]]"
sessions: []
decisions: []
---

# <Epic Name>: S-<N> <Story Name>

## Context

<1-2 paragraphs making this story standalone. Include enough background that someone starting here doesn't need to read the epic. Reference the epic for full context but don't require it.>

**Epic:** [[<Epic Name>]]
**Depends on:** [[<other stories>]] (if any, or "none")

## Goal

<1 sentence: what this story delivers when done>

## Scope

### In scope
- <specific item>
- <specific item>

### Out of scope (explicit)
- <item that might seem in scope but isn't — prevents scope creep>
- <item deferred to a later story>

## Plan

<Relevant portion of the epic's plan, filtered to this story. Not a copy of the entire epic plan — only what applies here.>

## Files touched (expected)
- `<file>` — <what changes and why>
- `<file>` — <what changes>

## Test Plan

<Subset of the epic's test plan relevant to this story, plus any story-specific tests.>

### Unit
- [ ] <test>

### Integration
- [ ] <test>

### Other
- [ ] <test>

## Acceptance Criteria
- [ ] <concrete, verifiable criterion — not "works correctly" but "handles X input and returns Y">
- [ ] <criterion>
- [ ] <criterion>

## Pre-mortem Risks (from epic, filtered)
- <risk applicable to this story> — mitigation: <how>

## Open Questions
- <questions specific to this story, if any>
```

## Step 4 — Update Epic Topic

Append a `## Stories` section to the epic topic via the `obsidian-topic` skill (append mode):

```markdown
## Stories

This epic is broken down into <N> stories:

| # | Story | Size | Status | Dependencies |
|---|---|---|---|---|
| S-1 | [[<Epic>: S-1 <Name>]] | <size> | planned | none |
| S-2 | [[<Epic>: S-2 <Name>]] | <size> | planned | S-1 |
| S-3 | [[<Epic>: S-3 <Name>]] | <size> | planned | S-1 (parallel to S-2) |

Dependency chain: S-1 -> S-2, S-3 (parallel) -> S-4

See individual story topics for implementation details.
```

Epic status remains `active` until all stories are shipped.

Also update the epic's frontmatter `related:` to include all story wikilinks.

## Step 5 — Report

```
Epic broken down: <Epic Name>

Stories created: <N>
  [[<Epic>: S-1 <Name>]] (<size>)
  [[<Epic>: S-2 <Name>]] (<size>)
  [[<Epic>: S-3 <Name>]] (<size>)

Dependency order: <chain summary>
```

Then the [handoff](../_shared/handoff.md) block. Typical "Next": `/task-planning "<Epic>: S-1 <Name>"` to refine Story 1 (if more planning is needed), `/delivery-planning "<Epic>: S-1 <Name>"` to plan its PRs, or start implementing Story 1 directly (plan already included).

## Rules

- **Each story is self-contained.** Reading only the story topic gives enough context to implement. This is the most important property.
- **Internal IDs stay in the vault.** Story IDs (S-1, S-2) and vault task IDs (T-001) are vault-internal bookkeeping. They must NEVER appear in commit messages, PR titles, PR descriptions, or code comments. PR artifacts reference the client's tracker IDs only (Jira, ClickUp, etc. — per the project's `tracker_format` in `_about.md`), or nothing if no tracker is configured.
- **Acceptance criteria are concrete.** Not "feature works correctly" but "parsing handles these 5 edge cases and returns a specific error for malformed input." Each criterion must be verifiable.
- **Dependencies are explicit.** If S-2 needs S-1 merged first, say so. Don't leave it implicit.
- **Out-of-scope section is mandatory.** Every story must say what it does NOT include. This prevents scope creep at the story level.
- **Use the `obsidian-topic` skill for writes.** Create a new topic per story, append the summary to the epic. Don't write vault files directly.
- **Don't duplicate excessively from the epic.** Link where appropriate (`See [[<Epic>]] for full context`), duplicate where self-containment demands it (the Plan section should be filtered, not copy-pasted in full).
- **Confirm before creating.** Show the proposed breakdown and get user confirmation. The user may want to merge or split differently.
- **No time estimates.** Size is S/M/L/XL, not days or hours.
