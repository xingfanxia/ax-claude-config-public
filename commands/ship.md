---
description: Prepare and deliver the requested branch or PR with repository-required verification and reviewable commits. Merge, deployment, and remote review messages follow the current task's authorization.
---

# Ship

Resolve the requested endpoint from `$ARGUMENTS` and the conversation.
`/ship` without a narrower request means prepare the current feature branch
for PR delivery. “Prepare release” or review-only wording may stop at a local
artifact. Preserve user-owned changes and existing authorization.

Inspect branch/base, current diff, existing PR, and repository release rules.
Complete the authorized delivery without repeated phase approval. Merge the
base only if the branch workflow requires it and the operation is authorized;
handle conflicts without discarding user work.

Run required checks and tests that exercise the changed behavior. Reuse
passing evidence until the diff or unresolved risk changes. Do not bootstrap
tests, audit every code path, impose a coverage percentage, or add reviewers
based on diff size. Use focused independent review for a concrete consequential
claim.

Apply version bumps and changelog changes when the repository's release
contract calls for them. Choose logical, reviewable commits. Execute authorized
commit, push, and PR creation phases; return the PR URL and verification.
Merge, deployment, and remote bot/review messages require their own task
authority and are not implied by PR delivery.

If `~/.claude/skills/ship/SKILL.md` is installed, inspect it for useful
provider mechanics while preserving this command's scope. Its presence does
not authorize extra lifecycle steps. Follow
[workflow rules](../rules/workflow.md) for the four PR feedback surfaces when
PR monitoring or fixes are requested.
