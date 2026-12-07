---
name: task-verification
description: Post-implementation verification against the plan in the task's vault topic - tests from the test plan exist and pass, contracts hold, no regressions, vault synced with reality. Six parallel check agents plus an adversarial false-positive filter; produces a PASS / PASS WITH WARNINGS / BLOCKED verdict, saves the report to the vault, and updates topic status. Use after implementing a planned task, before marking it done or opening a PR. Do not use for reviewing a diff without a plan (code-review) or investigating bugs (find-root-cause).
---

# task-verification

Checks that what was built matches what was planned. Six parallel agents inspect the implementation from different angles; an adversarial verifier filters false positives; the verdict and full report land in the vault.

Shared references: [config-resolution](../_shared/config-resolution.md), [verification](../_shared/verification.md), [vault-structure](../_shared/vault-structure.md), [obsidian-format](../_shared/obsidian-format.md), [handoff](../_shared/handoff.md).

**CRITICAL:** Runs autonomously. Do not ask the user questions during analysis. Work with what you have; missing data is a finding, not a prompt.

## Arguments

The task reference (topic name) — required:

```
/task-verification "Media section MVP"
/task-verification T-002
```

## Step 1 — Configuration and context load

### Resolve configuration

Per [config-resolution](../_shared/config-resolution.md): registry lookup by cwd or explicit project. Not initialized -> stop: `"Project not initialized. Run /obsidian-init first."` Never read the code repo's CLAUDE.md.

### Load task context

1. Read the task topic: `{base_path}/topics/<Task Name>.md`. Not found -> stop: `"Topic not found: <name>. Run /task-planning first."`
2. Extract from the topic: **Plan section** (what was supposed to be built), **Test Plan section**, **Pre-mortem section**, **Files touched list** (if present), **task type** (frontmatter or plan content).
3. No plan section -> stop: `"No plan found in topic <name>. Cannot verify without a plan."`

### Get the diff

- Try `git diff main...HEAD` (fall back to `master`).
- If empty, use `git log --oneline -20` to identify task-related commits and diff from the commit before the first one.
- Record files changed and authored lines count.

### Load conventions

From the vault, never from the repo's CLAUDE.md:

1. `{base_path}/guides/review-profile.md` (if it exists) — stack, generated-file patterns, test runner/command, linter/command, known anti-patterns.
2. `{base_path}/_about.md` frontmatter — project settings.
3. Neither present -> auto-detect from the stack (go.mod -> `go test`/`golangci-lint`, pyproject.toml -> pytest/ruff, package.json -> its scripts, etc.). Missing tools are skipped silently, never fatal.

## Phase 1 — Build context

```yaml
context:
  mode: task_verification
  task_name: "<name>"
  task_type: "<from topic>"
  stack: "<from review profile or auto-detected>"
  conventions:
    generated_files: ["<patterns>"]
    test_framework: "<name>"
    test_command: "<command>"
    linter: "<name>"
    linter_command: "<command>"
  constraints:
    - Verify implementation against plan — do not ask user questions
    - Stay in your lane — only check what your specialization covers

evidence_discipline: |
  Mandatory for every agent (see _shared/verification.md, reviewer-side rules):
  - Every finding must cite specific evidence: file:line plus the relevant code
    snippet, a verbatim plan quote, or a test name. No vague findings.
  - Read enough code to be sure. Before flagging code, read the WHOLE enclosing
    function/method plus the call sites or definitions it depends on — never
    judge from the diff hunk alone. Before flagging a plan deviation, re-read
    the full plan section, not a fragment.
  - Not sure = QUESTION, not finding. If you could not trace enough context to
    stake the claim, report it as a QUESTION ("does X cover Y? I could not
    verify") — never as CRITICAL or IMPORTANT.
  - Do not generate findings you cannot substantiate. Suggested actions must
    use patterns that exist in this project (grep to confirm); otherwise label
    them "(new pattern — not currently used in this project)".

plan: |
  <plan section from topic, verbatim>

test_plan: |
  <test plan section, verbatim>

pre_mortem: |
  <pre-mortem section, verbatim>

git_diff_summary:
  authored_lines: <count>
  files_changed: [<files>]
  generated_excluded: [<files>]

diff: |
  <full git diff content>
```

## Phase 2 — Parallel checks

Spawn 6 agents in parallel via the Agent tool (Antigravity: `invoke_subagent`, see [runtime](../_shared/runtime.md)). Each receives the YAML context (including the `evidence_discipline` block) verbatim plus its check-specific instructions.

