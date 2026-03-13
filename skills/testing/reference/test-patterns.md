# Test Patterns & Anti-Patterns

Read this when writing tests or reviewing test code. Contains patterns that make tests reliable and anti-patterns that make them brittle.

## Test Structure: Arrange-Act-Assert

Every test follows the same shape:

```
// Arrange — set up the preconditions
user = createTestUser(role: "admin")
order = createTestOrder(user, items: 3)

// Act — perform the action under test
result = order.cancel(reason: "customer_request")

// Assert — verify the outcome
assert result.status == "cancelled"
assert result.refund_amount == order.total
assert user.notifications.last.type == "order_cancelled"
```

**One Act per test.** If you have two Acts, you have two tests.

## Naming Tests

Test names should read as specifications:

```
// BAD
test_order()
test_cancel()
test_edge_case()

// GOOD
test_cancel_order_refunds_full_amount()
test_cancel_already_shipped_order_returns_error()
test_cancel_order_with_zero_items_is_noop()
```

**Pattern**: `test_[action]_[scenario]_[expected_result]`

## What to Test

### Always Test
- **Happy path**: The main success case
- **Error cases**: Invalid input, missing data, permission denied
- **Boundary values**: Zero, one, max, empty string, empty collection
- **State transitions**: Valid and invalid transitions in state machines
- **Business rules**: Every rule that produces a different outcome

### Don't Test
- Private methods directly (test through public interface)
- Framework behavior (the framework's tests cover that)
- Trivial getters/setters with no logic
- Exact error message strings (they change; test error types)
- Implementation details that could change during refactoring

## Mocking Guidelines

| Mock This | Don't Mock This |
|-----------|----------------|
| External HTTP APIs | Your own service classes |
| Database (in unit tests) | Simple value objects |
| File system | Pure functions |
| Time / clock | Data structures |
| Random number generators | Business logic |

**The Mock Boundary Rule**: Mock at the architectural boundary between your code and external systems. Don't mock within your own codebase — that couples tests to implementation.

### Mock Anti-Patterns

```
// BAD: Mocking what you own
when(userService.findById(1)).thenReturn(testUser)
when(orderService.create(testUser, items)).thenReturn(testOrder)
// This test breaks if you refactor the service interface

// GOOD: Use real objects, mock only the external boundary
userRepo = InMemoryUserRepository([testUser])
orderService = OrderService(userRepo, mockPaymentGateway)
result = orderService.createOrder(userId: 1, items)
```

## Test Data

### Builders over Fixtures

```
// BAD: Shared fixture — changing it breaks unrelated tests
test_user = load_fixture("users/admin.json")

// GOOD: Builder with defaults — each test specifies only what matters
test_user = UserBuilder().with_role("admin").with_email("test@example.com").build()
```

### Minimal Test Data

Only specify what the test cares about:

```
// BAD: Specifying everything
user = User(id=1, name="John", email="john@test.com", age=30, role="admin",
            created_at="2024-01-01", updated_at="2024-01-01", avatar=None)

// GOOD: Only what this test verifies
user = create_user(role="admin")  # Defaults for everything else
```

## Flaky Test Diagnosis

| Symptom | Likely Cause | Fix |
|---------|-------------|-----|
| Fails intermittently | Race condition or timing | Remove sleeps, use deterministic waits |
| Fails on CI but passes locally | Environment difference | Don't depend on local state, time zones, locale |
| Fails when run with other tests | Shared state pollution | Isolate test state, reset between tests |
| Fails around midnight / month-end | Time-dependent logic | Mock the clock, don't use `Date.now()` |
| Fails after daylight saving change | Timezone handling | Use UTC in tests |

**Rule**: If a test fails and nobody can explain why, delete it and write a better one. A flaky test that gets ignored is worse than no test.

## Testing Async Code

```
// BAD: Sleep and hope
doAsyncThing()
sleep(2000)
assert(result)  // Maybe the thing finished, maybe not

// GOOD: Wait for the condition
await doAsyncThing()
assert(result)  // Deterministic

// GOOD: Poll with timeout
await waitFor(() => result != null, timeout: 5000)
assert(result)
```

## Test Performance

| Test Type | Target Time | Strategy |
|-----------|------------|----------|
| Single unit test | < 50ms | No I/O, no network, no sleep |
| Unit test suite | < 30 seconds | Parallel execution |
| Integration test | < 5 seconds each | In-memory DB or testcontainers |
| E2E test | < 30 seconds each | Minimize, focus on critical paths |

**Slow test suite = tests don't get run = bugs don't get caught.**
