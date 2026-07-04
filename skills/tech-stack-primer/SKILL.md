---
name: tech-stack-primer
description: Create or extend a persistent knowledge module for an unfamiliar technology at knowledge/tech/<tech>/ in the vault - core concepts, patterns, gotchas, glossary - grounded in how the current repo actually uses it. Use when starting work with a technology you have not used before, or to record gotchas and lessons learned. Do not use for bulk-importing documentation (knowledge-ingest) or for whole-project analysis (project-onboarding).
---

# tech-stack-primer

Builds a working mental model of a technology and persists it as a vault knowledge module for future sessions. Grounded in the current repo first, official docs second, the user's gotchas above all.

Shared references: [config-resolution](../_shared/config-resolution.md), [vault-structure](../_shared/vault-structure.md), [obsidian-format](../_shared/obsidian-format.md), [handoff](../_shared/handoff.md), [self-check](../_shared/self-check.md).

## Arguments

One or more technology names, space-separated:

```
/tech-stack-primer spark
/tech-stack-primer spark iceberg tilt
```

Each technology gets its own knowledge module at `{vault_path}/knowledge/tech/<tech>/`.

## Step 1 — Resolve configuration

Per [config-resolution](../_shared/config-resolution.md): `vault_path`, project, `base_path`, `language`. The knowledge base lives at vault level (`{vault_path}/knowledge/`), so a resolved project is needed only for Step 5 (linking) and repo grounding — if no project resolves, still build the module and skip Step 5 with a note.

## Step 2 — Check existing knowledge

For each tech in the arguments:

- Does `{vault_path}/knowledge/tech/<tech>/` already exist?
- **If yes:** offer to extend — add new gotchas, update from recent experience, refresh from new sources.

  ```
  Knowledge module "knowledge/tech/<tech>/" already exists (<N> files, last updated <date>).
    1. Extend — add new content
    2. View current — show index
    3. Skip this tech
  ```
- **If no:** create fresh.

Process each tech sequentially (the user may want to provide gotchas per tech).

## Step 3 — Gather content

For each tech, gather from these sources in priority order:

### Source 1: Current repo (highest priority)

Search the project repo (from the registry `Repo` column) for how this tech is used:
- Import statements, config files, package manifests
- Existing code patterns (how is Spark configured? how are Iceberg tables created?)
- README references, doc comments

This grounds the knowledge module in the actual project, not generic docs.

### Source 2: Official documentation

- If the user provides a URL: fetch it.
- Otherwise: web-search for `"<tech> documentation getting started"` or `"<tech> core concepts"`.
- Focus on: overview, core concepts, common patterns, known gotchas.
- Don't try to import the entire documentation — focus on the mental model.

If the user provides a docs URL, offer the deeper import path:

```
Want to import the full documentation page into dev-docs/?
  /knowledge-ingest <url> <tech>
```

### Source 3: User input (critical for gotchas)

Ask the user:

```
What gotchas have you already hit with <tech>?
What do you wish you knew when you started?
(Type "none" or "skip" if nothing yet — you can add gotchas later)
```

Gotchas from the user are the most valuable content. They go into `gotchas.md` verbatim.

## Step 4 — Structure into module

Create files at `{vault_path}/knowledge/tech/<tech>/`:

```
knowledge/tech/<tech>/
  _about.md         what this module is
  index.md          navigation, last-updated date
  core-concepts.md  mental model, key terms, "what is this thing"
  patterns.md       how this tech is typically used, common recipes
  gotchas.md        pitfalls, user's learnings, "what I wish I knew"
  glossary.md       terms with definitions
  dev-docs/         imported excerpts from official docs (optional)
```

### _about.md

```markdown
---
type: knowledge
category: tech
tech: <tech>
created: YYYY-MM-DD
updated: YYYY-MM-DD
tags:
  - knowledge
  - <tech>
---

# <Tech Name>

<1-2 sentence description: what it is, what it's for>

Source: <official docs URL or "project codebase">
```

### index.md

Navigation file with wikilinks to all sub-pages. Include the last-updated date. This is the file `obsidian-load` reads for declared knowledge deps — keep it a genuine TOC.

### core-concepts.md

