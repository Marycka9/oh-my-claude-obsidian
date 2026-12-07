---
name: task-planning
description: Full planning workflow for a single task - validate inputs, detect task type, run type-specific planning, design the test plan before code, pre-mortem risks, critique the plan with isolated agents, optionally break into iterations. Output is a comprehensive topic document ready for implementation. Use when starting work on a new task, when asked to "plan" a feature/pipeline/integration/bug fix/migration, or to continue planning an existing topic. Do not use for reviewing an external plan (plan-review), splitting an epic into stories (epic-breakdown), or slicing work into PRs (delivery-planning).
---

# task-planning

The most important skill in the system — most daily work starts here. Runs the full planning pipeline for one task and saves the result as a topic document.

Shared references: [config-resolution](../_shared/config-resolution.md), [vault-structure](../_shared/vault-structure.md), [obsidian-format](../_shared/obsidian-format.md), [handoff](../_shared/handoff.md).

## Arguments

`$ARGUMENTS` is the task name or reference: `/task-planning "Media section MVP"`, `/task-planning T-002`.

- If the task already has a topic in `topics/`, load and continue from it.
- If new, a new topic is created at the end.

## Step 1 — Configuration and Context Load

Resolve the project per [config-resolution](../_shared/config-resolution.md). Not initialized -> stop: `"Project not initialized. Run /obsidian-init first."` Never read or write the code repo's CLAUDE.md.

Load project context (skip silently if missing):

1. **`{base_path}/_about.md`** — full read: stack info (languages, frameworks, infra), conventions (linters, test framework, generated file patterns), client preferences (pr_size_limit, review_style — needed later for delivery-planning), `knowledge_deps` frontmatter.
2. **`{base_path}/hot.md`** — current project state.
3. **Existing topic** — if `$ARGUMENTS` matches a topic in `{base_path}/topics/`, read it.
4. **`{base_path}/topics/Architecture Overview.md`** — if it exists.
5. **Recent decisions** — frontmatter of the 5 most recent files in `{base_path}/decisions/`.
6. **`{base_path}/guides/_index.md`** — list only, to know which project guides exist.

Report briefly what context was loaded, then proceed.

## Phase 0: Input Completeness Check

**This is a blocking gate.** Do not proceed to planning if critical inputs are missing. This phase exists because of a recurring problem: plans made without complete inputs lead to rework during implementation.

### General inputs (always check)

