---
name: scope-analysis
description: Analyze an incoming scope of tasks with 4 parallel analyzer agents - classify each task, map dependencies, estimate risk, identify unknowns, and generate mandatory stakeholder questions; outputs a research document plus one T-NNN topic per task. Use when receiving a batch of tasks for a project (pasted scope, client document, scope topic). Do not use for planning a single task in depth (task-planning) or splitting one known epic into stories (epic-breakdown).
---

# scope-analysis

Turns an incoming batch of tasks into an execution plan: classification, dependency graph, risk, unknowns — and, always, explicit questions for stakeholders. Uses the 4-phase pattern: build context, parallel analyzers, verification, synthesis.

Shared references: [config-resolution](../_shared/config-resolution.md), [vault-structure](../_shared/vault-structure.md), [obsidian-format](../_shared/obsidian-format.md), [verification](../_shared/verification.md), [handoff](../_shared/handoff.md), [self-check](../_shared/self-check.md).

## Input

`$ARGUMENTS` is the scope description. Can be:

- **Pasted text** — task descriptions directly in the command
- **File path** — path to a file containing the scope (markdown, text, etc.)
- **Topic reference** — name of an existing topic that contains scope info

Examples:
- `/scope-analysis "Task 1: Add user dashboard. Task 2: Migrate auth to OAuth2. Task 3: Fix pagination bug."`
- `/scope-analysis ./scope-from-client.md`
- `/scope-analysis "Project Scope Q2"`

## Step 1 — Read configuration and context

Resolve the project per [config-resolution](../_shared/config-resolution.md). Stack, conventions, and `knowledge_deps` come from `{base_path}/_about.md` — never from the code repo's CLAUDE.md.

Load project context (skip silently if missing):
- `{base_path}/topics/Architecture Overview.md` — understanding of the system
- `{base_path}/status.md` — what's currently in progress
- Knowledge dependency indexes (`{vault_path}/knowledge/<module>/index.md`) — what tech knowledge is available
- Recent decisions — constraints that may affect scope

If `$ARGUMENTS` is a file path, read the file. If it's a topic reference, read the topic.

## Phase 1: Build Shared Context

Parse the scope text to identify individual tasks (by numbering, bullet points, headings, or natural breaks).

Prepare the YAML context block for analyzer agents:

```yaml
context:
  mode: scope_analysis
  project_stack: "<stack summary from _about.md>"
  project_conventions: "<key conventions from _about.md / guides>"
  knowledge_summary: "<one line per loaded knowledge module>"
  architecture_summary: "<brief from Architecture Overview topic>"
  current_status: "<what's in progress from status.md>"
  scope_text: |
    <full scope verbatim — do not paraphrase>
  identified_tasks:
    - id: 1
      raw_text: "<original text for this task>"
    - id: 2
      raw_text: "<original text>"
  artifacts:
    - scope_text
    - architecture_overview
    - conventions
    - current_status
  constraints:
    - Work with what's described — don't invent requirements
    - Every classification must cite evidence from the scope text
    - Stay in your lane
```

## Phase 2: Parallel Analyzers

Spawn 4 agents in parallel. Each receives the YAML context verbatim. Analyzer discipline follows the reviewer-side spirit of [verification](../_shared/verification.md): claims cite evidence from the scope text; unsure = flag as unclear/question, don't force a conclusion.

### Agent 1: task-classifier (prefix: CL)

For each task in the scope, determine:

- **Type:** epic / story / task / investigation / unclear
  - epic: multiple independent deliverables, weeks of work
  - story: single deliverable, days of work
  - task: small, focused change, hours of work
  - investigation: need to research before planning
  - unclear: insufficient information to classify
- **Size:** S / M / L / XL (relative effort)
- **Sub-flow hint:** feature-development / data-pipeline / integration / bug-investigation / refactoring-migration
- **Confidence:** high / medium / low (how sure about the classification)

