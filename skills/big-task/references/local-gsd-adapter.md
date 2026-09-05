# Local GSD adapter

Use only for a selected GSD workflow. These entrypoints wrap external
`~/.claude/get-shit-done/workflows/` and require the matching installed engine.
Check availability and version before invoking them. Do not invent a missing
tool or restore an archived capability to make a pipeline run.

| Existing need | Entry point |
|---|---|
| New project with accepted phase planning | `gsd-new-project` |
| Broad initial codebase map | `gsd-map-codebase` |
| Focused refresh of an existing map | `gsd-scan` |
| Roadmap dependencies | `gsd-analyze-dependencies` |
| Consequential unresolved phase context | `gsd-discuss-phase` |
| Executable phase plan | `gsd-plan-phase` |
| Wave-based phase implementation | `gsd-execute-phase` |
| Requested remaining-phase execution | `gsd-autonomous` |
| AI behavior contract and evaluation plan | `gsd-ai-integration-phase` |
| Requested phase review / fixes | `gsd-code-review` / `gsd-code-review-fix` |
| Authorized clean PR branch / PR delivery | `gsd-pr-branch` / `gsd-ship` |

Preserve existing PROJECT.md, REQUIREMENTS.md, ROADMAP.md, STATE.md, phase PLANs,
UI-SPEC.md, AI-SPEC.md, and their real acceptance contracts. Do not clobber
another milestone. Preserve dependency waves, literal optional-flag semantics,
checkpoints explicitly requested by the user, and required verification.

Mapping scope follows the information needed: use the broad map when its
architecture, conventions, testing, and concerns outputs are needed; use the
focused scan for a specific stale area. A permanent light/UI/heavy label should
not overrule evidence about the current change.

For locked design references, reuse the accepted design instead of creating a
second specification. Keep references accessible to the workers, with local
copies when the task permits copying and temporary links would break. Render
affected routes, themes, and interaction states. Use pixel comparisons when an
existing visual regression setup or a demonstrated regression risk warrants it;
screen count does not set reviewer count.

Use the uniform Codex Astra/`xhigh` policy from
[agent-routing](../../../rules/agent-routing.md). External GSD profile defaults
must not lower a worker's model or reasoning. Claude tool syntax is illustrative
only; dispatch through capabilities the active host actually supplies.

The selected execution range and acceptance criteria determine completion.
Milestone cleanup, memory promotion, commit, push, PR, bot messages, merge,
and deployment remain subject to the current task's authority even when an
external workflow documents them as later steps.
