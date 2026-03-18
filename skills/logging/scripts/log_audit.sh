#!/usr/bin/env bash
#
# log_audit.sh - Audit logging statements for common issues
#
# Usage: ./log_audit.sh [directory]
#
# Checks for:
#   - Console/print statements that should be structured logs
#   - Log statements without context (no variables or IDs)
#   - Potential secrets in log statements
#   - Inconsistent log levels
#
# Supports: JS/TS, Python, Go, Java

set -euo pipefail

TARGET_DIR="${1:-.}"

if [ ! -d "$TARGET_DIR" ]; then
    echo "Error: Directory '$TARGET_DIR' does not exist." >&2
    exit 1
fi

TARGET_DIR="$(cd "$TARGET_DIR" && pwd)"

# Find source files, excluding common non-source directories
find_source_files() {
    find "$TARGET_DIR" \
        \( -name ".git" -o -name "node_modules" -o -name "vendor" \
           -o -name "dist" -o -name "build" -o -name "__pycache__" \
           -o -name ".venv" -o -name "venv" \) -prune \
        -o -type f \( -name "*.js" -o -name "*.ts" -o -name "*.jsx" -o -name "*.tsx" \
           -o -name "*.py" -o -name "*.go" -o -name "*.java" \) -print
}

echo "============================================"
echo "  Log Audit Report"
echo "  Target: $TARGET_DIR"
echo "============================================"
echo ""

issue_count=0

# --- Issue 1: Console/print statements (should be structured logs) ---
echo "--- Unstructured Log Statements ---"
echo "(console.log, print(), fmt.Print, System.out - should use a structured logger)"
echo ""

TMPFILE_UNSTRUCTURED=$(mktemp)
trap "rm -f $TMPFILE_UNSTRUCTURED" EXIT

find_source_files | while IFS= read -r file; do
    ext="${file##*.}"
    case "$ext" in
        js|ts|jsx|tsx)
            grep -n 'console\.\(log\|warn\|error\|info\|debug\)' "$file" 2>/dev/null | while IFS= read -r match; do
                echo "$file:$match"
            done
            ;;
        py)
            grep -n '^\s*print\s*(' "$file" 2>/dev/null | while IFS= read -r match; do
                echo "$file:$match"
            done
            ;;
        go)
            grep -n 'fmt\.Print\|fmt\.Println\|fmt\.Printf' "$file" 2>/dev/null | while IFS= read -r match; do
                echo "$file:$match"
            done
            ;;
        java)
            grep -n 'System\.out\.\|System\.err\.' "$file" 2>/dev/null | while IFS= read -r match; do
                echo "$file:$match"
            done
            ;;
    esac
done > "$TMPFILE_UNSTRUCTURED"

unstructured_count=$(wc -l < "$TMPFILE_UNSTRUCTURED" | tr -d ' ')
if [ "$unstructured_count" -gt 0 ]; then
    cat "$TMPFILE_UNSTRUCTURED" | head -50
    if [ "$unstructured_count" -gt 50 ]; then
        echo "  ... and $((unstructured_count - 50)) more"
    fi
    issue_count=$((issue_count + unstructured_count))
else
    echo "  None found."
fi
echo ""

# --- Issue 2: Log statements without context ---
echo "--- Log Statements Without Context ---"
echo "(Log calls with only a static string - no variables, IDs, or interpolation)"
echo ""

TMPFILE_NOCONTEXT=$(mktemp)
trap "rm -f $TMPFILE_UNSTRUCTURED $TMPFILE_NOCONTEXT" EXIT

find_source_files | while IFS= read -r file; do
    ext="${file##*.}"
    case "$ext" in
        js|ts|jsx|tsx)
            # logger.info/warn/error/debug with only a string literal, no additional args
            grep -n 'logger\.\(info\|warn\|error\|debug\)\s*(\s*["\x27][^"]*["\x27]\s*)' "$file" 2>/dev/null | \
                grep -v '\$\|+\|,' | while IFS= read -r match; do
                    echo "$file:$match"
                done
            # console.log with only a string literal
            grep -n 'console\.\(log\|warn\|error\|info\)\s*(\s*["\x27][^"\x27]*["\x27]\s*)' "$file" 2>/dev/null | \
                grep -v '\$\|+\|,' | while IFS= read -r match; do
                    echo "$file:$match"
                done
            ;;
        py)
            # logging.info/warning/error/debug with only a string, no % or .format or f-string
            grep -n 'logging\.\(info\|warning\|error\|debug\)\s*(\s*["\x27][^"\x27]*["\x27]\s*)' "$file" 2>/dev/null | \
                grep -v '%\|\.format\|,' | while IFS= read -r match; do
                    echo "$file:$match"
                done
            ;;
        go)
            # log.Print/Println with only a string
            grep -n 'log\.\(Print\|Println\|Printf\)\s*(\s*"[^"]*"\s*)' "$file" 2>/dev/null | \
                grep -v '%\|,' | while IFS= read -r match; do
                    echo "$file:$match"
                done
            ;;
        java)
            # logger.info/warn/error with only a string
            grep -n 'logger\.\(info\|warn\|error\|debug\)\s*(\s*"[^"]*"\s*)' "$file" 2>/dev/null | \
                grep -v '\{\}\|+\|,' | while IFS= read -r match; do
                    echo "$file:$match"
                done
            ;;
    esac
