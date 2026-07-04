%%Scaffolds for the sequences skill — embedded inline in the SAD's Runtime view (or a topic's Runtime flows section), one ### heading per flow. Participant display names come from the SAD's Building block view (real module/container names); fall back to Client / UI / Service / Store / External / Queue only when no source names them. Replace every {placeholder}; messages are verb-first and semantic.%%

### {Flow name}

%%SYNC flow: request -> response, with the error branches the plan/spec demands.%%

```mermaid
sequenceDiagram
    autonumber
    actor U as {User role}
    participant A as {Entry point / UI}
    participant S as {Service / module}
    participant D as {Datastore}

    Note over U,A: Precondition: {state required before this flow}
    U->>A: {action}
    A->>S: {call}
    S->>D: {read / lookup}
    D-->>S: {result}
    S->>D: {write — persists {entity}}
    D-->>S: {ack}
    S-->>A: {success outcome}
    A-->>U: {confirmation}
    alt {error condition — from the plan's acceptance criteria}
        S-->>A: {error outcome — name it}
        A-->>U: {what the user sees}
    else {second error condition, e.g. store failure}
        D-->>S: {failure}
        S-->>A: {error outcome}
    end
    Note over U,A: Postcondition: {state guaranteed after this flow}
```

### {Async flow name}

%%ASYNC flow (webhook in / queued or event-driven step / scheduled job / third-party callback). MUST include: idempotency check as the first handler step, a retry note, a dead-letter or give-up branch after exhausted retries.%%

```mermaid
sequenceDiagram
    autonumber
    participant P as {Producer / trigger}
    participant Q as {Queue / bus}
    participant S as {Handler service}
    participant X as {External system}
    participant D as {Datastore}

    Note over P,Q: Trigger: {event / schedule / callback that starts this flow}
    P->>Q: {enqueue event}
    Q->>S: {deliver event}
    S->>S: check idempotency key (skip if already processed)
    S->>X: {outbound call}
    X-->>S: {response}
    S->>D: {write result — persists {entity}}
    D-->>S: {ack}
    Note over S,X: retry {N} times with exponential backoff on failure
    alt exhausted retries
        S->>Q: {route to dead-letter}
        Note over S,Q: dead-letter after {N} failed attempts, alert {channel}
    end
```
