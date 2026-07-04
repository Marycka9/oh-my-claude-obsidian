# Handoff Block

Every skill ends its report with a handoff block so the user always knows what happened, what to look at, and what comes next. Keep it short.

## Format

```
Done: {1-2 lines — what was created/updated/decided}

Review:
  - {file path or wikilink} — {why it matters}

Next: {the natural next command or action, 1 line. Omit if the flow ends here.}
```

## Rules

- List only files worth a human look — not every index that was touched.
- "Next" names a concrete command (e.g. `/delivery-planning "Task"`) or action ("open the PR"), never vague advice.
- If the skill produced a verdict (PASS/BLOCKED, APPROVE/REQUEST CHANGES), the verdict line comes FIRST, before the handoff block.
- If a follow-up skill needs a fresh context window (large plans, reviews), say so explicitly: "Recommended: /clear before the next step."

## Self-check line

Skills with a structural output contract (see `self-check.md`) append one line:

```
Self-check: {N}/{M} pass
```
