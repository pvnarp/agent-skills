# Design Patterns — When to Use (and When Not To)

Read this when evaluating whether a design pattern is appropriate for the current situation.

## Patterns Worth Knowing

### Strategy Pattern
**Use when**: You have multiple algorithms/approaches for the same operation, selected at runtime.
**Example**: Payment processing (Stripe, PayPal, bank transfer) behind a common interface.
**Don't use when**: There's only one implementation now and no concrete plan for another.

### Observer / Event Emitter
**Use when**: Multiple independent consumers need to react to the same event. Producers shouldn't know about consumers.
**Example**: User signup triggers welcome email, analytics event, and CRM sync — independently.
**Don't use when**: There's only one consumer. A direct function call is simpler and more traceable.

### Repository Pattern
**Use when**: You want to decouple business logic from data access and support testing with in-memory stores.
**Example**: `UserRepository` with `findById`, `save`, `delete` — implementation could be Postgres, Mongo, or in-memory.
**Don't use when**: Your ORM/framework already provides this abstraction. Don't wrap a wrapper.

### Factory Pattern
**Use when**: Object creation is complex (many parameters, conditional logic, configuration).
**Example**: Creating database connections with pool configuration, retry settings, and logging.
**Don't use when**: `new Thing(a, b)` is clear enough. A factory for simple constructors adds indirection for no benefit.

### Circuit Breaker
**Use when**: Calling an external service that may be slow or down. You want to fail fast instead of waiting.
**Example**: Third-party payment API — after 5 failures in 30 seconds, stop trying for 60 seconds.
**Don't use when**: The external call is to your own services in the same cluster with reliable networking.

### Decorator / Middleware
**Use when**: Adding cross-cutting concerns (logging, auth, caching, metrics) without modifying core logic.
**Example**: HTTP middleware chain: auth → rate limit → logging → handler.
**Don't use when**: The "decoration" is actually core business logic that should be explicit.

## Anti-Patterns to Recognize

### God Object
**Symptom**: One class/module that knows about everything, is imported everywhere, and keeps growing.
**Fix**: Split by responsibility. If a class has methods for users AND orders AND billing, it's three classes.

### Premature Abstraction
**Symptom**: Interface with one implementation. Generic framework used for one case. "We might need this later."
**Fix**: Wait for the second use case. Then extract the abstraction from two concrete examples.
**Rule of three**: Abstract after three duplications, not before.

### Shotgun Surgery
**Symptom**: One change requires modifications in many unrelated files.
**Fix**: The related logic is scattered. Gather it into a cohesive module.

### Feature Envy
**Symptom**: Method uses more data from another class than its own.
**Fix**: Move the method to the class whose data it uses most.

### Primitive Obsession
**Symptom**: Using `string` for email, `int` for money, `string` for phone number. Business rules scattered everywhere.
**Fix**: Create value objects: `Email`, `Money`, `PhoneNumber` that encapsulate validation and behavior.

## When NOT to Use Patterns

- **When the simple version works** — Three `if` statements are better than a Strategy pattern with one strategy.
- **When you can't name a real second use case** — "Might need" is not a use case.
- **When it makes the code harder to follow** — A pattern that forces readers through 5 files to understand a simple operation has failed.
- **When the framework already handles it** — Don't re-implement what your framework provides.

## The Litmus Test

Before introducing a pattern, answer:
1. **What problem does this solve right now?** (Not hypothetically)
2. **What's the simplest alternative?** (Could a function do this?)
3. **Will the next developer understand this without documentation?**

If you can't give strong answers, use the simple approach.
