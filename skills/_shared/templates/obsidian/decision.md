---
type: decision
title: "<% tp.file.title %>"
status: accepted
date: <% tp.date.now("YYYY-MM-DD") %>
created: <% tp.date.now("YYYY-MM-DD") %>
updated: <% tp.date.now("YYYY-MM-DD") %>
tags:
  - decision
related: []
sessions: []
superseded_by: ""
---

# <% tp.file.title %>

**Date:** <% tp.date.now("YYYY-MM-DD") %>
**Status:** proposed | accepted | rejected | superseded

## Context
{Verbatim from CLI: what problem we were solving, what was the situation. Do not summarize.}

## Decision drivers
- {Constraint or force that shaped the choice: cost, deadline, team skill, existing stack}

## Options considered

| Option | Pros | Cons |
|---|---|---|
| ... | ... | ... |

## Decision
{What we chose. Concrete: names, versions, flags. Title should read as the decision itself.}

## Why
{Verbatim reasoning from CLI. Cost, speed, simplicity, prior experience, constraint. Do not collapse 5 reasons into 2.}

## Consequences

**Positive:**
- {What gets better}

**Negative:**
- {What gets worse or riskier; what to watch out for}

**Neutral:**
- {What changes downstream; follow-up work}

## Files touched
- `path/to/file.ext` — what changed (one line, no code)

## Discussion
{If the discussion had nuances worth preserving — full text 1:1. Alternatives we rejected and why. Side threads that informed the call.}
