# Language-Specific Review Patterns

Read this reference when reviewing code in a specific language to catch common language-specific pitfalls.

## JavaScript / TypeScript

| Issue | What to Check |
|-------|--------------|
| `==` vs `===` | Always `===` unless there's a documented reason |
| Unhandled promise rejections | Every `async` function's errors caught. No fire-and-forget promises without `.catch()` |
| Prototype pollution | Avoid `Object.assign` from untrusted input. Use `Map` or validate keys |
| `this` binding | Arrow functions vs regular functions in callbacks and class methods |
| Bundle size | New dependency adds how much to the client bundle? |
| TypeScript `any` | Escape hatch that disables type checking. Flag and ask for proper types |
| Optional chaining abuse | `a?.b?.c?.d` may mask bugs - if `b` should always exist, don't use `?.` |

## Python

| Issue | What to Check |
|-------|--------------|
| Mutable default args | `def foo(items=[])` shares the list across calls. Use `None` + assign |
| Exception handling | `except Exception` is too broad. `except:` (bare) catches `SystemExit` and `KeyboardInterrupt` |
| f-string injection | f-strings with user input in SQL, HTML, or shell commands |
| GIL implications | Threading won't help CPU-bound work. Use multiprocessing or async |
| Import side effects | Module-level code runs at import time. Keep it minimal |
| Type hints | Return types, complex function signatures, public APIs should be typed |

## Go

| Issue | What to Check |
|-------|--------------|
| Error handling | Every `err` checked. No `_` for error returns unless documented |
| Goroutine leaks | Every goroutine must have a shutdown path. Use context cancellation |
| Nil pointer | Interface values can be non-nil with nil underlying value |
| Slice gotchas | Slices share backing arrays. `append` may or may not allocate |
| Race conditions | Run tests with `-race` flag. Check shared state across goroutines |
| Defer in loops | `defer` runs at function exit, not loop iteration end |

## Java / Kotlin

| Issue | What to Check |
|-------|--------------|
| Null safety | Kotlin: non-null assertions (`!!`) are code smells. Java: `@Nullable` annotations |
| Resource leaks | Use try-with-resources / `.use {}` for `Closeable` |
| Stream misuse | Streams are single-use. Don't store them. Watch for unintended parallel streams |
| Mutable collections | Return unmodifiable views from public APIs |
| Checked exceptions | Are they caught at the right level? Not swallowed? |

## Rust

| Issue | What to Check |
|-------|--------------|
| Unwrap / expect | In library code, return `Result`. In app code, `expect` with message |
| Lifetime complexity | If lifetime annotations are spreading, consider `Arc`/`Rc` or restructuring ownership |
| `clone()` overuse | Each `.clone()` is a potential performance issue. Is it necessary? |
| Unsafe blocks | Every `unsafe` needs a safety comment explaining the invariant |
| Error types | `Box<dyn Error>` is fine for apps. Libraries should define error enums |