Output:
```yaml
agent: task-classifier
tasks:
  - id: 1
    type: story
    size: M
    sub_flow: feature-development
    confidence: high
    rationale: "task describes adding new UI + backend endpoint"
  - id: 2
    type: epic
    size: XL
    sub_flow: refactoring-migration
    confidence: medium
    rationale: "migration scope unclear — could be narrow or broad"
```

### Agent 2: dependency-mapper (prefix: DM)

Build a directed dependency graph between tasks:

- **depends_on:** Task A cannot start until Task B is done (A depends on B)
- **parallel:** Tasks A and B can run simultaneously
- **conflicts:** Tasks A and B touch the same area — should not run in parallel
- **enables:** Task A creates infrastructure that Task B needs

Flag:
- Circular dependencies (A -> B -> A)
- Contradictions (A and B conflict but the scope says do them simultaneously)
- External dependencies (task needs something outside the project)

Output:
```yaml
agent: dependency-mapper
graph:
  - from: 2
    to: 1
    type: depends_on
    reason: "auth migration (2) changes auth module that dashboard (1) consumes"
  - from: 1
    to: 3
    type: parallel
    reason: "independent areas of codebase"
flags:
  - type: external_dependency
    task: 2
    detail: "OAuth2 provider setup required — who handles this?"
```

### Agent 3: risk-estimator (prefix: RE)

For each task, assess:

- **Effort risk:** how confident is the size estimate? (high/medium/low confidence)
  - high: well-defined scope, known technology, similar work done before
  - low: vague scope, unknown tech, never done anything similar
- **Technical risk:** is the technology/approach well understood?
- **Dependency risk:** does this depend on external systems, teams, or decisions?
- **Change risk:** how likely is scope creep? How much will this touch?

Output per task:
```yaml
agent: risk-estimator
tasks:
  - id: 1
    effort_confidence: high
    technical_risk: low
    dependency_risk: medium
    change_risk: low
    flags: []
  - id: 2
    effort_confidence: low
    technical_risk: high
    dependency_risk: high
    change_risk: high
    flags:
      - "migration scope could expand significantly"
      - "OAuth2 provider not specified"
```

### Agent 4: unknowns-detector (prefix: UN)

For each task, identify what we don't know:

- **Missing knowledge:** technologies or patterns we don't have knowledge modules for
- **Missing artifacts:** files, systems, or repos referenced but not available
- **Missing stakeholder input:** decisions, mockups, specs, data samples we need from someone
- **Missing decisions:** architecture choices or design decisions that must be made before starting
- **Blackbox dependencies:** external systems with limited/no documentation

Output:
```yaml
agent: unknowns-detector
unknowns:
  - task: 1
    type: missing_input
    detail: "UI mockups for dashboard — not referenced in scope"
    impact: blocks_design
  - task: 2
    type: missing_decision
    detail: "which OAuth2 provider? Google, Auth0, custom?"
    impact: blocks_architecture
  - task: 2
    type: missing_knowledge
    detail: "no knowledge module for OAuth2 flow in this stack"
    impact: slows_implementation
```

## Phase 3: Verification

Spawn a verification agent. Its stance, per [verification](../_shared/verification.md), is adversarial refutation — for each analyzer claim, try to prove it wrong; it survives only if the refutation fails. Check:

