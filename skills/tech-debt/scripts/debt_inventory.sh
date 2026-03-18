#!/usr/bin/env bash
#
# debt_inventory.sh - Scan codebase for technical debt indicators
#
# Usage: ./debt_inventory.sh [directory]
#
# Scans for:
#   - TODO, FIXME, HACK, WORKAROUND, XXX, TEMP comments
#   - Files over 500 lines
#   - Unusually large functions/classes
#
# Groups results by file, shows count per category, and totals.

set -euo pipefail

TARGET_DIR="${1:-.}"

if [ ! -d "$TARGET_DIR" ]; then
    echo "Error: Directory '$TARGET_DIR' does not exist." >&2
    exit 1
fi

# Find source files, excluding specified directories
find_source_files() {
    find "$TARGET_DIR" \
        \( -name ".git" -o -name "node_modules" -o -name "vendor" \
           -o -name "dist" -o -name "build" -o -name "__pycache__" \
           -o -name ".venv" -o -name "venv" \) -prune \
        -o -type f \( -name "*.js" -o -name "*.ts" -o -name "*.jsx" -o -name "*.tsx" \
           -o -name "*.py" -o -name "*.go" -o -name "*.java" -o -name "*.rs" \
           -o -name "*.rb" -o -name "*.php" -o -name "*.c" -o -name "*.cpp" \
           -o -name "*.h" -o -name "*.hpp" -o -name "*.cs" -o -name "*.swift" \
           -o -name "*.kt" -o -name "*.scala" -o -name "*.sh" -o -name "*.bash" \
           -o -name "*.zsh" -o -name "*.lua" -o -name "*.ex" -o -name "*.exs" \
           -o -name "*.erl" -o -name "*.hs" -o -name "*.ml" -o -name "*.vue" \
           -o -name "*.svelte" \) -print
}

echo "============================================"
echo "  Technical Debt Inventory"
echo "  Target: $(cd "$TARGET_DIR" && pwd)"
echo "============================================"
echo ""

# --- Section 1: Debt marker comments ---
MARKERS="TODO FIXME HACK WORKAROUND XXX TEMP"

echo "--- Debt Marker Comments ---"
echo ""

# Collect all markers and group by file
TMPFILE=$(mktemp)
trap "rm -f $TMPFILE" EXIT

for marker in $MARKERS; do
    find_source_files | while IFS= read -r file; do
        count=$(grep -c -i "\b${marker}\b" "$file" 2>/dev/null || true)
        if [ "$count" -gt 0 ]; then
            echo "${file}|${marker}|${count}"
        fi
    done
done | sort -t'|' -k1,1 > "$TMPFILE"

if [ -s "$TMPFILE" ]; then
    current_file=""
    while IFS='|' read -r file marker count; do
        if [ "$file" != "$current_file" ]; then
            if [ -n "$current_file" ]; then
                echo ""
            fi
            echo "  $file"
            current_file="$file"
        fi
        printf "    %-12s %d\n" "$marker:" "$count"
    done < "$TMPFILE"
    echo ""
fi

# Print category totals
echo "--- Summary by Category ---"
echo ""
GRAND_TOTAL=0
for marker in $MARKERS; do
    total=0
    while IFS='|' read -r file m count; do
        if [ "$m" = "$marker" ]; then
            total=$((total + count))
        fi
    done < "$TMPFILE"
    GRAND_TOTAL=$((GRAND_TOTAL + total))
    printf "  %-12s %d\n" "$marker:" "$total"
done
echo "  ---"
printf "  %-12s %d\n" "TOTAL:" "$GRAND_TOTAL"
echo ""

# --- Section 2: Large files (over 500 lines) ---
echo "--- Files Over 500 Lines ---"
echo ""

find_source_files | while IFS= read -r file; do
    lines=$(wc -l < "$file" 2>/dev/null | tr -d ' ')
    if [ "$lines" -gt 500 ]; then
        printf "  %-60s %s lines\n" "$file" "$lines"
    fi
done | sort -t' ' -k2 -rn

echo ""

# --- Section 3: Large functions/classes ---
echo "--- Large Functions and Classes (>50 lines) ---"
echo ""

find_source_files | while IFS= read -r file; do
    ext="${file##*.}"
    case "$ext" in
        py)
            grep -n '^\s*\(def \|class \)' "$file" 2>/dev/null | while IFS=: read -r lineno match; do
                name=$(echo "$match" | sed 's/^[[:space:]]*//' | cut -d'(' -f1 | cut -d':' -f1)
                echo "${file}:${lineno}:${name}"
            done
            ;;
        js|ts|jsx|tsx|java|go|rs|c|cpp|cs|kt|scala|swift)
            grep -n -E '^\s*(function |async function |const \w+ = |def |fn |func |class |public |private |protected |static )' "$file" 2>/dev/null | while IFS=: read -r lineno match; do
                name=$(echo "$match" | sed 's/^[[:space:]]*//' | cut -d'{' -f1 | cut -d'(' -f1 | head -c 80)
                echo "${file}:${lineno}:${name}"
            done
            ;;
    esac
done | while IFS=: read -r file lineno name; do
    if [ -n "$file" ] && [ -n "$lineno" ]; then
        total_lines=$(wc -l < "$file" 2>/dev/null | tr -d ' ')
        # Estimate function length: distance to next function or end of file
        next_func=$(tail -n +"$((lineno + 1))" "$file" 2>/dev/null | grep -n -E '^\s*(def |class |function |async function |fn |func |public |private |protected )' 2>/dev/null | head -1 | cut -d: -f1)
        if [ -n "$next_func" ]; then
            func_length=$next_func
        else
            func_length=$((total_lines - lineno))
        fi
        if [ "$func_length" -gt 50 ]; then
            printf "  %-60s ~%d lines  (line %s)\n" "$name" "$func_length" "$lineno"
        fi
    fi
done

echo ""
echo "============================================"
echo "  Scan complete."
echo "============================================"