- [ ] Task description exists and is clear enough to determine scope
- [ ] Task type is determinable (see Phase 1 types)
- [ ] Project context is loaded (architecture, conventions — at minimum the project's `_about.md` must exist)

### How to check type-specific inputs

After detecting the task type in Phase 1, check these additional inputs. If Phase 0 runs before type detection, use the general checks first, detect type, then run type-specific checks before proceeding to Phase 2.

**Feature development:**
- [ ] UI mockups referenced or described (if task mentions UI/frontend)
- [ ] Data model changes identified (if task touches DB)
- [ ] i18n requirements known (if project is multilingual)

**Data pipeline:**
- [ ] Source data format and schema described or sample available
- [ ] Target/sink schema known
- [ ] Trigger mechanism identified (cron, event, manual)
- [ ] SLA/performance requirements stated

**Integration:**
- [ ] External API documentation available or referenced
- [ ] Auth method known
- [ ] Rate limits and quotas known
- [ ] Sandbox/test environment available

**Bug investigation:**
- [ ] Reproduction steps exist
- [ ] Affected component identified
- [ ] Error messages or logs available

**Refactoring/migration:**
- [ ] Current state documented
- [ ] Desired end state described
- [ ] Backward compatibility requirements known

### If critical inputs are missing

```
Cannot proceed: missing critical inputs.

Missing:
  - <input 1>: <why it's needed>
  - <input 2>: <why it's needed>

Options:
  1. Provide the missing inputs now (paste, link, or describe)
  2. Create placeholder topic with "blocked: waiting for inputs" status
  3. Proceed at own risk (NOT recommended) — type "proceed anyway"
```

Wait for user response. Do not silently skip.

### If all inputs are present

```
Input check passed. Starting planning for: <task name>
```

## Phase 1: Task Type Detection

Analyze the task description for signals:

| Type | Signals |
|---|---|
| feature-development | "add", "build", "implement", "create" on existing system |
| data-pipeline | "ETL", "ingest", "pipeline", "process data", "Spark", "Iceberg", "Parquet" |
| integration | "integrate with", "call API", "webhook", "connect to", "sync with" |
| bug-investigation | "fix", "breaks when", "error in", "not working", "debug", "regression" |
| refactoring-migration | "refactor", "migrate", "upgrade", "replace X with Y", "move to" |

If ambiguous, ask:

```
Task could be:
  1. feature-development
  2. data-pipeline
  (or describe more to help me classify)
```

Default to `feature-development` if the user says "just plan it".

For bug-investigation tasks, the `find-root-cause` skill of this plugin is the natural companion: if the root cause is not yet known, run it (or fold its investigation discipline into Phase 2) before planning the fix.

## Phase 2: Planning (type-specific)

Run the planning phase with questions and structure specific to the detected type. This is an interactive phase — ask the user questions as needed. Capture answers verbatim.

### Feature development

Work through these areas:
- **User scenarios** — who uses this, what flows exist? If UI: describe screens, reference mockups.
- **Data model changes** — new tables/columns? Schema changes? Migrations?
- **Backend services touched** — which services, what changes in each?
- **API contracts** — new endpoints? Changes to existing? Request/response schemas.
- **i18n** — new strings? Translation workflow?
- **Implementation approach** — high-level how. Which patterns to follow, which to avoid.

### Data pipeline

Work through:
- **Source** — format, schema (capture verbatim), volume, arrival rate, location
- **Sink** — target schema, partitioning strategy, write mode (append/overwrite/upsert)
- **Transform** — business logic, field mappings, edge cases in data
- **Schedule** — cron / event-driven / manual trigger
- **State management** — idempotency, exactly-once vs at-least-once, recovery from partial failures
- **Data quality** — validation rules, null handling, monitoring, alerting
- **Dependencies** — any blackbox services? External systems with no access? Mark explicitly.
- **Backfill / replay** — can historical data be reprocessed? How?

### Integration

Work through:
- **External system** — API docs location, auth method (OAuth, API key, etc.)
- **Contract** — request/response schemas, error codes and their meaning
- **Rate limits and quotas** — documented limits, backoff strategy
- **Retry strategy** — which errors are retryable, max attempts, backoff
- **Idempotency** — does their API support idempotent requests?
- **Webhook handling** — if applicable: verification, replay, ordering
- **Testing** — sandbox vs production, how to test without side effects
- **Credential management** — where stored, how rotated

### Bug investigation

Work through:
- **Symptoms** — exact error messages, logs, user reports
- **Reproduction steps** — minimal steps to reproduce
- **Affected components** — which services, which code paths
- **Hypothesis** — likely root cause(s), ranked by probability
- **Investigation plan** — what to check, in what order, what would confirm/deny each hypothesis (delegate the actual investigation to the `find-root-cause` skill when appropriate)
- **Regression strategy** — test that would have caught this bug

### Refactoring/migration

Work through:
- **Current state** — what exists now, why it needs to change
- **Desired state** — what it should look like after
- **Scope of change** — files, modules, services affected
- **Migration strategy** — big-bang vs gradual, feature flags needed?
- **Backward compatibility** — what breaks, how to maintain compat during transition
- **Rollout plan** — order of changes, checkpoints
- **Rollback plan** — how to revert if something goes wrong
- **Verification** — how to confirm the migration is correct

### Verbatim rule

Capture the discussion as it happens. Do not collapse 5 points into 2. Do not abstract specific names, versions, or numbers into generalities. Follow the same verbatim preservation rule as the `obsidian-topic` skill.

## Phase 3: Test Plan (BEFORE code)

Design tests before writing code. This is deliberate — tests designed after code tend to test what was built rather than what should have been built.

### Common sections (all task types)

- **Unit tests** — which functions/methods to test, happy path + edge cases. List each test as a checkbox item.
- **Integration tests** — which components interact, mocks vs real dependencies.
- **E2E / manual verification** — user-level scenarios with expected results.
- **Regression checks** — what existing functionality could break, which existing tests to verify.
- **Non-functional** — performance thresholds, security checks, load limits.

### Type-specific additions

- **Data pipeline:** add **Data Quality tests** — schema validation, row count assertions, null rate checks, value distribution sanity.
- **Integration:** add **Contract tests** — verify handling of all documented error codes, verify request format matches API spec.
- **Bug investigation:** the main output IS a **Regression test** — a test that would have caught this bug.
- **Refactoring:** add **Equivalence tests** — verify before-and-after behavior is identical for defined inputs.

### Output structure

```markdown
## Test Plan

### Unit
- [ ] `test_parse_valid_input` — valid JSON returns expected struct
- [ ] `test_parse_malformed` — malformed JSON returns specific error with line number
- [ ] `test_parse_empty` — empty input returns empty result, not error

### Integration
- [ ] Reads from mock GCS bucket, writes to test Iceberg table
- [ ] ...

### E2E
- [ ] Full pipeline on sample data produces expected output file
- [ ] ...

### Regression
- [ ] Existing <service> tests still pass
- [ ] ...

### Non-functional
- [ ] Processing 10K records completes under 30s
- [ ] ...
```

## Phase 4: Pre-mortem

Imagine it is 3 months later and the feature has broken in production. Why?

Brainstorm failure scenarios. For each, note likelihood and mitigation. Reference gotchas from `{vault_path}/knowledge/<tech>/gotchas.md` if the knowledge module exists.

Prompts:
- What could fail in production but work fine in dev/staging?
- What assumptions are we making about the environment, data, or dependencies?
- What unknowns are we not accounting for?
- What scale-related issues could emerge?
- What data edge cases might not appear in tests but exist in production?

### Output structure

```markdown
## Pre-mortem & Risks

### High likelihood
- <risk> — mitigation: <how to prevent or detect>

### Medium likelihood
- <risk> — mitigation: <how>

### Low likelihood but high impact
- <risk> — mitigation: <how>

### Accepted risks (documented decisions)
- <risk we're choosing to accept> — rationale: <why>
```

## Phase 5: Plan-critic invocation

Invoke the `plan-critic` skill of this plugin as a sub-skill using the Agent tool (Antigravity: `invoke_subagent` with the plan-critic SKILL.md path in the prompt, see [runtime](../_shared/runtime.md)). The agent receives ONLY the plan content — not the discussion history. This isolation is deliberate to avoid cognitive bias.

Pass to the agent:
- Task name and type
- Plan text from Phase 2 (verbatim)
- Test plan from Phase 3
- Pre-mortem from Phase 4
- Project stack summary (from `_about.md`)
- Architecture overview (if loaded)

Tell the agent to follow the `plan-critic` skill instructions.

### Handle the verdict

- **BLOCKER:** show the full critique to the user. Explain each blocker. Ask for plan revision. Loop back to Phase 2 to address blockers. Do NOT save to vault until blockers are resolved.
- **SHOULD-FIX:** show the critique. Ask the user to acknowledge or address each IMPORTANT finding. Can proceed once the user confirms they are aware and accept or will fix.
- **CONSIDER:** show the critique as informational. Proceed to save.
- **CLEAR:** note "Plan approved by critic — no findings." and proceed.

## Phase 6: Iteration Breakdown (optional)

For large tasks (user indicates, or the plan is clearly multi-week effort), break into 2-5 iterations.

Rules for iterations:
- Each iteration ends with a demo-able, working increment
- First iteration = MVP (minimum end-to-end flow, not minimum features)
- Each iteration has its own scope, test subset, and "done" definition
- No iteration should be open-ended

Ask the user to confirm the breakdown before finalizing.

```markdown
## Iterations

### Iteration 1 (MVP)
**Scope:** <what this delivers>
- <item>
- <item>
**Demo:** "<what you can show at the end>"

### Iteration 2
**Scope:** <what this adds>
- <item>
**Demo:** "<what's new>"

### Iteration 3
**Scope:** <finishing touches>
- <item>
**Demo:** "<production-ready state>"
```

Skip this phase if the task is small enough to deliver in one go. Ask the user if unsure. If the task is clearly an epic (multiple independent deliverables), suggest the `epic-breakdown` skill as the follow-up instead of stretching iterations.

## Step 7 — Write via persistence layer

Invoke the persistence skills of this plugin to save artifacts. Do NOT write vault files directly.

1. **`obsidian-topic`** with the full plan content:
   - If new topic: create `topics/<Task Name>.md` with all sections (Plan, Test Plan, Pre-mortem, Iterations, Open Questions)
   - If appending to existing topic: append with today's date in the History section
   - Topic frontmatter includes: `status: planned`, `type: topic`, `task_type: <detected type>`
2. **`obsidian-session`** — note that planning was done for this task (unless a session was already written today)
3. **`obsidian-decision`** — for any architectural decisions made during the planning discussion. One decision record per significant choice.

Formatting per [obsidian-format](../_shared/obsidian-format.md); content in the project's `language`.

## Step 8 — Report

```
Task planning complete: <task name>

Topic: topics/<Task Name>.md
Status: planned
Task type: <type>
Plan-critic verdict: <verdict>

Sections in topic:
  - Plan
  - Test Plan (<N> test items)
  - Pre-mortem & Risks (<M> risks identified)
  - Iterations (<K>, if applicable)
  - Open Questions (<L>, if any)
```

Then the [handoff](../_shared/handoff.md) block. Typical "Next": `/delivery-planning "<task name>"` to plan the PR breakdown, `/epic-breakdown "<task name>"` if the scope proved epic-sized, or start implementation directly.

## Rules

- **Never skip Phase 0 (input completeness).** This is the primary defense against rework. Missing inputs caught here save days of implementation time.
- **Never skip Phase 5 (plan-critic).** Even if the plan seems obvious. The isolated critic catches blind spots the planner misses because they are too close to the solution.
- **Never write directly to the vault.** Always save via the `obsidian-topic`, `obsidian-session`, `obsidian-decision` skills.
- **Never touch the code repo's CLAUDE.md.** All configuration comes from the registry and `_about.md` per [config-resolution](../_shared/config-resolution.md).
- **Verbatim rule.** Capture specific names, versions, numbers, file paths, error messages. Do not collapse or abstract. If the user said 5 things, write 5 things.
- **Type-specific planning.** Do not apply the generic feature-development flow to a data-pipeline task. Detect the type and use the right questions.
- **Interactive.** This skill asks the user questions. Unlike validation skills, planning requires user input. But keep questions focused — don't ask what you can infer from context.
- **Test plan before code.** Phase 3 comes before implementation for a reason. Tests designed after code are biased toward testing what was built, not what should work.
- **Iteration breakdown for large tasks.** If the plan is clearly multi-week, break it down. Don't leave it as one monolithic blob.
