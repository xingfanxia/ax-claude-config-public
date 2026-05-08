---
description: "Create a complete design system through structured consultation: typography, colors, spacing, motion, layout. Outputs DESIGN.md + interactive HTML preview."
---

# Design Consultation

This command invokes the **/design-consultation** skill to create a complete design system for your project.

## What This Command Does

1. **Gathers context** -- reads your codebase (README, package.json, existing components) to understand what you're building
2. **Researches your space** (optional) -- uses WebSearch + Jina Reader to analyze what competitors and top products in your category look like
3. **Proposes a complete design system** -- aesthetic direction, typography, color palette, spacing, motion, and layout as one coherent package, with SAFE/RISK breakdown
4. **Generates an interactive HTML preview** -- a self-contained page at `docs/design/design-preview.html` showing fonts, colors, UI mockups with light/dark mode toggle
5. **Writes DESIGN.md** -- your project's design source of truth, referenced by all future UI work
6. **Updates CLAUDE.md** -- ensures all future Claude Code sessions respect the design system

## When to Use

- Starting a new project's UI with no existing design system
- Creating brand guidelines for a product
- Wanting a structured design consultation with opinionated recommendations
- When asked to "design system", "brand guidelines", or "create DESIGN.md"

## How It Works

This is a **conversation, not a form**. The skill proposes, you adjust. At any point you can drop into chat to discuss any design decision. The skill will:
- Make opinionated recommendations with rationale
- Show safe choices (category baseline) and creative risks (where your product stands out)
- Validate coherence when you change individual sections
- Never block on a disagreement -- your final choice wins

Read the full skill at: `~/.claude/skills/design-consultation/SKILL.md`
