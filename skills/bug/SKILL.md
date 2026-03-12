---
name: bug
description: Investigates and resolves bugs using structured diagnosis. Categorizes by system, traces root cause, proposes minimal fix, and suggests prevention. Use when debugging issues or investigating unexpected behavior.
---

# Bug Investigation

## Step 1: Understand
- Expected vs actual behavior
- Reproducible? (always / sometimes / once)
- Environment: OS, runtime version, build type (debug/release)
- When did it start? Recent changes?

## Step 2: Categorize

**Input/UI:** User actions not registering or producing wrong results. Check event handlers, validation, state binding.

**Logic/State:** Incorrect computations, wrong values, inconsistent state. Check business logic, state transitions, data flow.

**Data:** Missing, corrupt, or stale data. Check persistence, serialization, migrations, cache invalidation.

**Network:** API failures, timeouts, malformed requests/responses. Check connectivity, error handling, retry logic, payload format.

**Concurrency:** Race conditions, deadlocks, data corruption under load. Check shared state, locking, async patterns.

**Lifecycle:** Crashes on startup/shutdown, resource leaks, state loss across restarts. Check initialization order, cleanup, persistence.

**Integration:** External services behaving unexpectedly. Check API contracts, version mismatches, configuration.

## Step 3: Investigate
Read relevant source. Trace from trigger to symptom. Look for: race conditions, null states, integer overflow, off-by-one, type coercion, state corruption.

## Step 4: Fix
Root cause, not symptom. Minimal fix. Verify no regressions introduced.

## Step 5: Prevent
Add a test that catches this? Class of similar bugs to check? Missing validation or assertion?

## Output
```
BUG: [description]
CATEGORY: [input / logic / data / network / concurrency / lifecycle / integration]
ROOT CAUSE: [what's wrong and why]
FIX: [code change, file:line]
PREVENTION: [how to prevent recurrence]
```
