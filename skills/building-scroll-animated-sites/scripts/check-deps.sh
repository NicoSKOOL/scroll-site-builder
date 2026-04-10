#!/usr/bin/env bash
# check-deps.sh — verify system dependencies and env vars for scroll-site-builder.
# Prints a PASS/FAIL summary. Exits non-zero if any HARD dep is missing.
# Never prints the value of any API key — only SET / MISSING.

set -u

hard_fail=0
warn=0

check_cmd() {
  local name=$1 cmd=$2 hint=$3
  if command -v "$cmd" >/dev/null 2>&1; then
    local v
    v=$("$cmd" --version 2>&1 | head -1 || echo "")
    printf "  %-10s PASS  %s\n" "$name" "$v"
  else
    printf "  %-10s FAIL  %s\n" "$name" "$hint"
    hard_fail=$((hard_fail + 1))
  fi
}

check_env() {
  local name=$1 required=$2
  if [ -n "${!name:-}" ]; then
    printf "  %-22s SET\n" "$name"
  else
    if [ "$required" = "hard" ]; then
      printf "  %-22s MISSING (required)\n" "$name"
      hard_fail=$((hard_fail + 1))
    else
      printf "  %-22s MISSING (optional)\n" "$name"
      warn=$((warn + 1))
    fi
  fi
}

echo "=== scroll-site-builder dependency check ==="
echo
echo "Binaries:"
check_cmd "node"     node     "install from https://nodejs.org or via nvm"
check_cmd "npm"      npm      "ships with node"
check_cmd "ffmpeg"   ffmpeg   "brew install ffmpeg | apt install ffmpeg | winget install Gyan.FFmpeg"
check_cmd "wrangler" wrangler "npm install -g wrangler (only needed if you plan to deploy)"

echo
echo "Node version check:"
if command -v node >/dev/null 2>&1; then
  major=$(node -p "process.versions.node.split('.')[0]")
  if [ "$major" -ge 18 ]; then
    echo "  node ${major}.x PASS  (>=18 required)"
  else
    echo "  node ${major}.x FAIL  (need 18+)"
    hard_fail=$((hard_fail + 1))
  fi
fi

echo
echo "Environment variables:"
check_env "GEMINI_API_KEY"       "soft"
check_env "FAL_KEY"              "soft"
check_env "CLOUDFLARE_API_TOKEN" "soft"

echo
echo "Finding a free dev port in 4321-4340:"
free_port=""
for p in $(seq 4321 4340); do
  if ! (echo > /dev/tcp/127.0.0.1/$p) 2>/dev/null; then
    free_port=$p
    break
  fi
done
if [ -n "$free_port" ]; then
  echo "  SSB_PORT=$free_port"
  echo "$free_port" > /tmp/ssb_port
else
  echo "  WARN: no free port in 4321-4340, falling back to 4330"
  echo "4330" > /tmp/ssb_port
  warn=$((warn + 1))
fi

echo
if [ "$hard_fail" -gt 0 ]; then
  echo "RESULT: $hard_fail hard failure(s). Install the missing dependencies and re-run."
  exit 1
fi

if [ "$warn" -gt 0 ]; then
  echo "RESULT: PASS with $warn warning(s). Soft deps are optional but may limit features."
else
  echo "RESULT: PASS. All dependencies satisfied."
fi
exit 0
