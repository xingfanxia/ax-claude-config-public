---
description: "Ship workflow: merge base, run tests, coverage audit, multi-pass review, version bump, changelog, bisectable commits, PR creation. Fully automated."
---

# Ship

This command invokes the **/ship** skill -- a fully automated ship workflow that takes your feature branch from "code complete" to "PR created" with zero hand-holding.

## What This Command Does

1. **Detects base branch** -- checks existing PR or repo default
2. **Pre-flight** -- verifies you're on a feature branch, shows what's being shipped
3. **Merges base** -- fetches and merges the base branch so tests run against merged state
4. **Bootstraps test framework** -- if no tests exist, sets up the right framework for your runtime
5. **Runs tests** -- executes all test suites in parallel, stops on failure
6. **Test coverage audit** -- traces every codepath in the diff, draws ASCII coverage diagrams, generates tests for gaps
7. **Pre-landing review** -- two-pass review (critical + informational), auto-fixes trivial issues, asks about serious ones
8. **Adversarial review** -- auto-scales by diff size: skips for small diffs, subagent review for medium, multi-pass for large
9. **Version bump** -- auto-picks MICRO/PATCH, asks for MINOR/MAJOR
10. **CHANGELOG** -- auto-generates from commit history and diff
11. **Bisectable commits** -- splits changes into logical, independently-valid commits
12. **Verification gate** -- re-runs tests if any code changed during the process
13. **Push + PR** -- pushes with upstream tracking, creates PR with full summary

## When to Use

- When your code is ready and you want to ship it
- When you say "ship", "ship it", "ready to ship", or "prepare release"
- When you want a thorough pre-merge review without running separate commands

## How It Works

This is a **fully automated, non-interactive** workflow. It only stops for:
- Being on the base branch (abort)
- Merge conflicts that can't be auto-resolved
- Test failures
- Review findings that need your judgment (security issues, architectural concerns)
- MINOR or MAJOR version bumps (asks for confirmation)

Everything else runs straight through. The goal: you say `/ship`, next thing you see is the PR URL.

Read the full skill at: `~/.claude/skills/ship/SKILL.md`
