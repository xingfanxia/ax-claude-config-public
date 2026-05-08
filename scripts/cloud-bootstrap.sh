#!/usr/bin/env bash
# cloud-bootstrap.sh — Bootstrap a cloud VM for Claude Code
#
# Usage:
#   curl -fsSL <raw-url> | bash
#   OR
#   bash cloud-bootstrap.sh [--github-token TOKEN] [--claude-config-repo REPO]
#
# What it installs:
#   1. System packages (git, tmux, mosh, zsh, jq, build-essential)
#   2. Node.js 22 LTS (for Claude Code + hooks)
#   3. Claude Code CLI (@anthropic-ai/claude-code)
#   4. GitHub CLI (gh) + authentication
#   5. Your ~/.claude config (from a private git repo)
#   6. tmux config optimized for Claude Code on mobile
#   7. mosh server (UDP-based, survives network switches)
#   8. Firewall rules for mosh (UDP 60000-61000)
#
# Prerequisites:
#   - Ubuntu 22.04+ or Debian 12+ VM
#   - Root/sudo access
#   - GitHub Personal Access Token (classic, with repo scope)

set -euo pipefail

# ─────────────────────────────────────────────────
# Colors
# ─────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

info()  { echo -e "${BLUE}[INFO]${NC}  $*"; }
ok()    { echo -e "${GREEN}[OK]${NC}    $*"; }
warn()  { echo -e "${YELLOW}[WARN]${NC}  $*"; }
err()   { echo -e "${RED}[ERR]${NC}   $*" >&2; }
step()  { echo -e "\n${CYAN}━━━ $* ━━━${NC}"; }

# ─────────────────────────────────────────────────
# Parse arguments
# ─────────────────────────────────────────────────
GITHUB_TOKEN="${GITHUB_TOKEN:-}"
CLAUDE_CONFIG_REPO="${CLAUDE_CONFIG_REPO:-}"
SKIP_FIREWALL=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    --github-token)   GITHUB_TOKEN="$2"; shift 2 ;;
    --config-repo)    CLAUDE_CONFIG_REPO="$2"; shift 2 ;;
    --skip-firewall)  SKIP_FIREWALL=true; shift ;;
    -h|--help)
      echo "Usage: bash cloud-bootstrap.sh [OPTIONS]"
      echo ""
      echo "Options:"
      echo "  --github-token TOKEN    GitHub Personal Access Token"
      echo "  --config-repo  REPO     Git repo URL for ~/.claude config"
      echo "  --skip-firewall         Skip UFW/iptables mosh rules"
      echo "  -h, --help              Show this help"
      exit 0
      ;;
    *) err "Unknown option: $1"; exit 1 ;;
  esac
done

# ─────────────────────────────────────────────────
# Interactive prompts for missing values
# ─────────────────────────────────────────────────
if [[ -z "$GITHUB_TOKEN" ]]; then
  echo ""
  echo -e "${YELLOW}GitHub Personal Access Token required.${NC}"
  echo "Create one at: https://github.com/settings/tokens"
  echo "Required scopes: repo, read:org, workflow"
  echo ""
  read -rsp "Paste your GitHub token (hidden): " GITHUB_TOKEN
  echo ""
  if [[ -z "$GITHUB_TOKEN" ]]; then
    err "Token cannot be empty"
    exit 1
  fi
fi

if [[ -z "$CLAUDE_CONFIG_REPO" ]]; then
  echo ""
  echo -e "${YELLOW}(Optional) Private git repo URL for your ~/.claude config.${NC}"
  echo "Example: https://github.com/youruser/claude-config.git"
  echo "Press Enter to skip (you can sync config later)."
  echo ""
  read -rp "Config repo URL: " CLAUDE_CONFIG_REPO
fi

# ─────────────────────────────────────────────────
# 1. System packages
# ─────────────────────────────────────────────────
step "1/7 Installing system packages"

sudo apt-get update -qq
sudo apt-get install -y -qq \
  git \
  tmux \
  mosh \
  zsh \
  jq \
  curl \
  wget \
  build-essential \
  ca-certificates \
  gnupg \
  unzip \
  htop \
  locales