- File paths or systems referenced by analyzers actually exist (or don't) — verify, don't trust
- Dependencies between tasks are logically sound
- Risk assessments are consistent with the scope text
- No fabricated unknowns (the scope actually lacks what the agent claims is missing — re-read the scope text in full to confirm)

Mark each finding `verified` or `false_positive` with a specific reason. Only verified results feed the synthesis; report stats honestly (`X claims raised, Y verified, Z refuted`).

## Phase 4: Synthesis

Combine verified results into a structured execution plan.

### Execution plan

Ordered list of tasks with rationale for the order:

```markdown
## Execution Plan

1. **T-003: Fix pagination bug** (S, task, low risk) — no dependencies, quick win, builds familiarity
2. **T-001: User dashboard** (M, story, medium risk) — depends on auth being stable
3. **T-002: Auth migration to OAuth2** (XL, epic, high risk) — complex, needs decisions first

Critical path: T-002 (blocks T-001 if auth module changes are needed)
Parallelizable: T-003 can run alongside T-002 planning
```

### Questions for stakeholders (MANDATORY)

This section is ALWAYS required. If zero questions emerge, re-check — something was missed.

```markdown
## Questions for Stakeholders

### Blocking (need answer before starting)
1. <question> — blocks <task> because <reason>
2. <question> — blocks <task>

### Clarifying (affect design, not blocking)
1. <question> — affects <task> design
2. <question>

### Confirmation (assumptions we're making)
1. We assume <assumption> — correct? (affects <task>)
2. We assume <assumption> — correct?
```

### Task summary table

```markdown
## Tasks

| ID | Name | Type | Size | Risk | Sub-flow | Dependencies |
|---|---|---|---|---|---|---|
| T-001 | User dashboard | story | M | medium | feature | T-002 (partial) |
| T-002 | Auth migration | epic | XL | high | refactoring | external |
| T-003 | Pagination fix | task | S | low | bug | none |
```

## Step 5 — Write Outputs

Formatting per [obsidian-format](../_shared/obsidian-format.md); content in the project's `language`.

1. **Research document:** write `{base_path}/research/scope-analysis-<YYYY-MM-DD>.md` with the full execution plan, dependency graph, questions, and task summary. Write directly (this is a new research artifact, not a topic — see [vault-structure](../_shared/vault-structure.md) for the `research/` folder). Frontmatter `type: research` equivalent per the vault's conventions.
2. **Task topics:** for each identified task, create a topic via the `obsidian-topic` skill:
   - Name: `T-<NNN> <Task Name>`
   - Content: classification, size, dependencies, risks, unknowns from the analysis
   - Status: `scoped` (not yet planned)
3. **Session log:** via the `obsidian-session` skill — note that scope analysis was performed.
4. **Status update:** via the `obsidian-status` skill — add the new tasks to the features table.

## Step 6 — Report

```
Scope analyzed: <N> tasks

Classification:
  Epics: <count>
  Stories: <count>
  Tasks: <count>
  Investigations: <count>
  Unclear: <count>

Execution plan: research/scope-analysis-<date>.md
Task topics: T-001 through T-<NNN>

Critical path: <summary>
Total questions: <M>
  Blocking: <count>
  Clarifying: <count>
  Confirmation: <count>
```

Then the [handoff](../_shared/handoff.md) block. Typical "Next": send the blocking questions to stakeholders, then `/task-planning T-<first>` when ready to start. Run the [self-check](../_shared/self-check.md) on the directly written research document (frontmatter parses, wikilinks resolve, tables are pipe tables); the topic/session/status writes are self-checked by their own skills.

## Rules

- **Questions output is MANDATORY.** If the questions section is empty, the analysis missed something. Every incoming scope has unknowns — making them explicit is the primary value of this skill.
- **Unclear tasks are first-class.** Don't force-classify ambiguous tasks. Label them "unclear" with specific notes on what information is needed to classify them.
- **Parallel agents, not sequential.** Run all 4 analyzers simultaneously.
- **Verbatim preservation.** Preserve the original scope text in the research document and in task topics. Don't paraphrase — the user's words and the client's words matter.
- **Mark blackbox dependencies explicitly.** External systems, services without documentation, third-party APIs with unknown behavior — flag them clearly.
- **One topic per task.** Even if tasks seem small. Individual topics make it possible to track each through the full planning-implementation-verification cycle.
- **T-NNN IDs are vault-internal.** They organize topics and the execution plan; they must not leak into commit messages, PR titles/descriptions, or code comments (client tracker IDs are used there instead).
- **No estimation of time.** Classify by relative size (S/M/L/XL) and risk, but do not estimate hours or days.
