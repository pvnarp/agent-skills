#!/usr/bin/env bash
#
# complexity_check.sh - Find functions and files with high complexity
#
# Usage: ./complexity_check.sh [directory]
#   directory: path to scan (default: current directory)
#
# Checks for:
#   - Long functions/methods (50+ lines)
#   - Deeply nested code (4+ indent levels)
#   - Files with many functions (10+)
#   - Long parameter lists (5+ parameters)
#
# Exit codes:
#   0 - scan completed
#   1 - error (e.g., directory not found)

set -euo pipefail

TARGET_DIR="${1:-.}"

if [ ! -d "$TARGET_DIR" ]; then
    echo "Error: directory '$TARGET_DIR' does not exist." >&2
    exit 1
fi

TARGET_DIR="$(cd "$TARGET_DIR" && pwd)"

FILE_PATTERN='.*\.\(py\|js\|ts\|jsx\|tsx\|go\|rs\|java\|rb\|php\|cs\|swift\|kt\|scala\|c\|cpp\|h\|hpp\)'

TMPFILE=$(mktemp)
trap 'rm -f "$TMPFILE"' EXIT

find "$TARGET_DIR" \
    -name .git -prune -o \
    -name node_modules -prune -o \
    -name vendor -prune -o \
    -name __pycache__ -prune -o \
    -name .venv -prune -o \
    -name venv -prune -o \
    -name dist -prune -o \
    -name build -prune -o \
    -name target -prune -o \
    -name .bundle -prune -o \
    -type f -regex "$FILE_PATTERN" -print > "$TMPFILE" 2>/dev/null

echo "=== Complexity Analysis ==="
echo "Scanning: $TARGET_DIR"
echo ""

# --- Category 1: Long functions (50+ lines) ---
echo "--- Long Functions (50+ lines) ---"

while IFS= read -r file; do
    rel_path="${file#"$TARGET_DIR"/}"
    awk -v fname="$rel_path" '
    /^[[:space:]]*(def |func |function |fn |pub fn |pub async fn |async fn |async function |public |private |protected |static ).*[\({]/ {
        if (func_name != "" && (NR - func_start) > 50) {
            printf "[LONG_FUNC] %s:%d - (%d lines) %s\n", fname, func_start, (NR - func_start), func_name
        }
        func_name = $0
        gsub(/^[[:space:]]+/, "", func_name)
        if (length(func_name) > 70) func_name = substr(func_name, 1, 70) "..."
        func_start = NR
    }
    END {
        if (func_name != "" && (NR - func_start) > 50) {
            printf "[LONG_FUNC] %s:%d - (%d lines) %s\n", fname, func_start, (NR - func_start), func_name
        }
    }
    ' "$file" 2>/dev/null
done < "$TMPFILE"

echo ""

# --- Category 2: Deep nesting (4+ indent levels) ---
echo "--- Deeply Nested Code (4+ indent levels) ---"

while IFS= read -r file; do
    rel_path="${file#"$TARGET_DIR"/}"
    # Detect indentation style and find deep nesting
    awk -v fname="$rel_path" '
    {
        # Count leading whitespace
        match($0, /^[[:space:]]+/)
        if (RLENGTH > 0) {
            leading = substr($0, 1, RLENGTH)
            # Count tabs
            tabs = gsub(/\t/, "", leading)
            # Count spaces (assume 2 or 4 space indent)
            spaces = RLENGTH - tabs
            # Estimate indent level
            indent = tabs + int(spaces / 2)
            # Use 4-space as alternate
            indent4 = tabs + int(spaces / 4)

            # Use the smaller estimate to be conservative
            level = (indent4 > 0) ? indent4 : indent

            if (level >= 4 && $0 !~ /^[[:space:]]*[\}\]\)\/\*#]/ && $0 !~ /^[[:space:]]*$/) {
                printf "[DEEP_NEST] %s:%d - indent level ~%d\n", fname, NR, level
            }
        }
    }
    ' "$file" 2>/dev/null
done < "$TMPFILE" | head -50
echo "(showing first 50 results)"

echo ""

# --- Category 3: Files with many functions (10+) ---
echo "--- Files With Many Functions (10+) ---"

while IFS= read -r file; do
    rel_path="${file#"$TARGET_DIR"/}"
    count=$(grep -cE '^[[:space:]]*(def |func |function |fn |pub fn |pub async fn |async fn |async function |public |private |protected |static )[a-zA-Z_]' "$file" 2>/dev/null || echo 0)
    if [ "$count" -ge 10 ]; then
        echo "[MANY_FUNCS] $rel_path - $count functions"
    fi
done < "$TMPFILE" | sort -t'-' -k2 -rn

echo ""

# --- Category 4: Long parameter lists (5+ params) ---
echo "--- Long Parameter Lists (5+ params) ---"

while IFS= read -r file; do
    rel_path="${file#"$TARGET_DIR"/}"
    # Look for function definitions with 5+ commas in the parameter list
    grep -nE '^[[:space:]]*(def |func |function |fn |pub fn |async |public |private |protected |static )' "$file" 2>/dev/null | while IFS= read -r line; do
        lineno=$(echo "$line" | cut -d: -f1)
        content=$(echo "$line" | cut -d: -f2-)
        # Count commas as proxy for parameter count
        comma_count=$(echo "$content" | tr -cd ',' | wc -c | tr -d ' ')
        if [ "$comma_count" -ge 4 ]; then
            param_count=$((comma_count + 1))
            # Truncate for display
            display=$(echo "$content" | sed 's/^[[:space:]]*//' | cut -c1-80)
            echo "[MANY_PARAMS] $rel_path:$lineno - ~$param_count params - $display"
        fi
    done
done < "$TMPFILE"

echo ""
echo "=== Analysis Complete ==="
