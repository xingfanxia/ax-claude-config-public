---
description: Sync ~/.claude to the public mirror at github.com/<user>/ax-claude-config-public. Triggers: /publish-public, "publish public", "sync public repo", "ship to ax-claude-config-public", "preview public sync" (→ dry-run).
---

# /publish-public

Sync the curated, sanitized public mirror of `~/.claude` to `github.com/<user>/ax-claude-config-public`.

## When to invoke

User says any of:
- `/publish-public`, `/publish-public preview` (dry-run)
- "publish public", "sync public repo", "ship to ax-claude-config-public"
- "preview public sync" → dry-run mode

## Workflow

1. **Detect mode.** If user said "preview" or "dry run", set `DRY_RUN=1`.

2. **Run sync.**
   - Dry-run: `bash scripts/sync-public.sh --dry-run`
   - Real: `bash scripts/sync-public.sh`
   - On non-zero exit: surface the audit findings exactly as printed. Do NOT propose adding the leaked term to a whitelist — recommend editing the source skill (per spec § "Audit policy"). Stop.

3. **Show changes.**
   ```bash
   cd "$PUBLIC_DIR" && git status --short
   git diff --stat | head -50
   ```
   Categorize the diff: `N added, M modified, K removed` per directory (skills/, agents/, commands/, hooks/, etc.). Never dump the full diff for a first sync (200+ files unreviewable). If the user wants detail on a specific path, drill in then.

4. **Determine if first sync or routine sync.**
   - First sync (zero non-bootstrap commits in public repo): proceed with **staged push** (step 6a).
   - Routine sync: proceed with normal commit + push (step 6b).

5. **Compose commit message** (template, NOT free-form):
   ```
   chore(public-sync): {N} files updated ({A} added, {M} modified, {D} removed)

   Categories: skills:+{x}/~{y} agents:+{p}/~{q} commands:+{r}/~{s} hooks:+{t}/~{u}
   Source commit: {git -C ~/.claude rev-parse --short HEAD}
   ```
   Counts come from `git diff --stat`, not LLM inference. Show the message to AX before commit.

6a. **First-sync staged push:**
   ```bash
   cd "$PUBLIC_DIR"
   git checkout -b draft/initial-sync
   git add -A
   git commit -F /tmp/sync-msg.txt
   git push -u origin draft/initial-sync
   gh pr create --base main --head draft/initial-sync \
     --title "Initial sync from private ~/.claude" \
     --body "Automated first sync. Diff is here for off-line review before merging to main."
   ```
   Report: PR URL. Do NOT auto-merge. AX merges manually after reviewing in GitHub UI.

6b. **Routine sync push:**
   ```bash
   cd "$PUBLIC_DIR"
   git add -A
   git commit -F /tmp/sync-msg.txt
   git push origin main
   ```
   Report: pushed commit hash + remote URL.

## Sign-off gate

Before committing (any mode), surface a ≤10-line summary to AX:
- Files added / modified / removed
- Audit verdict (Tier 1 + Tier 2)
- Source commit SHA
- Mode (first sync staged push / routine sync)

Then proceed only on AX confirmation. Per AX rules, do not ask for line-by-line review — just confirm the action.

## What this command does NOT do

- Does NOT auto-merge the staged-push PR.
- Does NOT force push.
- Does NOT push if audit fails.
- Does NOT delete files in public without explicit AX confirmation (Phase B.5 prune step in sync-public.sh prints candidates only).
- Does NOT modify README / INSTALL / docs/ATTRIBUTION (preserved files).
