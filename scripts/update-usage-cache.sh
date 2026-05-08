#!/bin/bash
# Update Claude Code usage cache from /usage output
#
# Usage: ~/.claude/scripts/update-usage-cache.sh <session%> <weekly%>
# Example: ~/.claude/scripts/update-usage-cache.sh 50 16

CACHE_FILE="$HOME/.claude/usage-cache.json"

if [ -n "$1" ] && [ -n "$2" ]; then
    SESSION="$1"
    WEEKLY="$2"
else
    echo "Enter session usage % from /usage (Current session):"
    read -r SESSION
    echo "Enter weekly usage % from /usage (Current week all models):"
    read -r WEEKLY
fi

# Validate inputs are numbers
if ! [[ "$SESSION" =~ ^[0-9]+$ ]] || ! [[ "$WEEKLY" =~ ^[0-9]+$ ]]; then
    echo "Error: Please enter valid numbers"
    exit 1
fi

# Write to cache
cat > "$CACHE_FILE" << EOF
{
  "session_percent": $SESSION,
  "weekly_percent": $WEEKLY,
  "updated_at": "$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
}
EOF

echo "✓ Usage cache updated: 📊 ${SESSION}%/${WEEKLY}%"
echo "  Cache file: $CACHE_FILE"