Output format for each agent:

```yaml
agent: <agent-name>
verdict: CLEAR | FINDINGS
findings:
  - id: <PREFIX>-<N>
    severity: CRITICAL | IMPORTANT | MINOR | QUESTION
    title: "<title>"
    evidence: "<file:line + snippet, plan quote, or test name>"
    context_read: "<functions/files/plan sections actually read in full>"
    issue: "<what's wrong>"
    impact: "<consequence>"
    action: "<what to do>"
```

### Agent 1: static-checks (prefix: ST)

Basic code hygiene on changed files:

- [ ] Linter passes (run `linter_command` if available; else skip silently)
- [ ] Type checker passes (if typed language and checker available)
- [ ] No TODO/FIXME without a ticket reference in changed files
- [ ] No debug prints (console.log, fmt.Println, print(), debug logging with test data) in non-test files
- [ ] No commented-out code blocks in changed files
- [ ] No obvious stubs (panic("not implemented"), bare pass, raise NotImplementedError) in non-test files

Unavailable tool -> note `"linter check skipped — tool not available"` as informational, not a finding.

### Agent 2: test-execution (prefix: TE)

Verify the test plan was followed:

- [ ] For each test plan item — does a corresponding test exist (search by test name pattern or described behavior)? Before flagging one as missing, read the candidate test files in full — the test may exist under a different name or cover the behavior indirectly.
- [ ] Run the test suite if possible (`test_command`). Report pass/fail.
- [ ] If tests cannot run, still verify test file existence and structure.
- [ ] Flag test plan items with no corresponding test; flag tests that exist but are skipped/pending.

Severity: missing tests for test plan items are IMPORTANT (blocker-level if more than half are missing).

### Agent 3: contract-verification (prefix: CV)

Contracts between components are intact:

- [ ] API contracts: new/changed endpoints match the plan's request/response schemas — read the full handler and its serialization path, not just the route definition
- [ ] DB schema changes: migrations match what the plan described
- [ ] Migrations are backward compatible OR the plan explicitly says breaking (with a migration strategy)
- [ ] Event/message schemas match if the plan mentions them
- [ ] Config changes: new env vars or config keys are documented

Plan mentions no contracts/schemas -> report CLEAR.

### Agent 4: regression-check (prefix: RG)

Nothing existing is broken:

