# RPI: Explicit Workflow Invocation

You are already operating under the RPI Framework (see global CLAUDE.md). This command explicitly invokes the full workflow for a specific task.

## Invocation Protocol

1. **Assess complexity** of the task below
2. **Check for existing state**:
   - `handoffs/HANDOFF.md` - continuing work?
   - `TODO.md` - existing progress?
   - `memory/status.md` - last known state?
3. **Begin appropriate phase**:
   - New task → Research (spawn Explore subagent)
   - Continuing → Resume from handoff
4. **Always get plan approval** before implementing

## Task

$ARGUMENTS