# Ensure UTF-8 locale (mosh requires this)
sudo locale-gen en_US.UTF-8 2>/dev/null || true
export LANG=en_US.UTF-8
export LC_ALL=en_US.UTF-8

ok "System packages installed"

# ─────────────────────────────────────────────────
# 2. Node.js 22 LTS
# ─────────────────────────────────────────────────
step "2/7 Installing Node.js 22 LTS"

if command -v node &>/dev/null && [[ "$(node -v)" == v22* ]]; then
  ok "Node.js $(node -v) already installed"
else
  # NodeSource setup
  sudo mkdir -p /etc/apt/keyrings
  curl -fsSL https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key \
    | sudo gpg --dearmor -o /etc/apt/keyrings/nodesource.gpg 2>/dev/null
  echo "deb [signed-by=/etc/apt/keyrings/nodesource.gpg] https://deb.nodesource.com/node_22.x nodistro main" \
    | sudo tee /etc/apt/sources.list.d/nodesource.list >/dev/null
  sudo apt-get update -qq
  sudo apt-get install -y -qq nodejs
  ok "Node.js $(node -v) installed"
fi

# ─────────────────────────────────────────────────
# 3. GitHub CLI + authentication
# ─────────────────────────────────────────────────
step "3/7 Setting up GitHub CLI"

if ! command -v gh &>/dev/null; then
  curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg \
    | sudo dd of=/usr/share/keyrings/githubcli-archive-keyring.gpg 2>/dev/null
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
    | sudo tee /etc/apt/sources.list.d/github-cli-stable.list >/dev/null
  sudo apt-get update -qq
  sudo apt-get install -y -qq gh
fi

# Authenticate gh with the token
echo "$GITHUB_TOKEN" | gh auth login --with-token 2>/dev/null
gh auth setup-git 2>/dev/null

# Configure git identity from GitHub
GH_USER=$(gh api user --jq '.login' 2>/dev/null || echo "")
GH_EMAIL=$(gh api user --jq '.email // empty' 2>/dev/null || echo "")
GH_NAME=$(gh api user --jq '.name // .login' 2>/dev/null || echo "")

if [[ -n "$GH_USER" ]]; then
  git config --global user.name "${GH_NAME:-$GH_USER}"
  git config --global user.email "${GH_EMAIL:-${GH_USER}@users.noreply.github.com}"
  git config --global init.defaultBranch main
  git config --global pull.rebase false
  ok "GitHub CLI authenticated as ${GH_USER}"
else
  warn "Could not detect GitHub user — set git config manually"
fi

# ─────────────────────────────────────────────────
# 4. Claude Code CLI
# ─────────────────────────────────────────────────
step "4/7 Installing Claude Code"

if command -v claude &>/dev/null; then
  ok "Claude Code already installed: $(claude --version 2>/dev/null || echo 'unknown version')"
else
  npm install -g @anthropic-ai/claude-code
  ok "Claude Code installed: $(claude --version 2>/dev/null || echo 'installed')"
fi

# ─────────────────────────────────────────────────
# 5. Clone ~/.claude config
# ─────────────────────────────────────────────────
step "5/7 Setting up Claude Code config"

if [[ -n "$CLAUDE_CONFIG_REPO" ]]; then
  if [[ -d "$HOME/.claude/.git" ]]; then
    info "~/.claude already exists with git — pulling latest"
    cd "$HOME/.claude" && git pull --ff-only && cd -
  else
    # Back up any existing config
    if [[ -d "$HOME/.claude" ]]; then
      mv "$HOME/.claude" "$HOME/.claude.bak.$(date +%s)"
      warn "Existing ~/.claude backed up"
    fi

    # Clone — inject token for HTTPS auth
    REPO_WITH_TOKEN=$(echo "$CLAUDE_CONFIG_REPO" | sed "s|https://|https://${GITHUB_TOKEN}@|")
    git clone "$REPO_WITH_TOKEN" "$HOME/.claude"
    ok "Config cloned from repo"
  fi
