# Config Resolution Protocol

Every skill in this plugin resolves its working paths the same way. Skills reference this file instead of repeating the procedure.

The skills run under Claude Code and Antigravity. Tool names, user-level paths and sandbox notes for each host are in [runtime](runtime.md); wherever this file or a skill says "CLAUDE.md" about the code repo, it means any agent instruction file there (`CLAUDE.md`, `CLAUDE.local.md`, `AGENTS.md`, `GEMINI.md`, `.agents/`).

## Principle: zero footprint in the code repository

The link between a code repository and its Obsidian project folder lives in the **vault master index**, never in the repository. Commercial/client repositories must not carry any Obsidian metadata. Do not create or modify the project's CLAUDE.md for vault purposes.

## Step 1 — vault_path

Resolve `vault_path` from the first source that has it:

1. The `OBSIDIAN_VAULT_PATH` environment variable.
2. The `## Obsidian vault` section (a `- vault_path: ...` line) of the global agent instructions, checked in this order: `~/.claude/CLAUDE.md`, `~/.gemini/GEMINI.md`, `~/.gemini/AGENTS.md`, `~/.gemini/config/GEMINI.md`, `~/.gemini/config/AGENTS.md`. The first file is read under every host, so one declaration can serve both Claude Code and Antigravity.

The hooks resolve it the same way (`hooks/lib/vault-project.sh`). This field is required; if no source has it, stop and tell the user to add it to the global instructions file of their host:

```markdown
## Obsidian vault
- vault_path: /absolute/path/to/vault
```

## Step 2 — Master index (the registry)

The registry is `{vault_path}/_Claude_Projects.md`. It is the single source of truth mapping projects to vault folders and code repositories:

```markdown
| Project | Path | Repo | Language | Initialized | Last touched |
|---|---|---|---|---|---|
| Acme | [[1. Work/Acme/_about]] | /Users/me/work/acme | en | 2026-04-16 | 2026-07-01 |
```

- **Path** — wikilink to the project's `_about.md`; the folder is the wikilink target's directory, relative to `vault_path`.
- **Repo** — absolute path(s) to the code repository roots. Multiple repos may be listed separated by `;` (monorepo splits, related services).
- **Language** — note language for this project (`en`/`ru`).

Legacy note: older registries lack the `Repo` column. If absent, add the column header (empty cells for existing rows) before writing. Do not disturb other columns.

## Step 3 — Resolve the project

In priority order:

1. **Explicit argument** — if the skill received a project name or a path:
   - Name: find the matching row in the registry (case-insensitive match on `Project`).
   - Path containing `/`: treat as `obsidian_path` relative to `vault_path` (or absolute inside the vault; strip the `vault_path` prefix).
2. **Current directory lookup** — find a registry row whose `Repo` path is a prefix of the current working directory. Deepest match wins if several.
3. **Legacy fallback** — read the project's `CLAUDE.local.md`, then `CLAUDE.md`, for an `## Obsidian Notes` section with `obsidian_path` (or older `obsidian_project` slug). If found via this route, suggest (do not force) migrating: add the `Repo` column entry to the registry and remove the section from CLAUDE.md.
4. **Fail** — list the projects found in the registry and stop: `"Project not found. Available projects: <list>"`.

Resolved values: `obsidian_path` (relative), `base_path = {vault_path}/{obsidian_path}/`, `language`.

## Step 4 — Per-project settings

Project-level settings live in the frontmatter of `{base_path}/_about.md` (NOT in the code repo):

```yaml
---
type: about
project: "Acme"
language: en
session_format: date-topic
pr_size_limit: 400        # optional, used by delivery-planning
---
```

Missing fields fall back to defaults (language from registry row; `session_format: date-topic`; PR limit 400).

## Rules

- Never write vault metadata into the code repository (no CLAUDE.md sections, no dotfiles). The only sanctioned repo-side artifact is an optional `CLAUDE.local.md` created explicitly at the user's request, excluded from git via `.git/info/exclude`.
- Registry updates (new row, `Last touched`) are done only by skills that write to the vault; read-only skills never modify the registry.
- All vault writes stay inside `vault_path`. Refuse paths outside it.
