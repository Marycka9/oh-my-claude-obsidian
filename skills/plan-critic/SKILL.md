---
name: plan-critic
description: Critique a task plan using 4 parallel specialist critic agents (implementation-skeptic, regression-critic, scope-critic, testability-critic) plus a verification pass that kills false positives, producing a BLOCKER/SHOULD-FIX/CONSIDER/CLEAR verdict. Use when task-planning invokes it as a sub-skill, or standalone on a topic that already has a Plan section. Do not use for arbitrary external plans or design docs (plan-review) or for reviewing code (code-review).
---

# plan-critic

Finds weaknesses, gaps, and risks in a task plan before implementation begins. Uses the 4-phase pattern: build context, parallel critics, verification, synthesis.

Primarily invoked as a sub-skill from `task-planning`. Can also be run standalone on any plan topic.

Shared references: [config-resolution](../_shared/config-resolution.md), [verification](../_shared/verification.md), [handoff](../_shared/handoff.md).

**CRITICAL:** This skill runs autonomously. Do not ask the user questions during the critique. Work with the provided context only.

## Input

### When called from task-planning (primary use)

The calling skill passes plan content directly in the conversation. Extract:
- Task name
- Task type (feature-development / data-pipeline / integration / bug-investigation / refactoring-migration)
- Plan text (verbatim)
- Test plan text
- Pre-mortem text
- Project stack summary
- Architecture overview (if available)

### When called standalone

`/plan-critic <topic-name-or-path>`

