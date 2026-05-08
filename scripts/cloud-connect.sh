#!/usr/bin/env bash
# cloud-connect.sh — Connect to your cloud Claude Code environment
#
# Run this FROM YOUR LOCAL MACHINE to:
#   1. Push credentials to the VM (first time only)
#   2. Connect via mosh
#   3. Auto-attach to tmux session
#
# Usage:
#   bash cloud-connect.sh <user@host>                  # connect via mosh+tmux
#   bash cloud-connect.sh <user@host> --setup          # first-time: push creds + connect
#   bash cloud-connect.sh <user@host> --ssh             # fallback to plain SSH
#
# Phone usage (e.g., via Blink Shell, Termius):
#   mosh user@host -- tmux attach -t main

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

TARGET="${1:-}"
MODE="${2:-}"

if [[ -z "$TARGET" ]]; then
  echo "Usage: bash cloud-connect.sh <user@host> [--setup|--ssh]"
  echo ""
  echo "Options:"
  echo "  --setup    First-time setup: push credentials, open firewall"
  echo "  --ssh      Use plain SSH instead of mosh"
  exit 1
fi

# ─────────────────────────────────────────────────
# First-time setup: push credentials
# ─────────────────────────────────────────────────
if [[ "$MODE" == "--setup" ]]; then
  echo -e "${CYAN}━━━ First-time setup for ${TARGET} ━━━${NC}"

  # Push credentials
  if [[ -f "$HOME/.claude/.credentials.json" ]]; then
    echo -e "${YELLOW}Pushing Claude credentials to ${TARGET}...${NC}"
    scp "$HOME/.claude/.credentials.json" "${TARGET}:~/.claude/.credentials.json"
    echo -e "${GREEN}Credentials copied${NC}"
  else
    echo -e "${YELLOW}No .credentials.json found locally — you'll authenticate on the VM${NC}"
  fi

  # Push settings.json (contains hooks config, permissions)
  if [[ -f "$HOME/.claude/settings.json" ]]; then
    echo -e "${YELLOW}Pushing settings.json to ${TARGET}...${NC}"
    scp "$HOME/.claude/settings.json" "${TARGET}:~/.claude/settings.json"
    echo -e "${GREEN}Settings copied${NC}"
  fi

  echo ""
  echo -e "${GREEN}Setup complete. Connecting...${NC}"
  echo ""
fi

# ─────────────────────────────────────────────────
# Connect
# ─────────────────────────────────────────────────
if [[ "$MODE" == "--ssh" ]]; then
  echo -e "${CYAN}Connecting via SSH...${NC}"
  ssh -t "$TARGET" "tmux attach -t main 2>/dev/null || tmux new -s main"
else
  # Check if mosh is installed locally
  if ! command -v mosh &>/dev/null; then
    echo -e "${YELLOW}mosh not found locally. Install it:${NC}"
    echo "  macOS:  brew install mosh"
    echo "  Linux:  sudo apt install mosh"
    echo ""
    echo "Falling back to SSH..."
    ssh -t "$TARGET" "tmux attach -t main 2>/dev/null || tmux new -s main"
  else
    echo -e "${CYAN}Connecting via mosh → tmux...${NC}"
    mosh "$TARGET" -- tmux attach -t main 2>/dev/null || mosh "$TARGET" -- tmux new -s main
  fi
fi
