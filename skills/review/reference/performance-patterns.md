# Performance Patterns for Code Review

Common performance anti-patterns to catch during review. For a deep performance audit, use `/perf`.

## Universal Anti-Patterns

### Unnecessary Work

| Pattern | Problem | Fix |
|---------|---------|-----|
| Compute-then-discard | Calculate a value that's never used or conditionally used | Move computation behind the condition, or remove it |
| Repeated lookups | Same map/dict lookup or function call done multiple times | Store result in a local variable |
| Serialize-deserialize round trips | Converting to JSON/string and back unnecessarily | Pass the native object |
| Rebuilding what exists | Recreating objects, connections, or structures that could be reused | Cache or pool the resource |

### Memory and Allocation

| Pattern | Problem | Fix |
|---------|---------|-----|
| Allocation in hot loops | Creating objects, arrays, or strings inside tight loops | Pre-allocate outside the loop, reuse buffers |
| Unbounded collections | Lists, maps, or queues that grow without limit | Add size caps, use LRU eviction, or stream instead |
| Large copies | Copying large objects/arrays when a reference or slice would work | Pass by reference, use views/slices |
| String concatenation in loops | Building strings with += in a loop (O(n^2) in many languages) | Use StringBuilder, join, or buffer |

### I/O and Network

| Pattern | Problem | Fix |
|---------|---------|-----|
| Sequential I/O | Multiple independent network/disk calls done one after another | Parallelize with Promise.all, asyncio.gather, goroutines, etc. |
| Missing timeouts | HTTP calls, DB queries, or locks with no timeout | Set explicit timeouts on all external calls |
| No connection reuse | Opening a new connection per request | Use connection pools, keep-alive |
| Chatty protocols | Many small requests instead of batching | Batch requests, use bulk APIs |

### Database

| Pattern | Problem | Fix |
|---------|---------|-----|
| N+1 queries | Querying related data inside a loop | Use JOINs, eager loading, or batch queries |
| Missing index | New query pattern on unindexed columns | Add index, check EXPLAIN plan |
| SELECT * | Fetching all columns when only a few are needed | Select only required columns |
| Unbounded queries | No LIMIT on queries that could return large result sets | Add pagination/limits |
| Write amplification | Updating entire rows/documents when only one field changed | Partial updates |

### Caching

| Pattern | Problem | Fix |
|---------|---------|-----|
| No caching on expensive ops | Repeated expensive computations or external calls with same inputs | Add caching with appropriate TTL |
| Cache without invalidation | Stale data served indefinitely | Define invalidation strategy (TTL, event-based, versioned keys) |
| Cache stampede | Many concurrent requests for expired cache entry all hit the backend | Use locks, request coalescing, or background refresh |
| Caching mutable objects | Cached object modified by caller, corrupting cache | Return copies or immutable views |

## Algorithmic Complexity Red Flags

| Code Shape | Likely Complexity | Question to Ask |
|-----------|------------------|-----------------|
| Nested loops over same collection | O(n^2) | Can this use a hash set/map for O(n)? |
| Sort + search for each element | O(n^2 log n) | Build an index/set first? |
| Recursive without memoization | Exponential | Add memoization or convert to iterative? |
| Filtering by scanning full list | O(n) per lookup | Use a set or map for O(1) lookup? |
| String matching with nested loops | O(n*m) | Use built-in search or specialized algorithm? |

## Concurrency Pitfalls

| Pattern | Problem | Fix |
|---------|---------|-----|
| Lock contention on hot path | Thread/goroutine blocking on shared mutex | Reduce critical section, use lock-free structures, or shard |
| Unbounded parallelism | Spawning unlimited threads/goroutines/promises | Use semaphores, worker pools, or concurrency limits |
| Blocking async context | Synchronous I/O or CPU work in async event loop | Offload to thread pool or worker |
| Shared mutable state | Multiple threads writing without synchronization | Use atomics, channels, or proper locking |
