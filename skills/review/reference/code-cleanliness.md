# Code Cleanliness Reference

Patterns and smells to evaluate during the code cleanliness pass of a review.

## Dead Code Indicators

| Signal | What to Check |
|--------|--------------|
| Unused imports | Import at top of file but no usage in the module |
| Commented-out code | Blocks of code in comments - if it's in version control, delete it |
| Unreachable branches | Conditions that can never be true given the types or preceding logic |
| Unused variables | Assigned but never read. Most linters catch this, but check in dynamic languages |
| Orphaned functions | Private/internal functions with no callers. Check before deleting - could be used via reflection or dynamic dispatch |
| Feature flags for shipped features | Flags that are always on and the off-path is dead code |

## Complexity Smells

| Smell | What It Looks Like | What to Suggest |
|-------|-------------------|----------------|
| Deep nesting | 4+ levels of indentation from conditionals/loops | Early returns, guard clauses, extract helper |
| Long functions | 50+ lines doing multiple distinct things | Split by responsibility - each function does one thing |
| Long parameter lists | 5+ parameters on a function | Group related params into a struct/object |
| Boolean parameters | `doThing(true, false, true)` | Use named options, enums, or separate functions |
| Complex conditionals | `if (a && !b \|\| c && d)` spanning multiple concerns | Extract into named boolean variables or predicate functions |
| Nested ternaries | `x ? (y ? a : b) : (z ? c : d)` | Use if/else or extract to a function |

## Naming Quality

| Good | Bad | Why |
|------|-----|-----|
| `isValid`, `hasPermission` | `check`, `flag` | Booleans should read as true/false questions |
| `fetchUserById` | `getData` | Name describes what it does specifically |
| `remainingRetries` | `count`, `n` | Name describes what it represents |
| `parseConfig` | `processInput` | Verb is specific to the operation |
| `MaxConnectionsPerHost` | `MAX_VAL` | Constants describe the constraint |
| Consistent verb patterns | Mixed `get`/`fetch`/`retrieve` for same concept | Pick one verb per concept across the codebase |

## DRY Evaluation

Not all duplication is bad. Before flagging:

1. **Count**: Is this duplicated 3+ times? Two instances may not warrant extraction.
2. **Change together**: When one copy changes, must the others change too? If not, they're not true duplicates.
3. **Same reason**: Do they duplicate for the same reason, or do they coincidentally look alike today?
4. **Abstraction cost**: Would extracting this create a confusing abstraction that's harder to understand than the duplication?

Flag when: same logic in 3+ places that changes for the same reason and extraction would simplify.
Don't flag when: similar-looking code serves different concerns, or the shared logic is trivial (2-3 lines).

## Magic Values

| Bad | Better | Why |
|-----|--------|-----|
| `if (retries > 3)` | `if (retries > MAX_RETRIES)` | Intent is clear, easy to change |
| `sleep(86400)` | `sleep(SECONDS_PER_DAY)` | Not everyone knows 86400 = 24h |
| `role === "admin"` | `role === Role.ADMIN` | Typo-proof, IDE support, grep-friendly |
| `color: "#1a73e8"` | `color: theme.primary` | Consistent theming, single source of truth |

Exception: 0, 1, -1, empty string, and true/false are usually fine without naming.

## Logging and Observability

| Check | What to Look For |
|-------|-----------------|
| Missing context | Log messages without enough info to debug (no IDs, no input values) |
| Wrong level | Using ERROR for expected conditions, or DEBUG for things you'd need in production |
| Excessive logging | Logging inside tight loops or on every request at INFO level |
| Structured vs unstructured | String interpolation in logs vs structured key-value fields |
| Sensitive data in logs | Logging passwords, tokens, PII, or full request bodies |
| Missing operation logs | Key business operations (payments, auth, data mutations) with no audit trail |
