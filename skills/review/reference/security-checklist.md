# Security Checklist for Code Review

Quick-reference checklist for catching security issues during code review. For a full security audit, use `/security-audit`.

## Input Boundaries

| Check | What to Look For |
|-------|-----------------|
| SQL injection | String concatenation in queries. Use parameterized statements always |
| XSS | User input rendered in HTML without escaping. Check template engines, innerHTML, dangerouslySetInnerHTML |
| Command injection | User input passed to exec, system, subprocess, spawn. Use allowlists, never interpolate |
| Path traversal | User-controlled file paths. Check for `../` sequences. Use path.resolve and validate against allowed root |
| SSRF | Server-side HTTP requests with user-controlled URLs. Allowlist domains, block internal ranges |
| Deserialization | pickle.loads, Java ObjectInputStream, eval, JSON.parse on untrusted structured data with prototype pollution risk |

## Auth and Access

| Check | What to Look For |
|-------|-----------------|
| Missing auth check | New endpoint or route without authentication middleware |
| Missing authz check | Operation that should verify ownership/role but doesn't |
| IDOR | Resource accessed by ID without verifying the requester owns it |
| Privilege escalation | Regular user path that leads to admin functionality |
| Session handling | Tokens in URLs, sessions that don't expire, missing CSRF protection |

## Secrets and Data

| Check | What to Look For |
|-------|-----------------|
| Hardcoded secrets | API keys, passwords, tokens in source code |
| Secrets in logs | Logging request bodies, auth headers, or tokens |
| Sensitive data in errors | Stack traces, internal IDs, or PII in error responses |
| Missing encryption | PII or financial data stored/transmitted without encryption |
| Overly broad API responses | Returning full objects when the consumer only needs a subset |

## Dependencies

| Check | What to Look For |
|-------|-----------------|
| Known CVEs | Run audit tools (npm audit, pip-audit, cargo audit) |
| Unnecessary deps | New dependency for something achievable with stdlib or existing deps |
| Untrusted source | Package from non-official registry, low download count, no maintenance |
| Missing lock file | Package versions not pinned - supply chain risk |

## Common Patterns That Signal Problems

- `eval()` or equivalent with any external input
- `*` in CORS origin configuration
- Crypto operations using custom implementations instead of standard libraries
- Token/session validation that only checks format, not signature
- File upload endpoints without type/size validation
- Regex with user input (ReDoS risk)
- Default credentials in config files or Docker images
