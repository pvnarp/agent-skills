# Claude Code Skills

A collection of reusable [Claude Code](https://claude.ai/claude-code) skills for software engineering workflows. Drop them into any project's `.claude/skills/` directory and get structured guidance for architecture, code review, debugging, testing, and more.

## What Are Skills?

Skills are markdown files that teach Claude Code how to handle specific tasks in your project. When you invoke a skill (e.g., `/review`, `/bug`, `/scope-check`), Claude follows the structured methodology defined in the skill file instead of improvising.

## Skills Included

| Skill | Invoke | Description |
|-------|--------|-------------|
| **architect** | auto | System architecture design — diagrams, concurrency models, design decisions |
| **review** | auto | Code review — performance, correctness, security, code quality |
| **bug** | auto | Bug investigation — categorize, trace root cause, fix, prevent |
| **testing** | auto | Testing strategy — what to test, how to test, coverage targets |
| **workflow** | auto | Git workflow — branching, commits, PRs, merge process |
| **build** | `/build` | Build & deploy — common commands, pre-build checks, release checklist |
| **perf** | auto | Performance audit — response time, memory, CPU, database, network |
| **best-practices** | auto | Code quality — separation of concerns, error handling, thread safety |
| **scope-check** | `/scope-check` | Feature creep guard — evaluate proposals against core goals |
| **dev-setup** | `/dev-setup` | Dev environment setup — prerequisites, install, configure, verify |
| **phase-gate** | `/phase-gate` | Milestone evaluation — deliverables, gate criteria, readiness check |
| **tech-stack** | auto | Technology decisions — evaluation framework, dependency health checks |
| **telemetry** | auto | Observability — error tracking, metrics, logging, analytics |
| **debug-latency** | auto | Latency diagnosis — trace the full path from action to response |
| **qa** | `/qa` | QA & user testing — session guides, observation checklists, metrics |
| **refactor** | auto | Safe refactoring — code smells, transformation patterns, behavior preservation |
| **migrate** | auto | Migration planning — database, API, dependency, and platform migrations |
| **security-audit** | auto | Security audit — OWASP Top 10, auth, input validation, secrets, dependencies |
| **api-design** | auto | API design — REST conventions, error handling, pagination, versioning |
| **incident** | auto | Incident response — triage, mitigation, root cause analysis, post-mortems |
| **docs** | `/docs` | Documentation — ADRs, runbooks, API docs, READMEs, doc review |
| **dependency-update** | auto | Dependency updates — audit, risk assessment, security patches, update plans |
| **deploy** | auto | Deployment — strategies, pre/post checks, rollback procedures |
| **estimate** | `/estimate` | Work estimation — task breakdown, complexity, dependencies, risk flags |
| **onboard** | auto | Project onboarding — codebase overview, key files, architecture, workflows |
| **ci-cd** | auto | CI/CD pipelines — stages, caching, secrets, pipeline optimization |
| **database-design** | auto | Database design — schema modeling, indexing, migrations, query optimization |
| **accessibility** | auto | Accessibility audit — WCAG 2.1, keyboard nav, screen readers, contrast |
| **i18n** | auto | Internationalization — string extraction, plurals, RTL, locale formatting |
| **monitoring** | auto | Monitoring & alerting — golden signals, SLOs, dashboards, alert design |
| **caching** | auto | Caching strategies — placement, invalidation, stampede prevention, TTL |
| **logging** | auto | Structured logging — levels, correlation IDs, aggregation, sensitive data |
| **error-handling** | auto | Error handling — retry logic, circuit breakers, graceful degradation |
| **config-management** | auto | Configuration — env vars, feature flags, secrets, validation |
| **containerize** | auto | Containerization — Dockerfiles, multi-stage builds, Compose, security |

**auto** = Claude invokes automatically when relevant. **`/command`** = invoke manually.

## Installation

### Option 1: Copy Individual Skills

Copy the skills you want into your project:

```bash
# Copy a single skill
cp -r skills/review/ your-project/.claude/skills/review/

# Copy all skills
cp -r skills/ your-project/.claude/skills/
```

### Option 2: Clone and Symlink

```bash
git clone https://github.com/YOUR_USERNAME/agent-skills.git ~/.agent-skills

# Symlink into your project
ln -s ~/.agent-skills/skills/ your-project/.claude/skills
```

## Customization

These skills are intentionally generic. To customize for your project:

1. **Edit the skill file** — Add project-specific conventions, tools, or patterns
2. **Add reference files** — Create a `reference/` subdirectory in any skill for additional context
3. **Adjust frontmatter** — Change `user-invocable`, `disable-model-invocation`, or `trigger` settings

### Frontmatter Options

```yaml
---
name: skill-name              # Unique identifier
description: What it does      # Used by Claude to decide when to invoke
user-invocable: true           # Can be called with /skill-name (default: depends)
disable-model-invocation: true # Only manual invocation, never auto (default: false)
---
```

## Contributing

1. Fork the repo
2. Add or improve a skill in `skills/`
3. Open a PR with a clear description of what the skill does and why it's useful

### Skill Authoring Guidelines

- **Be opinionated** — Generic advice is useless. Take a stance.
- **Be structured** — Use checklists, tables, templates. Claude follows structure well.
- **Be concise** — Every line should earn its place. Remove fluff.
- **Include output formats** — Tell Claude exactly how to format its response.
- **Test it** — Use the skill in a real project before submitting.

## License

MIT
