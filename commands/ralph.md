---
name: ralph
description: "Start the Ralph autonomous agent loop to implement all user stories from a PRD. Creates fresh sessions per iteration, maintains memory via git + progress.txt."
user-invocable: true
---

# Ralph - Autonomous Agent Loop

Start the Ralph loop to autonomously implement all user stories from your `prd.json`.

## Prerequisites

1. **prd.json exists** - Create with `/prd` then `/ralph-convert`
2. **Quality checks work** - Typecheck, lint, tests should run
3. **Clean git state** - Commit or stash pending changes

## Usage

```bash
# From your project directory
~/.claude/scripts/ralph.sh

# With options
~/.claude/scripts/ralph.sh --max-iterations 20
~/.claude/scripts/ralph.sh --prd ./tasks/prd.json
```

## How It Works

```
┌─────────────────────────────────────────┐
│           Ralph Loop                     │
├─────────────────────────────────────────┤
│  1. Read prd.json                       │
│  2. Pick next incomplete story          │
│  3. Spawn fresh Claude session          │
│  4. Implement ONE story                 │
│  5. Run quality checks                  │
│  6. If pass → commit + mark complete    │
│  7. Update progress.txt with learnings  │
│  8. Loop until all stories pass         │
└─────────────────────────────────────────┘
```

## Memory Between Iterations

Each iteration starts fresh, but memory persists through:
- **Git history** - See what was done
- **progress.txt** - Learnings and patterns
- **prd.json** - Which stories are done (`passes: true`)

## Quick Start

```bash
# 1. Create PRD from feature idea
/prd "Add user authentication with OAuth"

# 2. Convert to prd.json
/ralph-convert tasks/prd-user-authentication.md

# 3. Start the loop
~/.claude/scripts/ralph.sh --max-iterations 15
```

## Stopping Ralph

- **Natural completion**: All stories pass → `<promise>COMPLETE</promise>`
- **Max iterations**: Reaches limit, check progress.txt
- **Manual stop**: Ctrl+C the script

## Tips

1. **Right-size stories** - Each must fit in ONE context window
2. **Order by dependency** - Schema before backend before UI
3. **Verifiable criteria** - "Button shows modal" not "works correctly"
4. **Include typecheck** - Every story should have "Typecheck passes"

## Files

| File | Purpose |
|------|---------|
| `prd.json` | User stories with pass/fail status |
| `progress.txt` | Accumulated learnings |
| `archive/` | Previous ralph runs |
