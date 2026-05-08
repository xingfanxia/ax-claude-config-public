#!/usr/bin/env bash
# Stop hook — nudges Claude to invoke `neat-freak` only at explicit handoff
# or session-wrapup moments. Active mid-session work no longer trips it.
# Source rule: ~/.claude/rules/workflow.md → Knowledge sync.
#
# Trigger logic:
#   PRECONDITION: at least one non-memory file was modified
#   FIRE if ANY wrapup signal:
#     A. handoff / wrapup keyword in the LAST 3 user messages
#     B. a `gh pr (create|merge|ready|edit|comment|review|close)` ran
#   AND the agent's last assistant text does NOT look mid-flight (no closing
#     question mark, no "await/pending/before coding" patterns)
#   ELSE: silent exit
#
# Recursion guards (always skip):
#   - stop_hook_active flag (harness loop guard)
#   - neat-freak already invoked in transcript
#   - all edits were memory-only (recursion when neat-freak itself runs)

set -euo pipefail

input=$(cat)

# Loop guard
if [[ "$(jq -r '.stop_hook_active // false' <<<"$input")" == "true" ]]; then
  exit 0
fi

transcript=$(jq -r '.transcript_path // empty' <<<"$input")
[[ -z "$transcript" || ! -f "$transcript" ]] && exit 0

# Recursion guard #1 — neat-freak already invoked
if jq -r '
  select(.type == "assistant")
  | .message.content[]?
  | select(.type == "tool_use" and .name == "Skill")
  | .input.skill // empty
' "$transcript" 2>/dev/null | grep -qE '(^|:)neat-freak$'; then
  exit 0
fi

# Precondition — collect non-memory file modifications
mods=$(jq -r '
  select(.type == "assistant")
  | .message.content[]?
  | select(.type == "tool_use" and (.name == "Edit" or .name == "Write" or .name == "MultiEdit" or .name == "NotebookEdit"))
  | .input.file_path // .input.notebook_path // empty
' "$transcript" 2>/dev/null | grep -v '^$' || true)

[[ -z "$mods" ]] && exit 0

non_memory=$(echo "$mods" | grep -v -E '/\.claude/projects/[^/]+/memory/' || true)
[[ -z "$non_memory" ]] && exit 0

# === Wrapup signals ===
signal_wrapup=0
signal_pr=0

# Signal A — handoff / wrapup keyword in the LAST 3 user messages.
# Keyword set mirrors the neat-freak skill's documented trigger list so the
# hook and skill agree on what counts as a wrapup moment. Recency-bounded
# so old context / referenced doc names don't trip it.
last_user_msgs=$(jq -r '
  select(.type == "user")
  | .message.content
  | if type == "string" then .
    elif type == "array" then [.[] | select(.type == "text") | .text] | join(" ")
    else empty
    end
  | gsub("\n"; " ")
' "$transcript" 2>/dev/null | tail -n 3 || true)

wrapup_pattern='handoff|hand[- ]off|sync up|tidy up|wrap[- ]?up|wrapping up|session (done|wrap)|we.?re done|all done|ship it|ready to (merge|ship)|update memory|clean up docs|/sync|/neat|交接|整理一下|整理文档|更新记忆|梳理一下|收尾|做完了|新人能直接上手|同步一下'

if echo "$last_user_msgs" | grep -qiE "$wrapup_pattern"; then
  signal_wrapup=1
fi

# Signal B — gh pr action in any Bash tool_use
if jq -r '
  select(.type == "assistant")
  | .message.content[]?
  | select(.type == "tool_use" and .name == "Bash")
  | .input.command // empty
' "$transcript" 2>/dev/null | grep -qE 'gh +pr +(create|merge|ready|edit|comment|review|close)'; then
  signal_pr=1
fi

# Gate 1 — at least one wrapup signal must trip
if [[ $signal_wrapup -eq 0 && $signal_pr -eq 0 ]]; then
  exit 0
fi

# Gate 2 — mid-flight detection: agent's last assistant text shouldn't look
# like a question / awaiting input. False positives at this gate are safer
# than false negatives — under-nagging beats over-nagging.
last_text=$(jq -rs '
  ([.[] | select(.type == "assistant" and ((.message.content // []) | any(.type? == "text")))]
   | last
   | (.message.content // [])
   | [.[] | select(.type? == "text") | .text]
   | join(" "))
  // ""
' "$transcript" 2>/dev/null || true)

if [[ -n "$last_text" ]]; then
  # Closing question mark in the last 300 chars
  closing=$(echo "$last_text" | tail -c 300)
  if echo "$closing" | grep -qE '\?'; then
    exit 0
  fi
  # Wait/confirm patterns anywhere in the last 1500 chars
  recent=$(echo "$last_text" | tail -c 1500)
  if echo "$recent" | grep -qiE '\b(awaiting|pending |await your|need (your|user) (decision|approval|input|confirmation|answer)|let me know|please (confirm|decide|choose|pick)|which (option|path|approach)|before (proceeding|coding|implementing|continuing|opening)|stopping (again|here) to|to await)\b'; then
    exit 0
  fi
fi

# Build human-readable trigger summary
reasons=()
[[ $signal_wrapup -eq 1 ]] && reasons+=("user mentioned handoff/wrapup in recent message")
[[ $signal_pr -eq 1 ]] && reasons+=("gh pr command was run")
trigger=$(IFS='; '; echo "${reasons[*]}")

jq -nc --arg trigger "$trigger" '{
  decision: "block",
  reason: ("Stop hook (neat-freak-reminder): wrapup signal detected — \($trigger). DEFAULT ACTION: invoke `Skill(skill=\"neat-freak\")` NOW. The skill is idempotent (no-ops cleanly when nothing drifted) so running it is cheap; do not rationalize a skip just because the work feels mid-flight or partial. The hook already filters mid-flight stops (closing `?`, `await`/`pending`/`before coding` patterns) — if you got here, the signals are real. ONLY skip with a one-line reason and re-stop if EXACTLY ONE of these matches: (a) every edit this session was a typo / one-char fix; (b) the entire session was throwaway exploration the user explicitly framed as such; (c) every edit was a docs-only change AND no API / route / env-var / schema / public interface was touched; (d) /big-task or /ship has ALREADY run its docs-sync phase this session (state which phase). `Not at completion` / `awaiting decision` / `will run later` / `feels small` are NOT valid skip reasons — run the skill.")
}'
