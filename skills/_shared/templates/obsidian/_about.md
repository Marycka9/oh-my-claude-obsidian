# {Project} — Claude notes

This folder is the Claude-managed knowledge base for the {Project} project. It is structured so future sessions (and you in 6 months) can pick up context fast.

## Folders

| Path | What goes here | Written by |
|---|---|---|
| `status.md` | Current state of the project: focus, features, blockers, TODO | `/obsidian-status` |
| `hot.md` | Last ~500 words of context for fast onboarding | auto-updated after every save |
| `decisions/` | Architectural decision records (ADR), one per file | `/obsidian-decision` |
| `sessions/` | Daily logs: what was done, links to topics worked on | `/obsidian-session` |
| `topics/` | Living deep documents per feature/effort, dated sections inside | `/obsidian-topic` |
| `topics/_archive/` | Old topics that are done or superseded | manual move |
| `research/` | Manual notes, source clippings, references | manual |
| `_attachments/` | Images, PDFs, screenshots | manual / Obsidian paste |
| `_scripts/` | Ad-hoc scripts (bash, sql, python) used during work | manual |
| `_data/` | Data files (parquet, csv, json) | manual |
| `_templates/` | Templater templates for manual note creation in Obsidian | created at init |
| `_index.md` | Auto-updated index of everything in this project | auto |

## Commands

| Command | What it does |
|---|---|
| `/obsidian-init` | Set up structure for a new project (run once) |
| `/obsidian-session` | Save what was done in this session as a daily log |
| `/obsidian-topic [name]` | Add detailed work notes to a topic file (verbatim) |
| `/obsidian-decision [title]` | Record an architectural decision (verbatim) |
| `/obsidian-status` | Update the project status file |
| `/obsidian-hot` | Manually refresh `hot.md` (auto-updated after every save) |

## Conventions

- **Frontmatter** — every note has YAML properties (type, status, dates, tags, related)
- **Wikilinks** — all cross-references use `[[Note Name]]` format
- **Dates** — `YYYY-MM-DD` format, never ISO datetime
- **Tables** — pipe format `| col |`, never Unicode box-drawing
- **No HTML** in note body
- **Languages** — written in `obsidian_language` from project CLAUDE.md (default: notes language matches user preference, not chat language)

## Excluded from Obsidian graph

These folders are excluded in `Settings -> Files & Links -> Excluded files` so they do not pollute the graph view:

- `_attachments/`
- `_scripts/`
- `_data/`

## Versioning topics

Same scope, new step -> append a `## YYYY-MM-DD — Stage name` section to the existing topic file.
Different scope (v2, replacement) -> new topic file with `related: ["[[Old Topic]]"]` in frontmatter.
File grew past ~500 lines or 6 months -> move to `topics/_archive/`, start fresh.
