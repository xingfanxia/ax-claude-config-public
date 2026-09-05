---
name: big-task
description: Coordinate an engineering workflow when the user explicitly invokes big-task or requests an end-to-end engineering cycle. Scale planning, implementation, review, and verification to actual risk and stop at the requested deliverable.
---

# Big Task

Carry the requested engineering outcome through implementation and verification.
This public adapter follows the portable [AX-skills contract](https://github.com/xingfanxia/AX-skills/tree/main/big-task)
and keeps this repository's optional GSD entrypoints.

## Scope and working contract

Read the request, existing authorization, repository instructions, relevant
source, manifests, and tests. Preserve accepted decisions and user-owned work.
A planning or review request remains read-only unless edits are requested.
Invocation does not authorize commit, push, PR, remote messages, merge,
deployment, memory promotion, or cleanup.

Continue authorized phases without repeated approval. Resolve routine
reversible choices from established patterns. Prepare concrete options for a
missing consequential decision and continue independent work while awaiting it.
Respect explicit sign-off and stop instructions.

Keep the outcome, acceptance criteria, ownership, verification, and material
unknowns visible in a short plan. Reuse existing plans; persist new artifacts
only when dependencies or continuity need them. Select depth from ambiguity,
reversibility, blast radius, and user/data impact. File counts, project labels,
and the presence of a database do not determine a lifecycle.

## Execute and verify

Implement a clear change directly. For dependent deliverables, execute the
accepted dependency order. Resolve compatibility, transaction, permission, and
public-contract invariants before consequential changes. Investigate unproven
feasibility before expensive implementation.

Delegate independent bounded work when it improves speed or quality. Keep
writers disjoint and coupled changes sequential. Every Codex role uses
`gpt-6-astra` with `xhigh`; Claude-compatible dispatch inherits the supported
caller settings under [agent-routing](../../rules/agent-routing.md).
The coordinator integrates evidence and owns completion.

Run checks that exercise the changed behavior and required repository
contracts. Add regression tests for demonstrated failures when useful; reuse
passing evidence until the diff or uncertainty changes. Do not add generic
coverage gates, reviewer counts, or repeated full-suite runs.

For visual changes, inspect affected rendered screens and states against the
accepted design reference. Record specific PASS / FLAG / BLOCK findings when
useful. Fix supported defects within scope; resolve material unknowns before
claiming the affected criterion complete. Static text matching does not verify
visual fidelity.

Use the [local GSD adapter](references/local-gsd-adapter.md) only when the user
selects GSD or existing accepted phase contracts make that engine useful.
Do not bootstrap it or chain unrelated skills for an ordinary feature.

## Finish

Finish every authorized acceptance criterion and report evidence, or identify
the concrete unresolved blocker. A phase boundary is not an endpoint when
authorized work remains. Update directly affected inaccurate documentation;
do not make broad cleanup or memory writes a final phase.

Honor commit, push, PR, merge, and deployment only when in scope. Use repository
conventions for reviewable commits and PR format. Remote bot/review messages
require explicit authorization. Local success does not prove remote checks or
deployment.

Return the changed deliverable, meaningful verification, and material limits.
[Workflow rules](../../rules/workflow.md) retain the four GitHub feedback
surfaces and task-shaped review discipline.
