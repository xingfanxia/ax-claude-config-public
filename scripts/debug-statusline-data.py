#!/usr/bin/env python3
"""Debug script to see all data available to status line"""
import json
import sys
from pathlib import Path

data = json.load(sys.stdin)

# Save full data for inspection
debug_file = Path.home() / ".claude" / "sessions" / "statusline-debug.json"
debug_file.parent.mkdir(parents=True, exist_ok=True)
debug_file.write_text(json.dumps(data, indent=2, default=str))

print(f"Debug data saved to {debug_file}")