done > "$TMPFILE_NOCONTEXT"

nocontext_count=$(wc -l < "$TMPFILE_NOCONTEXT" | tr -d ' ')
if [ "$nocontext_count" -gt 0 ]; then
    cat "$TMPFILE_NOCONTEXT" | head -50
    if [ "$nocontext_count" -gt 50 ]; then
        echo "  ... and $((nocontext_count - 50)) more"
    fi
    issue_count=$((issue_count + nocontext_count))
else
    echo "  None found."
fi
echo ""

# --- Issue 3: Potential secrets in log statements ---
echo "--- Potential Secrets in Log Statements ---"
echo "(Log lines containing password, token, secret, api_key near variable interpolation)"
echo ""

TMPFILE_SECRETS=$(mktemp)
trap "rm -f $TMPFILE_UNSTRUCTURED $TMPFILE_NOCONTEXT $TMPFILE_SECRETS" EXIT

SECRET_PATTERNS="password\|token\|secret\|api_key\|apikey\|api\.key\|auth_key\|private_key\|access_key\|credential"

find_source_files | while IFS= read -r file; do
    # Find log/print lines that contain secret-like words AND variable interpolation
    grep -n -i "$SECRET_PATTERNS" "$file" 2>/dev/null | \
        grep -i '\(console\.\|logger\.\|logging\.\|log\.\|print\s*(\|fmt\.Print\|System\.out\)' | \
        while IFS= read -r match; do
            echo "$file:$match"
        done
done > "$TMPFILE_SECRETS"

secrets_count=$(wc -l < "$TMPFILE_SECRETS" | tr -d ' ')
if [ "$secrets_count" -gt 0 ]; then
    cat "$TMPFILE_SECRETS" | head -50
    if [ "$secrets_count" -gt 50 ]; then
        echo "  ... and $((secrets_count - 50)) more"
    fi
    issue_count=$((issue_count + secrets_count))
else
    echo "  None found."
fi
echo ""

# --- Issue 4: Inconsistent log levels ---
echo "--- Log Level Usage Summary ---"
echo "(Review for consistency - error-level events should be actionable)"
echo ""

# Count files using each log level across all languages
echo "  Files using each log level:"
echo ""

error_count=$(find_source_files | xargs grep -li '\(\.error\s*(\|logging\.error\|log\.Error\|log\.Fatal\|console\.error\)' 2>/dev/null | wc -l | tr -d ' ')
warn_count=$(find_source_files | xargs grep -li '\(\.warn\s*(\|\.warning\s*(\|logging\.warning\|log\.Warn\|console\.warn\)' 2>/dev/null | wc -l | tr -d ' ')
info_count=$(find_source_files | xargs grep -li '\(\.info\s*(\|logging\.info\|log\.Info\|console\.info\)' 2>/dev/null | wc -l | tr -d ' ')
debug_count=$(find_source_files | xargs grep -li '\(\.debug\s*(\|logging\.debug\|log\.Debug\|console\.debug\)' 2>/dev/null | wc -l | tr -d ' ')

printf "  %-12s %s files\n" "ERROR:" "$error_count"
printf "  %-12s %s files\n" "WARN:" "$warn_count"
printf "  %-12s %s files\n" "INFO:" "$info_count"
printf "  %-12s %s files\n" "DEBUG:" "$debug_count"

echo ""

# --- Summary ---
echo "============================================"
echo "  Summary"
echo "  Unstructured logs:    $unstructured_count"
echo "  Missing context:      $nocontext_count"
echo "  Potential secrets:    $secrets_count"
echo "  Total issues:         $issue_count"
echo "============================================"
