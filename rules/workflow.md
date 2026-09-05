# Workflow Process

## Scope and follow-through

Infer the intended outcome from the current request and accepted conversation
context. Continue authorized work until its acceptance criteria are met.
Corrections steer the task; a status question does not cancel it. Preserve
user-owned changes and explicit stop, review-only, commit, PR, and deployment
boundaries.

Skills provide domain guidance. They do not authorize a larger lifecycle.
Use `big-task` when explicitly invoked or when the user requests an end-to-end
engineering cycle. Ordinary features, refactors, schemas, and file counts do
not trigger it. Use a short plan when dependencies or uncertainty need it;
do not create a planning tree for routine edits.

Resolve routine reversible choices from source and established patterns.
Ask for consequential missing input only when it changes the result, and
complete independent authorized work while waiting. Existing authorization
does not expire at a phase boundary. If an instruction causes a pause, cite
the exact file and rule and distinguish a real requirement from interpretation.

## Debugging

Inspect source and reproduce the observed failure where practical. Trace data
and control flow across the relevant boundary; compare a working case when it
helps. State the supported root cause, implement the requested fix, and verify
the failure mode. A diagnose-only request ends with evidence and explanation.

Use falsifiable hypotheses for unclear bugs. When attempts fail, revisit the
model of the system and gather a discriminating observation instead of stacking
patches. An arbitrary attempt count does not require a user gate. Search current
official documentation when the error depends on unfamiliar external behavior.
Validate at the owning boundary; do not duplicate checks at every layer without
a distinct invariant. Prefer condition polling over arbitrary waits.

## Verification and review

Run required project checks and the smallest meaningful validation of changed
behavior. Add regression tests when they protect a demonstrated failure mode.
Do not bootstrap a test framework, impose a coverage percentage, or run every
suite for a reversible documentation/configuration change.

Reuse passing evidence until a material diff, failure, or unresolved concern
invalidates it. Review the result against acceptance criteria. Add independent
review for a named uncertain or consequential claim; there is no fixed reviewer
count or tier-based chain.

Useful specialist checks depend on the changed contract:

| Contract | Relevant evidence |
|---|---|
| Permissions, credentials, private data, payment, destructive persistence | Focused security/boundary review |
| Schema compatibility or transaction behavior | Database review and migration/rollback evidence |
| Responsive UI | Rendered affected routes and meaningful viewport/state changes |
| UI performance | Browser trace or measurement of the reported bottleneck |
| Plan or spec completeness | Applicable plan, design, UI, or evaluation checker |

GSD's PLAN.md, ROADMAP.md, UI-SPEC.md, AI-SPEC.md, and verification artifacts
remain valid contracts when that workflow is selected. Use the relevant checker
to answer a concrete readiness question; do not run every checker for every
artifact. Review-only work produces findings. For authorized fixes, validate
findings, fix reproducible in-scope defects, and explain rejected or out-of-scope
recommendations. Severity alone neither proves a finding nor authorizes a fix.

Update documentation made inaccurate by the change. Broad cleanup, codemap
regeneration, and memory promotion require relevant scope or demonstrated drift;
`neat-freak` is not an automatic completion gate.

## Git and PR work

Use conventional commits (`feat`, `fix`, `refactor`, `docs`, `test`,
`chore`, `perf`, `ci`) when committing is authorized. Choose logical,
reviewable units. A workflow name does not itself request merge or deployment.

For an authorized PR-fix/CI workflow, use an available `pr-fix-loop` skill
that preserves this scope. Read all four feedback surfaces:

```bash
gh pr checks <pr>
gh api repos/{owner}/{repo}/pulls/<pr>/reviews
gh api repos/{owner}/{repo}/pulls/<pr>/comments
gh api repos/{owner}/{repo}/issues/<pr>/comments
```

Bot reviews can arrive as issue comments; formal reviews alone are insufficient.
Inspect current head SHA, pending checks, and provider feedback. Use bounded
polling or an available event monitor appropriate to the requested duration;
no fixed waiting period proves review is complete. Stop task-owned monitoring
when the PR is closed/merged or the user stops it.

Apply validated fixes and authorized commit/push phases. Post review requests,
bot mentions, replies, or other remote messages only with explicit session
authorization. A configured bot is not permission to message it. When such a
request is authorized, verify that provider's actual trigger surface; a mention
in the PR body may not trigger an issue-comment bot.

## Naming Conventions

For multi-step work — roadmaps, phase plans, GSD trees, milestone tracking, project memory, PR titles, todo lists — use **`<MILESTONE>-<N>: <description>`**.

✅ `WDK-1: Production cutover`, `WDK-2: Cancel admin endpoint`, `DocParse-1: Parsing migration`
❌ `Stage D Phase A`, `Stage D Phase 2`, `Stage F Phase 2`

**Rules:**
- Milestone is a mnemonic that names the actual feature / product (`WDK`, `DocParse`, `Auth`) — never a position in an alphabet
- Ordinal is within-milestone — adding `WDK-6` doesn't shift `DocParse-1`
- **Never stack two letter axes** (e.g., `Stage A–F` top + `Phase A/B` sub). They collide visually and break catastrophically under renumbering — when "Stage D" was originally "Stage E," the same letter meant different items depending on doc date
- Apply to any work tracker that has both grouping and ordering: roadmap items, GSD phase trees, plan file headings, PR titles, todo entries, memory file names

**Migration:** rename old `Stage X Phase Y` references when you encounter them in files you're already editing. Don't open dedicated rename-only PRs — fold the rename into the next PR that touches the file. New work uses the new convention from day one.

## Persistent goals

Use `/goal` only when the user explicitly requests a persistent goal. Follow
the current runtime's create/read/update/cancel contracts; do not assume a
particular evaluator model, context threshold, or cross-session behavior.
Preserve the user's objective, budgets, and stop conditions. Report evidence,
not milestone prose, when marking completion.

Use [autonomous-grind](../skills/autonomous-grind/SKILL.md) for requested
persistent follow-through. Native Codex controls and the optional legacy Claude
hook adapter are separate. Do not install hooks or create Claude markers in
Codex. Monitoring unchanged external state is expected, not a blocker.

## Subagent Operations

Use [agent-routing.md](agent-routing.md) for the uniform Astra/`xhigh` policy.
Keep tightly coupled and simple work direct. Delegate independent bounded
investigation, implementation, or a consequential review claim when parallel
work improves speed or quality. Parallel tool calls suffice for independent
mechanical lookups.

Give each child the outcome, inputs, owned files, mutation authority,
acceptance evidence, and return condition. Keep writers disjoint; isolate
worktrees only when shared state would conflict. The coordinator may implement
and integrate as well as delegate.

Return concise findings with paths and evidence, using `DONE`,
`DONE_WITH_CONCERNS`, `NEEDS_CONTEXT`, or `BLOCKED` when useful.
Inspect escalations and results before continuing. Repeated failure calls for
a better observation or direct takeover, not a lower model or another generic
reviewer. Do not use context percentages, output quotas, or agent count as
quality evidence.
