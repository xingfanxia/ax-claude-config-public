# Legacy Claude hook adapter

Use only for an existing Claude installation configured with these hooks or
an explicitly requested setup. Codex uses native goal controls and must not
create Claude markers.

The public mirror retains these hook sources:
- [autonomous-keep-going.sh](../../../hooks/autonomous-keep-going.sh), a Stop
  prose heuristic.
- [autonomous-no-handoff.sh](../../../hooks/autonomous-no-handoff.sh), a
  handoff-filename restriction; progress files are allowed.
- [autonomous-grind-prompt.sh](../../../hooks/autonomous-grind-prompt.sh),
  legacy activation reminders.

These heuristics can conflict with the portable skill. A matching command name
does not prove it passed; a summary does not prove work is finished. Inspect
the actual configured hooks before a setup change. This skill does not install,
enable, or modify them.

An existing adapter stores a marker at
`~/.claude/state/autonomous-grind/<session-id>.json` with `predicate`,
`started_at` (ISO timestamp), and `session_id`.

Resolve the actual current session from runtime metadata or a confirmed
transcript path. Never choose the newest transcript in a shared project;
concurrent sessions can make it the wrong one. A fabricated fallback session
ID cannot activate hooks that resolve a different session.

For an explicitly selected adapter, `start` writes only that session's
marker, `status` reads it, and `clear` removes it after completion or user
cancellation. Preserve other sessions' markers. Clear is not proof of success.
Use the runtime's real goal lifecycle separately.

If a hook blocks an authorized action or normal status update, report the
specific hook and reason. Do not run an unrelated test to satisfy a pattern or
claim the task is complete to exit the loop. Prepare an adapter fix only within
the authorized scope.
