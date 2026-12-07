---
name: obsidian-init
description: Scaffold the Obsidian vault folder structure for a Claude project and register it in the vault master index. Idempotent — safe to re-run; never overwrites existing notes. Use when setting up vault notes for a new project, registering an existing repo, or upgrading a project folder to the current structure. Do not use for writing notes (obsidian-session/topic/decision) or loading context (obsidian-load).
---

# obsidian-init

Creates the project folder inside the Obsidian vault and registers the project in the master index. Leaves **zero footprint in the code repository**.

Shared references (read as needed): [config-resolution](../_shared/config-resolution.md), [vault-structure](../_shared/vault-structure.md), [obsidian-format](../_shared/obsidian-format.md), [handoff](../_shared/handoff.md), [self-check](../_shared/self-check.md).

## Arguments

```
/obsidian-init "1. Work/Acme"
/obsidian-init "1. Work/Acme" ru
/obsidian-init                      (asks for the path; offers to list top-level vault folders)
```

Accepted: absolute or relative (to vault) path, optional language `en`/`ru` (default `en`).

## Step 1 — Resolve configuration

1. Get `vault_path` per [config-resolution](../_shared/config-resolution.md) Step 1.
2. Resolve the target path: relative -> prepend `vault_path`; absolute -> must be inside `vault_path`, else refuse and stop.
3. Capture the repo root: the current working directory (if it is a git repository or contains project code). This goes into the registry's `Repo` column. If the current directory is clearly not a code project (e.g. the vault itself), leave `Repo` empty and note it.
4. Re-run detection: if the target folder already has `_about.md` with `type: about`, treat as **update mode** — only add missing pieces.

## Step 2 — Show the plan, confirm

Show exactly what will be created (see structure below) plus the registry row. Existing files are listed as "kept". Wait for confirmation; on "no", stop without writing.

## Step 3 — Create the structure

Per [vault-structure](../_shared/vault-structure.md). For each item: exists -> skip; missing -> create.

Templates: render from this plugin's `../_shared/templates/obsidian/` directory:

| Template | Destination | Substitutions |
|---|---|---|
| `_about.md` | `_about.md` | `{Project}` -> project name; frontmatter gets `language`, `session_format: date-topic` |
| `_index.md` | `_index.md` + each subfolder `_index.md` | `folder:` value |
| `status.md` | `status.md` | project name |
| `hot.md` | `hot.md` | project name; then write the init stub (below) |

- Folders with indexes: `decisions/`, `sessions/`, `topics/` (+`_archive/`), `guides/`, `research/` (+`onboarding/`, `reviews/`).
- `_skills/` with a one-line `_about.md`: `Project-specific skills. Prefix names with the project (e.g. acme-review-profile). Symlink into the agent host user skills directory (~/.claude/skills/ for Claude Code, ~/.gemini/config/skills/ for Antigravity) to activate; obsidian-load reports unlinked skills.`
- Excluded folders `_attachments/`, `_scripts/`, `_data/` with one-line `_about.md` each (excluded from graph).
- `_templates/` — copy the full `../_shared/templates/obsidian/` directory; skip files that already exist. Keep Templater syntax (`<% ... %>`) as-is — it is for Obsidian, not for Claude.

hot.md init stub (in `language`):

```markdown
## Last updated
{YYYY-MM-DD HH:MM}. Project initialized via /obsidian-init. Folder structure created, no notes yet.

## Key recent facts
- This project was just set up. No history yet.

## Active threads
- (none yet)

## Open questions
- (none yet)
```

## Step 4 — Register in the master index

`{vault_path}/_Claude_Projects.md`, per [config-resolution](../_shared/config-resolution.md) Step 2:

- Create the file with the standard table if missing.
- If the table lacks the `Repo` column (legacy), add it.
- Existing row for this path -> update `Repo` (append with `;` if a different repo) and `Last touched`. No duplicate rows.
- New row: Project (last folder segment), Path (`[[{rel_path}/_about]]`), Repo (from Step 1.3), Language, Initialized (today), Last touched (today).

## Step 5 — Do NOT touch the code repository

This skill never writes to the repo — no CLAUDE.md section, no dotfiles (this keeps client repositories clean). Exception: if the user explicitly asks for a repo-side marker, create `CLAUDE.local.md` with the `## Obsidian Notes` section AND add `CLAUDE.local.md` to `.git/info/exclude` (never to the tracked `.gitignore`).

Migration: if the repo's CLAUDE.md has a legacy `## Obsidian Notes` section, offer to remove it now that the registry holds the mapping. Only remove on explicit confirmation.

## Step 6 — Report

Short report: what was created vs kept, the registry row, and Obsidian follow-ups (add `_attachments`, `_scripts`, `_data` to Settings -> Files & Links -> Excluded files; point Templater at `_templates/`). Then the [handoff](../_shared/handoff.md) block; run the [self-check](../_shared/self-check.md).

Next: `/project-onboarding` for a new codebase, or `/obsidian-load` if notes already exist.

## Rules

- Never delete or overwrite existing files; never modify notes the user wrote manually.
- Never write outside `vault_path` (except the explicitly requested `CLAUDE.local.md` case).
- Note content in `language`; frontmatter keys and structure in English (see [obsidian-format](../_shared/obsidian-format.md)).
