# State Patterns Reference

Quick-reference tables for state architecture decisions, framework selection, and common state management patterns.

## State Location Decision Tree

```
Where should this state live?

Is the data owned by the server (fetched via API)?
  YES --> Server state (React Query, SWR, Apollo, RTK Query)
  NO  |
      Should it survive page refresh?
        YES --> Is it part of the current "view" (filters, sort, page)?
          YES --> URL state (query params, route params)
          NO  --> Server state (persist to API) or localStorage
        NO  |
            Is it shared across multiple unrelated components?
              YES --> Global store (Zustand, Redux, Pinia, Jotai)
              NO  |
                  Is it shared between parent and children?
                    YES --> Lift state to nearest common ancestor
                    NO  --> Local component state (useState, ref, signal)
```

### Quick lookup table

| State Example | Location | Why |
|---------------|----------|-----|
| User profile data | Server state | Server owns it, cache locally |
| Auth token / logged-in user | Global store | Needed everywhere, not URL-appropriate |
| Search query string | URL state | Bookmarkable, shareable, survives refresh |
| Sort order on a table | URL state | Shareable, back button should work |
| Modal open/closed | Local state | Transient, one component cares |
| Sidebar expanded | Global store (or localStorage) | Persists across navigation, cross-component |
| Form field values | Local state or form library | Scoped to form component |
| Selected dropdown item | Local state | One component owns it |
| Theme (dark/light) | Global store + localStorage | Persists, used by many components |
| Pagination (current page) | URL state | Bookmarkable, back button |
| Toast notifications | Global store | Triggered from anywhere, rendered in one place |
| Drag-and-drop position | Local state | Highly transient, one component tree |
| Feature flags | Global store | Needed by many components, set once |
| WebSocket connection status | Global store | Multiple components may need to react |

## Framework Comparison

| Feature | Redux (Toolkit) | Zustand | Pinia | Jotai | Svelte Stores | Signals (Solid/Preact/Angular) |
|---------|-----------------|---------|-------|-------|---------------|-------------------------------|
| **Bundle size** | ~11KB | ~1KB | ~2KB | ~3KB | Built-in (0KB) | Built-in or ~2KB |
| **Boilerplate** | Medium (slices) | Low | Low | Very low | Very low | Very low |
| **DevTools** | Excellent | Good (Redux DevTools) | Excellent | Good | Svelte DevTools | Varies |
| **Learning curve** | Steep | Gentle | Gentle | Gentle | Gentle | Moderate |
| **Middleware** | Yes (thunks, saga, etc.) | Yes (custom) | Plugins | No (not needed) | No (not needed) | No |
| **TypeScript** | Good | Excellent | Excellent | Excellent | Good | Excellent |
| **Computed/derived** | createSelector (reselect) | Derived with subscribe | getters (cached) | Derived atoms | $: reactive | Auto-tracked |
| **Async** | Thunks, RTK Query | Direct (just use async) | Direct | Async atoms | Direct | Direct |
| **Framework** | React | React (primary), vanilla | Vue 3 | React | Svelte | Solid, Preact, Angular |
| **Best for** | Large teams, strict patterns | Most React apps | Vue apps | Fine-grained reactivity, React | Svelte apps | Fine-grained reactivity |

### Framework selection guide

| Situation | Recommendation | Why |
|-----------|---------------|-----|
| New React app, small-medium state needs | Zustand | Minimal boilerplate, easy to learn, tiny bundle |
| Large React app, big team, need strict patterns | Redux Toolkit | Enforced patterns, excellent devtools, ecosystem |
| React app with many independent pieces of state | Jotai | Bottom-up atomic model, no single store |
| Vue 3 app | Pinia | Official Vue state library, tight integration |
| Svelte app | Svelte stores | Built-in, zero overhead, idiomatic |
| Need fine-grained reactivity (Solid, Preact) | Signals | Built into framework, optimal performance |
| Server state (API data) in React | React Query / TanStack Query | Not a state manager - purpose-built for server state |

## Derived State Patterns

| Pattern | When to Use | Implementation |
|---------|-------------|----------------|
| **Compute inline** | Cheap computation, few dependents | `const total = items.reduce(...)` directly in render/template |
| **Memoize** | Expensive computation or referential stability needed | `useMemo`, `computed()`, `$derived`, `createMemo` |
| **Selector** | Derived from global store, used in multiple places | Reselect selector, Zustand selector, Pinia getter |
| **Derived atom** | Atom-based state, composition of multiple atoms | Jotai derived atom, Recoil selector |
| **Materialized (cached)** | Very expensive, changes rarely, used frequently | Pre-compute and store, invalidate on dependency change |

### When to compute vs cache

