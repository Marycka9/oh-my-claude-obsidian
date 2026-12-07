---
name: plan-review
description: Review an arbitrary plan before implementation - design document, spec, pasted idea. Stack-agnostic; 4 parallel reviewers (intent, risk, architecture, implementation) plus a verification pass, producing a READY TO IMPLEMENT / NEEDS REFINEMENT / MAJOR GAPS verdict. Use when reviewing an ad-hoc plan, design document, or pasted spec, or when a second opinion on a task-planning topic is wanted. Do not use for plans inside the task-planning flow (plan-critic handles that automatically) or for reviewing code (code-review).
---

# plan-review

Reviews any plan before implementation. Sibling of `plan-critic`, but works on any plan, not only task-planning outputs.

**Sibling relationship:** `plan-critic` is the sub-skill invoked by `task-planning` for plans created inside that pipeline. `plan-review` handles anything else — ad-hoc plans, pasted design docs, references to external specs. Both share the 4-phase pattern (context, parallel reviewers, verification, synthesis) and both apply the anti-hallucination discipline of [verification](../_shared/verification.md).

Shared references: [config-resolution](../_shared/config-resolution.md), [verification](../_shared/verification.md), [handoff](../_shared/handoff.md).

## Input

`$ARGUMENTS` is a plan reference: file path, topic name, or "the plan above" (conversation context).

Examples:
- `/plan-review /path/to/design.md`
- `/plan-review "Media Section Plan"` — looks in the current project's `topics/`
- `/plan-review research/plans/analytics-api-plan`
- `/plan-review` — uses conversation context (pasted text above)

If unclear, ask once: "What plan should I review? Paste text or point to a file."

## Step 1 — Configuration and Context Load

Resolve the project per [config-resolution](../_shared/config-resolution.md). If no project resolves, proceed in **standalone mode** (no vault context). Never read or write the code repo's CLAUDE.md.

Load project context (skip silently if missing):

1. **`{base_path}/_about.md`** — stack info, conventions, client preferences, `knowledge_deps` frontmatter.
2. **`{base_path}/hot.md`** — current project state.
3. **`{base_path}/topics/Architecture Overview.md`** — if it exists.
4. **Knowledge deps** — for each module in `knowledge_deps`, read `{vault_path}/knowledge/<module>/index.md`.

If the plan is standalone (no project context), work with the plan text alone. Note this is a greenfield review — fewer references available.

## Phase 1: Build Context (Orchestrator)

### Step 0: Runtime Tool Detection

Detect available tools before spawning agents.

For each tool applicable to the project stack:
- Attempt a health check
- Mark `available` or `unavailable`

```yaml
tools:
  gopls: available | unavailable
  pyright: available | unavailable
  tsserver: available | unavailable
```

Agents adapt: semantic navigation if a tool is available, Grep + Read fallback otherwise.

### Step 1: Parse Plan

- Parse for structure and intent
- Identify affected codebase areas
- Note stated requirements or constraints
- **No git history** — there's no code yet
- Keep scope bounded: max 6 affected areas, max 3 similar existing patterns

### Step 2: Extract

- **Goal:** what the plan aims to achieve
- **Approach:** how it proposes to achieve it
- **Affected areas:** code/services touched
- **Dependencies:** what the plan relies on
- **Stated constraints:** requirements or limitations

### Step 3: Load Project-Specific Context (if applicable)

If the plan references a specific project:
- Read the project's `_about.md` (stack, conventions)
- Read `topics/Architecture Overview.md` or a relevant architecture topic
- Read knowledge dep indexes (via the `knowledge_deps` frontmatter list)

### Context Output

