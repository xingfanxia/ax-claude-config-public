# Install Guide

This config is a **reference**, not a one-click install. Below are the pieces you'll need to wire up yourself.

## 1. Symlink into your ~/.claude

```bash
git clone https://github.com/xingfanxia/ax-claude-config-public.git ~/projects/ax-claude-config-public
# Symlink individual dirs you want, e.g.:
ln -s ~/projects/ax-claude-config-public/skills/khazix-writer ~/.claude/skills/khazix-writer
```

Or copy what you want piecewise. Don't `rm -rf ~/.claude/skills && ln -s ...` — you'll lose your own work.

## 2. Required plugins

Many commands and skills assume these plugins are installed via Claude Code's marketplace:
- `superpowers@official` (brainstorming, writing-plans, executing-plans, etc.)
- `vercel@official` (vercel:* skills)
- `supabase@official` (supabase:* skills)
- `commit-commands@official`
- `gh@official`
- `feature-dev@official`

Install via `/plugin install <name>`.

## 3. Required MCP servers

- `claude-in-chrome` (browser MCP)
- `context7` (live framework docs)
- `gitleaks` CLI (for /publish-public audit)

## 4. Required environment variables

Skills that hit external APIs need:
- `OPENAI_API_KEY`, `ANTHROPIC_API_KEY`, `GOOGLE_API_KEY` (image gen, transcribe)
- `BRAVE_API_KEY` (web-search)
- ... (skill-specific; check each SKILL.md)

## 5. Known broken-out-of-the-box skills

Some skills hardcode personal infrastructure references (blogs, proxies, internal endpoints) — they'll need editing for your setup. Skills that are heavily personal (gws-gmail-forward, omni-search, omni-doc) are excluded from this public mirror entirely.

## 6. Settings.json

`settings.template.json` is a sanitized template. Copy to `~/.claude/settings.json`, replace `${HOME}` references appropriately, layer your own permissions and env vars.
