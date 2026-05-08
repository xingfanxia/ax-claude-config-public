#!/usr/bin/env bash
# refresh-remote-control.sh — Periodically refresh remote control on running Claude Code sessions
#
# Problem: Claude Code's remote control bridge uses long-polling HTTPS with a
#          built-in retry budget of only 3 reconnect attempts. After exhausting
#          retries, the bridge silently gives up — leaving you unable to control
#          sessions from claude.ai/code or phone.
#
# Solution: This script finds tmux panes running Claude Code and sends the
#           /rc slash command via tmux send-keys to toggle remote control off
#           and back on, resetting the retry budget.
#
# IMPORTANT: This only works when Claude is IDLE (waiting for input at the prompt).
#            If Claude is mid-response or waiting for permission, the keystrokes
#            will be queued and may produce unexpected results. The script checks
#            for idle state before sending.
#
# Usage:
#   bash ~/.claude/scripts/refresh-remote-control.sh              # one-shot refresh
#   bash ~/.claude/scripts/refresh-remote-control.sh --loop 300   # refresh every 5 min
#   bash ~/.claude/scripts/refresh-remote-control.sh --loop       # refresh every 10 min (default)
#
# Install as cron (recommended — runs on devbox):
#   crontab -e
#   */10 * * * * bash ~/.claude/scripts/refresh-remote-control.sh >> /tmp/refresh-rc.log 2>&1
#
# Install as tmux hook (alternative — reconnects after every window focus):
#   In .tmux.conf:
#   set-hook -g pane-focus-in "run-shell 'bash ~/.claude/scripts/refresh-remote-control.sh 2>/dev/null &'"

set -euo pipefail

INTERVAL="${2:-600}"  # default 10 minutes
MODE="${1:-}"
DRY_RUN="${DRY_RUN:-}"

log() {
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"
}

is_claude_pane() {
  local pane_id="$1"
  local cmd="$2"

  # Direct match on command name
  if [[ "$cmd" == "claude" ]]; then
    return 0
  fi

  # Claude Code runs as node — check if any child process is claude
  if [[ "$cmd" == "node" ]]; then
    local pane_pid
    pane_pid=$(tmux display-message -p -t "$pane_id" '#{pane_pid}' 2>/dev/null || true)
    [[ -z "$pane_pid" ]] && return 1

    # Check process tree for claude
    if pgrep -P "$pane_pid" -a 2>/dev/null | grep -q "claude"; then
      return 0
    fi
  fi

  return 1
}

is_pane_idle() {
  # Capture the last line of the pane — if it looks like a prompt, Claude is idle
  local pane_id="$1"
  local last_line
  last_line=$(tmux capture-pane -t "$pane_id" -p -S -1 2>/dev/null | tail -1 || true)

  # Claude Code shows ">" or "❯" or similar prompt when idle
  # Also check for empty line (cursor blinking at prompt)
  if [[ "$last_line" =~ ^[[:space:]]*[\>\❯\$] ]] || [[ -z "$last_line" ]]; then
    return 0
  fi

  return 1
}

refresh_remote_control() {
  # Enumerate all tmux panes
  local panes
  panes=$(tmux list-panes -a -F '#{session_name}:#{window_index}.#{pane_index} #{pane_current_command}' 2>/dev/null || true)

  if [[ -z "$panes" ]]; then
    log "No tmux panes found"
    return
  fi

  local count=0
  local skipped=0

  while IFS=' ' read -r pane_id cmd; do
    if ! is_claude_pane "$pane_id" "$cmd"; then
      continue
    fi

    if ! is_pane_idle "$pane_id"; then
      log "  SKIP $pane_id — Claude is busy (not at prompt)"
      skipped=$((skipped + 1))
      continue
    fi

    log "  Refreshing remote control in pane $pane_id"

    if [[ -n "$DRY_RUN" ]]; then
      log "    DRY RUN — would send /rc disconnect + /rc"
      count=$((count + 1))
      continue
    fi

    # Step 1: Send Escape to clear any partial input
    tmux send-keys -t "$pane_id" Escape

    # Step 2: Type /rc and press Enter to open the remote control menu
    #         Then send "1" to select "Disconnect this session"
    #         Then send Enter to confirm
    # NOTE: The /rc menu uses arrow keys + Enter, with item 1 being "Disconnect"
    tmux send-keys -t "$pane_id" "/rc" Enter
    sleep 1

    # Select "Disconnect this session" (first option, already highlighted)
    tmux send-keys -t "$pane_id" Enter
    sleep 1

    # Step 3: Re-enable remote control by sending /rc again
    tmux send-keys -t "$pane_id" "/rc" Enter
    sleep 1

    # The /rc command without disconnect re-enables the bridge
    # It will show the QR code / URL — press Escape or select "Continue" to dismiss
    tmux send-keys -t "$pane_id" Escape
    sleep 0.5

    count=$((count + 1))
  done <<< "$panes"

  log "Refreshed $count session(s), skipped $skipped busy session(s)"
}

# ─────────────────────────────────────────────────
# Main
# ─────────────────────────────────────────────────

if [[ "$MODE" == "--loop" ]]; then
  log "Starting remote control refresh loop (interval: ${INTERVAL}s)"
  log "Press Ctrl+C to stop"
  while true; do
    refresh_remote_control
    sleep "$INTERVAL"
  done
else
  refresh_remote_control
fi
