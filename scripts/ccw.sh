#!/bin/bash
# ccw - Claude Code Worktree
# Launch claude in an isolated git worktree for safe parallel sessions.
#
# Usage: ccw [claude-args...]
#   Creates a new worktree + branch, launches claude inside it.
#   On exit, offers to merge/push/keep/discard.
#
# Install: Add to shell profile:
#   alias ccw='bash ~/.claude/scripts/ccw.sh'
#   # or symlink: ln -s ~/.claude/scripts/ccw.sh /usr/local/bin/ccw

set -euo pipefail

# --- Checks ---

if ! git rev-parse --git-dir >/dev/null 2>&1; then
    echo "Error: Not in a git repository"
    exit 1
fi

# If already in a worktree (not the main tree), just launch claude directly
MAIN_WORKTREE=$(git worktree list --porcelain | head -1 | sed 's/worktree //')
CURRENT_DIR=$(git rev-parse --show-toplevel)
if [ "$CURRENT_DIR" != "$MAIN_WORKTREE" ]; then
    echo "Already in a worktree. Launching claude directly."
    exec claude "$@"
fi

# --- Create worktree ---

REPO_ROOT="$MAIN_WORKTREE"
REPO_NAME=$(basename "$REPO_ROOT")
REPO_PARENT=$(dirname "$REPO_ROOT")
TIMESTAMP=$(date +%Y%m%d-%H%M%S)
SHORT_ID=$(openssl rand -hex 3)
BRANCH_NAME="session/${TIMESTAMP}-${SHORT_ID}"
WT_DIR="${REPO_PARENT}/${REPO_NAME}-wt-${SHORT_ID}"

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Creating worktree..."
echo "  Branch: $BRANCH_NAME"
echo "  Path:   $WT_DIR"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Create worktree from current HEAD
git worktree add "$WT_DIR" -b "$BRANCH_NAME"

# --- Setup worktree environment ---
echo ""
echo "Setting up worktree environment..."

# Symlink root node_modules (avoids re-installing GBs of deps)
if [ -d "$REPO_ROOT/node_modules" ] && [ ! -e "$WT_DIR/node_modules" ]; then
    ln -s "$REPO_ROOT/node_modules" "$WT_DIR/node_modules"
    echo "  ✓ Symlinked root node_modules"
fi

# Symlink package-level node_modules (for workspaces with independent installs)
for pkg_nm in "$REPO_ROOT"/packages/*/node_modules "$REPO_ROOT"/apps/*/node_modules "$REPO_ROOT"/domains/*/node_modules; do
    [ -d "$pkg_nm" ] || continue
    rel="${pkg_nm#$REPO_ROOT/}"
    wt_parent="$WT_DIR/$(dirname "$rel")"
    wt_nm="$WT_DIR/$rel"
    mkdir -p "$wt_parent"
    [ -e "$wt_nm" ] || ln -s "$pkg_nm" "$wt_nm"
done
echo "  ✓ Symlinked package-level node_modules"

# Symlink .env files (shared with main repo — changes propagate automatically)
ENV_COUNT=0
while IFS= read -r env_file; do
    rel="${env_file#$REPO_ROOT/}"
    [ "$rel" = "$env_file" ] && continue  # strip failed (path outside REPO_ROOT)
    wt_env="$WT_DIR/$rel"
    mkdir -p "$(dirname "$wt_env")"
    # Skip if a real (non-symlink) file already exists (e.g. tracked in git)
    if [ ! -e "$wt_env" ] || [ -L "$wt_env" ]; then
        ln -sf "$env_file" "$wt_env"
        ENV_COUNT=$((ENV_COUNT + 1))
    fi
done < <(find "$REPO_ROOT" \
    \( -name "node_modules" -o -name ".git" -o -name ".claude" \) -prune \
    -o \( -name ".env" -o -name ".env.*" \) -not -type d -print \
    2>/dev/null)
echo "  ✓ Symlinked $ENV_COUNT .env file(s)"

echo ""
echo "Launching claude in worktree..."
echo ""

# --- Launch claude ---

cd "$WT_DIR"
# Run claude, capture exit code but don't fail on non-zero
claude "$@" || true
EXIT_CODE=$?

# --- Post-session cleanup ---

cd "$REPO_ROOT"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Session ended."
echo "  Branch: $BRANCH_NAME"
echo "  Path:   $WT_DIR"

# Detect main branch name
MAIN_BRANCH=$(git symbolic-ref refs/remotes/origin/HEAD 2>/dev/null | sed 's@^refs/remotes/origin/@@' || echo "main")

# Count commits ahead of main
AHEAD=$(git rev-list --count "${MAIN_BRANCH}..${BRANCH_NAME}" 2>/dev/null || echo "0")

# Check for uncommitted changes in the worktree
DIRTY=""
if [ -d "$WT_DIR" ]; then
    DIRTY=$(cd "$WT_DIR" && git status --porcelain 2>/dev/null || true)
fi

if [ -n "$DIRTY" ]; then
    echo "  WARNING: Uncommitted changes in worktree!"
    echo ""
    echo "  Uncommitted files:"
    cd "$WT_DIR" && git status --short 2>/dev/null | head -10
    cd "$REPO_ROOT"
    echo ""
fi

if [ "$AHEAD" = "0" ] && [ -z "$DIRTY" ]; then
    echo "  No new commits on session branch."
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    read -p "Clean up worktree? [Y/n] " response
    response=${response:-Y}
    if [[ "$response" =~ ^[Yy] ]]; then
        git worktree remove "$WT_DIR" 2>/dev/null || true
        git branch -d "$BRANCH_NAME" 2>/dev/null || true
        echo "Cleaned up."
    else
        echo "Kept worktree at: $WT_DIR"
    fi
else
    echo "  $AHEAD new commit(s) on session branch."
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo "What would you like to do?"
    echo "  m) Merge to $MAIN_BRANCH and clean up"
    echo "  p) Push branch to remote (for PR)"
    echo "  k) Keep worktree (work on it later)"
    echo "  d) Discard changes and clean up"
    echo ""
    read -p "Choice [m/p/k/d]: " choice

    case "${choice:-k}" in
        m|M)
            echo ""
            git checkout "$MAIN_BRANCH"
            if git merge "$BRANCH_NAME" --no-edit; then
                git worktree remove "$WT_DIR" 2>/dev/null || true
                git branch -d "$BRANCH_NAME" 2>/dev/null || true
                echo "Merged and cleaned up."
            else
                echo "Merge conflict! Resolve manually, then:"
                echo "  git worktree remove $WT_DIR"
                echo "  git branch -d $BRANCH_NAME"
            fi
            ;;
        p|P)
            echo ""
            git push -u origin "$BRANCH_NAME"
            echo "Pushed. Create PR with: gh pr create --head $BRANCH_NAME"
            echo "Worktree kept at: $WT_DIR"
            ;;
        k|K)
            echo ""
            echo "Kept worktree at: $WT_DIR"
            echo "Resume later: cd $WT_DIR && claude"
            ;;
        d|D)
            echo ""
            read -p "Are you sure? This discards all uncommitted changes. [y/N] " confirm
            if [[ "$confirm" =~ ^[Yy] ]]; then
                git worktree remove --force "$WT_DIR" 2>/dev/null || true
                git branch -D "$BRANCH_NAME" 2>/dev/null || true
                echo "Discarded and cleaned up."
            else
                echo "Kept worktree at: $WT_DIR"
            fi
            ;;
        *)
            echo "Kept worktree at: $WT_DIR"
            ;;
    esac
fi

exit $EXIT_CODE
