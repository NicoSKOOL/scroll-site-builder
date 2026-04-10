# scroll-site-builder

A Claude Code plugin that turns a product video and brand markdown into a polished, scroll-animated Astro marketing site. Canvas frame-scrubbing hero, GSAP ScrollTrigger animations throughout, Product + FAQPage JSON-LD schemas, and optional Cloudflare Pages deploy.

## What you get

Give Claude:

1. A product video (MP4)
2. A brand guidelines markdown file
3. A brand name + one-line description

Claude gives back:

- An Astro project with a pinned canvas hero that scrubs through WebP frames on scroll
- Features / Gallery / Cart / FAQ / CTA sections with scroll-triggered reveals, progress bar fills, text scrambles, counting stats, mouse-follow glows, and a flying-ghost add-to-cart animation
- Brand colors baked into CSS variables from your markdown
- SEO-primed title, meta, Open Graph, Twitter, Product schema, and FAQPage schema, all driven by real keyword research
- (Optional) a live staging URL on Cloudflare Pages

## Install

```bash
git clone https://github.com/YOUR_HANDLE/scroll-site-builder ~/.claude/plugins/scroll-site-builder
```

Restart Claude Code. The `/build-scroll-site` slash command and the `building-scroll-animated-sites` skill become available.

## Requirements

| Dep | Why |
|---|---|
| Node 18+ | Astro runtime |
| ffmpeg | Frame extraction (`brew install ffmpeg` / `apt install ffmpeg` / `winget install Gyan.FFmpeg`) |
| wrangler 4+ (optional) | Cloudflare Pages deploy (`npm install -g wrangler`) |

Environment variables (all optional):

| Var | When it's used | How to get it |
|---|---|---|
| `CLOUDFLARE_API_TOKEN` | Deploy step, if not using `wrangler login` | <https://dash.cloudflare.com/profile/api-tokens> |
| `GEMINI_API_KEY` | Only if using the `nano-banana-pro` cross-referenced skill for hero imagery | <https://aistudio.google.com/apikey> |
| `FAL_KEY` | Only if you plan to generate the video itself via Veo/Seedance (out of scope) | <https://fal.ai/dashboard/keys> |

None of these are hardcoded in the skill. `scripts/check-deps.sh` prints `SET`/`MISSING` only — never the value.

## Usage

```
/build-scroll-site
```

Claude will walk through an 8-question onboarding, then run the 10-step pipeline:

1. Dependency check
2. Extract frames with ffmpeg
3. Scaffold Astro project from `templates/`
4. Parse the brand markdown → token map
5. Substitute `{{TOKENS}}` into every `*.tmpl`
6. Delegate keyword research to `keyword-research-agent`
7. Inject keyword data into headings, meta, JSON-LD
8. `npm install && npm run build`
9. (Optional) deploy to Cloudflare Pages
10. Start dev server and report URL

Full command-level detail: `skills/building-scroll-animated-sites/references/workflow.md`.

## Structure

```
scroll-site-builder/
├── plugin.json
├── README.md              ← you are here
├── commands/
│   └── build-scroll-site.md        # slash command orchestrator
└── skills/
    └── building-scroll-animated-sites/
        ├── SKILL.md                # main reference (<500 words)
        ├── references/             # detailed docs
        │   ├── workflow.md
        │   ├── brand-token-extraction.md
        │   ├── seo-schema.md
        │   ├── deployment.md
        │   └── troubleshooting.md
        ├── scripts/                # shell helpers
        │   ├── check-deps.sh
        │   ├── extract-frames.sh
        │   └── deploy-cloudflare.sh
        └── templates/              # the Astro project, tokenized
            ├── package.json.tmpl
            ├── astro.config.mjs
            ├── tsconfig.json
            ├── public/favicon.svg
            └── src/
                ├── pages/index.astro
                ├── layouts/Layout.astro.tmpl
                ├── styles/global.css.tmpl
                └── components/
                    ├── Nav.astro.tmpl
                    ├── Hero.astro.tmpl
                    ├── Features.astro.tmpl
                    ├── Gallery.astro.tmpl
                    ├── Cart.astro.tmpl
                    ├── FAQ.astro.tmpl
                    └── CTA.astro.tmpl
```

## Token vocabulary

The templates use `{{KEY}}` placeholders for things that vary per brand: colors, brand name, frame count, site URL, keyword data. Full list with derivation rules and MCP-1 Obsidian defaults in `skills/building-scroll-animated-sites/references/brand-token-extraction.md`.

## Troubleshooting

Every failure mode this skill has actually hit (ffmpeg animated-webp trap, wrangler 8000000, Cloudflare branch-alias TLS lag, LibreSSL curl issues, keyword-stuffing flags, and more) is documented in `skills/building-scroll-animated-sites/references/troubleshooting.md`.

## Credits

Built by Nicolas Gorrono. Canvas scrub + GSAP ScrollTrigger patterns inspired by Apple product pages. Skill authoring follows the `superpowers:writing-skills` CSO and TDD-for-documentation methodology.

## License

MIT. See `LICENSE`.
