# oh-my-claude-obsidian

A project workflow system for Claude Code and Google Antigravity, backed by an Obsidian vault. It combines four things that usually live apart: **planning depth** (a full task-planning pipeline with test-plan-before-code, pre-mortems, and parallel critic agents), **verification rigor** (multi-agent code review and post-implementation verification with an adversarial false-positive filter), **persistent memory** (per-project sessions, topics, and ADRs in your vault, so every new session starts with real context instead of amnesia), and an **architecture layer** (Arc42-informed SADs, C4 and sequence diagrams, data models, API contracts). The code repository stays completely clean — all state lives in the vault.

26 skills, 3 hooks, zero footprint in your repos.

## Requirements

- Claude Code with plugin support, or Google Antigravity (`agy` CLI / IDE)
- An Obsidian vault on the same machine
- `vault_path` declared in the global agent instructions — `~/.claude/CLAUDE.md` (read under both hosts), or for Antigravity only `~/.gemini/GEMINI.md`; the `OBSIDIAN_VAULT_PATH` environment variable overrides both:

  ```markdown
  ## Obsidian vault
  - vault_path: /absolute/path/to/vault
  ```

- Recommended (Claude Code): allow vault access without prompts in `~/.claude/settings.json`:

  ```json
  {
    "permissions": {
      "allow": [
        "Read(//absolute/path/to/vault/**)",
        "Edit(//absolute/path/to/vault/**)"
      ],
      "additionalDirectories": ["/absolute/path/to/vault"]
    }
  }
  ```

  `Edit(path)` covers every file-editing tool (Write, Edit, NotebookEdit) — a separate `Write(path)` rule never matches and makes Claude Code warn at startup.

- Optional: Obsidian 1.9+ for `base-dashboards` (Bases), Templater for `_templates/`, Node.js for `restore-history`

## Installation

### Claude Code

As a plugin (recommended — updates come through the plugin system):

```
/plugin marketplace add Marycka9/oh-my-claude-obsidian
/plugin install oh-my-claude-obsidian@oh-my-claude-obsidian
```

> [!note]

Manual fallback (no hooks, no plugin updates): copy each directory from `skills/` into `~/.claude/skills/`:

```bash
cp -R skills/* ~/.claude/skills/
```

### Google Antigravity

The repo is also a native Antigravity plugin (`.antigravity-plugin/plugin.json` + root `hooks.json`). Install it from a local clone:

```bash
git clone https://github.com/Marycka9/oh-my-claude-obsidian
agy plugin install ./oh-my-claude-obsidian
```

This copies the plugin to `~/.gemini/config/plugins/oh-my-claude-obsidian` with all 26 skills and 3 hooks; start a new conversation to pick it up. To update: `git pull`, then run `agy plugin install` again. Check it with `agy plugin list` / `agy plugin validate ./oh-my-claude-obsidian`.

Under Antigravity the skills map Claude Code tool names to Antigravity ones (`Agent` -> `invoke_subagent`, `Bash` -> `run_command`, ...) via [`skills/_shared/runtime.md`](skills/_shared/runtime.md). The vault usually sits outside the workspace, so Antigravity may ask for approval before running shell commands on it (file reads/writes through its own tools normally go through); adding the vault as a second workspace avoids repeated prompts.

Differences from Claude Code:

- No `PreCompact` event, so the compaction-summary hand-off (`precompact-reminder.sh`) is Claude Code only; `context-guard.sh` still warns before the context fills up.
- `restore-history` imports Claude Code transcripts only; Antigravity conversations are not imported yet.

## Quick start

```
cd /path/to/your/repo
/obsidian-init "1. Work/MyProject" en    # scaffold vault folder + register the repo
/project-onboarding                      # build the architecture map (recommended)
```

Then, every working day:

```
/obsidian-load                           # start of session: load context
/task-planning "Feature X"               # plan before building
... implement ...
/task-verification "Feature X"           # verify against the plan
/code-review                             # review before the PR
/obsidian-session                        # end of day: save the journal
```

## Flow: new project

