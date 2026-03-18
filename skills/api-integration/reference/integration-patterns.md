# Integration Patterns Reference

Quick-reference tables and decision trees for API integration design.

## Rate Limiting Strategies

| Strategy | How It Works | Best For | Implementation |
|----------|-------------|----------|----------------|
| **Token bucket** | Bucket fills at fixed rate, each request takes a token | Bursty traffic with average rate control | Counter + timestamp, refill tokens per interval |
| **Sliding window** | Count requests in a rolling time window | Strict per-window limits | Sorted set of timestamps, trim expired |
| **Fixed window** | Count requests in fixed time slots | Simple limits, acceptable burst at window edges | Counter + window start timestamp |
| **Leaky bucket** | Queue requests, drain at fixed rate | Smooth output rate regardless of burst | FIFO queue + constant drain rate |
| **Retry-After** | Server tells you when to retry | Reactive handling of vendor limits | Parse `Retry-After` header, sleep, retry |
| **Exponential backoff** | Double wait time on each retry | Reducing load during outages | `min(base * 2^attempt + jitter, max_delay)` |

### Backoff Formula

```
delay = min(base_delay * 2^attempt + random(0, jitter), max_delay)

Recommended defaults:
  base_delay = 200ms
  jitter     = 0-200ms
  max_delay  = 30s
  max_retries = 4
```

### Client-Side Rate Limit Implementation

```
Before each request:
  1. Check remaining quota (from response headers or local tracking)
  2. If under 10% remaining, slow down (add delay between requests)
  3. If at 0, wait until reset time
  4. On 429 response, use Retry-After header or backoff
  5. Log when approaching limits (80% threshold warning)
```

## Authentication Pattern Comparison

| Pattern | Security | Complexity | Rotation | Best For |
|---------|----------|-----------|----------|----------|
| **API Key** | Low-medium | Low | Manual key rotation | Server-to-server, internal APIs |
| **OAuth2 Client Credentials** | High | Medium | Automatic token refresh | Server-to-server, vendor APIs |
| **OAuth2 Authorization Code** | High | High | Refresh tokens | User-delegated access |
| **JWT (self-issued)** | Medium-high | Medium | Key rotation | Microservice-to-microservice |
| **mTLS** | Very high | High | Certificate rotation | Zero-trust, financial, healthcare |
| **HMAC Signatures** | High | Medium | Key rotation | Webhook verification, AWS-style |

### When to Use Each

| Scenario | Use |
|----------|-----|
| Simple third-party API with static credentials | API Key |
| Vendor API (Stripe, Twilio, etc.) | API Key or OAuth2 Client Credentials |
| Access on behalf of a user (Google, GitHub) | OAuth2 Authorization Code + PKCE |
| Internal service-to-service | JWT or mTLS |
| Webhook receiver | HMAC Signature verification |
| High-security / compliance requirements | mTLS |

### OAuth2 Token Lifecycle

```
1. Request token (client_id + client_secret)
2. Receive token + expires_in
3. Cache token, set expiry = now + expires_in - buffer (60s)
4. Use token for requests
5. On approaching expiry: refresh proactively (not on failure)
6. On 401: refresh token once, retry request
7. On second 401: fail (don't loop)
```

## Webhook Reliability Patterns

### Receiving Webhooks - Checklist

- [ ] Verify signature on every request (HMAC-SHA256 constant-time comparison)
- [ ] Return 200/202 immediately, process asynchronously
- [ ] Store raw payload before processing (replay capability)
- [ ] Deduplicate by event ID (idempotent processing)
- [ ] Handle out-of-order delivery (check timestamps/sequence)
- [ ] Monitor for silence (alert if expected webhooks stop arriving)
- [ ] Have a polling fallback for critical flows

### Idempotency Key Patterns

| Source | Pattern | Example |
|--------|---------|---------|
| Vendor event ID | Use vendor's unique event ID | `evt_1234567890` |
| Domain-derived | Combine entity + action + version | `order_456_payment_v1` |
| Request-derived | Hash of meaningful request fields | `sha256(amount + currency + customer)` |
| UUID | Random, client-generated | `550e8400-e29b-41d4-a716-446655440000` |

### Signature Verification

```
1. Get raw body (before any JSON parsing)
2. Get signature from header (e.g., X-Signature-256, Stripe-Signature)
3. Compute: expected = HMAC-SHA256(raw_body, webhook_secret)
4. Compare: constant_time_equal(expected, received_signature)
5. Reject with 401 if mismatch
```

Common gotchas:
- Body must be raw bytes, not parsed-then-re-serialized JSON
- Some vendors include a timestamp in the signature (Stripe, Slack)
- Use constant-time comparison to prevent timing attacks

## Circuit Breaker

### State Machine

```
┌──────────┐   failure threshold    ┌──────────┐
│  CLOSED  │ ─────────────────────→ │   OPEN   │
│ (normal) │                        │ (failing) │
└──────────┘                        └──────────┘
     ↑                                    │
     │              timeout expires       │
     │                                    ↓
     │         success             ┌───────────┐
     └─────────────────────────────│ HALF-OPEN │
                                   │  (testing) │
                                   └───────────┘
                    │
               failure → back to OPEN
```

### Configuration Guidelines