```yaml
context:
  mode: plan_review
  scope: "<plan title or summary>"
  project: "<project name if applicable, else 'standalone'>"
  project_context: "<loaded from _about.md or 'none'>"
  constraints:
    - Pre-implementation review
    - Focus on feasibility and gaps
    - Anti-hallucination: do not invent findings
  artifacts:
    - plan_text
    - affected_areas
    - existing_patterns
  tools:
    gopls: available | unavailable
    # other detected tools
  plan:
    goal: "<what plan aims to achieve>"
    approach: "<high-level how>"
  affected_areas:
    - area: "<service/directory>"
      impact: "<how it's affected>"
  dependencies:
    - "<what plan relies on existing>"
  existing_patterns:
    - pattern: "<similar implementation>"
      path: "<where it exists>"

requirements:
  source: plan | design_document | conversation
  explicit:
    - "<explicit requirements mentioned>"
    - "<constraints mentioned>"

plan_text: |
  <full plan text>
```

## Phase 2: Parallel Reviewers

Spawn 4 reviewers in parallel via the Agent tool (Antigravity: `invoke_subagent`, see [runtime](../_shared/runtime.md)):

- **IR (intent-reviewer)** — does the plan address the stated intent clearly
- **RR (risk-reviewer)** — what could go wrong during implementation
- **AR (architecture-reviewer)** — structural soundness, fit with existing patterns
- **IM (implementation-reviewer)** — correctness, edge cases, completeness

Each reviewer receives:
1. The YAML context verbatim
2. The instruction: **"Pre-implementation plan review. Focus on feasibility, gaps, and risks. Use tools.<toolname> if available, otherwise Grep/Read. Anti-hallucination: do not invent issues; inconclusive is better than speculative."**
3. The reviewer-side rules from [verification](../_shared/verification.md): read enough of the plan and referenced code (full context, not fragments) before flagging; unsure = QUESTION, not a finding; fix suggestions must use patterns that exist in the project — grep to confirm, otherwise label `(new pattern — not currently used in this project)` and frame as optional.

### Reviewer output format

```yaml
agent: <reviewer-name>
status: CLEAR | FINDINGS | GAPS | DRIFT
findings:
  - id: <agent-prefix>-<number>
    severity: CRITICAL | IMPORTANT | MINOR
    title: "<short title>"
    evidence: "<quote from plan or reference>"
    issue: "<what's wrong>"
    impact: "<why it matters>"
    suggestion: "<how to fix>"
```

