#!/bin/bash
# ccw-clean - Clean up session worktrees
#
# Usage: ccw-clean [--all | --stale | --merged]
#   --all     Remove ALL session worktrees (interactive confirmation)
#   --stale   Remove session worktrees older than 7 days (default)
#   --merged  Remove session worktrees whose branches are fully merged
#
# Install: alias ccw-clean='bash ~/.claude/scripts/ccw-clean.sh'

set -euo pipefail

MODE="${1:---stale}"

if ! git rev-parse --git-dir >/dev/null 2>&1; then
    echo "Error: Not in a git repository"
    exit 1
fi

REPO_ROOT=$(git rev-parse --show-toplevel)
MAIN_BRANCH=$(git symbolic-ref refs/remotes/origin/HEAD 2>/dev/null | sed 's@^refs/remotes/origin/@@' || echo "main")

echo "Session worktrees for: $(basename "$REPO_ROOT")"
echo "Main branch: $MAIN_BRANCH"
echo ""

# Get all worktrees
WORKTREES=$(git worktree list --porcelain | grep -A2 "^worktree " | paste - - - | grep "session/" || true)

if [ -z "$WORKTREES" ]; then
    echo "No session worktrees found."
    exit 0
fi

# Parse into arrays
declare -a WT_PATHS=()
declare -a WT_BRANCHES=()
declare -a WT_ACTIONS=()

while IFS= read -r line; do
    wt_path=$(echo "$line" | awk '{print $2}')
    wt_branch=$(echo "$line" | grep -o 'branch refs/heads/[^ ]*' | sed 's|branch refs/heads/||')

    [ -z "$wt_path" ] && continue
    [ -z "$wt_branch" ] && continue

    WT_PATHS+=("$wt_path")
    WT_BRANCHES+=("$wt_branch")

    # Determine if this worktree should be cleaned
    should_clean="no"
    reason=""

    case "$MODE" in
        --all)
            should_clean="yes"
            reason="all mode"
            ;;
        --stale)
            if [ -d "$wt_path" ]; then
                # Check modification time (find files modified in last 7 days)
                recent=$(find "$wt_path" -maxdepth 1 -mtime -7 -type f 2>/dev/null | head -1)
                if [ -z "$recent" ]; then
                    should_clean="yes"
                    reason="stale (>7 days)"
                fi
            else
                should_clean="yes"
                reason="directory missing"
            fi
            ;;
        --merged)
            # Check if branch is fully merged into main
            if git merge-base --is-ancestor "$wt_branch" "$MAIN_BRANCH" 2>/dev/null; then
                should_clean="yes"
                reason="fully merged"
            fi
            ;;
    esac

    WT_ACTIONS+=("$should_clean:$reason")
done <<< "$(git worktree list --porcelain | awk '
    /^worktree / { path=$0; sub(/^worktree /, "", path) }
    /^branch / { branch=$0; sub(/^branch refs\/heads\//, "", branch); if (branch ~ /^session\//) print path " " branch }
')"

# Display status
CLEAN_COUNT=0
for i in "${!WT_PATHS[@]}"; do
    action="${WT_ACTIONS[$i]}"
    marker=" "
    if [[ "$action" == yes:* ]]; then
        marker="x"
        ((CLEAN_COUNT++))
    fi
    reason="${action#*:}"
    ahead=$(git rev-list --count "${MAIN_BRANCH}..${WT_BRANCHES[$i]}" 2>/dev/null || echo "?")
    echo "  [$marker] ${WT_BRANCHES[$i]}"
    echo "      Path: ${WT_PATHS[$i]}"
    echo "      Commits ahead: $ahead"
    [ -n "$reason" ] && echo "      Reason: $reason"
    echo ""
done

echo "Total: ${#WT_PATHS[@]} session worktree(s), $CLEAN_COUNT to clean"

if [ "$CLEAN_COUNT" -eq 0 ]; then
    echo "Nothing to clean."
    exit 0
fi

echo ""
read -p "Proceed with cleanup? [y/N] " confirm
if [[ ! "$confirm" =~ ^[Yy] ]]; then
    echo "Cancelled."
    exit 0
fi

# Clean up
for i in "${!WT_PATHS[@]}"; do
    action="${WT_ACTIONS[$i]}"
    if [[ "$action" == yes:* ]]; then
        echo "Removing: ${WT_BRANCHES[$i]}..."
        git worktree remove "${WT_PATHS[$i]}" 2>/dev/null || \
            git worktree remove --force "${WT_PATHS[$i]}" 2>/dev/null || \
            echo "  Failed to remove worktree"
        git branch -d "${WT_BRANCHES[$i]}" 2>/dev/null || \
            echo "  Branch has unmerged commits, kept: ${WT_BRANCHES[$i]}"
    fi
done

echo ""
echo "Done."
