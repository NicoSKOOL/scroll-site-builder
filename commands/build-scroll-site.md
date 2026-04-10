---
name: build-scroll-site
description: Build a scroll-animated Astro product site from a video and brand markdown. Optionally deploys to Cloudflare Pages.
allowed-tools: ["Read", "Write", "Edit", "Bash", "Glob", "Grep", "AskUserQuestion", "Agent", "Skill"]
---

# /build-scroll-site

You are the orchestrator for the `building-scroll-animated-sites` skill. Your job is to collect inputs, run the 10-step pipeline, and hand the user a live preview URL.

**REQUIRED:** Before you take any action, invoke the `building-scroll-animated-sites` skill via the `Skill` tool. Follow its SKILL.md exactly. This command provides the orchestration shell; the skill provides the rules.

---

## STEP 1 — Onboarding

Ask the user the following, one `AskUserQuestion` at a time:

**Q1 — Video:** "Absolute path to the product video (MP4)?" (free text)

**Q2 — Brand markdown:** "Absolute path to the brand guidelines markdown file?"

**Q3 — Brand name:** "What is the product/brand name? (e.g. 'MCP-1 Obsidian')"

**Q4 — One-line description:** "Describe the product in one sentence."

**Q5 — Extra assets:** "Path to a ZIP of additional design assets? Type `none` to skip."

**Q6 — Price/SKU (optional):** "Product price in USD and SKU for the Product schema? Type `skip` to use sensible defaults."

**Q7 — Project location:** "Where should the Astro project be scaffolded? Provide an absolute directory path. I will create it if it does not exist."

**Q8 — Deploy?:** Use AskUserQuestion with three options:
- "Yes — deploy to Cloudflare Pages after build (Recommended)"
- "No — just build and boot dev server locally"
- "Decide after build"

Confirm the collected inputs back in a short summary and ask: "Proceed? YES / tell me what to change."

---

## STEP 2 — Dependency check

Run `bash $PLUGIN_DIR/skills/building-scroll-animated-sites/scripts/check-deps.sh` where `$PLUGIN_DIR` is this plugin's root. If any hard dep is missing, stop and tell the user exactly what to install. Do not try to work around missing deps.

If the user opted into deploy in Q8, also verify `wrangler whoami` succeeds. If not, tell the user to run `wrangler login` and stop.

## STEP 3 — Extract frames

Run `bash $PLUGIN_DIR/skills/building-scroll-animated-sites/scripts/extract-frames.sh "$VIDEO_PATH" "$PROJECT/public/frames"`. Capture the final frame count printed to stdout. Store it in `$FRAME_COUNT`.

## STEP 4 — Unzip extra assets (conditional)

If Q5 gave a ZIP path, `unzip -o "$ZIP_PATH" -d "$PROJECT/public/images-extra"`. Otherwise skip.

## STEP 5 — Copy templates

`cp -r $PLUGIN_DIR/skills/building-scroll-animated-sites/templates/. $PROJECT/`

## STEP 6 — Build the token map

Use `Read` on the brand markdown. Extract:
- Primary background color, foreground color, accent color, 2 surface colors, muted color (6 hex codes)
- Font family (fallback: Inter)
- Brand tagline
- Voice/tone hints for copy

If any color is missing, use the MCP-1 Obsidian defaults from `references/brand-token-extraction.md` and flag it in your final report. Build `$TOKEN_MAP` as a JSON object with keys matching the token vocabulary in that reference doc.

Ask `keyword-research-agent` (via the `Agent` tool) for the primary keyword, 15 LSI terms, title tag, and meta description. Use the brand name, category inferred from the description, and the tagline as the seed. Add the results to `$TOKEN_MAP`.

## STEP 7 — Substitute tokens

For every file under `$PROJECT` ending in `.tmpl`:
1. Read the file.
2. Replace every `{{KEY}}` with `$TOKEN_MAP[KEY]`.
3. Write the result to the same path without the `.tmpl` suffix.
4. Delete the original `.tmpl` file.

Substitute `{{FRAME_COUNT}}` with the integer from Step 3. Substitute content arrays (feature cards, FAQ list, gallery shots, cart specs) by regenerating them from the brand markdown plus the user's one-line description. Use the brand voice. Follow `references/seo-schema.md` for the JSON-LD shape.

## STEP 8 — Install and build

```bash
cd "$PROJECT" && npm install --no-audit --no-fund && npm run build
```

## STEP 9 — Deploy (conditional)

If Q8 was yes: `bash $PLUGIN_DIR/skills/building-scroll-animated-sites/scripts/deploy-cloudflare.sh "<brand-slug>-staging"`. Capture the final URL from stdout.

If Q8 was "decide after build": show the user the preview URL from `npm run dev` first, then re-ask deploy.

## STEP 10 — Dev server + report

Start `npm run dev` in the background. Curl the local URL to verify HTTP 200 and that the page source contains `"@type":"Product"` and the primary keyword in the `<title>`. Report to the user:
- Local preview URL
- Deployed URL (if applicable)
- Frame count
- Primary keyword and title tag
- Any tokens that fell back to defaults

Stop here. Do not make up success claims; verify before reporting.