| Parameter | Default | Low-Risk Service | Critical Service |
|-----------|---------|-----------------|-----------------|
| Failure threshold | 5 failures | 10 failures | 3 failures |
| Failure window | 60s | 120s | 30s |
| Open duration | 30s | 60s | 15s |
| Half-open max requests | 1 | 3 | 1 |
| Success threshold (to close) | 1 success | 3 consecutive | 1 success |
| Monitored exceptions | 5xx, timeout | 5xx, timeout | 5xx, timeout, connection refused |

### Circuit Breaker Rules

- Only wrap external/network calls (not local logic)
- Provide a fallback when the circuit is open (cached data, default response, graceful degradation)
- Log every state transition (CLOSED -> OPEN especially)
- Alert on OPEN state (something is wrong with the dependency)
- Do not circuit-break on 4xx errors (those are client errors, not service failures)

## SDK vs Raw HTTP

| Factor | Use SDK | Use Raw HTTP |
|--------|---------|-------------|
| Official SDK exists and is maintained | Yes | - |
| SDK covers all endpoints you need | Yes | - |
| SDK handles auth, pagination, retries | Yes | - |
| SDK adds heavy dependencies | - | Yes |
| You need only 1-2 endpoints | - | Yes |
| SDK is outdated or poorly maintained | - | Yes |
| You need precise control over requests | - | Yes |
| SDK abstracts errors you need to handle | - | Yes |
| Team unfamiliar with the API | Yes | - |

### Decision Tree

```
Does an official, maintained SDK exist?
  NO  → Raw HTTP
  YES →
    Does it cover the endpoints you need?
      NO  → Raw HTTP (or SDK + raw HTTP for gaps)
      YES →
        Is the SDK well-maintained (recent release, active issues)?
          NO  → Raw HTTP
          YES →
            Does the SDK add acceptable dependencies?
              NO  → Raw HTTP
              YES → Use SDK
```

## Common Vendor API Patterns

### Pagination Styles

| Style | How It Works | Vendors Using It | Handling |
|-------|-------------|-----------------|----------|
| **Offset/Limit** | `?offset=20&limit=10` | Many REST APIs | Simple but slow for large datasets |
| **Page Number** | `?page=3&per_page=10` | GitHub, GitLab | May miss items if data changes between pages |
| **Cursor-based** | `?cursor=abc123&limit=10` | Stripe, Slack, Twitter | Stable, handles concurrent mutations |
| **Link Header** | `Link: <url>; rel="next"` | GitHub | Follow `next` link until absent |
| **Next token** | Response includes `next_token` | AWS, many APIs | Use token in next request |

### Pagination Best Practices

- Always implement: keep fetching until no more pages
- Set reasonable page sizes (50-100 items typically)
- Add a safety limit on total pages (prevent infinite loops)
- For cursor-based: store cursor for resume capability
- For large exports: look for bulk/export endpoints instead

### Error Format Patterns

| Format | Vendors | Structure |
|--------|---------|-----------|
| **Simple** | Many REST APIs | `{ "error": "message" }` |
| **Typed** | Stripe, Twilio | `{ "error": { "type": "card_error", "code": "expired_card", "message": "..." } }` |
| **RFC 7807** | Modern APIs | `{ "type": "uri", "title": "...", "status": 422, "detail": "..." }` |
| **Array** | Validation-heavy APIs | `{ "errors": [{ "field": "email", "message": "invalid" }] }` |
| **Status only** | Minimal APIs | HTTP status code + plain text body |

### Rate Limit Header Patterns

| Header | Meaning | Vendors |
|--------|---------|---------|
| `X-RateLimit-Limit` | Max requests per window | GitHub, many others |
| `X-RateLimit-Remaining` | Requests left in window | GitHub, many others |
| `X-RateLimit-Reset` | Unix timestamp of window reset | GitHub, many others |
| `Retry-After` | Seconds to wait (on 429) | HTTP standard |
| `RateLimit-Policy` | Rate limit policy description | IETF draft standard |
| `X-Rate-Limit-Requests-Limit` | Per-endpoint limits | Some APIs |

## Timeout Strategy by Call Type

| Call Type | Connect Timeout | Read Timeout | Total Timeout | Notes |
|-----------|----------------|-------------|---------------|-------|
| REST API (read) | 5s | 15s | 20s | Most reads should be fast |
| REST API (write) | 5s | 30s | 35s | Writes may take longer (validation, side effects) |
| File upload | 5s | 120s | 180s | Large payloads need time |
| Webhook delivery | 5s | 10s | 15s | Receiver should respond fast |
| OAuth token exchange | 5s | 10s | 15s | Auth servers should be fast |
| Bulk/batch operation | 5s | 120s | 300s | Large operations, consider async |
| Health check | 2s | 5s | 5s | Must be fast by definition |
| DNS resolution | 2s | - | 2s | Indicates network issue if slow |

### Timeout Rules

- Every external call MUST have a timeout. No exceptions.
- Connection timeout should always be short (2-5s) -- it indicates the server is unreachable.
- Read timeout depends on expected response time for that endpoint.
- Total timeout caps the entire operation including retries.
- Log when timeouts fire -- they indicate degradation before full failure.
- Set lower timeouts in hot paths (user-facing requests) than background jobs.

### Timeout Budget Pattern

```
User request total budget: 5s

  → Auth check:         500ms max
  → Database query:     1s max
  → External API call:  2s max
  → Response build:     500ms max
  → Buffer:             1s

If any step exceeds its budget, fail fast.
Pass remaining budget as timeout to downstream calls.
```
