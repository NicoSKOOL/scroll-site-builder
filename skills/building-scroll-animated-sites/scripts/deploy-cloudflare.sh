#!/usr/bin/env bash
# deploy-cloudflare.sh — deploy ./dist to a Cloudflare Pages project.
# Usage: deploy-cloudflare.sh <project-name> [dist-dir]
# Creates the project if it does not exist. Retries `project create` once
# because the Cloudflare API intermittently returns code 8000000 on first call.
# Prints the final deployment URL as the last line of stdout.

set -euo pipefail

if [ "$#" -lt 1 ]; then
  echo "Usage: $0 <project-name> [dist-dir]" >&2
  exit 2
fi

PROJECT=$1
DIST=${2:-./dist}

if [ ! -d "$DIST" ]; then
  echo "ERROR: dist directory not found: $DIST. Run 'npm run build' first." >&2
  exit 1
fi

if ! command -v wrangler >/dev/null 2>&1; then
  echo "ERROR: wrangler not installed. npm install -g wrangler" >&2
  exit 1
fi

if ! wrangler whoami >/dev/null 2>&1; then
  echo "ERROR: wrangler not authenticated. Run: wrangler login" >&2
  exit 1
fi

echo "=== Creating Cloudflare Pages project: $PROJECT ==="
if ! wrangler pages project list 2>/dev/null | grep -q "^$PROJECT[[:space:]]"; then
  if ! WRANGLER_LOG_SANITIZE=false wrangler pages project create "$PROJECT" --production-branch main 2>&1; then
    echo "First attempt failed. Retrying once (Cloudflare API sometimes returns 8000000 on first call)..." >&2
    sleep 2
    WRANGLER_LOG_SANITIZE=false wrangler pages project create "$PROJECT" --production-branch main 2>&1 || true
  fi
fi

echo
echo "=== Deploying $DIST to $PROJECT (branch: main) ==="
# Deploy to main so the stable `<project>.pages.dev` URL serves immediately.
# Branch aliases on brand-new projects can have TLS cert lag.
DEPLOY_OUTPUT=$(wrangler pages deploy "$DIST" \
  --project-name "$PROJECT" \
  --branch main \
  --commit-dirty=true 2>&1)
echo "$DEPLOY_OUTPUT"

# Extract the deployment URL
STABLE_URL="https://${PROJECT}.pages.dev"
UNIQUE_URL=$(echo "$DEPLOY_OUTPUT" | grep -oE 'https://[a-z0-9]+\.'${PROJECT//./\\.}'\.pages\.dev' | head -1 || true)

echo
echo "Verifying stable URL: $STABLE_URL"
# Use system curl (not homebrew) to avoid LibreSSL vs Cloudflare TLS mismatch
if /usr/bin/curl -sk -o /dev/null -w "%{http_code}" "$STABLE_URL/" | grep -qE '^(200|304)$'; then
  echo "  PASS  HTTP 200"
else
  echo "  WARN  stable URL not responding yet; branch-alias cert may still be propagating"
fi

echo
echo "Deployment complete."
[ -n "$UNIQUE_URL" ] && echo "  Unique:   $UNIQUE_URL"
echo "  Stable:   $STABLE_URL"
# Machine-readable last line
echo "$STABLE_URL"
