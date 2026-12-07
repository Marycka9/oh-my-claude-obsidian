# Vault Project Structure

Canonical folder layout for a Claude-managed project inside the Obsidian vault. Created by `obsidian-init`; all writing skills follow it.

```
{base_path}/
  _about.md             README for a human + per-project settings (frontmatter)
  _index.md             auto index
  status.md             dashboard (focus, features, TODO, blockers)
  hot.md                context cache (~500 words, auto-updated; see hot-md.md)
  decisions/            ADRs (architectural decisions, MADR-structured)
    _index.md
    YYYY-MM-DD-slug.md
  sessions/             journal by date
    _index.md
    YYYY-MM-DD.md
  topics/               deep documents on features (incl. SAD, architecture map)
    _index.md
    Topic Name.md
    _archive/           old topics (>500 lines or 6+ months)
  guides/               how-to guides, instructions, review profiles
    _index.md
    review-profile.md   project-specific review checklist (used by code-review)
  research/             research, onboarding, scope analysis
    onboarding/
    reviews/            saved code-review and verification reports
  _skills/              project-specific skills (symlinked into ~/.claude/skills/ or ~/.gemini/config/skills/)
  _attachments/         images, PDFs (excluded from graph)
  _scripts/             ad-hoc scripts (excluded from graph)
  _data/                data files (excluded from graph)
  _templates/           Templater templates (copied from the plugin)
```

## Folder purposes

- **guides/** — durable instructions: "how we deploy", "how to run tests", review profiles. Written by hand or by skills (`project-onboarding` may seed `review-profile.md`). Unlike topics, guides describe *how to do things*, not *what happened*.
- **research/reviews/** — reports from `code-review` and `task-verification`. Naming: `PR-<ref>-YYYY-MM-DD.md` / `verify-<topic-slug>-YYYY-MM-DD.md`.
- **_skills/** — skills specific to this project that must not live in the client repo. Name them with a project prefix (e.g. `acme-review-checklist`) to avoid collisions. `obsidian-load` reports skills here that are not yet symlinked into the host user skills directory (`~/.claude/skills/` for Claude Code, `~/.gemini/config/skills/` for Antigravity).

## Knowledge (vault-level, outside projects)

```
{vault_path}/knowledge/
  tech/<tech>/          external technologies: index, core-concepts, patterns, gotchas, glossary
  products/<product>/   own products
```

## Frontmatter types

Every generated file carries a `type` field — the single classifier that Obsidian Bases views aggregate on: `about`, `status`, `hot`, `session`, `topic`, `decision`, `guide`, `review`, `knowledge`.
