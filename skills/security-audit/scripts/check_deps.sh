#!/usr/bin/env bash
#
# check_deps.sh - Detect project type and run the appropriate dependency audit
#
# Usage: ./check_deps.sh [directory]
#   directory: path to the project root (default: current directory)
#
# Supported project types:
#   - Node.js (package.json) - runs npm audit or yarn audit
#   - Python (requirements.txt / Pipfile / pyproject.toml) - runs pip-audit
#   - Rust (Cargo.toml) - runs cargo audit
#   - Go (go.mod) - runs govulncheck
#   - Ruby (Gemfile) - runs bundle audit
#   - PHP (composer.json) - runs composer audit
#
# Exit codes:
#   0 - audit completed successfully
#   1 - error (directory not found, no project detected)

set -euo pipefail

TARGET_DIR="${1:-.}"

if [ ! -d "$TARGET_DIR" ]; then
    echo "Error: directory '$TARGET_DIR' does not exist." >&2
    exit 1
fi

# Resolve to absolute path
TARGET_DIR="$(cd "$TARGET_DIR" && pwd)"

DETECTED=0

echo "=== Dependency Audit ==="
echo "Scanning: $TARGET_DIR"
echo ""

# Node.js
if [ -f "$TARGET_DIR/package.json" ]; then
    DETECTED=1
    echo "--- Node.js project detected (package.json) ---"
    if [ -f "$TARGET_DIR/yarn.lock" ] && command -v yarn &>/dev/null; then
        echo "Running: yarn audit"
        echo ""
        (cd "$TARGET_DIR" && yarn audit 2>&1) || true
    elif command -v npm &>/dev/null; then
        echo "Running: npm audit"
        echo ""
        (cd "$TARGET_DIR" && npm audit 2>&1) || true
    else
        echo "WARNING: Neither npm nor yarn is installed. Cannot audit Node.js dependencies."
    fi
    echo ""
fi

# Python
if [ -f "$TARGET_DIR/requirements.txt" ] || [ -f "$TARGET_DIR/Pipfile" ] || [ -f "$TARGET_DIR/pyproject.toml" ]; then
    DETECTED=1
    echo "--- Python project detected ---"
    if command -v pip-audit &>/dev/null; then
        if [ -f "$TARGET_DIR/requirements.txt" ]; then
            echo "Running: pip-audit -r requirements.txt"
            echo ""
            (cd "$TARGET_DIR" && pip-audit -r requirements.txt 2>&1) || true
        elif [ -f "$TARGET_DIR/pyproject.toml" ]; then
            echo "Running: pip-audit"
            echo ""
            (cd "$TARGET_DIR" && pip-audit 2>&1) || true
        elif [ -f "$TARGET_DIR/Pipfile" ]; then
            echo "Running: pip-audit"
            echo ""
            (cd "$TARGET_DIR" && pip-audit 2>&1) || true
        fi
    else
        echo "WARNING: pip-audit is not installed. Install with: pip install pip-audit"
    fi
    echo ""
fi

# Rust
if [ -f "$TARGET_DIR/Cargo.toml" ]; then
    DETECTED=1
    echo "--- Rust project detected (Cargo.toml) ---"
    if command -v cargo-audit &>/dev/null || command -v cargo &>/dev/null; then
        echo "Running: cargo audit"
        echo ""
        (cd "$TARGET_DIR" && cargo audit 2>&1) || true
    else
        echo "WARNING: cargo-audit is not installed. Install with: cargo install cargo-audit"
    fi
    echo ""
fi

# Go
if [ -f "$TARGET_DIR/go.mod" ]; then
    DETECTED=1
    echo "--- Go project detected (go.mod) ---"
    if command -v govulncheck &>/dev/null; then
        echo "Running: govulncheck ./..."
        echo ""
        (cd "$TARGET_DIR" && govulncheck ./... 2>&1) || true
    else
        echo "WARNING: govulncheck is not installed. Install with: go install golang.org/x/vuln/cmd/govulncheck@latest"
    fi
    echo ""
fi

# Ruby
if [ -f "$TARGET_DIR/Gemfile" ]; then
    DETECTED=1
    echo "--- Ruby project detected (Gemfile) ---"
    if command -v bundle-audit &>/dev/null || command -v bundler-audit &>/dev/null; then
        echo "Running: bundle-audit check"
        echo ""
        (cd "$TARGET_DIR" && bundle-audit check --update 2>&1) || true
    elif command -v bundle &>/dev/null; then
        echo "Running: bundle audit"
        echo ""
        (cd "$TARGET_DIR" && bundle audit 2>&1) || true
    else
        echo "WARNING: bundle-audit is not installed. Install with: gem install bundler-audit"
    fi
    echo ""
fi

# PHP
if [ -f "$TARGET_DIR/composer.json" ]; then
    DETECTED=1
    echo "--- PHP project detected (composer.json) ---"
    if command -v composer &>/dev/null; then
        echo "Running: composer audit"
        echo ""
        (cd "$TARGET_DIR" && composer audit 2>&1) || true
    else
        echo "WARNING: composer is not installed. Cannot audit PHP dependencies."
    fi
    echo ""
fi

if [ "$DETECTED" -eq 0 ]; then
    echo "No supported project type detected in $TARGET_DIR."
    echo "Looked for: package.json, requirements.txt, Pipfile, pyproject.toml, Cargo.toml, go.mod, Gemfile, composer.json"
    exit 1
fi

echo "=== Audit Complete ==="
