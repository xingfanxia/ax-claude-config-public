# Orchestrate

`/orchestrate [feature|bugfix|refactor|security|custom] [task-description]`

Coordinate the requested work using direct execution and bounded agents where
independence improves speed or quality. The mode describes the work; it does
not select a fixed chain, model tier, or permission set.

| Mode | Useful focus |
|---|---|
| feature | Acceptance criteria, implementation, and changed behavior |
| bugfix | Reproduction, causal evidence, and regression protection |
| refactor | Preserved behavior, ownership, and compatibility |
| security | The named trust boundary and concrete exploit/failure paths |
| custom | The user's selected roles and ordering |

Use [agent-routing](../rules/agent-routing.md): every Codex role uses
`gpt-6-astra` with `xhigh`. Claude-compatible agent metadata inherits
supported caller settings. Resolve available tools instead of copying another
host's dispatch syntax.

Give each child the objective, raw inputs, owned files, allowed mutations,
acceptance evidence, and return condition. Parallelize independent tasks with
disjoint writers; keep dependent work sequential. Keep handoffs in task results
unless a persistent artifact is useful for continuity.

Read returned evidence, resolve contradictions, and integrate changes. The
coordinator retains the whole objective and may implement directly. A named
consequential claim can warrant independent review; generic quality/security/
architecture rosters are not a completion ritual.

Run required project checks and meaningful checks of changed behavior. Do not
repeat passing tests between every agent without a new diff or unresolved risk.
A review request remains read-only; invocation does not authorize commits,
remote messages, PRs, merge, deployment, or cleanup.

Return the outcome, changed paths, verification, and material limitations.
For example, `/orchestrate custom "architect,code-reviewer" "Review caching
invalidation"` requests those review responsibilities; it does not request
implementation or shipment.

$ARGUMENTS
