---
description: Web browsing toolkit — Jina Reader for markdown extraction, Browserless for JS-rendered HTML, and agent-browser for interactive automation. Pick the right tool for the job.
---

# Browser Command

Three tools for web access, pick the lightest one that works.

## Quick Pick

| Need | Tool | Speed |
|------|------|-------|
| Read article/docs as markdown | **Jina Reader** | Fastest |
| Get rendered HTML (JS-heavy pages) | **Browserless** | Fast |
| Click, fill forms, interact | **agent-browser** | Full control |

## Jina Reader (read-only, markdown)

```bash
# Fetch any URL as clean markdown
curl -s -H "Authorization: Bearer $JINA_API_KEY" -H "Accept: text/markdown" \
  "https://r.jina.ai/https://example.com"

# Search the web
curl -s -H "Authorization: Bearer $JINA_API_KEY" \
  "https://s.jina.ai/your+search+query"
```

Best for: docs, articles, blog posts, any static content you want to read.

## Browserless (read-only, rendered HTML)

```bash
# Get fully rendered HTML (executes JavaScript)
curl -s "https://chrome.browserless.io/content?token=$BROWSERLESS_API_KEY" \
  -H 'Content-Type: application/json' \
  -d '{"url":"https://example.com"}'

# Take a screenshot
curl -s "https://chrome.browserless.io/screenshot?token=$BROWSERLESS_API_KEY" \
  -H 'Content-Type: application/json' \
  -d '{"url":"https://example.com","options":{"fullPage":true}}' \
  -o screenshot.png

# Get PDF
curl -s "https://chrome.browserless.io/pdf?token=$BROWSERLESS_API_KEY" \
  -H 'Content-Type: application/json' \
  -d '{"url":"https://example.com"}' \
  -o page.pdf
```

Best for: SPAs, JS-rendered content, screenshots, PDFs.

## agent-browser (interactive)

## Quick Setup

```bash
# Use directly (no install):
npx agent-browser snapshot -i

# Or install globally (faster):
npm install -g agent-browser && agent-browser install
```

## Core Workflow

```bash
# 1. Navigate
agent-browser open <url> && agent-browser wait --load networkidle

# 2. Snapshot — get @ref IDs for all interactive elements
agent-browser snapshot -i

# 3. Interact using @refs from snapshot
agent-browser click @e3
agent-browser fill @e5 "value"
agent-browser press Enter

# 4. Capture
agent-browser screenshot --annotate ./output.png
```

## Key Commands

```bash
# Navigation
agent-browser open <url>
agent-browser back / forward / reload
agent-browser wait --load networkidle

# Snapshot (ALWAYS before clicking)
agent-browser snapshot -i              # interactive elements + @refs

# Interact (@ref from snapshot)
agent-browser click @e3
agent-browser fill @e5 "value"         # preferred over type
agent-browser select @e7 "option"
agent-browser check @e9
agent-browser scroll down 500
agent-browser press Enter

# Find without snapshot
agent-browser find role button click --name "Submit"
agent-browser find label "Email" fill "me@example.com"

# Get info
agent-browser get text @e3
agent-browser get url

# Screenshots
agent-browser screenshot [path]
agent-browser screenshot --full --annotate   # labeled (great for vision)

# Sessions (persist login)
agent-browser --session-name myapp open <url>

# Visual debug
agent-browser --headed open <url>
```

## Key Principles

- **Always `snapshot -i` before clicking** — refs change after navigation
- **Wait for load** — `wait --load networkidle` after every navigation
- **`@ref` syntax** — refs need `@` prefix: `@e3` not `e3`
- **Chain commands** — `&&` keeps browser alive between commands
- **Save results to files** — screenshots and data to disk, not just context

## Decision Tree

1. Just need to **read** a page? → `Jina Reader` (one curl, markdown output)
2. Page is JS-heavy / need screenshot? → `Browserless` (rendered HTML/PNG/PDF)
3. Need to **interact** (click, fill, navigate)? → `agent-browser`
4. Need automated **test suites**? → `/e2e` (Playwright)

## Full Docs

See `~/.claude/skills/browser/SKILL.md` for complete reference.
