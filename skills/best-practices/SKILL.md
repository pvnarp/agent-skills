---
name: best-practices
description: Enforces software design principles including separation of concerns, error handling patterns, thread safety, and code quality standards. Use when writing new code, reviewing patterns, or making design decisions.
user-invocable: false
---

# Best Practices

## Separation of Concerns

Each module/class has one job. Common boundaries:

```
Presentation  — HOW things look (UI, API responses, formatting)
Business Logic — WHAT happens (rules, calculations, workflows)
Data Access    — WHERE data lives (DB, APIs, files, cache)
Infrastructure — HOW systems connect (config, logging, auth)
```

Business logic should never import presentation or infrastructure concerns. Data access should not know about UI. Keep dependencies pointing inward.

## Hot Path Rules

For performance-critical code paths (request handlers, event loops, tight loops):

**NEVER:** allocate unnecessary objects, perform I/O, acquire locks, log at debug level, catch and ignore exceptions.

**ALWAYS:** pre-allocate where possible, use efficient data structures, batch operations, measure before optimizing.

## Error Handling

- Handle errors at the appropriate level — where you have enough context to do something useful.
- Don't swallow exceptions. Log or propagate.
- Distinguish between recoverable errors (retry, fallback) and fatal errors (crash with clear message).
- Validate at system boundaries (user input, API responses). Trust internal code.
- Use typed errors where the language supports it. Avoid stringly-typed error checking.

## Thread Safety

- Minimize shared mutable state.
- When shared state is necessary, use the simplest correct synchronization (atomic > lock > mutex).
- Document which thread/goroutine/process owns which state.
- Prefer message passing over shared memory where architecturally appropriate.

## Code Quality Principles

1. **Clarity over cleverness** — Code is read far more than it's written. Optimize for the reader.
2. **YAGNI** — Don't build for hypothetical future requirements.
3. **Minimal surface area** — Expose only what consumers need. Keep internals private.
4. **Fail fast** — Detect and report errors as close to the source as possible.
5. **No magic** — Avoid implicit behavior. Make things explicit and discoverable.