- [ ] Pre-existing tests still pass (run full suite if possible; at minimum verify no test files deleted/broken)
- [ ] No changes to shared utilities or common code unless the plan explicitly called for it — if a shared file changed, read every call site of the changed function before deciding it is a regression risk
- [ ] No accidental changes to unrelated files (diff file list vs plan's expected files)
- [ ] Each regression risk from the pre-mortem was addressed

### Agent 5: vault-sync (prefix: VS)

Vault documentation reflects the implementation:

- [ ] Significant architecture changes -> is `topics/Architecture Overview.md` updated?
- [ ] Decisions made during implementation -> recent entries in `{base_path}/decisions/`? If git log messages mention choosing between approaches and no decision record exists, flag it.
- [ ] Topic status: still `planned`? Should be `implemented` or similar.
- [ ] Files-touched list in the topic matches git diff.

Severity, adaptive: small task (<200 lines) -> vault-sync issues are MINOR; large task (>500 lines) -> missing architecture updates or unrecorded decisions are IMPORTANT.

### Agent 6: self-review (prefix: SR)

Honest reflection, always MINOR — informational, never blocking:

- What was implemented differently from the plan, and why? (Compare diff against plan, section by section.)
- What was discovered during implementation that was not in the plan?
- Which pre-mortem risks materialized; which did not?
- What would be done differently with hindsight?

## Phase 3 — Verification (adversarial, mandatory)

After all 6 agents return, spawn a single verification agent whose stance is **refutation** (verifier-side rules in [verification](../_shared/verification.md)): for each finding, actively try to prove it wrong.

For each finding referencing a file:

1. **Scope** — does the file exist; if the finding claims the issue was introduced by this task, is it actually in the diff? Pre-existing, out-of-scope code -> `false_positive`.
2. **Read the full context** — open the file and read the entire enclosing function plus what it calls or is called by, until the claimed failure or gap can be traced end to end. Do not stop at the cited line.
3. **Trace concretely** — for "X is missing/broken" claims, name the input or plan requirement and follow it to the gap. A guard elsewhere, an equivalent test under another name, a plan clause permitting the deviation -> `false_positive` with the specific reason.
4. **Check the action** — grep to confirm any suggested fix pattern exists in the project; strip or relabel `(new pattern — not currently used in this project)` otherwise.

For each finding referencing a plan quote: verify the quote exists verbatim in the plan and the interpretation is correct in the context of the full section.

Verdict per finding: `verified` (refutation failed; one line why) or `false_positive` (specific refuting evidence). "Probably fine" is not a verdict — read more until it is one of the two. QUESTION items skip refutation and surface as open questions. Agent 6 (self-review) observations pass through as `observation`.

## Phase 4 — Synthesis

### Verdict rules

- Any CRITICAL verified finding -> **BLOCKED**
- Any IMPORTANT verified in test-execution (tests missing or failing) -> **BLOCKED**
- Any IMPORTANT verified in other checks -> **PASS WITH WARNINGS**
- Only MINOR verified findings, or none -> **PASS**

Only verified findings reach the checklist and verdict. Report verification stats honestly: `X findings raised, Y verified, Z refuted`. Merge duplicates across agents.

### Output format

```markdown
# Task Verification: <Task Name>

## Verdict: PASS | PASS WITH WARNINGS | BLOCKED

## Summary
<1-2 sentences on implementation quality and main findings.>

## Coverage
Files checked: <N> (<M> authored lines). Verification: <X> raised, <Y> verified, <Z> refuted.

## Checklist

### Static Checks
- [PASS|WARN|FAIL|SKIP] <check description>

### Test Execution
- [PASS|WARN|FAIL|SKIP] <check — with test names where relevant>

### Contract Verification
- [PASS|WARN|FAIL|SKIP] <check>

### Regression
- [PASS|WARN|FAIL|SKIP] <check>

### Vault Sync
- [PASS|WARN|FAIL|SKIP] <check>

### Self-Review Notes
- <observation — informational>

## Blockers (if any)
1. <issue> — <evidence> — <required action>

## Warnings (if any)
1. <issue> — <evidence> — <recommended action>

## Open Questions (if any)
- <QUESTION items — what could not be verified>

## Actions Required
- [ ] <action item>
```

Status markers: `[PASS]` passed, `[WARN]` non-blocking, `[FAIL]` blocking, `[SKIP]` tool unavailable.

## Step 5 — Save report and update vault

After showing the verdict:

1. **Save the full report** to `{base_path}/research/reviews/verify-<topic-slug>-<YYYY-MM-DD>.md` (per [vault-structure](../_shared/vault-structure.md)) with frontmatter `type: review`, `project`, `created`, `verdict`, `related: "[[<Task Name>]]"`, `tags: [review, verification]` — formatting per [obsidian-format](../_shared/obsidian-format.md). This save is not optional.
2. **Update the topic** according to verdict:
   - **PASS** -> topic status `shipped`; append the verification result (with a wikilink to the report) to the topic's History; update `status.md` (feature done); log the session via `/obsidian-session`.
   - **PASS WITH WARNINGS** -> append warnings to the topic; status stays `implemented` (not `shipped` until warnings addressed); log the session.
   - **BLOCKED** -> topic status `blocked`; append blocker findings; update `status.md` (blocked); log the session; list the concrete actions required before re-running verification.
3. Refresh `hot.md` and the registry `Last touched` (via the writing skills used above).

End with the [handoff](../_shared/handoff.md) block — verdict line first, report path in Review. Phase 3 is the self-check; no separate structural checklist.

## Rules

- **Autonomous.** No questions during Phases 1-4.
- **Evidence-based.** Every finding cites file:line + code, a verbatim plan quote, or a test name. Full-context reads before every claim — no judging from the diff hunk.
- **Verification is mandatory.** Agents frequently flag pre-existing code, misread plans, and miss tests that exist under other names — the adversarial filter exists because of real false positives.
- **Strict on tests.** If the test plan lists N tests and fewer than half exist, that is a BLOCKER. Tests are the foundation of verification.
- **Constructive self-review.** Agent 6 exists for learning, not punishment; always informational.
- **Vault-sync matters.** Missing documentation is a real cost — future sessions lose context.
- **Fail silently on missing tools.** Unavailable linter/test runner/type checker -> SKIP, not a finding.
- **Zero repo footprint.** Conventions come from the vault (review profile, `_about.md`), never from the code repo's CLAUDE.md.
