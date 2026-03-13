# OWASP Top 10 - Quick Reference

Read this for detailed vulnerability descriptions, attack patterns, and remediation for each OWASP Top 10 category.

## A01: Broken Access Control

**Attack**: User accesses resources or actions they shouldn't - viewing other users' data, modifying records they don't own, escalating privileges.

**Check for:**
- IDOR (Insecure Direct Object Reference): Can user A access user B's data by changing an ID in the URL/request?
- Missing function-level access control: Can a regular user call admin endpoints?
- CORS misconfiguration: Is `Access-Control-Allow-Origin: *` used with credentialed requests?
- Directory traversal: Can `../../etc/passwd` reach sensitive files via file parameters?

**Fix**: Check permissions server-side for every request. Default deny. Test access control with different user roles.

## A02: Cryptographic Failures

**Attack**: Sensitive data exposed due to weak or missing encryption.

**Check for:**
- Passwords stored as MD5/SHA1/plaintext instead of bcrypt/argon2
- Sensitive data transmitted over HTTP (not HTTPS)
- Weak TLS configuration (TLS 1.0/1.1, weak ciphers)
- Encryption keys hardcoded or stored alongside encrypted data
- PII/financial data stored unencrypted at rest

**Fix**: Use strong, modern algorithms. Encrypt sensitive data at rest and in transit. Manage keys properly.

## A03: Injection

**Attack**: Untrusted data sent as part of a command or query. SQL injection, NoSQL injection, OS command injection, LDAP injection.

**Check for:**
- String concatenation in SQL queries
- User input in shell commands (`exec`, `system`, `subprocess`)
- Template injection (server-side template engines with user input)
- LDAP/XPath queries built from user input
- ORM queries that bypass parameterization

**Fix**: Parameterized queries everywhere. Never concatenate user input into commands. Use allowlists for dynamic values.

## A04: Insecure Design

**Attack**: Architectural flaws that can't be fixed by correct implementation - missing rate limits, no fraud controls, insufficient trust boundaries.

**Check for:**
- No rate limiting on expensive operations (login, signup, API calls)
- Business logic that trusts client-side validation
- Missing abuse controls (mass data export, automated account creation)
- No distinction between trusted and untrusted input sources

**Fix**: Threat model during design. Add rate limiting, fraud detection, and abuse controls at the architecture level.

## A05: Security Misconfiguration

**Attack**: Default configurations, open cloud storage, unnecessary features, verbose errors.

**Check for:**
- Default credentials on any service
- Unnecessary HTTP methods enabled (TRACE, OPTIONS returning too much)
- Stack traces in production error responses
- Directory listing enabled on web servers
- Unnecessary features/ports/services running
- Missing security headers (CSP, HSTS, X-Frame-Options)

**Fix**: Hardened configuration baseline. Remove defaults. Automated config audits in CI.

## A06: Vulnerable and Outdated Components

**Attack**: Known CVEs in dependencies. Attackers scan for known vulnerabilities.

**Check for:**
- Dependencies with known CVEs (`npm audit`, `pip-audit`, `cargo audit`)
- Unmaintained dependencies (no updates in 2+ years)
- Components running with unnecessary privileges
- Missing lock files (supply chain risk)

**Fix**: Regular dependency audits. Automated vulnerability scanning in CI. Update promptly.

## A07: Identification and Authentication Failures

**Attack**: Broken authentication - credential stuffing, session hijacking, weak passwords.

**Check for:**
- No brute force protection (rate limiting, account lockout)
- Session tokens in URLs
- Sessions that don't expire or can't be invalidated
- Password reset without proper verification
- Multi-factor auth missing for sensitive operations

**Fix**: Rate limit auth endpoints. Use secure session management. Implement MFA.

## A08: Software and Data Integrity Failures

**Attack**: Code or data from untrusted sources without integrity verification. CI/CD pipeline compromise. Insecure deserialization.

**Check for:**
- Dependencies loaded without integrity checks (no lock file, no SRI)
- CI/CD pipelines that can be modified by contributors
- Deserialization of untrusted data (Java serialization, Python pickle)
- Auto-update mechanisms without signature verification

**Fix**: Verify integrity of all external code/data. Secure CI/CD pipelines. Avoid unsafe deserialization.

## A09: Security Logging and Monitoring Failures

**Attack**: Breaches go undetected because logging is insufficient.

**Check for:**
- Login failures not logged
- No audit trail for sensitive operations
- Logs not monitoring for suspicious patterns
- No alerting on anomalous behavior
- Logs contain sensitive data (passwords, tokens)

**Fix**: Log security events. Monitor and alert. Retain logs. Don't log secrets.

## A10: Server-Side Request Forgery (SSRF)

**Attack**: Application fetches a URL supplied by the user, allowing access to internal services.

**Check for:**
- URL parameters that trigger server-side HTTP requests
- Webhook URLs that could target internal services
- PDF generators, image processors that fetch URLs
- Cloud metadata endpoints accessible (169.254.169.254)

**Fix**: Allowlist permitted domains/IPs. Block internal network ranges. Validate and sanitize URLs.
