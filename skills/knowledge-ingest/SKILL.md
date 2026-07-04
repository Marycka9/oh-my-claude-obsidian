---
name: knowledge-ingest
description: Import external documentation (URL, folder, PDF, or text file) into a structured knowledge module under knowledge/tech/ or knowledge/products/ in the vault - verbatim dev-docs excerpts plus distilled core concepts, patterns, and glossary. Use when onboarding to a technology or product that has existing docs worth importing. Do not use for building a mental model from scratch without a doc source (tech-stack-primer) or for project notes (obsidian-topic).
---

# knowledge-ingest

Imports a documentation source into the two-level knowledge architecture: distilled files for the mental model, `dev-docs/` for verbatim preservation.

Shared references: [config-resolution](../_shared/config-resolution.md), [vault-structure](../_shared/vault-structure.md), [obsidian-format](../_shared/obsidian-format.md), [handoff](../_shared/handoff.md), [self-check](../_shared/self-check.md).

## Arguments

`<source> <name> [--category=tech|products]`

```
/knowledge-ingest https://spark.apache.org/docs/latest/sql-programming-guide.html spark
/knowledge-ingest ./docs/ my-service --category=products
/knowledge-ingest api-spec.pdf billing-api --category=products
```

**Source types:** URL to a documentation page; path to a folder with .md/.txt files; path to a PDF; path to a text file.

**Category** (defaults to `tech`):
- `tech` -> writes to `knowledge/tech/<name>/` (external technologies — Spark, Iceberg, Kafka, etc.)
- `products` -> writes to `knowledge/products/<name>/` (own products — internal tools, services)

If the category is ambiguous and not specified, ask:

```
Is "<name>" an external technology or your own product?
  1. tech (external — e.g., Spark, Redis, Kafka)
  2. products (yours — e.g., internal service)
```

## Step 1 — Resolve configuration

Per [config-resolution](../_shared/config-resolution.md): `vault_path`, project (if one resolves), `base_path`. Resolve `knowledge_path = {vault_path}/knowledge/{category}/{name}/`. The knowledge base is vault-level; a resolved project is needed only for the Step 6 dependency link — if none resolves, skip that step with a note.

## Step 2 — Check existing module

- Does `{knowledge_path}` already exist?
- If yes: offer to **extend** (merge new content into the existing structure without duplicating).
- If no: create fresh.

```
Knowledge module "knowledge/tech/spark/" already exists.
  1. Extend — merge new content into existing module
  2. Replace — overwrite with fresh import (existing content will be lost)
  3. Cancel
```

## Step 3 — Fetch source

Based on source type:

- **URL:**
  - URL ends in `.md` -> fetch it raw (it is already markdown; defuddle would only degrade it).
  - Otherwise, check for the defuddle CLI: `which defuddle`. If available, prefer `defuddle parse <url> --md` — cleaner and cheaper markdown extraction than WebFetch. If defuddle is absent or the command fails, fall back to WebFetch silently (no error to the user).
  - If the page links to sub-pages, offer to fetch those too (up to 10 pages), same defuddle-first rule per page.
- **Folder:** list all .md and .txt files, read each. Report how many files were found.
- **PDF:** read via the PDF reading capability. For large PDFs (>10 pages), read in chunks.
- **Text file:** read directly.

If the source is very large (>50 pages or >20 files), offer to ingest in batches:

```
Source contains <N> files / <M> pages. Ingesting all at once may be slow.
  1. Ingest all now
  2. Ingest first batch (<K> files) — continue later with /knowledge-ingest
  3. Cancel
```

## Step 4 — Analyze structure

From the fetched content, identify:
- **Sections/chapters** — heading hierarchy
- **Key concepts** — recurring terms, definitions
- **Entities** — specific APIs, components, classes, config keys
- **Code examples** — snippets worth preserving
- **Gotchas/warnings** — callouts, "note", "important", "caution" blocks

## Step 5 — Structure into knowledge module

Write into `{knowledge_path}`:

