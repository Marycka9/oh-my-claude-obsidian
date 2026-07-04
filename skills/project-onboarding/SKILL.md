---
name: project-onboarding
description: Analyze an unfamiliar project and build a working map in the Obsidian vault - quick triage, mode selection, then parallel specialist agents producing an Architecture Overview (with C4 diagram and module inventory), Conventions, Risk Surface, open questions, and a seeded review profile for code-review. Use when starting work on a new codebase for the first time, or to refresh a stale architecture map. Do not use for planning a single task (task-planning), analyzing incoming scope (scope-analysis), or learning one technology (tech-stack-primer).
---

# project-onboarding

Two-phase approach: quick triage (inventory + mode selection), then targeted analysis using parallel specialist agents. The goal is a working map plus explicit open questions — not omniscience.

Shared references: [config-resolution](../_shared/config-resolution.md), [vault-structure](../_shared/vault-structure.md), [obsidian-format](../_shared/obsidian-format.md), [verification](../_shared/verification.md), [hot-md](../_shared/hot-md.md), [handoff](../_shared/handoff.md), [self-check](../_shared/self-check.md).

## Arguments

```
/project-onboarding            (runs against the current working directory)
/project-onboarding acme    (resolve project by name via the registry)
```

## Step 0 — Resolve configuration

Per [config-resolution](../_shared/config-resolution.md): resolve `vault_path`, the project (registry lookup by argument or cwd), `base_path`, `language`. Not initialized -> stop: `Project not initialized. Run /obsidian-init first.`

Never read or write the code repo's CLAUDE.md for vault purposes — the registry is the source of truth.

## Step 0.5 — Freshness check (re-runs)

If `{base_path}/topics/Architecture Overview.md` exists, read its `reflects_commit` frontmatter:

- **Fresh** (`reflects_commit` == current short HEAD, or nearly): report `Architecture map is fresh (reflects <sha>). Reuse or refresh?` — stop on reuse.
- **Stale**: prefer an **incremental refresh** — `git diff --name-only <reflects_commit>..HEAD`, group changed paths by top-level module, scope Phase 2 agents to the changed modules only, and update just the touched map rows/sections. Fall back to full onboarding only when the diff spans more than half the modules in the inventory, or `reflects_commit` no longer resolves. Say which mode ran in the handoff.
- No map at all -> full onboarding below.

## Phase 1: Triage (~15 minutes)

Fast inventory. Always runs the same way, regardless of project type.

### Step 1.1 — Repo inventory

