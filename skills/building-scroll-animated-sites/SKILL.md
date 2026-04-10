---
name: building-scroll-animated-sites
description: Use when the user has a product video (MP4) and brand guidelines and wants a scroll-animated Astro marketing site with canvas frame scrubbing, GSAP ScrollTrigger animations, JSON-LD Product/FAQPage schemas, or a Cloudflare Pages staging deploy
---

# Building Scroll-Animated Sites

Turns a product MP4 plus a brand markdown file into a polished, SEO-primed Astro site. A pinned hero canvas scrubs through video frames on scroll; Features, Gallery, Cart, FAQ, and CTA sections animate with GSAP ScrollTrigger.

## Required inputs

- Path to an MP4
- Path to a brand markdown file (colors, typography, voice, product specs)
- Brand name and one-line description
- Optional: ZIP of design assets, product price, SKU, deploy target

## Pipeline

Full commands in `references/workflow.md`. Do not skip steps.

1. `scripts/check-deps.sh` — verify node 18+, ffmpeg, wrangler, env vars. Stop if hard deps are missing.
2. `scripts/extract-frames.sh $MP4 $PROJECT/public/frames` — capture the final frame count from its stdout.
3. Copy `templates/` into the target project directory.
4. Read the brand markdown, build the token map per `references/brand-token-extraction.md`.
5. Substitute `{{TOKENS}}` in every `*.tmpl` file and rename to drop `.tmpl`.
6. Bake the captured frame count into `Hero.astro` (`const FRAME_COUNT = …`).
7. Dispatch the `keyword-research-agent` subagent to get primary keyword, LSI terms, title, and meta description.
8. Inject keyword data into `Layout.astro` (title, meta, OG, Twitter, Product JSON-LD) and the H1/H2/H3 across components. Generate FAQPage JSON-LD from the FAQ array.
9. `npm install && npm run build`.
10. If opted in: `scripts/deploy-cloudflare.sh <project-name>`. Otherwise `npm run dev` and report the URL.

## Quick reference

| Task | Command |
|---|---|
| Extract frames | `ffmpeg -i in.mp4 -vf scale=1920:-2 -vsync 0 -f image2 -c:v libwebp -q:v 85 frame_%04d.webp` |
| Build | `npm run build` |
| Deploy | `wrangler pages deploy ./dist --project-name NAME --branch main` |

## Common mistakes

| Trap | Fix |
|---|---|
| `ffmpeg` writes a single animated WebP | Combine `-f image2 -c:v libwebp`. |
| `FRAME_COUNT` hardcoded | Substitute from `ls public/frames \| wc -l`. |
| Branch-alias TLS fails on first deploy | Deploy to `main`; the bare `*.pages.dev` URL works. |
| Echoing API keys | Print `SET`/`MISSING` only, never the value. |

Full list: `references/troubleshooting.md`.

## Cross-references

- **keyword-research-agent** — required in step 7 for LSI terms, title, meta.
- **nano-banana-pro** — optional hero imagery if no product photos exist.
- `references/workflow.md`, `brand-token-extraction.md`, `seo-schema.md`, `deployment.md`, `troubleshooting.md`.

## Verification

Before reporting success, all three must pass:

1. `curl -s http://localhost:$PORT/ | grep -c '"@type":"Product"'` ≥ 1
2. `ls $PROJECT/public/frames | wc -l` equals the `FRAME_COUNT` in `Hero.astro`
3. `grep -o "<title>[^<]*" $PROJECT/dist/index.html` contains the primary keyword

Do not report success on a partial result. Fix the root cause.
