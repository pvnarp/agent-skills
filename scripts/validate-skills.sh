#!/bin/bash
# Validate all skills follow the Agent Skills spec.
# Run from repo root: ./scripts/validate-skills.sh

set -e

SKILLS_DIR="skills"
errors=0
warnings=0
count=0

red()    { echo -e "\033[31m$1\033[0m"; }
yellow() { echo -e "\033[33m$1\033[0m"; }
green()  { echo -e "\033[32m$1\033[0m"; }

for skill_dir in "$SKILLS_DIR"/*/; do
  skill_name=$(basename "$skill_dir")
  skill_file="$skill_dir/SKILL.md"
  count=$((count + 1))

  # SKILL.md must exist
  if [ ! -f "$skill_file" ]; then
    red "FAIL  $skill_name: missing SKILL.md"
    errors=$((errors + 1))
    continue
  fi

  # Check frontmatter exists
  if ! head -1 "$skill_file" | grep -q "^---$"; then
    red "FAIL  $skill_name: missing YAML frontmatter"
    errors=$((errors + 1))
    continue
  fi

  # Extract frontmatter (between first and second ---)
  frontmatter=$(awk '/^---$/{c++;next} c==1{print} c==2{exit}' "$skill_file")

  # Check required fields
  name=$(echo "$frontmatter" | grep "^name:" | head -1 | sed 's/^name: *//')
  desc=$(echo "$frontmatter" | grep "^description:" | head -1 | sed 's/^description: *//')

  if [ -z "$name" ]; then
    red "FAIL  $skill_name: missing 'name' in frontmatter"
    errors=$((errors + 1))
  elif [ "$name" != "$skill_name" ]; then
    red "FAIL  $skill_name: name '$name' doesn't match directory name"
    errors=$((errors + 1))
  fi

  # Name format: lowercase, hyphens only, max 64
  if echo "$name" | grep -qE '[^a-z0-9-]'; then
    red "FAIL  $skill_name: name contains invalid characters (use lowercase + hyphens)"
    errors=$((errors + 1))
  fi
  if [ ${#name} -gt 64 ]; then
    red "FAIL  $skill_name: name exceeds 64 characters"
    errors=$((errors + 1))
  fi

  if [ -z "$desc" ]; then
    red "FAIL  $skill_name: missing 'description' in frontmatter"
    errors=$((errors + 1))
  else
    if [ ${#desc} -gt 1024 ]; then
      red "FAIL  $skill_name: description exceeds 1024 characters (${#desc})"
      errors=$((errors + 1))
    fi
    if ! echo "$desc" | grep -qi "use when"; then
      yellow "WARN  $skill_name: description missing 'Use when...' trigger"
      warnings=$((warnings + 1))
    fi
  fi

  # Line count
  lines=$(wc -l < "$skill_file" | tr -d ' ')
  if [ "$lines" -gt 500 ]; then
    red "FAIL  $skill_name: SKILL.md is $lines lines (max 500)"
    errors=$((errors + 1))
  fi

  # Check reference files aren't nested
  if [ -d "$skill_dir/reference" ]; then
    nested=$(find "$skill_dir/reference" -mindepth 2 -type f 2>/dev/null | head -1)
    if [ -n "$nested" ]; then
      yellow "WARN  $skill_name: nested reference files (keep to one level)"
      warnings=$((warnings + 1))
    fi
  fi
done

echo ""
echo "Validated $count skills: $(green "$((count - errors)) passed"), $([ $errors -gt 0 ] && red "$errors failed" || echo "0 failed"), $([ $warnings -gt 0 ] && yellow "$warnings warnings" || echo "0 warnings")"
[ $errors -gt 0 ] && exit 1 || exit 0