```
Is the computation cheap (filtering small list, formatting string)?
  YES --> Compute inline every render, no memoization
  NO  |
      Does the result change on every render anyway?
        YES --> Compute inline (memoization won't help)
        NO  |
            Is referential equality important (passed as prop, used in effect deps)?
              YES --> Memoize
              NO  |
                  Is it noticeably slow without memoization?
                    YES --> Memoize
                    NO  --> Compute inline (simpler code)
```

## Optimistic Update Patterns

### Standard pattern

```
1. Save current state (for rollback)
2. Apply optimistic update to UI immediately
3. Send request to server
4. On success: done (UI already correct), optionally refetch for server-side changes
5. On failure: rollback to saved state, show error
```

### Implementation approaches

| Approach | How It Works | Tradeoffs |
|----------|-------------|-----------|
| **Cache manipulation** | Directly update query cache before mutation resolves | Immediate UI, complex rollback, works with React Query/Apollo |
| **Local state overlay** | Show local override while mutation is in-flight, clear on settle | Simpler rollback, slight complexity in reads |
| **Optimistic response** | Provide fake server response shape to update cache | Clean, but must predict server response shape |
| **Refetch on settle** | Apply optimistic update, refetch from server on success or failure | Simplest, slight delay for server-authoritative state |

### When to use optimistic updates

| Situation | Optimistic? | Why |
|-----------|------------|-----|
| Like/favorite button | Yes | High confidence it will succeed, feels snappy |
| Add item to cart | Yes | Common action, usually succeeds |
| Delete from list | Yes | User expects immediate removal |
| Payment submission | No | Too risky to show success before confirmation |
| Form submission creating new entity | Maybe | Show pending state, not fake success |
| Reordering list items | Yes | Drag-and-drop must feel instant |

## State Machine Patterns for UI

### Form States

```
        +---------+
        |  IDLE   |
        +----+----+
             | user starts typing
        +----v----+
        | EDITING |<---------+
        +----+----+          |
             | submit        | validation failed
        +----v----+          |
        |VALIDATING+----------+
        +----+----+
             | valid
        +----v-----+
        |SUBMITTING|
        +--+----+--+
           |    |
  success  |    | error
     +-----+    +------+
     v                  v
+----+----+      +------+---+
| SUCCESS |      |  ERROR   |
+----+----+      +------+---+
     |                  |
     | reset            | retry / edit
     v                  v
  [IDLE]            [EDITING]
```

### Async Data Loading States

| State | UI Shows | Transitions To |
|-------|----------|---------------|
| **idle** | Nothing (initial) | loading (on trigger) |
| **loading** | Spinner/skeleton | success, error |
| **success** | Data | loading (refetch), idle (reset) |
| **error** | Error message + retry button | loading (retry), idle (reset) |
| **refreshing** | Data + subtle loading indicator | success, error |
| **loadingMore** | Data + loading at bottom (pagination) | success, error |

### Modal/Dialog States

```
CLOSED --> OPENING --> OPEN --> CLOSING --> CLOSED
                        |
                        +--> CONFIRMING --> OPEN (cancel) or CLOSING (confirm)
```

### Multi-Step Wizard

```
STEP_1 --> STEP_2 --> STEP_3 --> REVIEW --> SUBMITTING --> COMPLETE
  ^          |  ^       |                        |
  +----------+  +-------+                        v
  (back)        (back)                        ERROR --> SUBMITTING (retry)
```

## Common State Bugs

| Bug | Symptom | Cause | Fix |
|-----|---------|-------|-----|
| **Stale closure** | Handler uses old state value | Callback captured state at creation time, not current | Use ref for latest value, or functional state update `setState(prev => ...)` |
| **Race condition** | Wrong data displayed after fast navigation | Slow request resolves after fast request, overwrites correct data | Abort previous request (AbortController), or check if component still mounted / request still relevant |
| **Zombie subscription** | Memory leak, error on unmounted update | Component unmounts but subscription/timer keeps firing | Cleanup in useEffect return, unsubscribe on unmount |
| **Infinite render loop** | App freezes, "maximum update depth" error | State update inside render, or effect that updates its own dependency | Move state update to event handler, fix dependency array |
| **Derived state desync** | Filtered list doesn't match current filter | Derived state stored separately, not recomputed when source changes | Compute derived state, don't store it |
| **Lost update** | User's change disappears | Two concurrent mutations to same state, last write wins | Optimistic locking (version field), merge strategy |
| **Thundering herd** | Multiple components all fetch same data simultaneously | No shared cache, each component fetches independently | Use server state library with shared cache (React Query, SWR) |
| **Stale props** | Component shows outdated data from parent | Parent re-renders but child memoized with stale props | Check memo dependencies, avoid over-memoization |
| **Double dispatch** | Action fires twice, state updates twice | StrictMode double-invoke (dev only), or event bubbling | Ensure effects are idempotent, check if dev-only, stop propagation if needed |
| **State tearing** | Different parts of UI show different versions of state | Concurrent rendering reads state at different times | Use useSyncExternalStore, or framework-provided state primitives |
