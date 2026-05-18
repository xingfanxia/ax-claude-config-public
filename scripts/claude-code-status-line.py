#!/usr/bin/env python3
"""Claude Code Status Line — compact multiline format with token metrics."""
import json
import os
import sys
import time
from datetime import datetime
from pathlib import Path

data = json.load(sys.stdin)

# ── Helpers ──────────────────────────────────────────────────────────
def fmt_tokens(n):
    """Format token count: 1234 -> 1.2k, 1234567 -> 1.2M"""
    if n is None or n == 0:
        return "0"
    if n >= 1_000_000:
        return f"{n / 1_000_000:.1f}M"
    if n >= 1_000:
        return f"{n / 1_000:.1f}k"
    return str(n)

def fmt_duration(ms):
    """Format duration_ms: 45000 -> 45s, 125000 -> 2m5s"""
    if ms is None or ms == 0:
        return "0s"
    s = int(ms / 1000)
    if s < 60:
        return f"{s}s"
    m, s = divmod(s, 60)
    if m < 60:
        return f"{m}m{s}s" if s else f"{m}m"
    h, m = divmod(m, 60)
    return f"{h}h{m}m" if m else f"{h}h"

def fmt_cost(usd):
    """Format cost: 0.01234 -> $0.01, 1.5 -> $1.50"""
    if usd is None or usd == 0:
        return "$0"
    if usd < 0.01:
        return f"${usd:.3f}"
    return f"${usd:.2f}"

def compute_session_totals(transcript_path, session_id):
    """Sum cumulative input/cached/output tokens from JSONL transcript.

    Claude Code v2.1.132+ made `context_window.total_input_tokens` and
    `total_output_tokens` per-turn snapshots (not session cumulative), so we
    must aggregate from the transcript ourselves. Cached by (size, mtime).
    Returns {"input": N, "cached": N, "output": N} or None on failure.
    """
    if not transcript_path or not os.path.exists(transcript_path):
        return None
    try:
        st = os.stat(transcript_path)
        size, mtime = st.st_size, st.st_mtime_ns
    except Exception:
        return None

    safe_id = "".join(c for c in (session_id or "unknown") if c.isalnum() or c in "-_")
    cache_path = os.path.join("/tmp", f"claude-tokens-{safe_id}.json")
    try:
        if os.path.exists(cache_path):
            with open(cache_path) as f:
                cached = json.load(f)
            if cached.get("size") == size and cached.get("mtime") == mtime:
                return cached["totals"]
    except Exception:
        pass

    totals = {"input": 0, "cached": 0, "output": 0}
    try:
        with open(transcript_path, "r", encoding="utf-8", errors="replace") as f:
            for line in f:
                line = line.strip()
                if not line:
                    continue
                try:
                    entry = json.loads(line)
                except Exception:
                    continue
                if entry.get("type") != "assistant":
                    continue
                usage = (entry.get("message") or {}).get("usage") or {}
                totals["input"] += int(usage.get("input_tokens") or 0)
                totals["cached"] += int(usage.get("cache_creation_input_tokens") or 0) \
                    + int(usage.get("cache_read_input_tokens") or 0)
                totals["output"] += int(usage.get("output_tokens") or 0)
    except Exception:
        return None

    try:
        with open(cache_path, "w") as f:
            json.dump({"size": size, "mtime": mtime, "totals": totals}, f)
    except Exception:
        pass

    return totals

def fmt_reset(resets_at):
    """Format epoch reset time as relative: 'now', '47m', '5h12m', '4d13h'."""
    if resets_at is None:
        return None
    delta = int(resets_at - time.time())
    if delta <= 60:
        return "now"
    m, _ = divmod(delta, 60)
    if m < 60:
        return f"{m}m"
    h, m = divmod(m, 60)
    if h < 24:
        return f"{h}h{m}m" if m else f"{h}h"
    d, h = divmod(h, 24)
    return f"{d}d{h}h" if h else f"{d}d"

