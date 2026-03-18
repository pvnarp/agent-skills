#!/usr/bin/env bash
#
# dep_age.sh - Detect project type and list dependencies with versions
#
# Usage: ./dep_age.sh [directory]
#
# Detects:
#   - Node.js (package.json) - uses npm outdated if available
#   - Python (requirements.txt, pyproject.toml)
#   - Go (go.mod)
#   - Rust (Cargo.toml)
#
# Shows current versions and flags outdated dependencies where possible.

set -euo pipefail

TARGET_DIR="${1:-.}"

if [ ! -d "$TARGET_DIR" ]; then
    echo "Error: Directory '$TARGET_DIR' does not exist." >&2
    exit 1
fi

# Resolve to absolute path
TARGET_DIR="$(cd "$TARGET_DIR" && pwd)"

echo "============================================"
echo "  Dependency Age Report"
echo "  Target: $TARGET_DIR"
echo "============================================"
echo ""

found_any=false

# --- Node.js ---
if [ -f "$TARGET_DIR/package.json" ]; then
    found_any=true
    echo "--- Node.js (package.json) ---"
    echo ""

    # Show dependencies from package.json
    if command -v node >/dev/null 2>&1; then
        node -e "
            const pkg = require('$TARGET_DIR/package.json');
            const deps = Object.entries(pkg.dependencies || {});
            const devDeps = Object.entries(pkg.devDependencies || {});
            if (deps.length > 0) {
                console.log('  Dependencies:');
                deps.forEach(([name, version]) => {
                    console.log('    ' + name.padEnd(40) + version);
                });
            }
            if (devDeps.length > 0) {
                console.log('  Dev Dependencies:');
                devDeps.forEach(([name, version]) => {
                    console.log('    ' + name.padEnd(40) + version);
                });
            }
            console.log('  Total: ' + deps.length + ' deps, ' + devDeps.length + ' devDeps');
        " 2>/dev/null || echo "  (Could not parse package.json with node)"
    else
        # Fallback: just show raw deps with grep
        echo "  Dependencies (from package.json):"
        grep -E '^\s+"[^"]+"\s*:\s*"' "$TARGET_DIR/package.json" | head -50 || true
    fi

    echo ""

    # Try npm outdated for current vs latest
    if command -v npm >/dev/null 2>&1 && [ -f "$TARGET_DIR/node_modules/.package-lock.json" ] || [ -f "$TARGET_DIR/package-lock.json" ]; then
        echo "  Outdated packages (npm outdated):"
        echo ""
        (cd "$TARGET_DIR" && npm outdated 2>/dev/null) || echo "  (npm outdated returned no results or failed)"
        echo ""
    else
        echo "  (npm not available or no lock file - skipping outdated check)"
        echo ""
    fi
fi

# --- Python ---
if [ -f "$TARGET_DIR/requirements.txt" ]; then
    found_any=true
    echo "--- Python (requirements.txt) ---"
    echo ""
    echo "  Pinned dependencies:"

    while IFS= read -r line; do
        # Skip comments and blank lines
        line=$(echo "$line" | sed 's/#.*//' | tr -d '[:space:]')
        [ -z "$line" ] && continue
        printf "    %s\n" "$line"
    done < "$TARGET_DIR/requirements.txt"

    # Count unpinned
    unpinned=$(grep -v '^\s*#' "$TARGET_DIR/requirements.txt" | grep -v '^\s*$' | grep -cv '==' 2>/dev/null || echo "0")
    total=$(grep -v '^\s*#' "$TARGET_DIR/requirements.txt" | grep -cv '^\s*$' 2>/dev/null || echo "0")
    echo ""
    echo "  Total: $total dependencies ($unpinned without exact version pins)"

    if command -v pip >/dev/null 2>&1; then
        echo ""
        echo "  Outdated packages (pip list --outdated):"
        pip list --outdated --format=columns 2>/dev/null || echo "  (pip outdated check failed or not in venv)"
    fi
    echo ""
fi

if [ -f "$TARGET_DIR/pyproject.toml" ]; then
    found_any=true
    echo "--- Python (pyproject.toml) ---"
    echo ""
    echo "  Dependencies found in pyproject.toml:"

    # Extract dependencies section
    in_deps=false
    while IFS= read -r line; do
        if echo "$line" | grep -q '^\[project\]' 2>/dev/null || echo "$line" | grep -q '^\[tool.poetry.dependencies\]' 2>/dev/null; then
            in_deps=true
            continue
        fi
        if echo "$line" | grep -q '^\[' 2>/dev/null && [ "$in_deps" = true ]; then
            in_deps=false
            continue
        fi
        if [ "$in_deps" = true ]; then
            trimmed=$(echo "$line" | sed 's/^[[:space:]]*//')
            if [ -n "$trimmed" ] && ! echo "$trimmed" | grep -q '^#'; then
                echo "    $trimmed"
            fi
        fi
    done < "$TARGET_DIR/pyproject.toml"

    # Also look for dependencies in the array format
    grep -A 100 '^dependencies\s*=' "$TARGET_DIR/pyproject.toml" 2>/dev/null | \
        grep -E '^\s*"' | sed 's/^/    /' || true
    echo ""
