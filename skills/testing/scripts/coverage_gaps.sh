#!/usr/bin/env bash
#
# coverage_gaps.sh - Find source files that lack corresponding test files
#
# Usage: ./coverage_gaps.sh [directory]
#   directory: path to scan (default: current directory)
#
# Detects project structure patterns:
#   - src/ with tests/ or test/ or __tests__/
#   - app/ with tests/ or spec/
#   - lib/ with spec/ or test/
#   - Same-directory test files (*_test.*, *.test.*, *_spec.*, *.spec.*)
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

# Directories to skip
SKIP_PATTERN="\.git|node_modules|vendor|__pycache__|\.venv|venv|dist|build|target|\.bundle|\.terraform|\.next|\.nuxt"

echo "=== Test Coverage Gap Analysis ==="
echo "Scanning: $TARGET_DIR"
echo ""

# Collect all source files (excluding test files and non-source directories)
SOURCE_FILES=$(mktemp)
TEST_FILES=$(mktemp)
trap 'rm -f "$SOURCE_FILES" "$TEST_FILES"' EXIT

# Find source files - exclude test files, config files, and vendored code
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
    -type f \( \
        -name '*.py' -o -name '*.js' -o -name '*.ts' -o -name '*.jsx' -o \
        -name '*.tsx' -o -name '*.go' -o -name '*.rs' -o -name '*.java' -o \
        -name '*.rb' -o -name '*.php' -o -name '*.cs' -o -name '*.swift' -o \
        -name '*.kt' -o -name '*.scala' \
    \) -print 2>/dev/null | grep -v -E "$SKIP_PATTERN" | sort > "$SOURCE_FILES"

# Separate test files from source files
grep -E '(_test\.|\.test\.|_spec\.|\.spec\.|/tests?/|/spec/|/__tests__/)' "$SOURCE_FILES" > "$TEST_FILES" 2>/dev/null || true

# Build a list of tested basenames for quick lookup
TESTED_BASES=$(mktemp)
while IFS= read -r test_file; do
    basename_no_ext=$(basename "$test_file")
    # Strip test suffixes/prefixes to get the original source file name
    # Handle: foo_test.go, foo.test.js, foo_spec.rb, foo.spec.ts, test_foo.py
    basename_no_ext=$(echo "$basename_no_ext" | sed -E '
        s/_test(\.[^.]+)$/\1/
        s/\.test(\.[^.]+)$/\1/
        s/_spec(\.[^.]+)$/\1/
        s/\.spec(\.[^.]+)$/\1/
        s/^test_//
        s/Test(\.[^.]+)$/\1/
    ')
    echo "$basename_no_ext"
done < "$TEST_FILES" | sort -u > "$TESTED_BASES"

# Find source files without tests
MISSING_COUNT=0
TOTAL_SOURCE=0

# Files that are themselves tests or configs - skip these
is_test_file() {
    local f="$1"
    echo "$f" | grep -qE '(_test\.|\.test\.|_spec\.|\.spec\.|/tests?/|/spec/|/__tests__/|/test_|conftest|setup\.py|__init__\.py|manage\.py|wsgi\.py|asgi\.py|config\.|migrations?/)'
}

echo "--- Source Files Without Test Coverage ---"
echo ""

while IFS= read -r src_file; do
    if is_test_file "$src_file"; then
        continue
    fi

    TOTAL_SOURCE=$((TOTAL_SOURCE + 1))
    src_basename=$(basename "$src_file")

    # Check if this file has a corresponding test
    if ! grep -qF "$src_basename" "$TESTED_BASES" 2>/dev/null; then
        # Make the path relative for cleaner output
        rel_path="${src_file#"$TARGET_DIR"/}"
        echo "[NO_TEST] $rel_path"
        MISSING_COUNT=$((MISSING_COUNT + 1))
    fi
done < "$SOURCE_FILES"

echo ""
echo "=== Summary ==="
echo "Source files scanned: $TOTAL_SOURCE"
echo "Files without tests:  $MISSING_COUNT"

if [ "$TOTAL_SOURCE" -gt 0 ]; then
    COVERAGE_PCT=$(( (TOTAL_SOURCE - MISSING_COUNT) * 100 / TOTAL_SOURCE ))
    echo "File-level coverage:  ${COVERAGE_PCT}% ($((TOTAL_SOURCE - MISSING_COUNT))/$TOTAL_SOURCE files have tests)"
fi

if [ "$MISSING_COUNT" -gt 0 ]; then
    echo ""
    echo "Note: This checks for the existence of test files, not the quality or completeness of tests."
    echo "Files in test/, tests/, spec/, or __tests__/ directories are excluded from the missing list."
fi
