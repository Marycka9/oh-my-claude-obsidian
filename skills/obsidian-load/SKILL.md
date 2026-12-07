---
name: obsidian-load
description: Load project context from the Obsidian vault at session start - hot.md, status, active topics, recent sessions, knowledge dependencies. Read-only, writes nothing. Use at the start of every work session, after a long break, or when asked to "load context" / "загрузи контекст". Do not use to write notes or update the vault.
---

# obsidian-load

Loads project context in progressive-disclosure order so work can start immediately. **Read-only: zero writes.**

Shared references: [config-resolution](../_shared/config-resolution.md), [vault-structure](../_shared/vault-structure.md).

## Arguments

```
/obsidian-load acme          (by project name)
/obsidian-load "1. Work/Acme"  (by path)
/obsidian-load                  (detect from current directory via the master index)
```

## Step 1 — Resolve the project

Per [config-resolution](../_shared/config-resolution.md): explicit argument -> registry lookup by cwd (`Repo` column prefix match) -> legacy CLAUDE.local.md/CLAUDE.md fallback -> stop with the list of available projects.

If resolution came through the legacy fallback, note at the end of the summary: `Legacy config detected — re-run /obsidian-init to migrate this project to the registry.`

## Step 2 — Read context (progressive disclosure)

Read in order; skip missing files silently.

### Tier 1 — always

1. `{base_path}/hot.md` — the single most important file.
2. `{base_path}/status.md` — focus, features, blockers, TODO.

### Tier 2 — active work (driven by hot.md signals)

3. For each topic in hot.md "Active threads": read `topics/<Name>.md` — frontmatter + the latest History entry only, not the whole file.
4. The 2 most recent sessions (via `sessions/_index.md`).

### Tier 3 — knowledge dependencies

5. `{base_path}/_about.md` frontmatter may declare `knowledge_deps`. For each, read `{vault_path}/knowledge/<module>/index.md` (index only). Legacy location: `## Knowledge dependencies` in the repo CLAUDE.md — honor it, but flag for migration.

### Tier 4 — project profile

6. `{base_path}/_about.md` in full (project settings, conventions, client preferences).
7. `{base_path}/guides/_index.md` — just the list, so you know which guides exist (do not read the guides themselves).

## Step 3 — Project-specific skills check

List `{base_path}/_skills/` (if present). For each skill directory, check whether a symlink exists in the user-level skills directory of the current host (`~/.claude/skills/` in Claude Code, `~/.gemini/config/skills/` in Antigravity — see [runtime](../_shared/runtime.md)). Report unlinked skills in the summary — do not link automatically (that is a user action; offer the `ln -s` command).

## Step 4 — Output summary

5-10 lines maximum. No analysis, no suggestions beyond the stated notes.

```
Context loaded: {project}

Status: {1 line from status.md}
Active threads:
  - {topic} — {state}
Recent: {last session date} — {focus}
Knowledge: {modules loaded | "none declared"}
Guides: {names | "none"}
Project skills: {all linked | "N unlinked: <names> — link with: ln -s ..."}

Ready to work.
```

## Edge cases

- hot.md missing/empty -> load status + sessions; note: `hot.md is empty. Context limited — run /obsidian-hot after some work.`
- Project not initialized -> stop: `Project not initialized. Run /obsidian-init first.`
- Registry missing -> legacy fallback only; if that fails, stop with a clear error.
- Knowledge dep missing -> note: `Missing: knowledge/<tech>/ — run /tech-stack-primer <tech>.`

## Rules

- Read-only. No creates, no modifications, no registry updates.
- Fast: trust hot.md as the curated summary; never read every topic.
- Graceful degradation: a missing optional file never fails the load.
- No questions to the user.