Scan the repo root (from the registry's `Repo` column, or cwd):

- **Stack detection:** language/framework markers (package.json, go.mod, requirements.txt, pom.xml, Cargo.toml, Gemfile, etc.)
- **Structure detection:** monorepo? single service? microservices? (top-level directories, service folders, workspace configs)
- **Size:** count source files (exclude vendor, node_modules, .git), approximate total lines
- **Infrastructure:** Dockerfile, docker-compose, k8s manifests, terraform, CI configs (.github/workflows, .gitlab-ci, Jenkinsfile)
- **Build/deploy:** Makefile, scripts/, deployment configs

### Step 1.2 — Documentation level

- README: present and substantive, or stub/empty?
- docs/ folder: exists? How many files?
- Architecture docs: ARCHITECTURE.md, CONTRIBUTING.md, ADR folder? (Hand-maintained architecture docs are authoritative input — reconcile with them, never contradict silently.)
- Inline documentation: spot-check 3-5 files for comments/docstrings
- Rate overall: **scant** / **partial** / **rich**

### Step 1.3 — Test culture

- Test framework present in dependencies?
- Test file count vs source file count (rough ratio)
- CI configs: what tests run automatically?
- Test types: unit only? Integration? E2E?
- Rate overall: **no tests** / **some tests** / **test-driven**

### Step 1.4 — Git activity (last 3 months)

- `git log --oneline --since="3 months ago" | wc -l` — commit frequency
- `git shortlog -sn --since="3 months ago"` — active contributors
- `git log --diff-filter=M --name-only --since="3 months ago" | sort | uniq -c | sort -rn | head -20` — most changed files (hotspots)
- Look for large refactoring commits, migration commits, dependency bumps

### Step 1.5 — User questions (ask in batch)

Ask all questions at once, not one by one:

```
Before I dive deeper, a few questions:

1. What's your role on this project? (narrow tasks / broad scope / architecture decisions)
2. Your scope: only your piece, or can you touch adjacent areas?
3. Team access: do you have a PM, tech lead, or other devs to discuss with?
4. Timeline: tight deadline or time to do things properly?
5. (Optional) Anything you already know is risky, broken, or unusual?
```

Wait for answers before proceeding.

## Phase 1.5: Mode recommendation

Based on triage findings + user answers, recommend one of 4 modes:

| Mode | When | Duration | Agents |
|---|---|---|---|
| Lightweight | narrow scope, good docs, team available | ~30-60 min | conventions-extractor only |
| Standard (most common) | medium scope, partial docs, team sometimes available | ~1-2 h | architecture-analyzer, conventions-extractor, risk-surface-scanner |
| Deep dive | wide scope or high responsibility, scant docs, team hard to reach | ~2-4 h | Standard + critical-path-tracer, security-surface, history-summarizer |
| Legacy archaeology | old project, no docs, suspicious code, unknown history | ~1-3 h | hotspot-finder, orphan-detector, complexity-radar, ownership-tracer |

Present the recommendation:

```
Based on triage:
  Stack: <detected>       Structure: <monorepo/single/micro>
  Docs: <scant/partial/rich>   Tests: <none/some/test-driven>
  Your scope: <from answer>    Team: <available/partial/minimal>

Recommended mode: Standard

Outputs:
  - topics/Architecture Overview.md (C4 diagram + module inventory)
  - topics/Conventions.md
  - topics/Risk Surface.md
  - guides/review-profile.md
  - research/open-questions.md
  - status.md, hot.md

Proceed? (y / n / change mode)
```

Write triage output to `{base_path}/research/onboarding/triage-<YYYY-MM-DD>.md` regardless of mode choice.

## Phase 2: Targeted onboarding (mode-specific)

Uses the 4-phase pattern: build context, parallel agents, verification, synthesis.

### Phase 2.1: Build context

Prepare a YAML context block for specialist agents:

```yaml
context:
  mode: project_onboarding
  onboarding_mode: standard | deep | lightweight | legacy
  repo_path: "<absolute path>"
  stack:
    languages: [<lang1>, <lang2>]
    frameworks: [<fw1>, <fw2>]
    infra: [<docker>, <k8s>, ...]
  structure: monorepo | single-service | microservices
  docs_level: scant | partial | rich
  test_culture: none | some | test-driven
  user_scope: "<from answer>"
  artifacts:
    - file_tree (top 3 levels)
    - package_manifests
    - ci_configs
    - readme_content
  constraints:
    - Work with what's in the repo — don't guess
    - Every finding must reference a real file path
    - Stay in your lane
```

### Phase 2.2: Parallel agents

Spawn agents based on the selected mode.

#### Standard mode agents

**architecture-analyzer:**
- Identify services/modules and their responsibilities
- Map entry points (main files, HTTP handlers, CLI commands)
- Find the data layer (DB connections, ORM configs, queue consumers)
- Find external integrations (API clients, third-party SDKs)
- Map service-to-service communication
- For each top-level module: its path, one-line purpose, layer (domain/app/infra/api/ui), and where it is wired (registration/DI point, `file:line`) — this feeds the module inventory table
- Output: structured architecture summary with cited file paths

**conventions-extractor:**
- Naming patterns (files, functions, types, variables)
- Project structure conventions (where do handlers go? where do models go?)
- Test structure (co-located or separate? naming convention?)
- Error handling style (error types, wrapping, logging)
- Logging style (structured? levels used? logger library?)
- Commit message style (from `git log --oneline -20`)
- Generated-file patterns (mocks, protobufs, codegen output — anything a reviewer should skip)
- Output: conventions document, one cited example per convention

**risk-surface-scanner:**
- Files with no corresponding test files
- Files with many TODO/FIXME/HACK/XXX comments
- Complex files (long files >500 lines, deeply nested functions)
- Files with high churn from bug-fix commits
- Dead code signals (unused exports, unreachable branches)
- Output: risk surface with file paths and evidence

**data-flow-mapper** (only if the project is data-heavy — detected from stack or user input):
- How does data enter the system? (APIs, queues, file imports)
- How is it transformed? (processing pipelines, business logic)
- Where is it stored? (databases, caches, file systems)
- Who consumes it? (APIs, reports, downstream services)
- Output: data flow summary

#### Deep dive mode (Standard agents + these)

**critical-path-tracer:**
- Trace 2-3 main user-facing features from entry point through the code
- Map the call chain for each
- Identify shared dependencies across paths
- Output: critical path traces

**security-surface:**
- Authentication/authorization points
- Input validation locations
- SQL/NoSQL query construction (injection risk)
- File system access patterns
- Secret/credential handling
- Output: security observations

**history-summarizer:**
- Major events from git log (big refactors, architecture changes, dependency migrations)
- Periods of high activity vs dormancy
- Output: project history timeline

#### Legacy archaeology mode agents

**hotspot-finder:**
- Files with highest commit count in bug-fix commits
- Files most frequently changed together (coupling)
- Output: hotspot map

**orphan-detector:**
- Functions/methods with no callers (dead code)
- Files not imported anywhere
- Git branches with no recent activity
- Output: orphan report

**complexity-radar:**
- Functions with deep nesting (>4 levels)
- Very long functions (>100 lines)
- Files with high cyclomatic complexity
- Output: complexity report with file:line references

**ownership-tracer:**
- Who last touched each major file/module (git blame summary)
- How long ago (staleness indicator)
- Output: ownership map

### Phase 2.3: Verification

Spawn a verification agent per [verification](../_shared/verification.md) that checks each finding:
- Referenced file paths actually exist
- Cited code or patterns are accurate
- Claims about test coverage match reality
- Mark findings as `verified` or `false_positive`; only verified findings reach synthesis

### Phase 2.4: Synthesis

Combine verified findings into vault artifacts:

1. **`topics/Architecture Overview.md`** — from architecture-analyzer + data-flow-mapper. Structure below.
2. **`topics/Conventions.md`** — from conventions-extractor.
3. **`topics/Risk Surface.md`** — from risk-surface-scanner (+ complexity-radar, hotspot-finder in applicable modes).
4. **`research/open-questions.md`** — questions that emerged from analysis, things that need human input.
5. **`status.md`** — populate the features table based on what was discovered.
6. **`hot.md`** — refresh with the onboarding summary per [hot-md](../_shared/hot-md.md).

Write topics via `obsidian-topic` and status via `obsidian-status` — this ensures bidirectional links, index updates, and the hot.md refresh. Update the registry `Last touched`.

#### Architecture Overview.md — required structure

Frontmatter (in addition to the standard topic fields):

```yaml
---
type: topic
status: active
project: "{project}"
created: YYYY-MM-DD
updated: YYYY-MM-DD
tags: [topic, architecture]
reflects_commit: "<git short HEAD sha>"
---
```

`reflects_commit` makes staleness detectable (see Step 0.5). Re-stamp it on every refresh.

Body sections:

1. **Stack** — languages, frameworks, versions; build/test/lint commands the repo actually uses. Cited.
2. **C4 — system as it is** — a Mermaid `C4Container` diagram of what EXISTS (not a target design), real module names:

   ```mermaid
   C4Container
       title Current containers — <repo>
       Person(user, "<actor>", "<role>")
       Container_Boundary(app, "<system>") {
           Container(mod_a, "<module>", "<tech>", "<responsibility>")
           Container(worker, "<worker>", "<tech>", "<async work>")
       }
       ContainerDb(store, "<datastore>", "<engine>", "<what it holds>")
       System_Ext(ext, "<external service>", "<purpose>")
       Rel(user, mod_a, "<what>", "<protocol>")
       Rel(mod_a, store, "reads/writes", "<driver>")
   ```

   Rules: each top-level module = one `Container`; the `Container_Boundary` brackets one deployable; datastores as `ContainerDb` outside the boundary; external services as `System_Ext`; every `Rel` has a label (what + how); declare every element before its `Rel`; 10-15 elements max — beyond that, drop tactical containers into a note below. Valid Mermaid C4 syntax only; validate per [obsidian-format](../_shared/obsidian-format.md) (balanced quotes, no stray angle brackets, `Container_Boundary` spelled exactly). Write the diagram to the file first, then confirm in prose what it shows — never dump it into chat.
3. **Module inventory** — one row per top-level module/package:

   | Path | Purpose | Layer | Wired at |
   |---|---|---|---|
   | `<path>` | <one line> | domain/app/infra/api/ui | `<file:line>` |

   Real anchors only — a cell with no evidence gets `unknown`, never a guess.
4. **External integrations / data flow** — from data-flow-mapper when it ran.
5. **Constraints & known tech-debt** — things new work must respect or work around.

### Phase 2.5: Seed the review profile

Distill the verified Conventions + Risk Surface findings into `{base_path}/guides/review-profile.md` — this file is consumed by the `code-review` skill. Keep it short (~1 page); it is a checklist seed, not a second conventions document. Guides are not topics — write directly and add a row to `guides/_index.md`.

```yaml
---
type: guide
project: "{project}"
created: YYYY-MM-DD
updated: YYYY-MM-DD
tags: [guide, review-profile]
---
```

Sections:

- **Stack** — languages, frameworks, build/test/lint commands (one block).
- **Project-specific checks** — what a reviewer must verify in THIS codebase (from Conventions: error handling style, wiring/registration pattern, test expectations), each with a cited example.
- **Known anti-patterns** — recurring mistakes and fragile areas (from Risk Surface: hotspot files, untested modules, complexity traps).
- **Generated-file patterns** — globs a reviewer should skip (mocks, codegen, vendored code).
- **Language tools** — linters, formatters, static analyzers the repo uses and how to run them.

If `review-profile.md` already exists (hand-written or from a previous run), merge — update stale entries, keep the human's additions.

## Step 3 — Integration with tech-stack-primer

If triage detected technologies the user may be unfamiliar with, check `{vault_path}/knowledge/tech/<tech>/` for each and offer:

```
Detected technologies in this project:
  - <tech1> (no knowledge module found)
  - <tech2> (no knowledge module found)

Create knowledge modules? /tech-stack-primer <tech1> <tech2>
Run now, skip, or do later?
```

Only suggest technologies whose module does not exist.

## Step 4 — Report

```
Project onboarding complete: <project>
Mode: <selected>   Map reflects: <short sha>

Written to vault:
  - research/onboarding/triage-<date>.md
  - topics/Architecture Overview.md (C4 + module inventory)
  - topics/Conventions.md
  - topics/Risk Surface.md
  - guides/review-profile.md
  - research/open-questions.md
  - status.md (populated), hot.md (refreshed)

Findings: <X> raised, <Y> verified, <Z> refuted
Open questions: <N> (see research/open-questions.md)
```

Then the [handoff](../_shared/handoff.md) block (Next: answer open-questions.md with the team; `/tech-stack-primer <tech>` for unfamiliar stack; `/scope-analysis` when scope arrives; `/task-planning` for the first task). Run the [self-check](../_shared/self-check.md); include: Mermaid C4 parses, `reflects_commit` equals current short HEAD, every module-inventory anchor resolves, review-profile.md is ~1 page and indexed.

## Rules

- **Phase 1 always runs.** No skipping triage, even if you think you know the project.
- **Mode selection is the user's choice.** Recommend, don't decide.
- **Don't try to understand everything.** A working map + explicit open questions. "I don't know X" is a valid and valuable output.
- **Open questions are mandatory output.** Zero questions means something was missed.
- **Use existing obsidian-* skills for vault writes** (topics, status) — guides and research files are written directly per [vault-structure](../_shared/vault-structure.md).
- **Cited or unknown, never guessed.** Every claim in the map references a real file; a fictional map is worse than none.
- **Respect size gates.** Very large projects (>10K files) get focused analysis on high-risk areas, not exhaustive scanning.
- **Questions in batch.** All triage questions at once.
- **No stack-specific logic in this skill.** Stack specifics come from what's detected in the repo.
- Note content in `language`; structure and frontmatter in English per [obsidian-format](../_shared/obsidian-format.md).
