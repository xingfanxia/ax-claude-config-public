#!/bin/bash
# Ralph - Autonomous AI Agent Loop (adapted from snarktank/ralph)
# Usage: ralph.sh [--max-iterations N] [--prd PATH] [--project-dir PATH]

set -e

# Defaults
MAX_ITERATIONS=10
PRD_FILE=""
PROJECT_DIR="$(pwd)"
CLAUDE_DIR="$HOME/.claude"

# Parse arguments
while [[ $# -gt 0 ]]; do
  case $1 in
    --max-iterations|--max|-n)
      MAX_ITERATIONS="$2"
      shift 2
      ;;
    --prd)
      PRD_FILE="$2"
      shift 2
      ;;
    --project-dir|--dir)
      PROJECT_DIR="$2"
      shift 2
      ;;
    --help|-h)
      echo "Ralph - Autonomous AI Agent Loop"
      echo ""
      echo "Usage: ralph.sh [OPTIONS]"
      echo ""
      echo "Options:"
      echo "  --max-iterations, -n N   Max iterations (default: 10)"
      echo "  --prd PATH               Path to prd.json (default: ./prd.json)"
      echo "  --project-dir PATH       Project directory (default: current dir)"
      echo "  --help, -h               Show this help"
      echo ""
      echo "The loop will:"
      echo "  1. Pick the highest priority incomplete user story"
      echo "  2. Implement it in a fresh Claude session"
      echo "  3. Commit if tests pass"
      echo "  4. Repeat until all stories pass or max iterations reached"
      exit 0
      ;;
    *)
      shift
      ;;
  esac
done

# Find prd.json
if [ -z "$PRD_FILE" ]; then
  if [ -f "$PROJECT_DIR/prd.json" ]; then
    PRD_FILE="$PROJECT_DIR/prd.json"
  elif [ -f "$PROJECT_DIR/tasks/prd.json" ]; then
    PRD_FILE="$PROJECT_DIR/tasks/prd.json"
  else
    echo "Error: No prd.json found. Create one with /prd or /ralph-convert"
    exit 1
  fi
fi

PRD_DIR="$(dirname "$PRD_FILE")"
PROGRESS_FILE="$PRD_DIR/progress.txt"
ARCHIVE_DIR="$PRD_DIR/archive"
LAST_BRANCH_FILE="$PRD_DIR/.last-branch"
RALPH_PROMPT="$CLAUDE_DIR/templates/ralph/RALPH.md"

# Check if RALPH.md exists
if [ ! -f "$RALPH_PROMPT" ]; then
  echo "Error: RALPH.md not found at $RALPH_PROMPT"
  exit 1
fi

# Archive previous run if branch changed
if [ -f "$PRD_FILE" ] && [ -f "$LAST_BRANCH_FILE" ]; then
  CURRENT_BRANCH=$(jq -r '.branchName // empty' "$PRD_FILE" 2>/dev/null || echo "")
  LAST_BRANCH=$(cat "$LAST_BRANCH_FILE" 2>/dev/null || echo "")

  if [ -n "$CURRENT_BRANCH" ] && [ -n "$LAST_BRANCH" ] && [ "$CURRENT_BRANCH" != "$LAST_BRANCH" ]; then
    DATE=$(date +%Y-%m-%d)
    FOLDER_NAME=$(echo "$LAST_BRANCH" | sed 's|^ralph/||')
    ARCHIVE_FOLDER="$ARCHIVE_DIR/$DATE-$FOLDER_NAME"

    echo "Archiving previous run: $LAST_BRANCH"
    mkdir -p "$ARCHIVE_FOLDER"
    [ -f "$PRD_FILE" ] && cp "$PRD_FILE" "$ARCHIVE_FOLDER/"
    [ -f "$PROGRESS_FILE" ] && cp "$PROGRESS_FILE" "$ARCHIVE_FOLDER/"
    echo "   Archived to: $ARCHIVE_FOLDER"

    # Reset progress file
    echo "# Ralph Progress Log" > "$PROGRESS_FILE"
    echo "Started: $(date)" >> "$PROGRESS_FILE"
    echo "---" >> "$PROGRESS_FILE"
  fi
fi

# Track current branch
if [ -f "$PRD_FILE" ]; then
  CURRENT_BRANCH=$(jq -r '.branchName // empty' "$PRD_FILE" 2>/dev/null || echo "")
  if [ -n "$CURRENT_BRANCH" ]; then
    echo "$CURRENT_BRANCH" > "$LAST_BRANCH_FILE"
  fi
fi

# Initialize progress file if needed
if [ ! -f "$PROGRESS_FILE" ]; then
  echo "# Ralph Progress Log" > "$PROGRESS_FILE"
  echo "Started: $(date)" >> "$PROGRESS_FILE"
  echo "---" >> "$PROGRESS_FILE"
fi

echo ""
echo "=============================================="
echo "  Ralph - Autonomous Agent Loop"
echo "=============================================="
echo "  PRD: $PRD_FILE"
echo "  Max iterations: $MAX_ITERATIONS"
echo "  Project: $PROJECT_DIR"
echo "=============================================="
echo ""

# Check incomplete stories
INCOMPLETE=$(jq '[.userStories[] | select(.passes == false)] | length' "$PRD_FILE" 2>/dev/null || echo "0")
if [ "$INCOMPLETE" == "0" ]; then
  echo "All stories already complete!"
  exit 0
fi

echo "Incomplete stories: $INCOMPLETE"
echo ""

for i in $(seq 1 $MAX_ITERATIONS); do
  echo ""
  echo "==============================================================="
  echo "  Ralph Iteration $i of $MAX_ITERATIONS"
  echo "==============================================================="

  # Check if any stories remain
  INCOMPLETE=$(jq '[.userStories[] | select(.passes == false)] | length' "$PRD_FILE" 2>/dev/null || echo "0")
  if [ "$INCOMPLETE" == "0" ]; then
    echo ""
    echo "All stories complete!"
    exit 0
  fi

  # Show next story
  NEXT_STORY=$(jq -r '[.userStories[] | select(.passes == false)] | sort_by(.priority) | .[0] | "\(.id): \(.title)"' "$PRD_FILE" 2>/dev/null)
  echo "Next story: $NEXT_STORY"
  echo ""

  # Run Claude with the ralph prompt
  # Using --print to capture output, --dangerously-skip-permissions for autonomous operation
  OUTPUT=$(cd "$PROJECT_DIR" && claude --dangerously-skip-permissions --print < "$RALPH_PROMPT" 2>&1 | tee /dev/stderr) || true

  # Check for completion signal
  if echo "$OUTPUT" | grep -q "<promise>COMPLETE</promise>"; then
    echo ""
    echo "=============================================="
    echo "  Ralph completed all tasks!"
    echo "  Finished at iteration $i of $MAX_ITERATIONS"
    echo "=============================================="
    exit 0
  fi

  echo "Iteration $i complete. Continuing..."
  sleep 2
done

echo ""
echo "=============================================="
echo "  Ralph reached max iterations ($MAX_ITERATIONS)"
echo "  Check $PROGRESS_FILE for status"
echo "=============================================="
exit 1