# ── Extract values ───────────────────────────────────────────────────
model_data = data.get("model", {})
model_raw = (model_data.get("display_name") if isinstance(model_data, dict) else str(model_data)) or "unknown"
model = model_raw.lower().replace(" context)", "").replace("(", "").replace(")", "").replace(" ", "-").replace(".-", "-")
if "-1m" not in model and "1m" in model:
    pass
cwd = data.get("cwd") or data.get("workspace", {}).get("current_dir", "~")
current_dir = cwd.replace(str(Path.home()), "~")
session_id = data.get("session_id", "unknown")
version = data.get("version", "0.0.0")

# ── Context tracking ────────────────────────────────────────────────
AUTO_COMPACT_BUFFER_PCT = 16.5
remaining = data.get("context_window", {}).get("remaining_percentage")

context_used_rate = 0
if remaining is not None:
    usable_remaining = max(0, (remaining - AUTO_COMPACT_BUFFER_PCT) / (100 - AUTO_COMPACT_BUFFER_PCT) * 100)
    context_used_rate = max(0, min(100, round(100 - usable_remaining)))

    try:
        bridge_path = os.path.join("/tmp", f"claude-ctx-{session_id}.json")
        with open(bridge_path, "w") as f:
            json.dump({"session_id": session_id, "remaining_percentage": remaining,
                        "used_pct": context_used_rate, "timestamp": int(time.time())}, f)
    except Exception:
        pass

# ── Cost & duration ──────────────────────────────────────────────────
cost_data = data.get("cost", {})
session_cost = cost_data.get("total_cost_usd", 0)
session_duration = cost_data.get("total_duration_ms", 0)
api_duration = cost_data.get("total_api_duration_ms", 0)

# ── Token metrics (cumulative, parsed from transcript) ───────────────
# v2.1.132+ made context_window.total_* per-turn snapshots, so aggregate
# session-cumulative tokens directly from the JSONL transcript.
transcript_path = data.get("transcript_path", "")
session_totals = compute_session_totals(transcript_path, session_id) or {}
total_in = session_totals.get("input", 0)
cached = session_totals.get("cached", 0)
total_out = session_totals.get("output", 0)

# ── Token speed (cumulative output / cumulative API time) ────────────
out_speed = 0
if api_duration and total_out:
    out_speed = total_out / (api_duration / 1000)  # tokens/sec

# ── Rate limits ──────────────────────────────────────────────────────
rate_limits = data.get("rate_limits", {})
five_hour_pct = rate_limits.get("five_hour", {}).get("used_percentage")
seven_day_pct = rate_limits.get("seven_day", {}).get("used_percentage")
five_hour_reset = rate_limits.get("five_hour", {}).get("resets_at")
seven_day_reset = rate_limits.get("seven_day", {}).get("resets_at")

# ── Git branch ───────────────────────────────────────────────────────
git_branch = ""
git_head = os.path.join(cwd, ".git", "HEAD")
if os.path.exists(git_head):
    try:
        with open(git_head, "r") as f:
            ref = f.read().strip()
            if ref.startswith("ref: refs/heads/"):
                git_branch = f":{ref.replace('ref: refs/heads/', '')}"
    except Exception:
        pass

# ── Colors ───────────────────────────────────────────────────────────
RESET = "\033[0m"
BOLD = "\033[1m"
GREEN = "\033[92m"
YELLOW = "\033[93m"
ORANGE = "\033[38;5;208m"
RED = "\033[91m"
MAGENTA = "\033[95m"
WHITE = "\033[97m"
GRAY = "\033[90m"
CYAN = "\033[96m"
BLUE = "\033[94m"
BRIGHT_BLUE = "\033[1;34m"
DIM = "\033[2m"

# Context color
if context_used_rate < 50:
    ctx_color = GREEN
    warning = ""
elif context_used_rate < 65:
    ctx_color = YELLOW
    warning = ""
elif context_used_rate < 80:
    ctx_color = ORANGE
    warning = ""
else:
    ctx_color = RED
    warning = f" {RED}/compact!{RESET}" if context_used_rate >= 80 else ""