else
  if [[ ! -d "$HOME/.claude" ]]; then
    mkdir -p "$HOME/.claude"
    info "Created empty ~/.claude — sync your config later"
  else
    info "~/.claude already exists — skipping"
  fi
fi

# Ensure required directories exist
mkdir -p "$HOME/.claude/"{knowledge,memory,sessions,handoffs,cache,debug,logs}

ok "Claude Code config ready"

# ─────────────────────────────────────────────────
# 6. tmux config (optimized for Claude Code + mobile)
# ─────────────────────────────────────────────────
step "6/7 Configuring tmux for Claude Code"

cat > "$HOME/.tmux.conf" << 'TMUX_EOF'
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# tmux config — optimized for Claude Code on mobile
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

# ── Prefix: Ctrl+A (easier on phone keyboards) ──
unbind C-b
set -g prefix C-a
bind C-a send-prefix

# ── General ──
set -g default-terminal "tmux-256color"
set -ga terminal-overrides ",xterm-256color:Tc"
set -g mouse on                    # Essential for mobile touch
set -g history-limit 50000         # Big scrollback for Claude output
set -g escape-time 0               # No delay on Escape (mosh already buffers)
set -g focus-events on
set -g set-clipboard on
set -g base-index 1                # Windows start at 1
setw -g pane-base-index 1          # Panes start at 1

# ── Status bar (minimal, mobile-friendly) ──
set -g status-position top
set -g status-style "bg=#1a1b26,fg=#a9b1d6"
set -g status-left-length 30
set -g status-right-length 60
set -g status-left "#[fg=#7aa2f7,bold] #S "
set -g status-right "#[fg=#565f89]%H:%M #[fg=#7aa2f7]#H"
set -g window-status-format "#[fg=#565f89] #I:#W "
set -g window-status-current-format "#[fg=#7aa2f7,bold] #I:#W "

# ── Pane borders ──
set -g pane-border-style "fg=#3b4261"
set -g pane-active-border-style "fg=#7aa2f7"

# ── Easy splits (more intuitive) ──
bind | split-window -h -c "#{pane_current_path}"
bind - split-window -v -c "#{pane_current_path}"

# ── Quick pane navigation ──
bind h select-pane -L
bind j select-pane -D
bind k select-pane -U
bind l select-pane -R

# ── Resize panes (useful on mobile for adjusting layout) ──
bind -r H resize-pane -L 5
bind -r J resize-pane -D 5
bind -r K resize-pane -U 5
bind -r L resize-pane -R 5

# ── Claude Code shortcuts ──
# Prefix + c = new Claude Code session
bind c new-window -n "claude" "claude"
# Prefix + C = new ccw (worktree) session
bind C new-window -n "ccw" "bash ~/.claude/scripts/ccw.sh"

# ── Session management ──
# Prefix + S = choose session (capital S)
bind S choose-tree -Zs

# ── Reload config ──
bind r source-file ~/.tmux.conf \; display "Config reloaded"

# ── Copy mode (vi keys) ──
setw -g mode-keys vi
bind -T copy-mode-vi v send -X begin-selection
bind -T copy-mode-vi y send -X copy-selection-and-cancel

# ── Auto-rename windows to running command ──
setw -g automatic-rename on
setw -g automatic-rename-format "#{?#{==:#{pane_current_command},zsh},#{b:pane_current_path},#{pane_current_command}}"
TMUX_EOF

ok "tmux config written to ~/.tmux.conf"

# ─────────────────────────────────────────────────
# 7. mosh + firewall
# ─────────────────────────────────────────────────
step "7/7 Configuring mosh server"

# Verify mosh is installed
if command -v mosh-server &>/dev/null; then
  ok "mosh-server available at $(which mosh-server)"
else
  err "mosh-server not found after install — check apt output"
  exit 1
fi

# Open UDP ports for mosh (60000-61000)
if [[ "$SKIP_FIREWALL" == true ]]; then
  info "Skipping firewall config (--skip-firewall)"
