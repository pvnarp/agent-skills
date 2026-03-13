#!/bin/bash
# Run this after creating the GitHub repo to set metadata.
# Usage: ./setup-repo.sh owner/repo-name
#
# Requires: gh CLI (https://cli.github.com)

set -e

REPO="${1:?Usage: ./setup-repo.sh owner/repo-name}"

echo "Setting repo description and homepage..."
gh repo edit "$REPO" \
  --description "Skills I use with Claude Code across my projects. Architecture, code review, testing, security, deployment, and more." \
  --homepage "https://agentskills.io"

echo "Adding topics..."
gh repo edit "$REPO" \
  --add-topic claude \
  --add-topic claude-code \
  --add-topic ai-skills \
  --add-topic agent-skills \
  --add-topic developer-tools \
  --add-topic code-review \
  --add-topic software-engineering \
  --add-topic ai-agent \
  --add-topic llm-tools \
  --add-topic devops \
  --add-topic best-practices \
  --add-topic anthropic

echo "Done. Verify at: https://github.com/$REPO"
