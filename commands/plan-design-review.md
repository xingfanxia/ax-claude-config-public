---
description: Review implementation-plan design completeness across seven dimensions and relevant interaction states. Apply plan improvements only when requested.
---

Use the installed `plan-design-review` skill when available, following the
user's requested review or plan-edit scope. In a Claude installation its normal
path is `~/.claude/skills/plan-design-review/SKILL.md`; the portable source is
[AX-skills/plan-design-review](https://github.com/xingfanxia/AX-skills/tree/main/plan-design-review).

Review information architecture, interaction states, user journey, design
specificity, design-system alignment, responsive/accessibility behavior, and
unresolved decisions. Scores are optional diagnostics, not a seven-pass gate.
Use applicable loading/empty/error/success/partial states to expose concrete
gaps. This reviews a plan, not live sites or product code.

For review-only requests, return findings. For requested plan improvements,
apply clear reversible fixes and batch consequential choices with a
recommendation. Continue independent work while awaiting input. Do not ask
whether to perform the already requested review.