else
  # Try UFW first (common on Ubuntu)
  if command -v ufw &>/dev/null && sudo ufw status | grep -q "active"; then
    sudo ufw allow 60000:61000/udp comment "mosh"
    sudo ufw allow ssh comment "ssh-fallback"
    ok "UFW rules added for mosh (UDP 60000-61000)"
  # Fall back to iptables
  elif command -v iptables &>/dev/null; then
    sudo iptables -A INPUT -p udp --dport 60000:61000 -j ACCEPT
    info "iptables rule added — make it persistent with iptables-save"
  else
    warn "No firewall tool found — ensure UDP 60000-61000 is open in your cloud provider's security group"
  fi

  echo ""
  echo -e "${YELLOW}IMPORTANT: Also open UDP 60000-61000 in your cloud provider:${NC}"
  echo ""
  echo "  GCE:  gcloud compute firewall-rules create allow-mosh \\"
  echo "          --allow=udp:60000-61000 --target-tags=mosh-server"
  echo ""
  echo "  AWS:  aws ec2 authorize-security-group-ingress \\"
  echo "          --group-id sg-xxx --protocol udp --port 60000-61000 --cidr 0.0.0.0/0"
  echo ""
  echo "  DO:   (Networking > Firewalls > add UDP 60000-61000 inbound rule)"
  echo ""
fi

# ─────────────────────────────────────────────────
# Shell setup
# ─────────────────────────────────────────────────
step "Final setup"

# Add aliases and env to shell rc
SHELL_RC="$HOME/.bashrc"
[[ -f "$HOME/.zshrc" ]] && SHELL_RC="$HOME/.zshrc"

MARKER="# ── Claude Code Cloud Setup ──"
if ! grep -q "$MARKER" "$SHELL_RC" 2>/dev/null; then
  cat >> "$SHELL_RC" << 'SHELL_EOF'

# ── Claude Code Cloud Setup ──
export LANG=en_US.UTF-8
export LC_ALL=en_US.UTF-8

# Claude Code aliases
alias cc='claude'
alias ccw='bash ~/.claude/scripts/ccw.sh'
alias ccw-clean='bash ~/.claude/scripts/ccw-clean.sh'

# tmux: auto-attach or create "main" session
alias ta='tmux attach -t main 2>/dev/null || tmux new -s main'

# Quick start: mosh in → tmux → claude
alias claude-session='tmux new-session -d -s claude "claude" 2>/dev/null; tmux attach -t claude'

# Sync claude config from git
alias claude-sync='cd ~/.claude && git pull --ff-only && cd -'
SHELL_EOF
  ok "Shell aliases added to $SHELL_RC"
else
  info "Shell aliases already present"
fi

# ─────────────────────────────────────────────────
# Summary
# ─────────────────────────────────────────────────
echo ""
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}  Cloud environment ready!${NC}"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo "  Installed: node $(node -v), gh $(gh --version | head -1 | awk '{print $3}'), mosh, tmux"
echo ""
echo -e "  ${CYAN}From your phone/laptop:${NC}"
echo ""
echo "    1. Connect:    mosh user@your-server-ip"
echo "    2. Start tmux: ta          (attaches or creates 'main' session)"
echo "    3. Run Claude: claude      (or ccw for worktree isolation)"
echo ""
echo -e "  ${CYAN}Useful commands:${NC}"
echo ""
echo "    ta                 Attach to tmux 'main' session"
echo "    cc                 Short for 'claude'"
echo "    ccw                Claude in isolated worktree"
echo "    claude-sync        Pull latest ~/.claude config"
echo "    Ctrl+A then d      Detach tmux (session stays alive)"
echo "    Ctrl+A then c      New window with Claude Code"
echo "    Ctrl+A then C      New window with ccw (worktree)"
echo ""
echo -e "  ${YELLOW}Next steps:${NC}"
echo ""
echo "    1. Copy credentials:  scp ~/.claude/.credentials.json user@server:~/.claude/"
echo "    2. Run 'claude' once to authenticate (or set ANTHROPIC_API_KEY)"
echo "    3. Open UDP 60000-61000 in your cloud provider's firewall"
echo "    4. Test mosh from your phone: mosh user@server-ip"
echo ""
