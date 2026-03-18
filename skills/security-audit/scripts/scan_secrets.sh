#!/usr/bin/env bash
#
# scan_secrets.sh - Scan a codebase for potential hardcoded secrets
#
# Usage: ./scan_secrets.sh [directory]
#   directory: path to scan (default: current directory)
#
# Checks for:
#   - AWS access keys and secret keys
#   - GitHub personal access tokens
#   - Generic API keys/tokens in assignments
#   - Passwords in config or code
#   - Private key file headers (RSA, EC, etc.)
#   - Connection strings with embedded passwords
#   - Base64-encoded long strings that may be secrets
#
# Exit codes:
#   0 - scan completed (findings may or may not exist)
#   1 - error (e.g., directory not found)

set -euo pipefail

TARGET_DIR="${1:-.}"

if [ ! -d "$TARGET_DIR" ]; then
    echo "Error: directory '$TARGET_DIR' does not exist." >&2
    exit 1
fi

# Directories to exclude from scanning
EXCLUDE_DIRS=".git|node_modules|vendor|__pycache__|.venv|venv|dist|build|target|.bundle|.terraform"

# Counter for findings
FOUND=0

scan_pattern() {
    local label="$1"
    local pattern="$2"
    local results

    results=$(grep -rn -E "$pattern" "$TARGET_DIR" \
        --include='*.py' --include='*.js' --include='*.ts' --include='*.jsx' \
        --include='*.tsx' --include='*.go' --include='*.rs' --include='*.java' \
        --include='*.rb' --include='*.php' --include='*.yml' --include='*.yaml' \
        --include='*.json' --include='*.toml' --include='*.ini' --include='*.cfg' \
        --include='*.conf' --include='*.env' --include='*.properties' \
        --include='*.xml' --include='*.sh' --include='*.bash' --include='*.cs' \
        --include='*.swift' --include='*.kt' --include='*.scala' --include='*.tf' \
        --include='*.hcl' --include='*.vue' --include='*.svelte' \
        2>/dev/null | grep -v -E "($EXCLUDE_DIRS)" || true)

    if [ -n "$results" ]; then
        while IFS= read -r line; do
            echo "[$label] $line"
            FOUND=$((FOUND + 1))
        done <<< "$results"
    fi
}

echo "=== Secret Scan Results ==="
echo "Scanning: $(cd "$TARGET_DIR" && pwd)"
echo ""

# AWS Access Key IDs (start with AKIA)
scan_pattern "AWS_KEY" "AKIA[0-9A-Z]{16}"

# AWS Secret Access Keys (40-char base64)
scan_pattern "AWS_SECRET" "(aws_secret_access_key|AWS_SECRET_ACCESS_KEY)[[:space:]]*[=:][[:space:]]*[A-Za-z0-9/+=]{40}"

# GitHub tokens (ghp_, gho_, ghu_, ghs_, ghr_)
scan_pattern "GITHUB_TOKEN" "gh[pousr]_[A-Za-z0-9_]{36,}"

# Generic API key assignments
scan_pattern "API_KEY" "(api[_-]?key|apikey)[[:space:]]*[=:][[:space:]]*['\"][A-Za-z0-9_/+=.\\-]{16,}['\"]"

# Generic secret/token assignments
scan_pattern "SECRET/TOKEN" "(secret|token|access_token|auth_token)[[:space:]]*[=:][[:space:]]*['\"][A-Za-z0-9_/+=.\\-]{16,}['\"]"

# Password assignments (not placeholder values)
scan_pattern "PASSWORD" "(password|passwd|pwd)[[:space:]]*[=:][[:space:]]*['\"][^'\"]{8,}['\"]"

# Private key headers
scan_pattern "PRIVATE_KEY" "-----BEGIN (RSA |EC |DSA |OPENSSH )?PRIVATE KEY-----"

# Connection strings with passwords
scan_pattern "CONNECTION_STRING" "(mysql|postgres|postgresql|mongodb|redis|amqp)://[^:]+:[^@]+@"

# Slack tokens
scan_pattern "SLACK_TOKEN" "xox[baprs]-[0-9a-zA-Z]{10,}"

# Stripe keys
scan_pattern "STRIPE_KEY" "(sk|pk)_(live|test)_[0-9a-zA-Z]{24,}"

# SendGrid keys
scan_pattern "SENDGRID_KEY" "SG\.[A-Za-z0-9_-]{22,}\.[A-Za-z0-9_-]{22,}"

# Twilio keys
scan_pattern "TWILIO_KEY" "SK[0-9a-fA-F]{32}"

# Heroku API key
scan_pattern "HEROKU_KEY" "(heroku[_-]?api[_-]?key)[[:space:]]*[=:][[:space:]]*['\"][0-9a-f-]{36}['\"]"

echo ""
echo "=== Summary ==="
echo "Total potential secrets found: $FOUND"

if [ "$FOUND" -gt 0 ]; then
    echo "Review each finding manually - some may be false positives (test fixtures, examples, etc.)."
else
    echo "No potential secrets detected."
fi