```
  Got access to the repo
         |
         v
  /obsidian-init "1. Work/NewClient" en
         |  vault structure + row in _Claude_Projects.md
         |  (Repo column maps repo -> vault; repo untouched)
         v
  /obsidian-load NewClient
         |  loads context (empty for now)
         v
  /project-onboarding                        <-- RECOMMENDED
         |  triage -> mode selection -> parallel agents
         |  writes: Architecture Overview (C4),
         |          Conventions, Risk Surface,
         |          guides/review-profile.md
         v
  Repo has pre-vault history? --YES--> /restore-history
         |                                 |  backfills sessions/ from
         |  NO                             |  Claude Code transcripts
         |<--------------------------------+
         v
  Unfamiliar stack? ----YES----> /tech-stack-primer spark iceberg
         |                           |  creates knowledge/tech/<tech>/
         |  NO                       |
         |<--------------------------+
         v
  Scope of tasks arrived? ----> /scope-analysis "<scope text>"
         |                          |  classification, dependencies,
         |  No scope,               |  questions for stakeholders
         |  I know the task         |  writes: T-001..T-NNN topics
         |<-------------------------+
         v
  /task-planning "Task Name"
         |  input check -> plan -> test plan ->
         |  pre-mortem -> plan-critic -> iterations
         v
  Architecture-heavy? --YES--> /design "Task Name"   (SAD + C4)
         |                       -> /sequences        (runtime flows)
         |  NO                   -> /data-model       (schema + migrations)
         |                       -> /api-contract     (OpenAPI)
         |<----------------------+
         v
  /delivery-planning "Task Name"             <-- OPTIONAL
         |  split into PRs under the client's limit
         v
  Ready to implement
```

## Flow: daily work

```
  Session start  (SessionStart hook suggests /obsidian-load
         |        when the repo is registered in the vault)
         v
  /obsidian-load project
         |  hot.md -> status.md -> active topics
         |  -> recent sessions -> knowledge deps -> _skills check
         v
  Planning (if new task)
         |
         +-- Bug? --> /find-root-cause "description"
         |                  +-- A (bug) --> /task-planning
         |                  +-- B (not a bug) --> STOP
         |                  +-- C (unclear) --> gather data
         v
  /task-planning "Feature Name"
         |  plan -> test plan -> pre-mortem -> plan-critic
         |
         |  Large epic? ------> /epic-breakdown  (S-1, S-2, ...)
         |  Architecture? ----> /design, /sequences,
         |                      /data-model, /api-contract
         v
  Have an external plan/spec? --> /plan-review "design doc"
         |                              |  4 reviewers + verification
         |<-----------------------------+
         v
  Implementation (regular work in Claude Code)
         |
         |  Along the way:
         |    made a decision -> /obsidian-decision  (blast-radius gate)
         |    deep discussion -> /obsidian-topic
         |    git commit      -> hook nudges a session save (30-min throttle)
         v
  /task-verification "Feature Name"
         |  6 parallel agents + adversarial filter
         |  report -> research/reviews/verify-<slug>-<date>.md
         +----BLOCKED----> fix it -> re-run
         v  PASS
  /code-review                               <-- BEFORE PR
         |  5 reviewers + verification
         |  uses guides/review-profile.md
         |  report -> research/reviews/PR-<ref>-<date>.md (optional)
         v
  Open the PR
         v
  /obsidian-session "what we did today"
         |  journal + hot.md refresh + cross-links
         v
  End of day
```

Periodically: `/obsidian-status` (dashboard refresh), `/obsidian-lint` (vault health), `/base-dashboards` (Bases views).

## Skill catalog

### Persistence (saving to the vault)

| Skill | Purpose |
| --- | --- |
| `/obsidian-init <path> [lang]` | Scaffold the project folder in the vault, register in the master index |
| `/obsidian-session [hint]` | Daily journal: what was done, wikilinks to topics/decisions, hot.md refresh |
| `/obsidian-topic <name>` | Deep living document on a feature, verbatim 1:1, dated History entries |
| `/obsidian-decision <title>` | MADR-structured ADR with a blast-radius worthiness gate; verbatim discussion |
| `/obsidian-status [hint]` | Update the project dashboard (focus, features, TODO, blockers) |
| `/obsidian-hot [hint]` | Manually refresh the ~500-word hot.md context cache |
| `/restore-history [range]` | Backfill sessions/ from past Claude Code transcripts (script pre-extraction, resumable) |

### Loading context

| Skill | Purpose |
| --- | --- |
| `/obsidian-load [project]` | Load context at session start: hot.md, status, active topics, recent sessions. Read-only |

### Planning

| Skill | Purpose |
| --- | --- |
| `/task-planning <task>` | Full pipeline: input check -> type-specific plan -> test plan -> pre-mortem -> plan-critic |
| `/delivery-planning <task>` | Slice a planned task into PRs under the client's size limit (from `_about.md`) |
| `/scope-analysis <scope>` | Classify a batch of tasks, map dependencies, risks, stakeholder questions; T-NNN topics |
| `/epic-breakdown <epic>` | Split an epic into self-contained story topics (S-1, S-2, ...) |

### Validation