Note: the intent-reviewer can output `GAPS` (plan doesn't fully address intent) or `DRIFT` (plan addresses a different problem than stated) — these influence the synthesis verdict.

## Phase 3: Verification

A verification agent filters false positives per the verifier-side rules of [verification](../_shared/verification.md) — adversarial refutation: for each finding, actively try to prove it wrong; it survives only if the refutation fails.

1. For each finding, check evidence validity: does the cited plan text (or referenced code) exist and say what the finding claims? Read the full surrounding context, not just the quoted fragment.
2. Check whether the plan already addresses the concern in a section the reviewer missed.
3. If the finding proposes a fix, grep the project to confirm the proposed pattern exists; strip or downgrade suggestions built on nonexistent patterns.
4. Mark each finding `verified` (state why the refutation failed) or `false_positive` (state the refuting evidence). "Probably fine" is not a verdict.
5. Remove false positives from further processing. Findings without specific evidence pass as `observation`, never CRITICAL.

## Phase 4: Synthesis

### Synthesis Rules

- Frame as **feedback to improve the plan**
- Compute the verdict from severities:
  - Any CRITICAL verified -> **MAJOR GAPS**
  - Intent status is GAPS or DRIFT -> **NEEDS REFINEMENT**
  - Multiple IMPORTANT (no CRITICAL, no intent GAPS) -> **NEEDS REFINEMENT**
  - Only MINOR or no findings -> **READY TO IMPLEMENT**
- Identify gaps, risks, alternatives, strengths
- Do not invent findings; only verified findings reach the user
- Report verification stats honestly: `X findings raised, Y verified, Z refuted`

### Severity Labels

```
CRITICAL   Must address — fundamental flaw, missing critical piece, will cause failure
IMPORTANT  Should address — gap in plan, risk not mitigated, unclear approach
MINOR      Optional — nice to have, alternative consideration
```

### Output Format

```markdown
# Plan Review: <plan title>

---

## Strengths

- **<strength>** — <detail text> _(Intent, Architecture, Implementation)_
- **<strength>** — <detail text> _(Risk, Implementation)_

---

## Alternatives Considered (if relevant)

| Alternative | Trade-off | Recommendation |
|---|---|---|
| <alternative approach> | Pros: <...> / Cons: <...> | Consider / Stick with plan |

Omit section if no alternatives.

---

## Reviewers

Intent: CLEAR | FINDINGS | GAPS | DRIFT  |  Risk: CLEAR | FINDINGS  |  Architecture: CLEAR | FINDINGS  |  Implementation: CLEAR | FINDINGS

---

## Critical Gaps

### <Gap title> — <short summary>

**Area:** `<affected area>`
**Issue:** <what's missing>
**Impact:** <why this blocks implementation>
**Action:** <how to address>

---

## Important Gaps

### <Gap title>

**Area:** `<affected area>`
**Issue:** <what's missing or underspecified>
**Impact:** <what could go wrong>
**Action:** <how to address>

---

## Important Risks

### <Risk title>

**Area:** `<affected area>`
**Scenario:** <what could go wrong during implementation>
**Impact:** <consequence>
**Mitigation:** <how to reduce risk>

---

## Minor

- **<observation>** — <detail text> _(from: Architecture)_
- **<suggestion>** — <detail text> _(from: Implementation)_

---

## Questions to Resolve

- <Ambiguity needing clarification>
- <Decision to be made before coding>

---

## Suggested Refinements

Before implementing, address:
1. <Most critical gap or risk>
2. <Next priority>
3. <Nice to have>

---

## Verdict: READY TO IMPLEMENT | NEEDS REFINEMENT | MAJOR GAPS
```

### Clean output (plan is ready)

```markdown
# Plan Review: <plan title>

## Strengths
- **<strength>** — <detail text>

## Reviewers
Intent: CLEAR  |  Risk: CLEAR  |  Architecture: CLEAR  |  Implementation: CLEAR

No critical gaps or risks identified. Plan is ready for implementation.

## Minor Suggestions (optional)
- <nice-to-have refinement>

## Verdict: READY TO IMPLEMENT
```

After the review, end with the [handoff](../_shared/handoff.md) block (verdict line first).

## Edge Cases

### No existing patterns found
- Reviewers work with the plan text alone
- Note in synthesis that this is greenfield

### Ambiguous plan
- Identify specific ambiguities in "Questions to Resolve"
- Intent reviewer marks status as GAPS

### Very large plan
- Focus on the most critical components
- Note areas needing deeper review during implementation
- Break the critique by section if the plan has natural divisions

### Standalone plan (no project context)
- Work with plan text only
- Skip architecture / knowledge deps integration
- Flag that a greenfield review is narrower than a project-contextual review

### Plan references non-existent code or features
- intent-reviewer flags GAPS
- Other reviewers work around the missing referents

## Relationship to plan-critic

| Situation | Use |
|---|---|
| Inside the task-planning flow | plan-critic (automatic) |
| Ad-hoc plan review (design doc, idea vetting, pre-task-planning check) | plan-review |
| Second opinion on task-planning output (re-review a plan topic with fresh eyes) | plan-review |

## Rules

- **Anti-hallucination discipline:** evidence-based only, verification mandatory ([verification](../_shared/verification.md)), inconclusive beats speculative.
- **Runtime tool detection:** detect available tools in Phase 1; agents adapt.
- **Stack-agnostic core:** no hardcoded Go/Python/JS logic. Stack-specific patterns come from the project's `_about.md` and guides — never from the code repo's CLAUDE.md.
- **Parallel specialists, isolated context:** 4 reviewers in parallel, no chat history.
- **Verification mandatory:** Phase 3 filters false positives.
- **Structured output:** consistent format for human readability.
- **Do not propose fixes:** surface issues, recommend actions, but do not write fix code unless separately requested.
