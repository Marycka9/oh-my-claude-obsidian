# Finding Verification Protocol

Shared rules for every skill that produces findings via parallel reviewer/critic agents (`code-review`, `plan-critic`, `plan-review`, `task-verification`). Purpose: kill false positives before they reach the user. Reviewers are prolific; verifiers are skeptics.

## Reviewer-side rules (prevention)

- **Read enough code to be sure.** A finding may only cite code the reviewer actually read in full context — the whole enclosing function/method plus the call sites or definitions it depends on. Never judge from the diff hunk alone.
- **Not sure = question, not finding.** If the reviewer did not trace enough context to stake the claim, it reports a QUESTION ("does X handle Y? I could not verify") — never a CRITICAL/IMPORTANT finding.
- **Fix suggestions must use project patterns.** Before suggesting a fix that relies on a helper, library, idiom, or pattern, the reviewer greps the project to confirm that pattern actually exists there. If it does not, the suggestion must be explicitly labeled `(new pattern — not currently used in this project)` and framed as optional.
- Every finding cites `file:line` plus the relevant code snippet. No vague findings.

## Verifier-side rules (adversarial filter)

The verification agent's stance is **refutation**: for each finding, actively try to prove it wrong. A finding survives only if the refutation attempt fails.

For each finding:

1. **Diff coverage** — is the flagged line actually a changed line (`+` in the diff)? Pre-existing code -> `false_positive` (out of scope for a change review).
2. **Read the full context** — open the file at the flagged location and read the entire enclosing function plus whatever it calls or is called by, as needed to trace the claimed failure path end to end. Do not stop at the flagged line.
3. **Trace the failure concretely** — can you name the input/state that triggers the claimed bug and follow it to the wrong outcome? If the path is interrupted (a guard upstream, a validated invariant, an unreachable branch), mark `false_positive` with the specific reason.
4. **Check the suggestion** — if the finding proposes a fix, verify the proposed pattern exists in the project (grep). Nonexistent pattern -> downgrade the suggestion or strip it; the finding may survive but the fix must not mislead.
5. **Verdict** — `verified` (refutation failed; state in one line why the failure path is real) or `false_positive` (state the specific evidence that refutes it). "Probably fine" is not a verdict — read more code until it is one of the two.

Findings without a `file:` reference (high-level observations) pass through as `verified` but must be labeled `observation`, never CRITICAL.

## Synthesis-side rules

- Only verified findings reach the user. Drop false positives silently (count them in coverage stats).
- Merge duplicates across reviewers; show agreement count.
- Report verification stats honestly: `X findings raised, Y verified, Z refuted`.
