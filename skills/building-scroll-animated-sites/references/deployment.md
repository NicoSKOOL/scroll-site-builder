# Deployment — Cloudflare Pages via wrangler

Opt-in. Only runs if the user answered yes in Q8 of the slash command.

## Prerequisites

- `wrangler` installed (`npm install -g wrangler`, version 4+)
- `wrangler whoami` succeeds — either via `wrangler login` (OAuth) or `CLOUDFLARE_API_TOKEN` env var with Pages write permission

## Script

```bash
bash "$PLUGIN/skills/building-scroll-animated-sites/scripts/deploy-cloudflare.sh" "<project-slug>-staging"
```

The script:

1. Checks `wrangler whoami`. Stops if not authed.
2. If the Pages project does not exist, runs `wrangler pages project create <name> --production-branch main`. Retries once on API error 8000000 (see Gotchas).
3. Deploys `./dist` to the `main` branch via `wrangler pages deploy ./dist --project-name <name> --branch main --commit-dirty=true`.
4. Prints the stable `https://<name>.pages.dev` URL on the last line of stdout.

## Why `main` branch (not `staging`)

We deploy to the project's **production branch** (`main`) and rely on the project name itself to signal "staging". Reasons:

- The stable `<project>.pages.dev` subdomain only serves the production branch. Non-prod branches get aliases like `<hash>.<project>.pages.dev` and `<branch>.<project>.pages.dev`.
- On a **brand-new** Pages project, the TLS certificates for branch-alias subdomains take several minutes to propagate. The production cert is ready immediately.
- Deploying to `main` means the stable URL is live right after the deploy command finishes, which is what the user expects when the skill reports "done".

If you want a real "staging vs production" split, create two separate Pages projects (`<brand>-staging` and `<brand>-prod`) and deploy to `main` in each.

## Gotchas we've hit

### 1. `wrangler pages project create` intermittent error 8000000

Cloudflare's Pages project-create endpoint sometimes returns:

```
A request to the Cloudflare API (/accounts/.../pages/projects) failed.
An unknown error occurred. [code: 8000000]
```

A retry after 1–2 seconds almost always succeeds. The `deploy-cloudflare.sh` script already handles this with `|| true` + retry.

### 2. Branch-alias TLS handshake failures

On newly-created Pages projects, requests to `<hash>.<project>.pages.dev` or `<branch>.<project>.pages.dev` may fail with:

```
LibreSSL/3.3.6: error:1404B410:SSL routines:ST_CONNECT:sslv3 alert handshake failure
```

The issue is cert propagation for the branch aliases. The production subdomain (`<project>.pages.dev`) is fine immediately. Deploy to `main`, verify via the production URL.

### 3. Homebrew curl vs Cloudflare edge

On macOS, the Homebrew-installed curl uses LibreSSL, which can fail TLS negotiation against Cloudflare's edge for brand-new hostnames. Always verify with one of:

```bash
/usr/bin/curl -sk "$URL"                  # system curl, works
node -e "fetch('$URL').then(r=>console.log(r.status))"  # node fetch, usually works
```

Never use `/opt/homebrew/bin/curl` for verification.

### 4. `commit-dirty` warning

If the target directory isn't a git repo (or has uncommitted changes), wrangler warns and asks for confirmation. We pass `--commit-dirty=true` to suppress the prompt. This is safe for a fresh scaffold.

### 5. File count + size limits

Cloudflare Pages has two hard limits: **20,000 files** per deployment and **25 MB** per file. A full scroll-site-builder output (frames + images + JS) is typically 250–500 files and well under 30 MB total, so both limits are safe.

## Uninstalling a deploy

```bash
wrangler pages project delete <project-name>
```

This removes the project and all its deployments. There is no undo.
