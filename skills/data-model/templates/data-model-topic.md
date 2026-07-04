---
type: topic
status: active
project: "{Project}"
created: {YYYY-MM-DD}
updated: {YYYY-MM-DD}
tags:
  - topic
  - data-model
  - data
related: "[[{Feature}]]"
sessions: []
decisions: []
---

# {Feature} — Data Model

%%Source: plan topic / SAD / interview — state which. Body in the project's language; SQL and identifiers stay English.%%

## Context

{2-4 lines: what the feature persists and why, link to the plan/SAD topic that drove the design.}

## ER diagram

```mermaid
erDiagram
    PARENT ||--o{ ENTITY : has
    ENTITY {
        uuid id PK
        varchar name
        timestamptz created_at
    }
```

## Conventions

{Detected from the repo (read-only scan): migration tool + naming, PK strategy, audit columns, delete strategy, constraint usage. Flag any deliberate divergence. Greenfield -> record the user-confirmed choices.}

## Entities

%%One subsection per entity, grouped by aggregate root. Types in the target DB's vocabulary.%%

### `entity_name`

| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | {per repo convention} | PK | |
| `name` | VARCHAR(N) | NOT NULL | N bound from a validation limit |
| `parent_id` | {fk type} | NOT NULL, FK -> `parent(id)` | indexed below |

**Aggregate root:** {which entity owns this one, or "root"}.
**Constraints:** {UNIQUE / CHECK / defaults — matching repo conventions}.

## Indexes

%%One row per index, each justified by a concrete query. No "just in case" indexes.%%

| Index | Columns | Query it serves |
|---|---|---|
| `idx_entity_parent` | `parent_id` | {the query/flow that needs it} |

## Migration drafts

Staged under `_scripts/migrations/{feature-slug}/` — drafts only; promoted into the repo's migrations tree during implementation (real sequence number assigned then).

| Pair | What it does | Notes |
|---|---|---|
| `01_create_entity` | | reversible |

## Open questions

- [ ] {TBDs, unconfirmed choices}

## History

- {YYYY-MM-DD} — initial model ({source: plan / SAD / interview}).