```
{knowledge_path}/
  _about.md         what this module is, source, import date
  index.md          navigation TOC, last-updated date
  core-concepts.md  mental model, key terms extracted from source
  patterns.md       how-to sections, usage patterns
  glossary.md       term definitions
  dev-docs/         imported excerpts, preserved verbatim
    <section-1>.md
    <section-2>.md
```

### Frontmatter for each imported file

```yaml
---
type: knowledge
category: <tech|products>
source: "<URL or file path>"
imported: YYYY-MM-DD
original_title: "<original heading or filename>"
tags:
  - knowledge
  - <name>
---
```

### Content rules

- **core-concepts.md:** extract the "what is this" and "key terms" from the source. Structure as a mental model, not a copy-paste.
- **patterns.md:** extract "how to use" content. Organize by use case.
- **glossary.md:** term-definition pairs. Alphabetical.
- **dev-docs/:** preserve longer sections verbatim with source citation. Each file is one logical section from the source; keep the original section names.

### If extending an existing module

- Read the existing files first.
- Merge new content into the appropriate sections.
- Do not duplicate existing glossary entries.
- Append new dev-docs/ files with clear naming to distinguish batches.
- Update index.md with the new entries.

## Step 6 — Cross-link

1. Update `{knowledge_path}/index.md` with a TOC of all files in the module (wikilinks per [obsidian-format](../_shared/obsidian-format.md)).
2. If `{vault_path}/knowledge/_index.md` does not exist, create it:

   ```markdown
   ---
   type: index
   updated: YYYY-MM-DD
   ---
   # Knowledge Base
   ## Tech
   - [[spark]] — Apache Spark reference
   ## Products
   - [[acme]] — Acme product documentation
   ```
3. If `{vault_path}/knowledge/{category}/_index.md` does not exist, create it.
4. Add the new module to the appropriate `_index.md`.
5. If the current project should reference this module, add `{category}/{name}` to the `knowledge_deps` list in the frontmatter of `{base_path}/_about.md` (NOT the code repo's CLAUDE.md — see [config-resolution](../_shared/config-resolution.md)). Ask before modifying:

   ```
   Add {category}/{name} to knowledge_deps in _about.md? (y/n)
   ```

   Field missing -> add it; entry present -> skip. `obsidian-load` Tier 3 reads `knowledge/<entry>/index.md` for each declared dep.

## Step 7 — Report

```
Ingested: <source description>
Target: knowledge/{category}/{name}/
Fetched via: <defuddle | WebFetch | filesystem>

Created/updated:
  - index.md — <N> entries
  - core-concepts.md — <M> concepts
  - patterns.md — <K> patterns
  - glossary.md — <L> terms
  - dev-docs/ — <J> files

Source: <URL or path>   Import date: <today>
Declared in _about.md knowledge_deps: <yes | skipped | no project resolved>
```

Then the [handoff](../_shared/handoff.md) block (Next: `/tech-stack-primer <name>` — to add gotchas and project-specific patterns). Run the [self-check](../_shared/self-check.md); include: every imported file carries the `source:` frontmatter field, no dev-docs file exceeds ~500 lines, index.md TOC matches the files on disk, indexes updated.

## Rules

- **Verbatim for quotes and code.** When preserving sections in dev-docs/, keep the original text intact — same verbatim rule as `obsidian-topic`.
- **Small sections.** Break long imports into digestible files in dev-docs/. No single file over ~500 lines.
- **Always cite the source.** Every imported file must have the `source:` frontmatter field.
- **Don't import everything if huge.** Offer batch mode for large sources; focused chunks beat a dump.
- **Two-level knowledge.** Always `knowledge/tech/` or `knowledge/products/`, never a flat `knowledge/<name>/`.
- **Don't duplicate what exists.** When extending: read first, then merge.
- **Zero footprint in the code repo.** The dependency link lives in the vault `_about.md`, never in CLAUDE.md.
- **defuddle is an optimization, never a requirement.** Its absence or failure degrades silently to WebFetch.
