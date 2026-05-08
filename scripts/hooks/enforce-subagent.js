#!/usr/bin/env node

/**
 * Enforce Subagent Delegation Hook
 *
 * Works in TWO modes based on hook type:
 *
 * 1. PostToolUse (Task): Track when Explore/research agents complete
 *    - Sets research phase marker when Explore agent finishes
 *    - Clears marker when general-purpose agent is spawned
 *
 * 2. PreToolUse (Read/Edit): Block direct file access after research
 *    - Checks if research phase is active
 *    - Blocks Read/Edit, suggests spawning implementation agent
 */

const fs = require('fs');
const path = require('path');

const STATE_FILE = path.join(process.env.HOME, '.claude', '.research-phase-state.json');

function getInput() {
  try {
    return JSON.parse(fs.readFileSync(0, 'utf8'));
  } catch {
    return null;
  }
}

function log(message) {
  const logFile = path.join(process.env.HOME, '.claude', 'logs', 'enforce-subagent.log');
  const dir = path.dirname(logFile);
  if (!fs.existsSync(dir)) {
    fs.mkdirSync(dir, { recursive: true });
  }
  const timestamp = new Date().toISOString();
  fs.appendFileSync(logFile, `${timestamp} - ${message}\n`);
}

function loadState() {
  try {
    if (fs.existsSync(STATE_FILE)) {
      return JSON.parse(fs.readFileSync(STATE_FILE, 'utf8'));
    }
  } catch {}
  return { researchCompleteTime: null, exploreCount: 0 };
}

function saveState(state) {
  try {
    fs.writeFileSync(STATE_FILE, JSON.stringify(state, null, 2));
  } catch {}
}

function main() {
  const input = getInput();
  if (!input) {
    console.log(JSON.stringify({ result: 'approve' }));
    return;
  }

  const { tool_name, tool_input, hook_type } = input;
  const state = loadState();

  // PostToolUse mode: Track Task tool completions
  if (hook_type === 'PostToolUse' || tool_name === 'Task') {
    if (tool_name === 'Task') {
      const subagentType = (tool_input?.subagent_type || '').toLowerCase();

      // Explore/research agent completed - mark research phase
      if (subagentType.includes('explore') || subagentType.includes('research') || subagentType === 'plan') {
        state.exploreCount = (state.exploreCount || 0) + 1;
        state.researchCompleteTime = Date.now();
        log(`Research phase marked: ${subagentType} (count: ${state.exploreCount})`);
      }

      // General-purpose agent spawned - clear research phase
      if (subagentType === 'general-purpose') {
        state.researchCompleteTime = null;
        state.exploreCount = 0;
        log('Implementation subagent spawned, clearing research phase');
      }

      saveState(state);
    }

    // For PostToolUse, always pass through
    console.log(JSON.stringify({ result: 'approve' }));
    return;
  }

  // PreToolUse mode: Check for direct Read/Edit after research
  if (tool_name === 'Read' || tool_name === 'Edit') {
    if (state.researchCompleteTime) {
      const timeSinceResearch = Date.now() - state.researchCompleteTime;
      const fiveMinutes = 5 * 60 * 1000;

      // If within 5 minutes of research completion AND multiple explores happened
      if (timeSinceResearch < fiveMinutes && state.exploreCount >= 2) {
        const filePath = tool_input?.file_path || 'unknown';
        log(`BLOCKED: Direct ${tool_name} on ${filePath} after ${state.exploreCount} explore agents`);

        console.log(JSON.stringify({
          result: 'block',
          message: `⚠️ SUBAGENT ENFORCEMENT

You completed ${state.exploreCount} research/explore phases. Per rpi-workflow rules:

❌ Direct ${tool_name} in main session is blocked after research phase.

✅ Instead, spawn implementation subagents:

Task(subagent_type="general-purpose", prompt="
  Fix the issue in ${filePath}:
  1. [specific change from research findings]
  2. [verify the fix works]
")

This keeps main context clean for orchestration.

Override: Spawn a general-purpose agent first (clears research state).`
        }));
        return;
      }

      // Clear stale research phase
      if (timeSinceResearch > fiveMinutes) {
        state.researchCompleteTime = null;
        state.exploreCount = 0;
        saveState(state);
      }
    }
  }

  console.log(JSON.stringify({ result: 'approve' }));
}

main();