| Skill | Purpose |
| --- | --- |
| `/plan-critic [topic]` | 4 parallel critics + false-positive filter on a task plan (auto-invoked by task-planning) |
| `/plan-review [plan-ref]` | Review any external plan/design doc/spec; 4 reviewers + verification |
| `/find-root-cause [desc]` | Bug diagnosis with anti-hallucination discipline; verdict A/B/C with confidence |
| `/task-verification <task>` | Post-implementation check against the plan; 6 agents; report saved to the vault |
| `/code-review [pr-ref]` | Stack-agnostic review, 5 reviewers; consumes `guides/review-profile.md` |

### Architecture

| Skill | Purpose |
| --- | --- |
| `/design <feature\|system>` | Software Architecture Document (Arc42 sections, C4 Context + Container); spawns ADRs via the gate |
| `/sequences <feature>` | Mermaid sequence diagrams for critical runtime flows (happy path + error branches) |
| `/data-model <feature>` | ER diagram + entity tables + staged up/down migration drafts (in the vault, never the repo) |
| `/api-contract <feature>` | Derived OpenAPI 3.1 contract in `_data/api/` + endpoint topic + contract-vs-code drift check |

### Onboarding

| Skill | Purpose |
| --- | --- |
| `/project-onboarding` | Analyze an unfamiliar repo: triage -> mode -> parallel agents; seeds the review profile |
| `/tech-stack-primer <tech...>` | Knowledge module for an unfamiliar technology (concepts, patterns, gotchas, glossary) |
| `/knowledge-ingest <source> <name>` | Import external documentation into a structured knowledge module |

### Utilities

| Skill | Purpose |
| --- | --- |
| `/obsidian-lint [project]` | Vault health check, 13 checks; report only (safe auto-fix is opt-in) |
| `/base-dashboards [which]` | Obsidian Bases dashboards for decisions/topics/sessions (Obsidian 1.9+) |

## Vault folder structure

Created by `/obsidian-init`; all writing skills follow it.

```
Project/
  _about.md             README for a human + per-project settings (frontmatter)
  _index.md             auto index
  status.md             dashboard (focus, features, TODO, blockers)
  hot.md                context cache (~500 words, auto-updated)
  decisions/            ADRs (MADR-structured)     YYYY-MM-DD-slug.md
  sessions/             journal by date            YYYY-MM-DD.md
  topics/               deep feature docs, SADs, data models, contracts
    _archive/           old topics (>500 lines or 6+ months)
  guides/               how-to guides; review-profile.md (used by code-review)
  research/             onboarding, scope analysis, lint reports
    onboarding/
    reviews/            saved code-review and verification reports
  dashboards/           .base files (from base-dashboards)
  _skills/              project-specific skills (symlinked to ~/.claude/skills/)
  _attachments/  _scripts/  _data/  _templates/
```

Vault-level, outside projects:

```
knowledge/
  tech/<tech>/          external technologies: core-concepts, patterns, gotchas, glossary
  products/<product>/   own products
```

## Configuration

**Zero repo footprint.** The mapping between a code repository and its vault folder lives in the vault master index — `{vault_path}/_Claude_Projects.md` — never in the repo. The code repo's CLAUDE.md is never read or written by any skill.

```markdown
| Project | Path | Repo | Language | Initialized | Last touched |
|---|---|---|---|---|---|
| Acme | [[1. Work/Acme/_about]] | /Users/me/work/acme | en | 2026-04-16 | 2026-07-01 |
```

- `Repo` holds the absolute repo path(s), `;`-separated for multiple repos. Skills resolve the project from the current directory via this column.
- Per-project settings live in the frontmatter of the project's `_about.md`:

```yaml
---
type: about
project: "Acme"
language: en
session_format: date-topic
pr_size_limit: 400          # used by delivery-planning
knowledge_deps:             # used by obsidian-load, plan-critic, plan-review
  - tech/spark
---
```

Legacy `## Obsidian Notes` sections in a repo's CLAUDE.md still work as a fallback; `/obsidian-init` offers to migrate them into the registry and clean them up.

## Hooks

Four hooks ship with the plugin: `hooks/hooks.json` for Claude Code, root `hooks.json` for Antigravity. The scripts are shared and detect the host from the payload (snake_case vs camelCase fields):

| Hook | Event | What it does |
| --- | --- | --- |
| `session-start-vault.sh` | SessionStart | If the cwd matches a `Repo` entry in the registry, tells the agent the project's vault location and suggests `/obsidian-load`. Claude Code: right after a compaction (`source: compact`) it instead asks to save the session log with `obsidian-session` from the compaction summary. Silent otherwise |
| `commit-nudge.sh` | Claude Code: PostToolUse (Bash). Antigravity: PostToolUse (`run_command`) + PreInvocation | After a `git commit`, nudges the agent to update the session log/topics if progress accumulated. Throttled to once per 30 minutes per session. Antigravity's PostToolUse cannot add context, so the nudge is queued there and delivered before the next model call |
| `context-guard.sh` | Claude Code: UserPromptSubmit, PostToolUse. Antigravity: PreInvocation | When the context is about 10% away from auto-compaction, asks the agent to save the session (`obsidian-session`, plus `obsidian-topic` / `obsidian-decision` if needed) while the details are still there. Once per approach |
| `precompact-reminder.sh` | PreCompact (Claude Code only) | Before context compaction, adds instructions to the compaction summary so it keeps what the session log needs: work done, decisions, topics, TODOs |