SEP = f" {GRAY}|{RESET} "

def rl_color_for(remaining):
    """Color based on remaining % (low = bad)."""
    if remaining is None:
        return GRAY
    if remaining <= 20:
        return RED
    if remaining <= 40:
        return ORANGE
    if remaining <= 60:
        return YELLOW
    return GREEN

# ── Version check ────────────────────────────────────────────────────
CLAUDE_DIR = Path.home() / ".claude"

def check_claude_version(current_version):
    import urllib.request
    try:
        req = urllib.request.Request(
            "https://api.github.com/repos/anthropics/claude-code/releases/latest",
            headers={"User-Agent": "claude-status-line"},
        )
        with urllib.request.urlopen(req, timeout=5) as response:
            latest = json.loads(response.read().decode()).get("tag_name", "").lstrip("v")
            if not latest:
                return "current"
            def ver(v):
                return tuple(map(int, v.lstrip("v").split(".")[:3]))
            return "outdated" if ver(current_version) < ver(latest) else "current"
    except Exception:
        return "current"

def get_version_status(ver):
    cache_file = CLAUDE_DIR / "version_check_cache"
    try:
        if cache_file.exists() and time.time() - cache_file.stat().st_mtime < 3600:
            return cache_file.read_text().strip()
        status = check_claude_version(ver)
        cache_file.write_text(status)
        return status
    except Exception:
        return "current"

version_status = get_version_status(version)
version_color = ORANGE if version_status == "outdated" else GRAY

current_time = datetime.now().strftime("%H:%M")

# ── Compute remaining rate limits ────────────────────────────────────
five_hour_rem = round(100 - five_hour_pct) if five_hour_pct is not None else None
seven_day_rem = round(100 - seven_day_pct) if seven_day_pct is not None else None

# ── Line 1: model, context, cost, rate limits ────────────────────────
line1_parts = [
    f"{BOLD}{MAGENTA}{model}{RESET}",
    f"{BOLD}{ctx_color}ctx:{context_used_rate}%{RESET}{warning}",
    f"{GREEN}{fmt_cost(session_cost)}{RESET}",
    f"{GRAY}{fmt_duration(session_duration)}{RESET}",
]
if five_hour_rem is not None:
    rt = fmt_reset(five_hour_reset)
    rt_str = f" {DIM}↻{rt}{RESET}" if rt else ""
    line1_parts.append(f"{rl_color_for(five_hour_rem)}5h:{five_hour_rem}%{RESET}{rt_str}")
if seven_day_rem is not None:
    rt = fmt_reset(seven_day_reset)
    rt_str = f" {DIM}↻{rt}{RESET}" if rt else ""
    line1_parts.append(f"{rl_color_for(seven_day_rem)}7d:{seven_day_rem}%{RESET}{rt_str}")
line1 = SEP.join(line1_parts)

# ── Line 2: tokens + speed (expendable — permissions overlay lands here) ──
token_parts = []
if total_in or total_out:
    token_parts.append(f"{GRAY}in:{RESET}{CYAN}{fmt_tokens(total_in)}{RESET}")
if cached:
    token_parts.append(f"{GRAY}cached_in:{RESET}{CYAN}{fmt_tokens(cached)}{RESET}")
if total_in or total_out:
    token_parts.append(f"{GRAY}out:{RESET}{CYAN}{fmt_tokens(total_out)}{RESET}")
if out_speed:
    token_parts.append(f"{GRAY}speed:{RESET}{CYAN}{out_speed:.0f}t/s{RESET}")
line2 = SEP.join(token_parts) if token_parts else ""

# ── Line 3: cwd, git, version, time ─────────────────────────────────
line3 = SEP.join([
    f"{BOLD}{BRIGHT_BLUE}{current_dir}{RESET}{BOLD}{GREEN}{git_branch}{RESET}",
    f"{version_color}v{version}{RESET}",
    f"{GRAY}{current_time}{RESET}",
])

# ── Output ───────────────────────────────────────────────────────────
print(line1)
print(line2)
print(line3)
