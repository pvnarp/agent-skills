# Contributing

Thanks for wanting to improve these skills. Here's how.

## Adding a New Skill

1. Create `skills/your-skill/SKILL.md`
2. Add YAML frontmatter:
   ```yaml
   ---
   name: your-skill
   description: Third-person description of what it does. Use when [trigger conditions].
   ---
   ```
3. Write the body - opinionated, structured, under 500 lines
4. If the skill needs detailed reference material, add a `reference/` subdirectory
5. Open a PR explaining what the skill does and when it's useful

## Improving an Existing Skill

The best improvements come from using a skill on a real project and noticing where it falls short. If a skill gave you bad advice, was missing a critical check, or could be more actionable - fix it and PR it.

## Skill Quality Bar

Every skill in this collection should be:

- **Opinionated** - Takes a clear stance. "It depends" is not helpful.
- **Structured** - Uses checklists, tables, templates, and output formats that Claude can follow precisely.
- **Actionable** - Tells Claude what to do, not just what to think about.
- **Concise** - Only includes context Claude doesn't already have. Claude is smart - don't over-explain basics.
- **Tested** - Used on at least one real project before submitting.

## What Makes a Good Skill

- Covers a task that developers do repeatedly
- Provides structure that prevents mistakes
- Includes an output format so Claude's response is consistent
- Works across languages and frameworks (no project-specific content)
- Follows the [Agent Skills spec](https://platform.claude.com/docs/en/agents-and-tools/agent-skills/overview)

## What We Don't Want

- Skills that duplicate what Claude already knows well without added structure
- Project-specific or language-specific skills (these belong in your project's `.claude/skills/`)
- Skills over 500 lines (split into SKILL.md + reference files)
- Generic advice without actionable checklists or templates

## Frontmatter Guidelines

| Field | When to Use |
|-------|------------|
| `name` | Always. Lowercase, hyphens, max 64 chars |
| `description` | Always. Third person, include "Use when..." trigger |
| `disable-model-invocation: true` | When the skill should only run via `/command`, not automatically |
| `user-invocable: false` | When Claude should use it automatically but it shouldn't appear in the `/` menu |
| `argument-hint` | When the `/command` benefits from showing what argument to pass |

## Process

1. Fork the repo
2. Create a branch (`add-skill-name` or `improve-skill-name`)
3. Make your changes
4. Open a PR with:
   - What the skill does
   - Why it's useful (what problem it solves)
   - How you tested it (what project/task you used it on)
