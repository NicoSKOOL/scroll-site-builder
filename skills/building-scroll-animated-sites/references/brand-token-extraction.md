# Brand token extraction

How to turn a brand markdown file into the token map the templates consume.

## Token vocabulary

| Token | Required? | Source | MCP-1 default |
|---|---|---|---|
| `{{BRAND_NAME}}` | yes | Brand MD title | "MCP-1 Obsidian" |
| `{{BRAND_TAGLINE}}` | yes | Tagline in MD | "Silence before the beat." |
| `{{BRAND_DESCRIPTION}}` | yes | User input | "A standalone beat production system…" |
| `{{PROJECT_SLUG}}` | yes | Derived from brand name | "mcp1-obsidian" |
| `{{COLOR_BG}}` | yes | MD color palette | `#0A0A0A` |
| `{{COLOR_FG}}` | yes | MD color palette | `#F5F5F3` |
| `{{COLOR_ACCENT}}` | yes | MD color palette | `#E8A83E` |
| `{{COLOR_ACCENT_DIM}}` | no | derived from accent | `#B8831F` |
| `{{COLOR_ACCENT_LIGHT}}` | no | derived from accent | `#FFD88A` |
| `{{COLOR_SURFACE}}` | yes | MD color palette | `#1A1A1A` |
| `{{COLOR_SURFACE_2}}` | yes | MD color palette | `#2A2A2A` |
| `{{COLOR_SURFACE_HOVER}}` | no | surface + 5% lighten | `#1f1f1f` |
| `{{COLOR_MUTED}}` | yes | MD color palette | `#8A8A8A` |
| `{{COLOR_WARM}}` | no | light-mode bg | `#FAF9F6` |
| `{{COLOR_BG_DEEP}}` | no | darker than bg | `#050505` |
| `{{COLOR_ACCENT_RGB}}` | yes | accent as `r, g, b` | `232, 168, 62` |
| `{{COLOR_FG_RGB}}` | yes | fg as `r, g, b` | `245, 245, 243` |
| `{{COLOR_BG_RGB}}` | yes | bg as `r, g, b` | `10, 10, 10` |
| `{{FONT_FAMILY}}` | no | typography section | `Inter` |
| `{{FRAME_COUNT}}` | yes | output of extract-frames.sh | `241` |
| `{{SITE_URL}}` | yes | deploy target or localhost | `https://mcp1-obsidian-staging.pages.dev` |
| `{{META_TITLE}}` | yes | keyword-research-agent | `MCP-1 Obsidian \| Standalone Beat Machine for Producers` |
| `{{META_DESCRIPTION}}` | yes | keyword-research-agent | (≤155 chars) |
| `{{PRIMARY_KEYWORD}}` | yes | keyword-research-agent | `standalone beat machine` |

## Derivation rules (for optional tokens)

- **`*_DIM`**: multiply each RGB channel by 0.7, round, re-hex.
- **`*_LIGHT`**: blend accent with white at 40% weight.
- **`*_HOVER`**: blend surface with white at 3% weight.
- **`*_RGB`**: split hex into decimal channels: `#E8A83E` → `232, 168, 62`.
- **`*_SLUG`**: lowercase, replace spaces with hyphens, strip non-alphanumeric except hyphens: `MCP-1 Obsidian` → `mcp1-obsidian`.

## Where to find each field in a typical brand markdown

Most brand bibles follow a predictable structure:

```markdown
# {Brand Name}              ← {{BRAND_NAME}}
## 1. Product Overview
**Tagline:** *{tagline}*    ← {{BRAND_TAGLINE}}

## 4. Brand Guidelines
### Color Palette
**Primary:**
| Name | Hex | Usage |
| … | #XXXXXX | Backgrounds, primary surface |     ← {{COLOR_BG}}
| … | #XXXXXX | Text on dark |                      ← {{COLOR_FG}}
| … | #XXXXXX | Accent, CTAs |                      ← {{COLOR_ACCENT}}
```

Read the doc with the `Read` tool, then use `Grep` or simple regex on the markdown tables to pull the hex codes. If the brand bible has separate "Primary", "Secondary", and "Functional" color tables, prefer Primary for BG/FG/Accent, Secondary for Surface/Muted.

## When tokens are missing

If a required token can't be extracted, stop and ask the user via `AskUserQuestion` — do not guess. If an optional token is missing, derive it from the rules above and note the fallback in the final report to the user.
