# C4 Mermaid syntax — cheat sheet for the SAD's Context and Building block sections

C4 is four zoom levels of the same map. The SAD uses two: **L1 Context** (the system as one black box + actors + external systems) in Context and scope, and **L2 Container** (internal decomposition: modules, services, datastores, queues) in Building block view. L3 Component / L4 Code are out of scope. Obsidian renders `C4Context`/`C4Container` blocks natively (Mermaid's C4 support is marked experimental — keep diagrams small and the syntax boring).

## L1 — System Context (`C4Context`)

The system as one box plus the people and external systems that touch it. 5-10 elements max.

```mermaid
C4Context
    title Feature — System Context

    Person(author, "Author", "creates and edits content")
    Person_Ext(visitor, "Anonymous visitor", "reads published content")

    System(app, "Our system", "one-sentence description")
    System_Ext(idp, "Identity provider", "issues auth tokens")

    Rel(author, app, "Creates and edits content", "HTTPS")
    Rel(visitor, app, "Reads content", "HTTPS")
    Rel(app, idp, "Validates tokens", "OIDC")
```

Element types:

| Element | Meaning |
|---|---|
| `Person(id, "name", "description")` | internal actor |
| `Person_Ext(id, "name", "description")` | external actor |
| `System(id, "name", "description")` | the system being designed |
| `System_Ext(id, "name", "description")` | external system (different owner / lifecycle) |
| `SystemDb(id, "name", "description")` | external database (rare at L1) |
| `Rel(from, to, "label", "protocol")` | connection; protocol optional but recommended |

Rules of thumb:

- Show *your* system as ONE box — decomposition lives in L2.
- External = different owner, process, or lifecycle. Internal modules never appear in L1.
- Every `Rel` says what it does + how ("Reads content", "HTTPS") — a bare "uses" tells the reader nothing.

## L2 — Container (`C4Container`)

The inside of your system: apps, services, workers, datastores, queues. For a single deployable, each *module* is a logical container.

```mermaid
C4Container
    title Feature — Containers

    Person(author, "Author")

    Container_Boundary(app, "Our system") {
        Container(web, "Web UI", "SPA", "browser UI")
        Container(api, "Content API", "service", "owns the content contract")
        Container(worker, "Media worker", "background job", "async processing")
    }

    ContainerDb(db, "Content store", "relational DB", "content tables")
    ContainerQueue(q, "Job queue", "queue", "media jobs")
    System_Ext(cdn, "CDN", "serves media")

    Rel(author, web, "Edits content", "HTTPS")
    Rel(web, api, "calls", "JSON/HTTPS")
    Rel(api, db, "reads/writes")
    Rel(api, q, "enqueues jobs")
    Rel(q, worker, "delivers jobs")
    Rel(worker, cdn, "uploads renditions", "HTTPS")
```

Extra element types: `Container_Boundary(id, "label") { ... }` groups the deployable; `Container(id, "name", "technology", "description")`; `ContainerDb(...)` datastore; `ContainerQueue(...)` message queue. `Person`/`System_Ext` reuse the L1 forms.

Rules of thumb:

- Datastores usually sit *outside* the boundary — they are separate processes.
- A background worker or scheduled job gets its own container even when it runs in-process; its lifecycle matters.
- L2 over ~12 elements -> split into two SADs or drop tactical containers into a prose note under the diagram.

## Common render failures

- **`Container_Bondary` / `ContainerBoundary`** — the misspelling silently renders an empty block. It is `Container_Boundary` (and `System_Boundary`).
- **`Rel` to an undeclared id** — declare every `Person`/`System*`/`Container*` before the `Rel` lines that use it.
- **Ids with spaces** — ids are bare tokens (`api`, not `content api`); the display name carries the spaces.
- **Missing quoted label on `Rel`** — `Rel(a, b)` fails; the label argument is required.
- **Unbalanced quotes or a stray `<`/`>` in a label** — breaks the parser; keep labels plain text.
- **Mixing levels** — a single class/function inside a Container diagram means you are at L3; zoom out.

## Validating before finishing

Structural check on each block (do this always): recognized first token (`C4Context`/`C4Container`), every id used in a `Rel` declared above, balanced quotes/parens/braces, no leftover `{placeholder}` text, no known typos from the list above.

Real parse when available:

```bash
npx -y @mermaid-js/mermaid-cli -i "{vault_path}/{obsidian_path}/topics/{Feature} — SAD.md" -o /tmp/_mmd_check.md
```

Non-zero exit = at least one block is broken; stderr names it. No renderer installed -> the structural check plus an Obsidian render glance is enough; never ship a block that fails the structural check.
