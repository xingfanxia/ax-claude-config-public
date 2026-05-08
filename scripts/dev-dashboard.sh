#!/usr/bin/env bash
# Dev Dashboard: multi-window tmux session for Claude Code workflows
# Usage: bash ~/.claude/scripts/dev-dashboard.sh [session-name] [project-dir]

SESSION="${1:-dev}"
PROJECT="${2:-$(pwd)}"

# Kill existing session if it exists
tmux has-session -t "$SESSION" 2>/dev/null && tmux kill-session -t "$SESSION"

# Window 0: Claude Code
tmux new-session -d -s "$SESSION" -n "claude" -c "$PROJECT"
tmux send-keys -t "$SESSION:claude" "claude" Enter

# Window 1: Test watcher
tmux new-window -t "$SESSION" -n "tests" -c "$PROJECT"
tmux send-keys -t "$SESSION:tests" "# Run: pnpm test --watch" Enter

# Window 2: Logs / monitoring
tmux new-window -t "$SESSION" -n "logs" -c "$PROJECT"
tmux send-keys -t "$SESSION:logs" "# Tail logs here" Enter

# Window 3: Git operations
tmux new-window -t "$SESSION" -n "git" -c "$PROJECT"
tmux send-keys -t "$SESSION:git" "git status" Enter

# Focus on Claude Code window
tmux select-window -t "$SESSION:claude"

# Attach
tmux attach-session -t "$SESSION"
