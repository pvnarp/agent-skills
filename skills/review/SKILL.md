---
name: review
description: Reviews code for correctness, performance, security, and maintainability. Evaluates changes against project conventions and best practices. Use when reviewing code changes, pull requests, or when the user asks for a code review.
---

# Code Review

Review every changed file. Focus on what matters: bugs, security holes, performance traps, and maintainability. Skip trivia.

## Review Order

1. **Understand intent** - Read the PR description / commit message first. What problem is being solved?
2. **Architecture** - Do the structural changes make sense? Right files, right layers, right abstractions?
3. **Correctness** - Does the code do what it claims? Edge cases? Error handling?
4. **Security** - Any new attack surface? Input validation? Auth checks?
5. **Performance** - Any hot-path regressions? Unnecessary allocations, queries, or I/O?
6. **Readability** - Will the next person understand this in 6 months?

## Correctness

- **Edge cases**: Null/empty inputs, boundary values, overflow, off-by-one, empty collections, concurrent access.
- **Error handling**: Are errors caught, logged, and handled? No swallowed exceptions. Errors propagated to callers who can act on them.
- **Concurrency**: Race conditions, deadlocks, shared mutable state without synchronization. Check: is this accessed from multiple threads?
- **State management**: State modified in expected places only. No unintended side effects. State transitions are valid.
- **Type safety**: Are types used to prevent invalid states? Could a stronger type eliminate a class of bugs?

## Security

- **Input validation**: User input sanitized at the boundary? SQL injection, XSS, command injection, path traversal risks.
- **Authentication/authorization**: Access controls checked before every protected operation. No "confused deputy" problems.
- **Secrets**: No hardcoded passwords, API keys, or tokens. No secrets in logs. Secrets loaded from env/vault only.
- **Dependencies**: New dependencies from trusted sources? Known CVEs? Minimal scope (don't add a 50KB lib for one function)?
- **Data exposure**: API responses not leaking internal IDs, stack traces, or data the caller shouldn't see.

## Performance

- **Hot paths**: Frequently-called functions free of unnecessary allocations, I/O, or blocking calls.
- **Algorithmic complexity**: Flag O(n²) or worse where O(n) or O(n log n) is achievable. Watch nested loops over collections.
- **Database**: N+1 queries? Missing indexes for new query patterns? Unbounded result sets?
- **Resource management**: Connections, file handles, streams properly closed? Timeouts set on external calls?
- **Caching**: Expensive computations cached where appropriate? Caches invalidated correctly? Cache stampede possible?

## Code Quality

- **Follows project conventions**: Naming, file structure, patterns consistent with existing code.
- **Readable**: Clear variable/function names. Could someone unfamiliar understand it? Intent obvious from code structure.
- **Right abstraction level**: Not over-engineered (premature abstraction) or under-engineered (copy-paste everywhere).
- **Test coverage**: New behavior has tests. Changed behavior has updated tests. Tests test behavior, not implementation.
- **No dead code**: Commented-out code, unused imports, unreachable branches removed.

## What NOT to Flag

- Style preferences not established in the project - defer to linter/formatter.
- Missing docs on self-documenting code.
- "I would have done it differently" when the approach is valid.
- Patterns that add complexity without solving a current problem.

## Output Format

Group findings by severity. For each finding: file, line, what's wrong, concrete fix.

```
### CRITICAL (must fix before merge)
- `file.ts:42` - SQL injection via unsanitized `userId` param. Use parameterized query.

### WARNING (should fix, potential issue)
- `service.py:108` - N+1 query in loop. Prefetch related objects or batch the query.

### SUGGESTION (take or leave)
- `handler.go:55` - `processItems` could return early on empty input to avoid unnecessary setup.
```

**If everything looks good, say so.** A clean review is a valid outcome - don't invent issues to justify the review.