1. Resolve the project per [config-resolution](../_shared/config-resolution.md).
2. Read stack info and `knowledge_deps` from `{base_path}/_about.md` (never from the code repo's CLAUDE.md).
3. Read the topic file at `{base_path}/topics/<topic>.md`.
4. Extract Plan, Test Plan, and Pre-mortem sections from the topic.
5. If the topic has no Plan section, stop: `"No plan found in topic. Run /task-planning first."`

## Phase 1: Build Shared Context

Prepare a YAML context block that all specialist agents will receive verbatim. This block contains artifacts, not conclusions.

```yaml
context:
  mode: plan_critique
  task_name: "<name>"
  task_type: "<type>"
  project_stack: "<stack summary from _about.md>"
  artifacts:
    - plan
    - test_plan
    - pre_mortem
    - project_architecture
  constraints:
    - Trust the context provided — do not request additional files
    - Focus on the plan as written, not as you think it was intended
    - Output findings in the structured YAML format specified below
    - Stay in your lane — only flag issues in your specialization area
    - Do not generate findings without specific evidence from the plan

plan: |
  <full plan text, verbatim>

test_plan: |
  <full test plan text, verbatim>

pre_mortem: |
  <full pre-mortem text, verbatim>

project_architecture: |
  <architecture summary — 2-3 paragraphs max, from Architecture Overview topic or _about.md>
```

**Critical rule:** do NOT include the planning discussion history. Agents see only the final plan. This prevents cognitive bias ("the plan seems good because the discussion was productive").

## Phase 2: Parallel Specialist Critics

Spawn 4 agents in parallel using the Agent tool (Antigravity: `invoke_subagent`, see [runtime](../_shared/runtime.md)). Each receives the YAML context block verbatim, its specialist instructions below, plus the reviewer-side rules from [verification](../_shared/verification.md): unsure = QUESTION, not a finding; every finding carries specific evidence; and any fix suggestion that relies on a helper, library, or idiom must be confirmed to exist in the project (grep) or explicitly labeled `(new pattern — not currently used in this project)` and framed as optional. For a plan critique, "read enough context" means: read the entire plan, test plan, and pre-mortem before flagging anything — never judge from one section alone.

Each agent must output findings in this format:

```yaml
agent: <agent-name>
verdict: CLEAR | FINDINGS
findings:
  - id: <PREFIX>-<N>
    severity: CRITICAL | IMPORTANT | MINOR
    title: "<short title>"
    evidence: "<exact quote or specific reference from the plan>"
    issue: "<what is wrong or missing>"
    impact: "<concrete consequence if not addressed>"
    suggestion: "<specific fix, not vague advice>"
```

If an agent has no findings, it outputs `verdict: CLEAR` with an empty findings list. Uncertainties that could not be verified are reported as QUESTION items, never as CRITICAL/IMPORTANT findings.

### Agent 1: implementation-skeptic (prefix: IS)

You are reviewing a task plan for technical correctness and completeness. You are skeptical — you assume things will go wrong unless the plan explicitly addresses them.

Check for:
- **Inputs:** are all data sources, APIs, configs, and dependencies explicitly named? Are their schemas/contracts described?
- **Outputs:** are all outputs (files written, APIs called, DB changes, side effects) listed? Are their expected formats described?
- **Failure modes:** what happens when a dependency is unavailable? When input is malformed? When a write fails partway?
- **Race conditions:** are there concurrent access patterns? What prevents duplicate processing?
- **Idempotency:** what happens if this task's code runs twice? Is that safe or destructive?
- **Invariants:** what must always be true? Where in the plan is that enforced?
- **Edge cases:** are boundary conditions enumerated? Empty input, max size, special characters, timezone issues?

Severity guide:
- CRITICAL: missing failure handling that will cause data loss or corruption in production
- IMPORTANT: missing edge case that will cause bugs under realistic conditions
- MINOR: missing consideration that is low-probability or easily caught in testing

### Agent 2: regression-critic (prefix: RC)

You are reviewing a task plan for regression risk — what existing functionality might break.

Check for:
- **Assumptions about existing behavior:** does the plan rely on current system behavior that isn't guaranteed (not in a contract/spec)?
- **Shared resources:** does the plan touch shared DB tables, queues, caches, config files? Could concurrent systems be affected?
- **Backward compatibility:** will existing consumers of modified APIs/events/schemas still work?
- **Migration safety:** are DB/schema changes reversible? What's the rollback path?
- **Side effects:** could changes to one service cause unexpected behavior in another?
- **Dependency changes:** are library/package updates safe? Any known breaking changes?

Severity guide:
- CRITICAL: change will break existing functionality with no migration path described
- IMPORTANT: potential breakage that the plan doesn't address but could be mitigated
- MINOR: theoretical risk that is unlikely but worth noting

### Agent 3: scope-critic (prefix: SC)

You are reviewing a task plan for scope alignment — does it match what was asked, nothing more, nothing less.

Check for:
- **Coverage gaps:** is every requirement from the task description addressed in the plan?
- **Scope creep:** is the plan doing more than was asked? Unnecessary abstractions, premature optimization, over-engineering?
- **Hidden dependencies:** does the plan assume work that isn't part of this task? Other tasks, other teams, infrastructure changes?
- **Missing work:** is there work implied by the plan that isn't explicitly listed? (e.g., plan mentions "update the dashboard" but no dashboard work is scoped)
- **Out-of-scope that should be in-scope:** critical adjacent work that the task omits but will be needed for the feature to actually work?

Severity guide:
- CRITICAL: major requirement not covered by plan, or critical adjacent work missing
- IMPORTANT: scope creep that adds significant effort, or minor gap in coverage
- MINOR: slight over-engineering or optional scope that could be deferred

### Agent 4: testability-critic (prefix: TC)

You are reviewing a task plan's test strategy — can the implementation actually be verified?

Check for:
- **Test plan achievability:** can each listed test actually be written? Are the required test fixtures/mocks realistic?
- **Untestable portions:** are there parts of the implementation that the test plan doesn't cover? Why?
- **Edge case coverage:** does the test plan cover the edge cases listed in the plan and pre-mortem?
- **Integration test feasibility:** can integration tests run without the full production environment? Are mocks/stubs sufficient?
- **E2E verification:** is there a way to verify the complete feature works end-to-end?
- **Observability gaps:** if something fails in production, will there be enough logging/metrics to diagnose it?
- **Blind spots:** what could go wrong that no test in the plan would catch?

Severity guide:
- CRITICAL: significant portion of the implementation has no verification strategy
- IMPORTANT: test plan has gaps that could miss realistic bugs
- MINOR: additional test would be nice but existing coverage is probably sufficient

## Phase 3: Verification

After all 4 agents return, spawn a single verification agent. Its job is to eliminate false positives. It follows the verifier-side rules of [verification](../_shared/verification.md): its stance is **refutation** — for each finding it actively tries to prove it wrong, and a finding survives only if the refutation attempt fails. "Probably fine" is not a verdict. (The diff-coverage rule does not apply here — the artifact under review is a plan, not a diff; "read the full context" means re-reading the whole plan around the cited section.)

### Verification agent input

- The plan, test plan, and pre-mortem text (verbatim)
- All findings from all 4 critics (combined)

### Verification agent instructions

For each finding:

1. **Check evidence validity:** the finding cites specific text or a specific section from the plan. Verify that the cited text actually exists in the plan and says what the finding claims it says.
   - If the evidence is fabricated or misquoted -> `false_positive`, reason: "cited evidence not found in plan"
   - If the evidence is taken out of context -> `false_positive`, reason: "evidence misinterpreted — plan addresses this in [section]"
2. **Check for addressed concerns:** search the plan for language that addresses the finding. The critic may have missed a section.
   - If the plan explicitly handles the concern -> `false_positive`, reason: "plan addresses this in [section]: [quote]"
3. **Check finding quality:** is the issue specific and actionable, or vague hand-waving?
   - If the finding is generic ("should consider error handling") with no specific gap identified -> `false_positive`, reason: "finding is too vague to act on"
4. **Check the suggestion:** if the finding proposes a fix relying on a specific pattern/helper/library, verify (grep the project) that the pattern exists there. Nonexistent pattern -> downgrade or strip the suggestion (the finding may survive, but the fix must not mislead).
5. If none of the above apply -> `verified`, stating in one line why the refutation failed.

Findings with no specific evidence (general architectural observations) are automatically `verified` — they cannot be evidence-checked but may still be valuable. Per [verification](../_shared/verification.md), label them `observation` and never CRITICAL.

### Verification agent output

```yaml
verification:
  - finding_id: IS-1
    status: verified
  - finding_id: RC-1
    status: false_positive
    reason: "plan addresses this in Transform section: 'malformed records are routed to DLQ'"
  - finding_id: SC-2
    status: verified
```

## Phase 4: Synthesis

### Rules

Per the synthesis-side rules of [verification](../_shared/verification.md):

- **Only include verified findings.** Drop all false_positive findings completely. Do not mention them individually; count them in the stats line.
- **Compute verdict from verified findings:**
  - Any CRITICAL verified -> **BLOCKER** (plan is not approved, must revise)
  - Any IMPORTANT verified -> **SHOULD-FIX** (plan approved with required revisions before implementation)
  - Only MINOR verified or no findings -> **CONSIDER** (plan approved, optional improvements noted)
  - No verified findings at all -> **CLEAR** (plan approved without comment)
- **Group by severity**, not by agent.
- **Deduplicate:** if multiple critics flag the same underlying issue, merge into one finding. Note agreement: "(flagged by: implementation-skeptic, scope-critic)".
- **Preserve specific evidence.** Every finding in the output must include its evidence quote.
- **Report verification stats honestly:** `X findings raised, Y verified, Z refuted`.

### Output format

```markdown
# Plan Critique: <Task Name>

## Verdict: BLOCKER | SHOULD-FIX | CONSIDER | CLEAR

## Summary
<1-2 sentences on overall plan quality and the main concerns, if any.>
<X findings raised, Y verified, Z refuted.>

## CRITICAL (Blockers)

### <Issue title>
**Flagged by:** <agent(s)>
**Evidence:** "<quote from plan>"
**Issue:** <what is wrong or missing>
**Impact:** <concrete consequence>
**Recommendation:** <specific fix>

---

## IMPORTANT (Should Fix)

### <Issue title>
**Flagged by:** <agent(s)>
**Evidence:** "<quote from plan>"
**Issue:** <what is wrong or missing>
**Impact:** <consequence if not addressed>
**Recommendation:** <specific fix>

---

## MINOR (Consider)

- **<issue title>** — <detail text> _(from: <agent>)_

---

## Questions
- <unverifiable uncertainty raised by a critic — for the user to confirm>

---

## Positive Observations
- <strength noted by critics> _(from: <agent>)_
```

Omit empty severity sections. If the verdict is CLEAR, output only:

```markdown
# Plan Critique: <Task Name>

## Verdict: CLEAR

Plan reviewed by 4 specialist critics. No actionable findings.
```

## Return to caller

When invoked from `task-planning`, the critique output is shown to the user. Task-planning then:

- **BLOCKER:** shows the critique, asks the user to revise the plan, loops back to planning. The plan is NOT saved to the vault until blockers are resolved.
- **SHOULD-FIX:** shows the critique, asks the user to acknowledge or address each IMPORTANT finding. Can proceed once the user confirms.
- **CONSIDER:** shows the critique as informational. Proceeds to save.
- **CLEAR:** briefly notes "Plan approved by critic." and proceeds.

When invoked standalone (`/plan-critic <topic>`), display the critique directly — verdict line first, then the [handoff](../_shared/handoff.md) block. No further action is taken.

## Rules

- **Never ask user questions.** Work with the provided context. If context is insufficient, note it as a finding ("insufficient context to evaluate X"), do not prompt.
- **Never request additional files.** The context is what it is.
- **Never modify the plan.** Only critique. Suggestions go in findings, not edits to the plan.
- **Isolated context.** Agents must not have access to the planning discussion — only the final plan text. This is a deliberate design choice to avoid cognitive bias.
- **Parallel execution.** All 4 critic agents run simultaneously. Do not run them sequentially.
- **Verification is mandatory.** Never skip the false-positive filter ([verification](../_shared/verification.md)). LLMs frequently fabricate issues in plans they haven't fully read.
- **Output structure is strict.** Task-planning depends on parsing the verdict line. Do not vary the format.
- **Specificity over volume.** 3 well-evidenced findings are worth more than 10 vague ones. Each finding must cite specific text from the plan.
