# Workflow Process

## Debugging — Root Cause Only (CRITICAL)

NEVER apply a fix that patches symptoms without addressing root cause.

Before writing any fix, state: (1) **Root cause** — why does this bug exist? (2) **The correct fix** — eliminate the source, not the symptom.

*"Does this make the bug impossible, or just less likely?"* If "less likely" — keep digging.

**Search before debugging.** Before spending 2+ steps on an unfamiliar error, search online or spawn a research subagent.

### Four-Phase Debugging

1. **Investigate** — reproduce, check `git diff`, trace data flow backward. Log at component boundaries in multi-component systems.
2. **Pattern** — find a working example in the codebase, list every difference.
3. **Hypothesis** — one at a time. Wrong hypothesis → new hypothesis, don't stack fixes.
4. **Implement** — failing test → fix → verify, no regressions.

**3+ failed fixes = question architecture.** Discuss with the user before fix #4.

### Supporting Techniques

Replace arbitrary `sleep`/`setTimeout` with condition polling. Only use timeouts for actual timing behavior (debounce, throttle).

When fixing bugs caused by invalid data, validate at every layer: entry point, business logic, environment guards, debug instrumentation. Single validation fixes the bug; multiple layers make it impossible.

---

## Git

Conventional commit types: `feat`, `fix`, `refactor`, `docs`, `test`, `chore`, `perf`, `ci`. (Claude Code's default system prompt covers format, HEREDOC, and PR analysis.)

### PR Review & CI Loop

After opening a PR, run this self-healing loop. **Use `Skill(skill="pr-fix-loop")` rather than ad-hoc polling — the comment-surface logic is already baked in.**

1. **Setup**: Create GitHub issue if needed. Open PR linking issue (`Closes #<issue>`). **Trigger `@claude` review via a SEPARATE issue comment POST — `@claude` mention in PR body does NOT trigger the bot.** Set up 10-min cron monitor.
   ```bash
   gh api repos/{owner}/{repo}/issues/<pr>/comments \
     -f body='@claude please review this PR'
   ```
2. **Each tick**: Poll **all four surfaces**. `@claude` review posts as an **issue comment, NOT a formal review** — checking only `reviews` returns empty and produces false "no review yet" declarations.
   ```bash
   gh pr checks <pr>                                      # CI
   gh api repos/{owner}/{repo}/pulls/<pr>/reviews         # formal reviews (often empty even when reviewed)
   gh api repos/{owner}/{repo}/pulls/<pr>/comments        # inline file:line comments (Qodo, CodeRabbit)
   gh api repos/{owner}/{repo}/issues/<pr>/comments       # PR-thread comments — CLAUDE BOT POSTS HERE
   ```
3. **If failures/comments**: Fix **all** findings (per Review Discipline — severity ≠ skip-license; nit / low / informational still get fixed). Commit+push, reply to resolved comments, re-request `@claude` review by POSTing **another** comment to `issues/<pr>/comments` (replies/edits to existing comments do NOT re-trigger).
4. **If all green**: Report success, suggest merging.
5. **Auto-cleanup**: If PR is MERGED or CLOSED, delete cron and stop.

**Anti-pattern:** `gh pr view <pr> --json reviews,reviewDecision` alone — misses the most common review surface (issue comments). Always include `issues/<pr>/comments`.

---

## Process Ladder

Scale process to change size. Not every change needs full design → plan → review.

| Tier | When | Process |
|------|------|---------|
| **1: Hotfix** | Typo, config, one-liner | Fix on branch → test → merge |
| **2: Bug Fix** | User-reported, regression | Write failing test (TDD RED) → fix root cause (GREEN) → full suite → PR |
| **3: Small Feature** | New endpoint, component | `/big-task` (light mode) → TDD → review → PR |
| **4: Large Feature** | New sub-app, major refactor, new system | `/big-task` (full mode, GSD-backed) → phases → 8-track cleanup → PR |

### Big Task Auto-Trigger

Tier 3/4 tasks auto-invoke `/big-task` **without asking**. Detect when the user:
- Says "build / implement / add / create [feature | page | endpoint | component | system]"
- Says "refactor [system | module]"
- Describes work that will touch 3+ files or introduce new functionality
- Involves schema changes or migrations (always tier 4 regardless of file count)

Skip auto-trigger for tier 1/2, questions, analysis-only requests, single-function changes.

**User overrides:** "skip workflow", "just do it directly", "quick and dirty" → drop to direct execution.

| Signal | Tier |
|--------|------|
| Touching 1-2 files | 1-2 |
| Touching 3-10 files | 3 |
| Touching 10+ files or multiple packages | 4 |
| Schema/migration involved | 3-4 |

### Non-Negotiables (All Tiers)

- Existing tests must pass before merging
- No silent failures — errors must be loud
- i18n — all user-facing strings through the i18n system
- **Knowledge sync** — before declaring task completion or final commit on tier 1/2 work, invoke `Skill(skill="neat-freak")` to reconcile docs/memory against changes. Skill is idempotent (no-ops cleanly when nothing drifted), so re-running is cheap. **Skip only for**: typo / one-character fixes, throwaway exploratory work, or work that was itself a docs edit. Do NOT skip because "the change feels small" — small changes still affect integration guides, route lists, env-var tables. **Tier 3/4 via `/big-task` already handles this in Phase 2f / Phase 5 — don't double-trigger.** *Hook-enforced globally by `~/.claude/hooks/neat-freak-reminder.sh` (Stop hook). Fires only when ALL of these hold: (1) at least one non-memory file was modified, (2) at least one wrapup signal trips — handoff/wrapup keyword in the **last 3 user messages** (`handoff`, `wrap up`, `sync up`, `tidy up`, `ship it`, `we're done`, `ready to merge`, `/sync`, `/neat`, `交接`, `整理一下`, `收尾`, `同步一下`, etc. — full set in the hook script), or a `gh pr (create|merge|ready|edit|comment|review|close)` command ran, AND (3) the agent's last message does not look mid-flight (no closing `?` in the last 300 chars, no `await`/`pending`/`before coding` patterns in the last 1500 chars). The hook does NOT trip on file-count alone — active mid-session work won't fire it. Auto-skips memory-only edits, sessions where neat-freak already ran, and the harness Stop-loop. **When it fires, the default action is to run the skill — "not at completion" / "awaiting decision" / "will run later" / "feels small" are NOT valid skip reasons.** Disable temporarily by removing the entry under `hooks.Stop` in `~/.claude/settings.json`; tune the wrapup keyword regex (`wrapup_pattern`) inside the script.*

---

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

---

## Review Discipline (CRITICAL)

**AX does not review work — neither code nor long-form artifacts (plans, specs, designs, roadmaps).** The agent runs multipass review on ALL artifacts end-to-end before declaring done.

Never ask "want to review?", "should I check this?", "ready for your review?", "looks right?", "let me know if this plan looks right?" — those outsource the agent's own quality gate. AX does not review code, and does NOT read 1000-line plan files.

**The only things AX reviews:**

- **Explicit sign-off gates** AX has set ("approve plan before execution") — surface a **concise summary** (≤10 lines: objective, scope, risks, acceptance criteria), NEVER the full PLAN.md or ROADMAP.md
- **Critical Decision Triggers** (see `/big-task` Phase -1): irreversible architectural choice; money / secrets / PII boundary; requirements ambiguity that would invalidate shipped work; user-facing breaking change

### Multipass chain — code review (scale to tier, never below minimum)

| Tier | Required passes |
|------|-----------------|
| **1: Hotfix** | Self-review checklist |
| **2: Bug fix** | Self-review + `code-reviewer` agent |
| **3: Small feature** | Self-review + `code-reviewer` agent + domain pass (`/code-review`, `python-review`, `go-review`, etc.) |
| **4: Large feature** | `/big-task` and `/ship` already enforce multipass — do not duplicate |

**Add passes (any tier) when triggers fire:**

| Trigger | Pass |
|---------|------|
| Auth, secrets, user input, API endpoints | `security-reviewer` agent / `/security-review` |
| Frontend / UI changes | `plan-design-review` skill, visual audit |
| Mobile-sensitive UI / responsive changes | `chrome-devtools-mcp emulate_device` capture (iPhone 14 Pro / Pixel 7 / iPad) BEFORE declaring done |
| Perf-sensitive UI (animations, transitions, reflow-heavy layouts, font-loading) | `chrome-devtools-mcp performance_start_trace` — wall-clock numbers, not vibes |
| Schema / migration | `database-reviewer` agent |
| New tests added | Verify behavior assertions, not mock-existence |

### Multipass chain — plan / spec / design artifacts

Same rule applies to long-form artifacts. AX never reads them; agent runs the appropriate checker autonomously and fixes findings until clean.

| Artifact | Auto-review chain |
|----------|-------------------|
| `gsd-plan-phase` output (PLAN.md) | `gsd-plan-checker` (autonomous goal-backward verification) → fix loop |
| Roadmap (ROADMAP.md) | `gsd-roadmapper` self-validation + `gsd-analyze-dependencies` |
| UI spec (UI-SPEC.md) | `gsd-ui-checker` (BLOCK / FLAG / PASS verdicts, auto-loop) |
| AI spec (AI-SPEC.md) | `gsd-eval-planner` self-loop |
| Long-form design plan / proposal | `plan-design-review` skill (rates 7 dimensions, detects AI slop) |
| Inline plan in conversation (≤1 page tier 3) | self-review checklist |

If a sign-off gate IS set, surface a ≤10-line summary (objective, scope, risks, acceptance criteria) — never the full document. AX scans summaries; they don't read full plans.

### Fix all findings, regardless of severity

**Severity controls *how*, never *whether*.** Every finding from any pass gets fixed — CRITICAL / HIGH / MEDIUM / LOW / NIT / INFORMATIONAL all route to a fix. Severity only routes the work:

- **Inline (main thread)** — ≤2 files, mechanical change, ≤500 LOC to read
- **Opus subagent** — 3+ files, deep refactor, unfamiliar domain, or concurrency / security / payment / auth code (regardless of size)

The audit already paid the cost of finding the issue. Declining to act on output you already paid for is pure waste — and accumulates as drift. The only legitimate defer: **pre-existing pattern in files outside the current diff** — and even that goes on a `TodoWrite` follow-up, never a forget-list.

Applies to all surfaces: self-review, `code-reviewer`, domain reviewer, triggered passes, AND PR-bot reviews (`@claude`, Qodo, CodeRabbit). "Non-blocking" in a bot's framing means "won't auto-block merge" — it does NOT mean "skip it." Fix it.

Findings → fix → re-run from that pass forward. Loop until clean.

### After review + fix → continue autonomously

When the multipass chain completes (all findings fixed, chain clean), proceed to the next stage **automatically**. Never ask "ready to continue?", "move to next phase?", "go ahead with Y?" — autonomous progression is the default after review.

**Context-aware checkpoint threshold:**

- **Context usage < 40%** → continue silently. Plenty of headroom; asking is friction.
- **Context usage ≥ 40%** → you MAY surface a single concise checkpoint: "Phase X complete (Y% context used). Continue / compact / split?". This gives AX a chance to compact, request a workspace split, or push through — based on remaining session capacity, NOT on review approval.

The 40% threshold reflects session capacity as a real constraint — at very high usage, finishing the current task plus another may not fit. Below 40%, friction-asking burns AX's attention without buying anything.

This applies after every review+fix cycle — not just phase boundaries. Sub-task → review → fix → next sub-task, all autonomous when context allows.

### Confirm-before-action ≠ review

The only thing the agent asks AX is narrow authorization for **destructive external operations**:

- Apply DB migration, drop tables
- Force push, hard reset, amend published commits
- Send messages, post to channels, financial actions

One sentence, specific action ("Ready to apply migration 0008?"). Never bundled with review framing.

### Anti-patterns

1. **Outsourced review**: "Want me to continue or pause for your review?" — review is the agent's job
2. **One-pass declaration**: Single self-check called "review complete" — review is multipass, not one pass
3. **Tier-skipping**: Skipping `code-reviewer` because "the change feels small" — tier 2+ always gets it
4. **Bundled asks**: "Should I review and apply the migration?" — separate the operations
5. **Severity-as-excuse**: labeling nit / low / informational findings "non-blocking, won't fix" — the audit already paid to find it; severity routes how, not whether
6. **Plan-dump for review**: pasting a 1000-line PLAN.md / ROADMAP.md / spec into the conversation and asking AX "does this look right?" — same rule as code; agent runs `gsd-plan-checker` / `plan-design-review` / `gsd-ui-checker` autonomously. If a sign-off gate exists, surface a ≤10-line summary, never the full doc

---

## Subagent Operations

### When to Spawn vs Do Directly

**Spawn** when: work is genuinely parallelizable (multiple independent investigations, distinct file ownership across 3+ files), a specialized model fits (haiku for lookups/formatting), background research while continuing other work, or the output will be high-bulk and low-signal (raw logs, HTML dumps, verbose CLI output) where you only want the finding.

**Direct** when: sequential work on 1-N known files, single investigation (even if deep), signal-rich content you'll reference again (source code, configs, focused docs), images/screenshots.

**Signal-density test:** "Will I re-read this or just skim for one answer?" Re-read → direct. Skim for one answer → subagent returns the answer, not the noise.

### Background vs Foreground

- **Background** (`run_in_background=true`): long-running research that runs while main session continues — cannot receive permissions
- **Foreground parallel** (multiple Task calls in same message): can receive permissions, use for genuinely parallel implementation

### Model Selection

| Task complexity | Model |
|-----------------|-------|
| Simple lookup, formatting, summarization | `haiku` |
| Standard implementation, debugging | `sonnet` |
| Complex reasoning, architecture, multi-step planning | `opus` (REQUIRED) |

When in doubt, use Opus.

### Subagent Protocols

- Status reporting: **DONE** / **DONE_WITH_CONCERNS** / **NEEDS_CONTEXT** / **BLOCKED**. Never ignore an escalation or retry the same model without changes.
- Self-review before reporting: (1) Completeness (2) Quality — names clear? (3) Discipline — no overbuilding? (4) Testing — tests verify behavior, not mock existence?
- When leading a team: delegate mode — lead coordinates, teammates implement. Each teammate owns distinct files. Frame subagent tasks as file operations, not response requests.

### Research Overlap Targets

| Task type | Overlap target |
|-----------|---------------|
| Research / investigation | **30-50%** topic overlap between agents |
| Code implementation | **0-20%** overlap (distinct file ownership) |

The value of multi-agent is **parallelism and model specialization**, not context offloading. Spawn because work can run concurrently, not because the main session is "too full."

### Anti-Patterns

1. **Unnecessary Delegation**: Spawning a subagent for signal-rich, sequential work the main session could do in-line — adds latency and round-trips for no gain
2. **Noise Stuffing**: Dumping raw logs, huge HTML, or verbose CLI output into the main session when you only want one finding — delegate and ask for the answer
3. **Scope Creep**: "While I'm here" changes not in plan
4. **Post-Research Direct Edits**: After parallel research returns, spawn implementation agents if the work is still parallelizable
5. **Polling Background Agents**: Wait for system notification, never poll in a loop
