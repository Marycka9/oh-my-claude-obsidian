---
name: base-dashboards
description: Generate Obsidian Bases dashboards for a project - dashboards/decisions.base (ADRs grouped by status with icons), dashboards/topics.base (active/implemented/shipped topics by status and updated date), dashboards/sessions.base (recent sessions timeline) - and offer to link them from status.md. Use when the user wants dashboards, database views, "bases for the project", or a visual overview of decisions/topics/sessions. Do not use for editing note content (obsidian-topic/session/decision) or the plain-markdown status file itself (obsidian-status).
---

# base-dashboards

Creates `.base` files (Obsidian Bases — native database views) in the project's vault folder so decisions, topics, and sessions get living dashboards with zero manual upkeep. The views aggregate on the frontmatter this plugin's writing skills already emit (`type`, `status`, `created`, `updated`, `restored`).

Syntax reference (read before writing any .base file): [references/bases-syntax.md](references/bases-syntax.md). Shared references: [config-resolution](../_shared/config-resolution.md), [vault-structure](../_shared/vault-structure.md), [handoff](../_shared/handoff.md), [self-check](../_shared/self-check.md).

Requires Obsidian 1.9+ (Bases is core there). If the user reports the files render as plain YAML, that is the version to check.

## Arguments

```
/base-dashboards               (all three dashboards)
/base-dashboards decisions     (just one: decisions | topics | sessions)
```

## Step 1 — Resolve configuration

Per [config-resolution](../_shared/config-resolution.md). Not initialized -> stop: `Run /obsidian-init first.` Capture `obsidian_path` (vault-relative, e.g. `1. Work/Acme`) — the `file.inFolder(...)` filters below scope every view to this project, so the same dashboards can exist per project without cross-talk.

## Step 2 — Write the .base files

Create `{base_path}/dashboards/` if missing. For each file: exists -> show a diff and ask before replacing (the user may have customized views); missing -> write. Substitute `{obsidian_path}` everywhere.

### dashboards/decisions.base

```yaml
filters:
  and:
    - 'type == "decision"'
    - 'file.inFolder("{obsidian_path}/decisions")'

formulas:
  icon: 'if(status == "accepted", "✅", if(status == "proposed", "🟡", if(status == "rejected", "❌", if(status == "superseded", "♻️", if(status == "deprecated", "🗑️", "❔")))))'
  age_days: '(now() - file.mtime).days.round(0)'

properties:
  formula.icon:
    displayName: ""
  status:
    displayName: "Status"
  formula.age_days:
    displayName: "Days old"

views:
  - type: table
    name: "By status"
    groupBy:
      property: status
      direction: ASC
    sort:
      - property: created
        direction: DESC
    order:
      - formula.icon
      - file.name
      - created
      - formula.age_days
```

### dashboards/topics.base

```yaml
filters:
  and:
    - 'type == "topic"'
    - 'file.inFolder("{obsidian_path}/topics")'
    - not:
        - 'file.inFolder("{obsidian_path}/topics/_archive")'

formulas:
  icon: 'if(status == "active", "🔥", if(status == "implemented", "✅", if(status == "shipped", "🚀", "💤")))'
  stale_days: '(now() - file.mtime).days.round(0)'

properties:
  formula.icon:
    displayName: ""
  status:
    displayName: "Status"
  formula.stale_days:
    displayName: "Untouched (days)"

views:
  - type: table
    name: "Working set"
    filters:
      or:
        - 'status == "active"'
        - 'status == "implemented"'
        - 'status == "shipped"'
    groupBy:
      property: status
      direction: ASC
    sort:
      - property: updated
        direction: DESC
    order:
      - formula.icon
      - file.name
      - updated
      - formula.stale_days
  - type: table
    name: "All topics"
    sort:
      - property: updated
        direction: DESC
    order:
      - file.name
      - status
      - updated
```

### dashboards/sessions.base

```yaml
filters:
  and:
    - 'type == "session"'
    - 'file.inFolder("{obsidian_path}/sessions")'

formulas:
  days_ago: '(now() - file.mtime).days.round(0)'
  origin: 'if(restored, "restored", "live")'

properties:
  formula.days_ago:
    displayName: "Days ago"
  formula.origin:
    displayName: "Origin"

views:
  - type: table
    name: "Timeline"
    limit: 30
    sort:
      - property: file.name
        direction: DESC
    order:
      - file.name
      - formula.days_ago
      - topics
      - formula.origin
  - type: table
    name: "Restored history"
    filters:
      and:
        - 'restored == true'
    sort:
      - property: file.name
        direction: DESC
    order:
      - file.name
      - topics
```

(Session files are named `YYYY-MM-DD.md`, so `file.name DESC` is a reverse-chronological timeline.)

If the project's notes use non-default statuses (peek at 2-3 real decision/topic files), extend the icon formulas to cover what actually occurs instead of shipping icons for statuses the project never uses.

## Step 3 — Validate

Per the checklist in [references/bases-syntax.md](references/bases-syntax.md):

1. YAML parse every written file: `python3 -c "import yaml,sys; yaml.safe_load(open(sys.argv[1]))" <file>` (PyYAML missing -> `npx --yes js-yaml <file>`; both missing -> meticulous manual check, and say so in the report).
2. Every `formula.X` referenced in `order`/`properties`/`sort` is defined in `formulas`.
3. Filter objects have exactly one of `and`/`or`/`not`; quotes balanced; no Duration `.round()` without `.days`.

Fix failures before continuing.

## Step 4 — Offer status.md links

Ask (do not modify status.md silently): `Link the dashboards from status.md? (embed / links / skip)`

- **embed** — append a `## Dashboards` section embedding the default view of each: `![[dashboards/decisions.base]]` etc. (renders the live tables inside status.md).
- **links** — the lighter option: `[[dashboards/decisions.base|Decisions]] · [[dashboards/topics.base|Topics]] · [[dashboards/sessions.base|Sessions]]`.

Append at the end of status.md; never restructure existing sections.

## Step 5 — Report

Files written/kept, validation result, status.md linking outcome, one line of Obsidian guidance (open any `.base` in Obsidian to confirm rendering; Bases needs Obsidian 1.9+). Update the registry's `Last touched`. Do not rewrite hot.md (dashboards are structure, not recent context — per the [hot-md](../_shared/hot-md.md) writer list). Then the [handoff](../_shared/handoff.md) block and the [self-check](../_shared/self-check.md) line.

Self-check items: each `.base` parses as YAML; formulas referenced are defined; folder paths in filters match the real `obsidian_path`; status.md untouched unless the user opted in (and if they did, the section renders as intended).

## Rules

- Filters must always be scoped with `file.inFolder("{obsidian_path}/...")` — a bare `type == "session"` would leak every project's notes into the view.
- Never overwrite a customized `.base` without showing the diff and asking.
- Emoji are allowed here (status icons are the point); everything else follows [obsidian-format](../_shared/obsidian-format.md).
- `.base` files are YAML, not Markdown — no frontmatter, no wikilinks inside them.
