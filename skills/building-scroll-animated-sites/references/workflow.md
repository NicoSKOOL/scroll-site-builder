# Workflow — full pipeline reference

Complete commands for every step. SKILL.md gives the one-line summary; this file gives the exact copy-paste recipe.

## Environment assumptions

- macOS, Linux, or WSL
- Node 18+
- ffmpeg
- wrangler (only if deploying)
- An absolute path for the input MP4, the brand markdown, and the target project directory

Throughout this doc:
- `$VIDEO` — path to the MP4
- `$BRAND_MD` — path to the brand markdown
- `$PROJECT` — target directory for the new site
- `$PLUGIN` — absolute path to this plugin, i.e. `~/.claude/plugins/scroll-site-builder`

## Step 1 — dependency check

```bash
bash "$PLUGIN/skills/building-scroll-animated-sites/scripts/check-deps.sh"
```

Reads: Node major version, ffmpeg, wrangler, and env vars (`GEMINI_API_KEY`, `FAL_KEY`, `CLOUDFLARE_API_TOKEN`). Writes a free port number to `/tmp/ssb_port`. Exits non-zero on hard failures.

## Step 2 — extract frames

```bash
mkdir -p "$PROJECT/public/frames"
FRAME_COUNT=$(bash "$PLUGIN/skills/building-scroll-animated-sites/scripts/extract-frames.sh" "$VIDEO" "$PROJECT/public/frames" | tail -1)
echo "Extracted $FRAME_COUNT frames"
```

The script prints the final count on the last line of stdout. Default scale: 1920px wide, preserve aspect. Default fps: native (use the 3rd arg to override).

**Validation:** `ls "$PROJECT/public/frames" | wc -l` must equal `$FRAME_COUNT`.

## Step 3 — copy templates

```bash
cp -R "$PLUGIN/skills/building-scroll-animated-sites/templates/." "$PROJECT/"
```

This drops in: `package.json.tmpl`, `astro.config.mjs`, `tsconfig.json`, `.gitignore`, `public/favicon.svg`, `src/pages/index.astro`, and tokenized `*.tmpl` component + layout + style files.

## Step 4 — parse brand markdown → token map

Use the `Read` tool on `$BRAND_MD`. Extract:

| Token | What to look for |
|---|---|
| `{{BRAND_NAME}}` | Title or product name at the top of the doc |
| `{{BRAND_TAGLINE}}` | Tagline, often in italics or under the title |
| `{{PROJECT_SLUG}}` | Lowercase-kebab version of the brand name |
| `{{COLOR_BG}}` | Primary background hex (darkest) |
| `{{COLOR_FG}}` | Primary foreground / text color |
| `{{COLOR_ACCENT}}` | Accent / CTA / active state color |
| `{{COLOR_ACCENT_DIM}}` | Darker variant of accent (fall back to 70% of accent) |
| `{{COLOR_ACCENT_LIGHT}}` | Lighter variant of accent (fall back to 115% of accent) |
| `{{COLOR_SURFACE}}` | Card / elevated surface color |
| `{{COLOR_SURFACE_2}}` | Subtle borders / second-level surface |
| `{{COLOR_SURFACE_HOVER}}` | Hover state of surface (fall back to surface + 5% lighten) |
| `{{COLOR_MUTED}}` | Secondary text / captions |
| `{{COLOR_WARM}}` | Light-mode bg (fall back to `#FAF9F6`) |
| `{{COLOR_BG_DEEP}}` | Deeper-than-bg for stage behind canvas (fall back to `#050505`) |
| `{{COLOR_ACCENT_RGB}}` | Accent color as `r, g, b` tuple |
| `{{COLOR_FG_RGB}}` | Foreground as `r, g, b` tuple |
| `{{COLOR_BG_RGB}}` | Background as `r, g, b` tuple |
| `{{FONT_FAMILY}}` | Primary typeface, default `Inter` |
| `{{FRAME_COUNT}}` | From step 2 |
| `{{SITE_URL}}` | `https://<project-slug>.pages.dev` (or `http://localhost:<port>` if not deploying) |

