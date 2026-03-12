---
name: scope-check
description: Evaluates proposed features or additions against the project's core purpose. Prevents feature creep by checking if an idea serves the core goals, adds complexity, fits the existing architecture, or requires ongoing maintenance. Use when considering new features, enhancements, or design changes.
user-invocable: true
---

# Feature Creep Guard

Before adding anything, identify the project's core value proposition. What are the 2-3 things this project MUST do well? Everything else is secondary.

## Evaluation

For any proposed addition:

1. **Core goal impact?** Does it make the primary use case more compelling, or does it distract from it?
2. **Cognitive load?** Does this add complexity that users or developers must reason about? Simplicity is a feature.
3. **Dev time vs value?** If it takes more than a few days and doesn't directly improve a key metric, defer it.
4. **Architectural fit?** Does it work naturally with the existing system, or does it require contorting the codebase?
5. **Maintenance burden?** Does this need ongoing attention (content updates, API changes, infrastructure)? Prefer things that work indefinitely once shipped.

## Verdict Format
```
FEATURE: [proposed]
VERDICT: ADD / DEFER / REJECT
- Core goal: [helps / neutral / hurts]
- Cognitive load: [none / minimal / significant]
- Dev time: [trivial / moderate / substantial]
- Architectural fit: [natural / acceptable / forced]
- Maintenance: [none / low / ongoing]
RECOMMENDATION: [why, and when to reconsider if DEFER]
```

## Common Traps (Question Hard)
- "Nice to have" features that don't serve the core use case
- Configuration options that could just be good defaults
- Abstractions for extensibility that may never be extended
- Features driven by "what if" rather than actual user needs
- Scope increases disguised as "small additions"
