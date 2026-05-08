---
description: "End-of-session knowledge sync. Reconciles agent memory, project CLAUDE.md/AGENTS.md, and docs/ against actual code changes. Three-audience editorial pass with cross-project awareness."
---

# /sync

Invoke the **neat-freak** skill — knowledge-base editorial pass for end-of-session reconciliation.

## What this does

Runs the five-step reconciliation flow against three audiences:

1. **Agent memory** (`~/.claude/projects/<...>/memory/`) — resolves stale facts, relative dates, duplicates, completed todos
2. **Project root markdown** (`CLAUDE.md` / `AGENTS.md`) — keeps project conventions and routes accurate for the next session
3. **`docs/` + `README.md`** — keeps integration / architecture / runbook / handoff docs aligned for human + downstream-agent readers

## When this fires

Auto-triggers on: "sync up", "tidy up docs", "update memory", "整理一下", "收尾", "这个阶段做完了", "新人能直接上手", or explicit `/sync` / `/neat`.

Use this manually after a phase completes, before a handoff, or when you suspect doc drift.

## How it differs from `/release-docs`

- `/sync` (this) — **session-end editorial pass**, no version bump, no CHANGELOG generation, three-audience aware, cross-project aware
- `/release-docs` — **tag-based release flow**, generates CHANGELOG entries, version bumps, GitHub release

Run `/sync` first to clean up docs, then `/release-docs <version>` if cutting a release.

Skill source: `~/.claude/skills/neat-freak/SKILL.md`