If a color is missing, use the MCP-1 Obsidian defaults documented in `brand-token-extraction.md` and record the fallback in your final report to the user.

## Step 5 — token substitution

For each `*.tmpl` file under `$PROJECT`:
1. Read the file
2. Replace every `{{KEY}}` in the file body with its value from the token map
3. Write to the same path with `.tmpl` stripped
4. Delete the original `.tmpl` file

A minimal bash implementation using `envsubst` or `sed` is fine; you can also do this with successive `Edit` tool calls.

## Step 6 — content replacement (brand-specific)

The templates ship with MCP-1 Obsidian content as a reference implementation. Replace the brand-specific text in these files using `Edit`:

- `src/layouts/Layout.astro` — title, description, Product schema (name, description, SKU, price, images, additionalProperty specs)
- `src/components/Hero.astro` — eyebrow, h1 span text, sub paragraph, product-left / product-right copy, corner overlay lat/long
- `src/components/Features.astro` — the `cards` array, `stats` array, and `quote` string
- `src/components/Gallery.astro` — the `shots` array (src, alt, eyebrow, caption, meta)
- `src/components/Cart.astro` — product title, badge text, specs list, price values, fine print
- `src/components/FAQ.astro` — the `faqs` array (9 items) and the header text
- `src/components/CTA.astro` — eyebrow, headline spans, body, button labels, meta

Use the brand voice from the brand markdown. Do not invent facts: if the brand doesn't specify a boot time, don't write "boots in 3 seconds".

## Step 7 — keyword research

Dispatch the `keyword-research-agent` subagent with:
- Seed keyword derived from the brand category
- 15 LSI terms request
- 4–5 long-tail FAQ-format keywords
- Title tag (≤60 chars) and meta description (≤155 chars) recommendation

Use its output to:
- Set the `<title>` in Layout.astro
- Set the meta description in Layout.astro
- Weave LSI terms into at least one H2 and one H3 without over-repeating
- Optionally add 2–3 LSI-rich FAQ questions to the FAQ array

## Step 8 — schema injection

Use `references/seo-schema.md` as the shape. Generate:
- Product JSON-LD in `src/layouts/Layout.astro` frontmatter → injected via `set:html={JSON.stringify(productSchema)}`
- FAQPage JSON-LD in `src/components/FAQ.astro` frontmatter → same injection pattern

Both schemas must be valid JSON-LD (test with Google's Rich Results tool before declaring done).

## Step 9 — install, build, dev

```bash
cd "$PROJECT"
npm install --no-audit --no-fund
npm run build
```

Then either:

```bash
# Local only
PORT=$(cat /tmp/ssb_port 2>/dev/null || echo 4330)
npm run dev
```

or deploy (step 10).

## Step 10 — deploy (optional)

```bash
bash "$PLUGIN/skills/building-scroll-animated-sites/scripts/deploy-cloudflare.sh" "<project-slug>-staging"
```

The script creates the Pages project (retries once on the intermittent 8000000 error), deploys `./dist` to the `main` branch so the stable `*.pages.dev` URL serves immediately, and prints the final URL on the last line of stdout.

## Verification (must pass all)

```bash
# 1. Product schema present
curl -sk "${DEPLOYED_URL:-http://localhost:$PORT}/" | grep -c '"@type":"Product"'  # expect >= 1

# 2. Frame count matches
actual=$(ls "$PROJECT/public/frames" | wc -l | tr -d ' ')
baked=$(grep -oE 'const FRAME_COUNT = [0-9]+' "$PROJECT/src/components/Hero.astro" | grep -oE '[0-9]+')
[ "$actual" = "$baked" ] && echo "frames OK" || echo "MISMATCH: $actual vs $baked"

# 3. Title contains primary keyword
grep -o '<title>[^<]*' "$PROJECT/dist/index.html"
```

If any check fails, fix the root cause. Do not report success on partial results.
