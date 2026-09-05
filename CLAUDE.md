# Claude Code Configuration

## Guiding Principles — SIMPLED

- **S: Surgical** — don't touch logic outside the task.
- **I: Investigate first** — read source before answering; state root cause before fix.
- **M: Maintainability** — small files, clear structure, modular design.
- **P: Purpose-driven** — define the requested outcome and use evidence to resolve material assumptions.
- **L: Lean** — three similar lines beats a premature abstraction.
- **E: End-to-end ownership** — finish the authorized work and verify changed behavior. Report unrelated failures without expanding the task.
- **D: Delegate independent work** — use bounded agents when parallelism improves speed or quality; keep coupled work direct. Every Codex coding-agent role uses `gpt-6-astra` with `xhigh` reasoning.

---

## Delegation

See [rules/workflow.md](rules/workflow.md) for task scope, verification, and delegation. The user's request and existing authorization take precedence over skill guidelines. Continue authorized phases without repeated approval; ask only for missing consequential choices after preparing concrete options.

Codex coordinators, reviewers, scouts, and workers all use `gpt-6-astra` with `xhigh`. Claude-compatible agent files use `model: inherit`; their launcher must preserve the caller's supported model/reasoning policy. Never insert OpenAI model IDs into unsupported Claude fields or claim this mirror configures a live Codex runtime. See [rules/agent-routing.md](rules/agent-routing.md).

If a skill blocks authorized work, cite the exact file and instruction and explain the remaining decision. File counts, elapsed context, and skill invocation do not authorize a broader workflow or remote messages.

---

## File & Script Organization

**NEVER scatter files in the project root.** Every generated file has a home:

| Type | Location |
|------|----------|
| Documentation, writeups, notes | `docs/<topic>/` |
| Analysis output, reports | `docs/reports/<topic>/` |
| One-off / adhoc scripts | `scripts/<topic>/` |
| Data migration / DB scripts | `scripts/migrations/` |
| CI / ops / infra scripts | `scripts/ops/` |
| Config files | project root only if the tool requires it |

Rules:
- Group by **topic/feature**, not by date or author
- Flat dumps into `docs/` or `scripts/` root are not acceptable — always use a subdirectory
- Before creating any file, check if a matching subdirectory exists; create it if not

---

## Design & Frontend Skill Routing (revised 2026-04-25 after audit)

**Forcing rule**: For ANY frontend/UI request — even casual ones like "make this look better" or "add a hero section" — invoke a design skill via the Skill tool BEFORE any Edit/Write on visual code. Direct edits without skill invocation is the failure mode that left 26 design skills dormant for 2 months.

### Routing table (intent → skill)

| User says | Skill |
|---|---|
| Production UI in a real codebase ("build this page/component", "style this", "redesign this") | `frontend-design` |
| HTML prototype / animation / slide deck / iOS-app mockup / hi-fi visual demo | `huashu-design` |
| "Make it look like [Stripe/Vercel/Linear/Notion/...]" | `design-md` |
| "Set up a design system for this project" | `design-consultation` |
| Full product (concept → design → data → code) | `mtc` |

### Anti-AI-slop gate (apply before any UI delivery — rejection triggers)

- **Fonts**: Inter / Roboto / Arial / Helvetica / Open Sans / system-ui as display font
- **Color**: purple→pink/blue gradients, cyan-on-dark, neon on `#0D1117`, gradient text on metrics, pure black/white (always tint)
- **Layout**: centered everything, 3-col icon-in-circle grids, "hero metric" template, identical card grids, cards-in-cards, left-colored-border accent cards, glassmorphism-everywhere, sparkline decorations
- **Other**: emoji-as-icons (unless brand uses them), fabricated stats/quotes/testimonials, modal-everywhere, "Built for X / Designed for Y" copy

If the work IS demonstrating slop (educational example), isolate visually — dashed border + label.

### Color × Font starters (when no brand context, pick ONE — don't blend)

| Style | Colors (oklch base) | Fonts |
|---|---|---|
| Modern tech | Blue-violet | Space Grotesk + Inter |
| Elegant editorial | Warm brown | Newsreader + Outfit |
| Premium brand | Near-black | Sora + Plus Jakarta Sans |
| Lively consumer | Coral | Plus Jakarta Sans + Outfit |
| Minimal pro | Teal-blue | Outfit + Space Grotesk |
| Artisan warmth | Caramel | Caveat + Newsreader |

Use `oklch()` over HSL — equal lightness values look equal brightness; HSL does not.

### Existing-project rules

- If `DESIGN.md` exists in project: read it before any UI work; never deviate without explicit approval
- If no `DESIGN.md`, use existing components and the supplied brief. Ask only when an unresolved design direction would materially change the requested result; do not make design-system setup a prerequisite.

### Patterns library

Component templates, slide engines, device frames, animation timing, dark-mode toggle, data-viz templates → `~/.claude/references/web-design-patterns.md` (cherry-picked from ConardLi/web-design-skill — read on demand, not loaded by default).

---

## Frontend Inspection & Testing Tooling Routing (added 2026-05-05)

**Five surfaces overlap on "take a screenshot"; pick by intent, not by familiarity.** Two tools that can both take a screenshot are not interchangeable.

