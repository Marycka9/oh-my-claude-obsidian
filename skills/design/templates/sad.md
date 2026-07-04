---
type: topic
title: "{Feature} — SAD"
status: active
created: {YYYY-MM-DD}
updated: {YYYY-MM-DD}
tags:
  - topic
  - architecture
related: []
sessions: []
decisions: []
---

# {Feature} — SAD

%%Software Architecture Document. 10 sections; an empty section becomes "N/A: {one-line reason}" — but Context, Constraints, Strategy, and Building blocks are never N/A. Delete each %%comment%% when its section is written. C4 syntax -> the design skill's references/c4-mermaid-syntax.md.%%

## Context and scope

%%The system boundary: what this is and for whom, who talks to it from outside, where trust ends. Write: intent in 1 paragraph (from the plan topic / user, not invented), top-3 quality goals as one-liners, an external actors/systems table, a C4Context block. "External systems: none (deliberate in v1)" is itself a statement worth making.%%

**Intent.** {What we are building and for whom, 1 paragraph.}

**Top-3 quality goals:**

1. {e.g. availability under partial failure of a downstream module}
2. {e.g. read performance under data growth}
3. {e.g. recoverability, RTO target}

**External actors and systems:**

| Actor or system | Type | Interaction |
|---|---|---|
| {role} | Person | {what they do} |
| {external service} | System (external) | {interaction} |

```mermaid
C4Context
    title {Feature} — System Context

    Person(actor, "{Actor role}", "{intent}")
    System(app, "{Our system}", "{one-sentence description}")
    System_Ext(ext, "{External system}", "{one-sentence description}")

    Rel(actor, app, "{interaction}", "{protocol}")
    Rel(app, ext, "{interaction}", "{protocol}")
```

## Constraints

%%What is ALREADY FIXED before design starts — stack + versions, deadlines, team, conventions, regulatory. Inputs, not outputs. Pin versions ("Postgres 16", not "Postgres"); "Q3 deadline — hard", not "ideally".%%

- **Technical:** {language + version, framework, datastore, architecture convention}
- **Organisational:** {effort budget, deadline, team}
- **Conventions:** {link to guides/ or Architecture Overview conventions}
- **Regulatory / external:** {compliance, data retention — or N/A with a reason}

## Solution strategy

%%The 2-4 strategic pillars every later decision traces to. Each: a bold headline + 2-3 sentences of rationale citing quality goals and constraints. The blast-radius gate fires most often here — expect ADRs to grow from these pillars. A tactical decision that contradicts a pillar is a red flag: surface it in Risks.%%

1. **{e.g. Module isolation through events}** — {rationale}.
2. **{e.g. Single-store persistence}** — {rationale}.
3. **{e.g. Server-rendered read side}** — {rationale}.

## Building block view

%%Internal decomposition — modules, containers, datastores; the static topology of who may talk to whom. Without this section the Runtime view has no vocabulary of participants. Write: 1 paragraph on the style (layered / hexagonal / event-driven / etc.), optionally a folder tree, and a C4Container block with real names.%%

{Architecture style and why, 1 paragraph.}

```mermaid
C4Container
    title {Feature} — Containers

    Person(actor, "{Actor}")

    Container_Boundary(app, "{Our system}") {
        Container(web, "{UI / entry point}", "{technology}", "{purpose}")
        Container(api, "{Service / module}", "{technology}", "{purpose}")
    }

    ContainerDb(db, "{Datastore}", "{technology}", "{purpose}")
    System_Ext(ext, "{External system}", "{purpose}")

    Rel(actor, web, "{interaction}", "{protocol}")
    Rel(web, api, "{calls}")
    Rel(api, db, "{reads/writes}", "{driver}")
    Rel(api, ext, "{emits}", "{protocol}")
```

## Runtime view

%%How the blocks above interact at runtime for the critical scenarios. This skill leaves a placeholder; the sequences skill fills it with Mermaid sequenceDiagram blocks (happy path + key error paths), one ### heading per flow. If a flow is already known and cheap, seed the primary happy path here.%%

Sequence diagrams for the critical flows live in this section — run `/sequences "{Feature}"` to generate them.

## Deployment view

%%The topology someone on call must know without reading deploy charts: where it runs, replicas, where the background worker lives, at what numbers it scales, what is monitored. Concrete thresholds ("partition beyond N rows/year"), not "we'll think about scale later". N/A allowed when the feature reuses an existing deployment unit unchanged. Add a small flowchart only if the topology is non-obvious.%%

{Topology in 2-3 sentences.}

- **Monitoring:** {metrics, alerts, tracing}
- **Scaling thresholds:** {concrete numbers}

## Crosscutting concepts

%%Patterns spanning several modules: logging, error handling, auth, ID strategy, caching, events. A pattern inside one module does not belong here; a project-wide convention belongs in guides/ — link it, don't restate it.%%

| Concept | Convention | Where defined |
|---|---|---|
| Logging | {convention} | {guide link or here} |
| Error handling | {convention} | {guide link or here} |
| Authentication | {convention} | {guide link or here} |
| ID strategy | {convention} | {guide link or here} |

## Architecture decisions

%%The reverse index onto decisions/. One row per ADR this design spawned or relies on, as wikilinks. Semantics live in the ADR files; this table answers "which decisions shape this design and where do they attach".%%

| Decision | Status | Section |
|---|---|---|
| [[{YYYY-MM-DD-slug}]] — {decision headline} | {implemented/planned} | {section name} |

Inline (below-gate) decisions worth a line:

- {decision — one line, with the reason}

## Risks and technical debt

%%Everything that can break — technical and not. Debt accepted deliberately gets its own block so it does not live only in someone's head. Open design questions get a row with an owner and a due trigger, never a bare "TBD".%%

| Risk / debt | Severity | Mitigation | Owner |
|---|---|---|---|
| {risk} | {Low/Medium/High} | {mitigation} | {who} |

**Accepted debt (fine in v1, revisit later):**

- {e.g. no event-schema versioning in v1 — tolerate unknown fields, ADR planned for v2}

## Glossary

%%A pointer, not a duplicate. Domain terms live in one canonical place — the Architecture Overview glossary, a knowledge module, or (only if neither exists) a small table right here.%%

Domain terms: {[[Architecture Overview#Glossary]] | [[knowledge module]] | the table below}.

| Term | Meaning |
|---|---|
| {term} | {meaning in this domain} |
