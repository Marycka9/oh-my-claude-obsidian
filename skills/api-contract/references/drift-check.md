# api-contract — field origins and drift check

The contract is a derived artifact. Two mechanisms keep it honest: a field-origins confidence scale at generation time, and a contract-vs-code drift check afterwards. Both **report**; neither auto-fixes.

## Field origins (generation-time traceability)

Every non-obvious field in the contract has an origin with a confidence level, recorded in the companion topic's Field origins table:

| schema path | origin | confidence |
|---|---|---|
| `createLesson.title` | data model -> `lesson.title` (VARCHAR 200) | high |
| `listLessons.next_cursor` | derived (cursor wrapper convention) | high |
| `publishLesson.published_at` | inferred from plan step 4, no column yet | low |

- **high** — maps to a data-model column (or existing repo DDL) with matching type/constraint.
- **medium** — derived from a plan field name with no column (computed/response-only field).
- **low** — inferred from a sequence message name only; flag for confirmation.

A `low` row is declared incompleteness, not an error — it names what a re-run will tighten once the model gains that column. Never hide it. Re-running the skill after the data model changed refreshes this table; a field whose origin **now disagrees** with the model is real drift and must be surfaced, not silently rewritten.

## Drift check (contract vs implemented routes)

Run as part of a full generation (Step 6) or standalone (`/api-contract "<Feature>" drift`).

### Procedure

1. **Detect the route registration pattern** in the repo — stack-agnostic. Look for the framework's idiom: router method calls (`router.GET(`, `app.post(`, `@Get(`, `path(`, `Route::`), an existing OpenAPI/route manifest, or annotated handlers. Grep from the repo root; follow the repo's structure, do not assume a language.
2. **Enumerate implemented routes** relevant to the feature: method + path (normalize path params: `:id`, `{id}`, `<id>` are the same), plus the handler location (`file:line`).
3. **Match against the contract** by normalized method+path.
4. **For matches, spot-check the shape** where cheap: status codes returned by the handler, obviously missing required params. Do not attempt full body-schema verification from code — flag uncertainty as a question, not a finding.

### Statuses

| Status | Meaning | Typical action (user's, not the skill's) |
|---|---|---|
| `match` | Route exists, method+path agree | none |
| `missing-in-code` | In the contract, not implemented | expected before implementation — note it; after implementation it is a real gap |
| `missing-in-contract` | Implemented, absent from the contract | add to the contract or mark internal |
| `mismatch` | Same intent, different method/path/params/status codes | human decides which side is wrong |

### Report format (written into the companion topic)

```markdown
## Drift check

### {YYYY-MM-DD}

| Contract | Implemented | Status | Note |
|---|---|---|---|
| `POST /api/v1/lessons` | `internal/http/lessons.go:42` | match | |
| `GET /api/v1/lessons/{id}` | — | missing-in-code | pre-implementation |

Verdict: {n match / n missing-in-code / n missing-in-contract / n mismatch}
```

Prepend new dated runs above old ones (newest first) so the section is a drift history.

### Rules

- Report only. Never edit repo code; never silently regenerate the contract to match code.
- Every `missing-in-contract` and `mismatch` finding cites `file:line`.
- Pre-implementation runs are expected to be mostly `missing-in-code` — say so in the verdict instead of alarming.
- If the route pattern cannot be detected at all, say so and list what was tried — do not guess routes into the table.