| Intent | Tool |
|---|---|
| **Perf trace, Core Web Vitals, paint/composite analysis** | `chrome-devtools-mcp` — `performance_start_trace` / `performance_analyze_insight` |
| **Mobile / device emulation, CPU + network throttling** | `chrome-devtools-mcp` — `emulate_device` / `emulate_cpu` / `emulate_network` |
| **Drive a real Chrome session interactively (live profile, GIF capture)** | `claude-in-chrome` MCP (Chrome extension) |
| **Repeatable Playwright journeys + artifacts pipeline** | `/e2e` command (e2e-runner agent) |
| **One-off Playwright against a local server** | `webapp-testing` skill |
| **Read web content / scrape rendered HTML** | `/browser` command (Jina / Browserless / agent-browser) |

### Disambiguation — when two tools could technically do it

- **chrome-devtools-mcp vs claude-in-chrome** (both can screenshot/click/read console): chrome-devtools-mcp = *measure* (instrument the page via CDP); claude-in-chrome = *drive* (simulate the user via extension).
- **chrome-devtools-mcp vs /e2e**: chrome-devtools-mcp is NOT a test runner — no assertions, no retry, no artifacts pipeline. Use `/e2e` for repeatable journeys; use chrome-devtools-mcp for one-shot debugging + perf characterization.
- **chrome-devtools-mcp vs /browser**: `/browser` is the lightest tool for read-only doc/article extraction. CDP is overkill for "fetch this URL as markdown."

### Auto-route triggers (do NOT ask)

- "why is this slow" / "what's the LCP/CLS/INP" / "janky scroll" → chrome-devtools-mcp perf trace
- "is this responsive" / mobile review / responsive change touched → chrome-devtools-mcp `emulate_device` (iPhone 14 Pro / Pixel 7 / iPad sweep) BEFORE declaring done
- "click this", "record a flow", "open URL and grab data" → claude-in-chrome
- "add a test for this flow" → `/e2e`

### Anti-pattern

**"Looks fine on desktop" is not mobile QC.** For any responsive/touch change, capture under `chrome-devtools-mcp emulate_device` before declaring done — this is the failure mode that has historically driven multi-commit fix-up sessions on visual work.

---

## Image Generation Routing

**Default: `gpt-image`.** For any image-generation request (user-facing or your own), reach for `gpt-image` first. Azure-contracted compute (10 RPM on `gpt-image-2-1`) is the preferred path; the skill auto-falls back to OpenAI direct on rate-limit.

Only route to `nanobanana` when one of these is true:

| Route to `nanobanana` when | Why |
|---|---|
| The style is unambiguously illustration / anime / watercolor / Chiikawa / 吉卜力 / hand-drawn / cartoon | Gemini Nano Banana has a stronger illustration baseline than GPT Image 2 for these specific styles |
| Reference-image editing with multi-image input (swap background, change pose, character consistency across scenes) | Only nanobanana supports multi-reference-image input |

Everything else — photorealistic, editorial, product shots, UI mockups, brand imagery, any image with embedded text, batches > 10, **or genuinely ambiguous** — goes to `gpt-image`.

**Rules:**

- **User names a provider** ("use Gemini", "use GPT Image"): honor it directly.
- **Clear nanobanana case** (illustration style OR multi-ref edit): route to `nanobanana`.
- **Ambiguous or no style signal**: do NOT ask — silently use `gpt-image`. If the output aesthetic is wrong, offer to regenerate with `nanobanana`.
- **Hybrid requests** (e.g., "Chiikawa infographic" — illustration aesthetic + required text): stay on `gpt-image`. Garbled text is usually worse than a slightly less-illustrative image. Mention `nanobanana` is available if the user wants illustration feel over text fidelity.

**Format** — `gpt-image` defaults to JPG (~75% smaller). Use `--format png` only for transparency or pixel-exact graphics. `nanobanana` outputs PNG; post-process with `sips -s format jpeg -s formatOptions 85 in.png --out out.jpg` unless transparency is needed.

**Parallel generation (batch speedup)** — single-request latency is ~100s/image for GPT Image 2 and ~30-50s/image for Nano Banana, so batch wall time scales with concurrency up to that floor.

- **`gpt-image` with same prompt × N**: use `--n N` (built-in ThreadPoolExecutor, default `--concurrency 5`). 3 images run in ~100s parallel vs ~300s serial.
- **Different prompts (either skill)**: shell-level backgrounding. Each invocation runs independently:
  ```bash
  ~/.claude/skills/gpt-image/generate.py "prompt A" --name a &
  ~/.claude/skills/gpt-image/generate.py "prompt B" --name b &
  ~/.claude/skills/gpt-image/generate.py "prompt C" --name c &
  wait
  ```
- **nanobanana with N images (same or different prompts)**: the plugin generates one image per invocation (no built-in batch), so parallel = shell backgrounding as above. Example:
  ```bash
  for i in 1 2 3; do
    $CCSKILL_NANOBANANA_DIR/venv/bin/python \
      $CCSKILL_NANOBANANA_DIR/generate_image.py "prompt $i" --output ./out --name "img-$i" &
  done
  wait
  ```