fi

# --- Go ---
if [ -f "$TARGET_DIR/go.mod" ]; then
    found_any=true
    echo "--- Go (go.mod) ---"
    echo ""

    go_version=$(grep '^go ' "$TARGET_DIR/go.mod" | awk '{print $2}')
    echo "  Go version: ${go_version:-unknown}"
    echo ""
    echo "  Dependencies:"

    in_require=false
    while IFS= read -r line; do
        if echo "$line" | grep -q '^require (' 2>/dev/null; then
            in_require=true
            continue
        fi
        if echo "$line" | grep -q '^)' 2>/dev/null && [ "$in_require" = true ]; then
            in_require=false
            continue
        fi
        if [ "$in_require" = true ]; then
            trimmed=$(echo "$line" | sed 's/^[[:space:]]*//' | sed 's/[[:space:]]*\/\/.*//')
            if [ -n "$trimmed" ]; then
                module=$(echo "$trimmed" | awk '{print $1}')
                version=$(echo "$trimmed" | awk '{print $2}')
                printf "    %-50s %s\n" "$module" "$version"
            fi
        fi
        # Single-line require
        if echo "$line" | grep -q '^require [^(]' 2>/dev/null; then
            module=$(echo "$line" | awk '{print $2}')
            version=$(echo "$line" | awk '{print $3}')
            printf "    %-50s %s\n" "$module" "$version"
        fi
    done < "$TARGET_DIR/go.mod"

    dep_count=$(grep -c '^\s\+[a-z]' "$TARGET_DIR/go.mod" 2>/dev/null || echo "0")
    echo ""
    echo "  Total: ~$dep_count dependencies"

    if command -v go >/dev/null 2>&1; then
        echo ""
        echo "  Checking for updates (go list -m -u)..."
        (cd "$TARGET_DIR" && go list -m -u all 2>/dev/null | grep '\[' | head -20) || echo "  (go update check failed)"
        echo ""
    fi
    echo ""
fi

# --- Rust ---
if [ -f "$TARGET_DIR/Cargo.toml" ]; then
    found_any=true
    echo "--- Rust (Cargo.toml) ---"
    echo ""

    rust_edition=$(grep '^edition' "$TARGET_DIR/Cargo.toml" | head -1 | sed 's/.*"\(.*\)".*/\1/')
    [ -n "$rust_edition" ] && echo "  Rust edition: $rust_edition"
    echo ""
    echo "  Dependencies:"

    in_deps=false
    section=""
    while IFS= read -r line; do
        if echo "$line" | grep -qE '^\[(.*dependencies.*)\]' 2>/dev/null; then
            section=$(echo "$line" | sed 's/\[//;s/\]//')
            in_deps=true
            echo ""
            echo "  [$section]"
            continue
        fi
        if echo "$line" | grep -q '^\[' 2>/dev/null; then
            in_deps=false
            continue
        fi
        if [ "$in_deps" = true ]; then
            trimmed=$(echo "$line" | sed 's/^[[:space:]]*//')
            if [ -n "$trimmed" ] && ! echo "$trimmed" | grep -q '^#'; then
                # Extract name and version
                name=$(echo "$trimmed" | cut -d'=' -f1 | tr -d ' ')
                version=$(echo "$trimmed" | sed 's/.*"\(.*\)".*/\1/' 2>/dev/null || echo "$trimmed")
                if [ -n "$name" ]; then
                    printf "    %-40s %s\n" "$name" "$version"
                fi
            fi
        fi
    done < "$TARGET_DIR/Cargo.toml"

    if command -v cargo >/dev/null 2>&1; then
        echo ""
        echo "  Checking for outdated crates..."
        (cd "$TARGET_DIR" && cargo outdated 2>/dev/null | head -30) || echo "  (cargo outdated not available - install with: cargo install cargo-outdated)"
    fi
    echo ""
fi

if [ "$found_any" = false ]; then
    echo "  No recognized dependency files found in $TARGET_DIR"
    echo ""
    echo "  Looked for:"
    echo "    - package.json  (Node.js)"
    echo "    - requirements.txt / pyproject.toml  (Python)"
    echo "    - go.mod  (Go)"
    echo "    - Cargo.toml  (Rust)"
    echo ""
fi

echo "============================================"
echo "  Scan complete."
echo "============================================"
