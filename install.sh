#!/bin/bash
# Install Claude Code skills into your project or globally.
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/YOUR_USERNAME/agent-skills/main/install.sh | bash
#
# Options:
#   INSTALL_DIR=~/.claude/skills   Install globally (all projects)
#   INSTALL_DIR=.claude/skills     Install into current project (default)
#   BUNDLE=backend                 Install only a subset (backend, frontend, devops, all)

set -e

REPO_URL="https://github.com/YOUR_USERNAME/agent-skills"
INSTALL_DIR="${INSTALL_DIR:-.claude/skills}"
BUNDLE="${BUNDLE:-all}"
TEMP_DIR=$(mktemp -d)

cleanup() { rm -rf "$TEMP_DIR"; }
trap cleanup EXIT

echo "Downloading skills..."
git clone --depth 1 --quiet "$REPO_URL" "$TEMP_DIR"

mkdir -p "$INSTALL_DIR"

# Define bundles
BACKEND="architect review bug testing workflow build perf best-practices security-audit api-design api-integration error-handling database-design caching logging config-management data-modeling schema-evolution async-patterns deploy ci-cd monitoring"
FRONTEND="architect review bug testing workflow build perf best-practices scope-check state-management accessibility i18n"
DEVOPS="ci-cd containerize iac monitoring logging deploy rollback load-testing feature-flag-ops observability-debug config-management caching error-handling incident"

case "$BUNDLE" in
  backend)  SKILLS="$BACKEND" ;;
  frontend) SKILLS="$FRONTEND" ;;
  devops)   SKILLS="$DEVOPS" ;;
  all)      SKILLS="" ;;
  *)        echo "Unknown bundle: $BUNDLE (use: all, backend, frontend, devops)"; exit 1 ;;
esac

count=0
if [ "$BUNDLE" = "all" ]; then
  for skill_dir in "$TEMP_DIR"/skills/*/; do
    skill_name=$(basename "$skill_dir")
    cp -r "$skill_dir" "$INSTALL_DIR/$skill_name"
    count=$((count + 1))
  done
else
  for skill_name in $SKILLS; do
    if [ -d "$TEMP_DIR/skills/$skill_name" ]; then
      cp -r "$TEMP_DIR/skills/$skill_name" "$INSTALL_DIR/$skill_name"
      count=$((count + 1))
    fi
  done
fi

echo "Installed $count skills to $INSTALL_DIR/"
echo ""
echo "Skills are ready. Claude Code will pick them up automatically."
[ "$BUNDLE" != "all" ] && echo "Bundle: $BUNDLE. Run with BUNDLE=all to install everything."