The mental model. What someone needs to understand before using this tech:
- What problem does it solve?
- Key abstractions (e.g., for Spark: RDD, DataFrame, SparkSession)
- How data flows through the system
- Relationship to other technologies in the stack

Write as a learning guide, not a reference manual. Concise.

### patterns.md

Common usage patterns. How this tech is used in practice:
- Configuration patterns
- Common operations
- Integration patterns with other parts of the stack
- Code snippets from the current repo (if found in Step 3)

### gotchas.md

Pitfalls and lessons learned. A living document — append as new issues are discovered.

```markdown
## Gotchas

### <Gotcha title>
**Discovered:** YYYY-MM-DD
**Context:** <when this bit you>
**Issue:** <what went wrong>
**Solution:** <how to avoid/fix>
```

If no gotchas yet:

```markdown
## Gotchas

_No gotchas recorded yet. Add entries as you discover issues:_
_Run `/tech-stack-primer <tech>` and choose "Extend" to add new gotchas._
```

### glossary.md

Term-definition pairs. Alphabetical. Definitions of 1-2 sentences.

## Step 5 — Declare the knowledge dependency

Add the module to the `knowledge_deps` list in the frontmatter of `{base_path}/_about.md` (NOT in the code repo's CLAUDE.md — see [config-resolution](../_shared/config-resolution.md)):

```yaml
---
type: about
project: "Acme"
knowledge_deps:
  - tech/spark
  - tech/<tech>
---
```

- Field missing -> add it with the new entry. Already listed -> skip.
- Entries are paths relative to `{vault_path}/knowledge/` — `obsidian-load` Tier 3 reads `knowledge/<entry>/index.md` for each.
- Ask before modifying: `Add tech/<tech> to knowledge_deps in _about.md? (y/n)`
- Legacy: if the repo CLAUDE.md carries a `## Knowledge dependencies` section, offer to migrate its entries into `knowledge_deps` and remove the section (explicit confirmation only).

## Step 6 — Update knowledge indexes

1. If `{vault_path}/knowledge/_index.md` doesn't exist, create it.
2. If `{vault_path}/knowledge/tech/_index.md` doesn't exist, create it.
3. Add an entry for the new module to both indexes (wikilinks per [obsidian-format](../_shared/obsidian-format.md)).

## Step 7 — Report

For each tech processed:

```
Knowledge module ready: <tech>

Files:
  - knowledge/tech/<tech>/index.md
  - knowledge/tech/<tech>/core-concepts.md (<N> concepts)
  - knowledge/tech/<tech>/patterns.md (<M> patterns)
  - knowledge/tech/<tech>/gotchas.md (<K> entries)
  - knowledge/tech/<tech>/glossary.md (<L> terms)

Declared in _about.md knowledge_deps: <yes | skipped | no project resolved>

Gotchas is a living document — add entries when you hit new issues.
```

Then the [handoff](../_shared/handoff.md) block (Next: start working, or `/knowledge-ingest <docs-url> <tech>` for deeper import). Run the [self-check](../_shared/self-check.md); include: `_about.md` knowledge_deps parses as YAML, index.md links resolve, both `_index.md` files carry the module.

## Rules

- **Stack-agnostic structure.** The same file pattern for any technology — Spark, Redis, Kafka, Kubernetes.
- **Concise, not encyclopedic.** A working reference, not a textbook: what helps you work with the tech, not everything about it.
- **Link, don't duplicate.** If the official docs are excellent and accessible, link to them in `_about.md` and `dev-docs/`. Don't copy-paste manuals.
- **Gotchas are the user's perspective.** Not generic "top 10 mistakes" from blog posts — what the user specifically encountered or wants to remember.
- **Two-level knowledge path.** Always `knowledge/tech/<name>/`, never `knowledge/<name>/`. `knowledge/products/` is for own products, not external technologies.
- **Living document.** Created once, updated many times. Design for append, not overwrite.
- **Zero footprint in the code repo.** The dependency link lives in the vault `_about.md`, never in the project CLAUDE.md.
- Module content follows [obsidian-format](../_shared/obsidian-format.md); knowledge modules are written in English regardless of project `language` (they are shared across projects).
