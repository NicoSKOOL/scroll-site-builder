# Troubleshooting

Every failure mode we've hit, and the fix that worked. Keep this list updated as the skill ages.

## ffmpeg: only produced 1 frame instead of a sequence

**Symptom:** `extract-frames.sh` reports 1 frame extracted, even though the source video is 10+ seconds long.

**Cause:** Without `-f image2 -c:v libwebp`, ffmpeg interprets a WebP output path as a single animated WebP file and writes all frames into that one container.

**Fix:** Always include both `-f image2` and `-c:v libwebp`. The combination forces per-frame output:

```bash
ffmpeg -i in.mp4 -vf "scale=1920:-2" -vsync 0 \
  -f image2 -c:v libwebp -lossless 0 -q:v 85 -compression_level 6 \
  frame_%04d.webp
```

The `extract-frames.sh` script already does this. If you see 1 frame, check whether it was modified.

## Port 4321 already in use

**Symptom:** Astro dev server fails to bind, or worse, another project's dev server answers at 4321 while yours appears to succeed (silent collision).

**Cause:** Another Astro project is already running on the default port.

**Fix:** `check-deps.sh` probes 4321–4340 and writes the first free port to `/tmp/ssb_port`. The slash-command orchestrator reads this value and either exports `PORT` or overrides `astro.config.mjs` `server.port`. If you see a "DataWise SEO" title on your new site, you hit this — kill the other server or change ports.

## `wrangler pages project create` returns API error 8000000

**Symptom:**

```
A request to the Cloudflare API (/accounts/.../pages/projects) failed.
An unknown error occurred. [code: 8000000]
```

**Cause:** Cloudflare's Pages account-level endpoint is intermittently flaky.

**Fix:** Retry once after 1–2 seconds. Works ~100% of the time on second attempt. `deploy-cloudflare.sh` handles this automatically.

## TLS handshake failure on brand-new Pages branch aliases

**Symptom:** `curl` or `fetch` against `<hash>.<project>.pages.dev` or `<branch>.<project>.pages.dev` returns:

```
SSL routines:ST_CONNECT:sslv3 alert handshake failure
```

But `<project>.pages.dev` (the stable production URL) works fine.

**Cause:** Cert propagation lag for non-production branch aliases on freshly-created Pages projects.

**Fix:** Always deploy to `main` so the stable URL is immediately live. Do not rely on branch-alias URLs for first-run verification.

## Homebrew curl fails TLS against Cloudflare

**Symptom:** Even the stable `<project>.pages.dev` URL fails TLS with curl, but works in a browser.

**Cause:** Homebrew's curl uses LibreSSL, which has trouble with some Cloudflare edge configurations.

**Fix:** Use `/usr/bin/curl` (system curl with Apple's Secure Transport) or `node -e "fetch(...)"` for verification.

## `FRAME_COUNT` mismatch → choppy scroll

**Symptom:** The hero canvas draws frames but stutters or freezes mid-scroll, or the scroll ends before all frames play.

**Cause:** `const FRAME_COUNT = 241;` in `Hero.astro` no longer matches the number of files in `public/frames/`.

**Fix:** Re-run the token substitution. The correct value is `ls public/frames | wc -l`. Consider adding a startup assertion:

```javascript
console.assert(images.filter(i => i).length === FRAME_COUNT, 'FRAME_COUNT mismatch');
```

## Keyword stuffing flagged

**Symptom:** The generated page feels spammy. Every H2 says "standalone beat machine" and the body repeats "drum machine sampler groovebox" a dozen times.

**Cause:** Every LSI term was treated as "must include everywhere" instead of "use once or twice naturally".

**Fix:** Limit each LSI term to 1–2 occurrences. Use the `keyword-research-agent`'s "do not keyword-stuff" warning list. Rewrite any sentence where two or more LSI terms collide.

## Missing API keys

**Symptom:** `check-deps.sh` prints `MISSING` next to `CLOUDFLARE_API_TOKEN` / `FAL_KEY` / `GEMINI_API_KEY`.

**Cause:** Env vars not exported in the current shell.

**Fix:**
- Only `CLOUDFLARE_API_TOKEN` (or an `wrangler login` OAuth session) is required, and only if deploying. Without it the deploy step is skipped cleanly.
- `FAL_KEY` is needed only if generating video with Veo/Seedance (out of scope for this skill).
- `GEMINI_API_KEY` is needed only if using `nano-banana-pro` for hero imagery.
- Never hardcode any key into `.env` checked into git. Use `export KEY=...` in your shell profile, or pass them inline.

## Accidentally leaked an API key in shell output

**Symptom:** You see the actual value of an API key in the terminal history, conversation, or PR.

**Cause:** A check script printed `echo $KEY` instead of a boolean.

**Fix:** Rotate the key immediately at its provider console. `check-deps.sh` prints `SET` or `MISSING` only and never the value — if you modified it, fix that first.

## "wrangler dev" conflict with astro dev

**Symptom:** `wrangler dev` refuses to start because `astro dev` is bound to the same port.

**Cause:** Both default to 8787/4321 depending on the version.

**Fix:** This skill uses `astro dev` for local preview, not wrangler dev. If you're iterating in Workers mode, stop `astro dev` first.

## "npm install" pulls in unexpected peer warnings

**Symptom:** `npm install` emits peer dependency warnings around GSAP or Astro.

**Cause:** GSAP 3.12 has no peer dep issues; Astro 5.x is stable. These warnings are usually about optional plugins.

**Fix:** They're noise. If a build actually fails, check the Astro version in `package.json` — pin to `^5.0.0` not `*`.

## `Hero.astro` preloads 241 images on page load, blowing cache

**Symptom:** First paint is slow because the browser is fetching 241 images in parallel.

**Cause:** The preload loop in `Hero.astro`'s init script fetches every frame before firing ScrollTrigger.

**Fix (if needed):** This is intentional — without preload, scroll-scrubbing stutters. If the frame count is very high (>300), consider:
- Reducing frame count by extracting at a lower fps (`fps=15` or `fps=12`)
- Using `loading="lazy"` on a subset and gating `initHero()` on only the first 60 preloaded

For a 10-second video at 24fps (241 frames) this is fine on any modern connection.
