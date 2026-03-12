---
name: review
description: Reviews code for correctness, performance, security, and maintainability. Evaluates changes against project conventions and best practices. Use when reviewing code changes, pull requests, or when the user asks for a code review.
---

# Code Review

## Performance
- **Hot paths identified**: Are frequently-called functions optimized? No unnecessary allocations, I/O, or blocking calls in tight loops.
- **Algorithmic complexity**: Is the time/space complexity appropriate? Flag O(n^2) or worse where O(n) or O(n log n) is possible.
- **Resource management**: Are connections, file handles, and streams properly closed? No leaks.
- **Caching**: Are expensive computations cached where appropriate? Are caches invalidated correctly?

## Correctness
- **Edge cases**: Null/empty inputs, boundary values, overflow, off-by-one errors.
- **Error handling**: Are errors caught, logged, and handled appropriately? No swallowed exceptions.
- **Concurrency**: Race conditions, deadlocks, shared mutable state without synchronization.
- **State management**: Is state modified in expected places? No unintended side effects.

## Security
- **Input validation**: Is user input sanitized? SQL injection, XSS, command injection risks?
- **Authentication/authorization**: Are access controls in place and checked?
- **Secrets**: No hardcoded passwords, API keys, or tokens in code.
- **Dependencies**: Are new dependencies from trusted sources? Known vulnerabilities?

## Code Quality
- **Follows project conventions**: Naming, file structure, patterns consistent with existing code.
- **Readable**: Could someone unfamiliar with this code understand it? Clear variable/function names.
- **No premature abstractions**: Is the complexity justified by actual requirements?
- **DRY without over-abstraction**: Duplication is better than the wrong abstraction.

## Do NOT Flag
- Missing docs on obvious code.
- Patterns that add complexity without solving a real problem.
- Stylistic preferences not established in the project.
- Features beyond the requirements.

## Output Format

Group by severity: **CRITICAL** / **WARNING** / **NITPICK**. For each: file, line, problem, concrete fix.