All hooks are silent no-ops outside registered projects.

### Saving the session around compaction

A hook cannot run a skill, and `PreCompact` supports only command-type hooks, so the save happens in two steps:

1. `PreCompact`: the hook's stdout becomes instructions for the compaction summary, so the details the session log needs are kept instead of being summarized away.
2. `SessionStart` with `source: compact`: the first thing Claude sees after compaction is a request to run `obsidian-session` (append mode) from that summary.

The log is written from the summary, not the full transcript, so it is only as detailed as the summary. For a full record, run `/obsidian-session` (and `/obsidian-topic`) yourself before `/compact`.

`context-guard.sh` covers the gap before auto-compaction. Hooks get no context-usage data, so it reads token usage of the last response from the session transcript and compares it with an estimated compaction point:

- window: `OBSIDIAN_COMPACT_WINDOW`, else `CLAUDE_CODE_AUTO_COMPACT_WINDOW`, else a numeric `autoCompactWindow` from settings, else `400000` (values like `200k` work);
- compaction point: 92% of the window (Claude Code compacts at about 367K on a 400K window), or `CLAUDE_AUTOCOMPACT_PCT_OVERRIDE` percent of it when set;
- warning: when `OBSIDIAN_COMPACT_WARN_LEFT_PCT` percent (default `10`) of the way to that point is left.

If your model compacts at a different size (for example a 200K model without a 1M window), set `OBSIDIAN_COMPACT_WINDOW` in the `env` block of `settings.json`, otherwise the warning comes too late or never.

Under Antigravity, usage is the last model step's `input_tokens + cache_read_tokens` from the conversation transcript, and the window defaults to `200000` — set `OBSIDIAN_COMPACT_WINDOW` in the environment `agy` starts from if your model's context differs.

## Project-specific skills

Skills that belong to one project (e.g. a client's custom review checklist) but must not live in the client repo go into the vault: `{project}/_skills/<skill-name>/`. Prefix the name with the project (e.g. `acme-review-profile`) to avoid collisions, then symlink it into the host's user skills directory:

```bash
# Claude Code
ln -s "/path/to/vault/1. Work/Acme/_skills/acme-review-profile" ~/.claude/skills/acme-review-profile
# Antigravity
ln -s "/path/to/vault/1. Work/Acme/_skills/acme-review-profile" ~/.gemini/config/skills/acme-review-profile
```

`/obsidian-load` and `/obsidian-lint` report skills in `_skills/` that are not yet symlinked (they never link automatically).

## The verification protocol

`code-review`, `plan-critic`, `plan-review`, and `task-verification` share one anti-false-positive protocol (`skills/_shared/verification.md`):

- Reviewers must read the full enclosing context before flagging anything — never judge from a diff hunk alone.
- Unsure = QUESTION, never a CRITICAL/IMPORTANT finding.
- Fix suggestions must use patterns that actually exist in the project (grep-confirmed), or be labeled as new patterns.
- A dedicated verification agent then adversarially tries to refute every finding; only findings that survive refutation reach you.
- Stats are reported honestly: `X raised, Y verified, Z refuted`.

## The verbatim 1:1 rule

`/obsidian-decision` and `/obsidian-topic` preserve the CLI discussion word for word:

- No simplifications, no collapsing of points
- Specific names, versions, flags kept as-is
- Rejected alternatives recorded with the reasons
- Names of changed files — yes. The code itself — no (code lives in git)

`/obsidian-session` and `/obsidian-status` are the opposite — concise journal and dashboard.

## Formatting canon

All vault writes follow `skills/_shared/obsidian-format.md`: YAML frontmatter with English field names (`type`, `status`, `created`, `updated`, `tags`, `related`), `[[wikilinks]]` (quoted in frontmatter), pipe tables only, no inline HTML, ASCII arrows (`->`, `=>`), checkboxes `- [ ]`, Mermaid for diagrams (C4, sequence, ER — validated before finishing), dates as `YYYY-MM-DD`. Note content is written in the project's `language`; structure stays English.

## License and attribution

MIT. Design influences and prior art: see [ATTRIBUTION.md](ATTRIBUTION.md).
