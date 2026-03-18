#!/usr/bin/env bash
#
# find_hot_spots.sh - Find potential performance hot spots in a codebase
#
# Usage: ./find_hot_spots.sh [directory]
#   directory: path to scan (default: current directory)
#
# Checks for:
#   - Functions/methods over 100 lines
#   - Deeply nested loops (3+ levels of for/while)
#   - TODO/FIXME comments mentioning perf, slow, or optimize
#   - Excessively large source files (over 500 lines)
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

# File extensions to scan
FILE_PATTERN='.*\.\(py\|js\|ts\|jsx\|tsx\|go\|rs\|java\|rb\|php\|cs\|swift\|kt\|scala\|c\|cpp\|h\|hpp\)'

# Directories to skip
PRUNE_DIRS="-name .git -o -name node_modules -o -name vendor -o -name __pycache__ -o -name .venv -o -name venv -o -name dist -o -name build -o -name target -o -name .bundle"

echo "=== Performance Hot Spot Analysis ==="
echo "Scanning: $TARGET_DIR"
echo ""

# Collect source files
TMPFILE=$(mktemp)
trap 'rm -f "$TMPFILE"' EXIT
find "$TARGET_DIR" \( $PRUNE_DIRS \) -prune -o -type f -regex "$FILE_PATTERN" -print > "$TMPFILE" 2>/dev/null

# --- Category 1: Long functions (100+ lines) ---
echo "--- Long Functions (100+ lines) ---"
LONG_FUNC_COUNT=0

while IFS= read -r file; do
    # Match common function definition patterns and track line counts
    # This is a heuristic - looks for function/def/fn keywords and counts
    # lines until the next function or end of file
    awk '
    /^[[:space:]]*(def |func |function |fn |public |private |protected |static |async ).*[\({]/ ||
    /^[[:space:]]*(pub )?fn / ||
    /^[[:space:]]*def [a-zA-Z_]/ {
        if (func_name != "" && (NR - func_start) > 100) {
            printf "[LONG_FUNCTION] %s:%d - %s (%d lines)\n", FILENAME, func_start, func_name, (NR - func_start)
            count++
        }
        func_name = $0
        gsub(/^[[:space:]]+/, "", func_name)
        # Truncate for display
        if (length(func_name) > 80) func_name = substr(func_name, 1, 80) "..."
        func_start = NR
    }
    END {
        if (func_name != "" && (NR - func_start) > 100) {
            printf "[LONG_FUNCTION] %s:%d - %s (%d lines)\n", FILENAME, func_start, func_name, (NR - func_start)
            count++
        }
    }
    ' "$file" 2>/dev/null
done < "$TMPFILE" | while IFS= read -r line; do
    echo "$line"
    LONG_FUNC_COUNT=$((LONG_FUNC_COUNT + 1))
done

echo ""

# --- Category 2: Deeply nested loops (3+ levels) ---
echo "--- Deeply Nested Loops (3+ levels) ---"

while IFS= read -r file; do
    awk '
    {
        # Count nesting by tracking for/while/loop keywords
        line = $0
        # Strip strings and comments for more accurate detection
        gsub(/"[^"]*"/, "", line)
        gsub(/'\''[^'\'']*'\''/, "", line)

        if (line ~ /^[[:space:]]*(for|while|loop)[[:space:]]*[\(({]/ ||
            line ~ /\.forEach\(/ ||
            line ~ /\.map\(/ ||
            line ~ /\.each/) {
            depth++
            if (depth >= 3) {
                printf "[NESTED_LOOP] %s:%d - nesting depth %d\n", FILENAME, NR, depth
            }
        }

        # Track closing braces to reduce depth (rough heuristic)
        if (line ~ /^[[:space:]]*\}/ && depth > 0) {
            depth--
        }
    }
    ' "$file" 2>/dev/null
done < "$TMPFILE"

echo ""

# --- Category 3: Perf-related TODOs ---
echo "--- Performance-related TODOs/FIXMEs ---"

while IFS= read -r file; do
    grep -n -i -E "(TODO|FIXME|HACK|XXX).*(perf|slow|optimi[zs]e|speed|fast|latenc|bottleneck)" "$file" 2>/dev/null | while IFS= read -r match; do
        echo "[PERF_TODO] $file:$match"
    done
done < "$TMPFILE"

echo ""

# --- Category 4: Large files (500+ lines) ---
echo "--- Large Files (500+ lines) ---"

while IFS= read -r file; do
    line_count=$(wc -l < "$file" 2>/dev/null | tr -d ' ')
    if [ "$line_count" -gt 500 ]; then
        echo "[LARGE_FILE] $file ($line_count lines)"
    fi
done < "$TMPFILE" | sort -t'(' -k2 -rn

echo ""
echo "=== Scan Complete ==="
