#!/usr/bin/env node
// Moves vibe-island-bridge hook entries from settings.json → settings.local.json.
// Registered as UserPromptSubmit hook in settings.local.json — keeps git-tracked
// settings.json clean of machine-specific island entries. Idempotent.

const fs = require("fs");
const os = require("os");
const path = require("path");

const MAIN = path.join(os.homedir(), ".claude", "settings.json");
const LOCAL = path.join(os.homedir(), ".claude", "settings.local.json");
const MARKERS = ["vibe-island-bridge"];

const isIsland = (x) => MARKERS.some((m) => (x || "").includes(m));
const readJson = (p) => {
  try {
    return JSON.parse(fs.readFileSync(p, "utf8"));
  } catch {
    return null;
  }
};
const writeAtomic = (p, obj) => {
  const tmp = `${p}.${process.pid}.${Date.now()}.tmp`;
  fs.writeFileSync(tmp, JSON.stringify(obj, null, 2) + "\n");
  fs.renameSync(tmp, p);
};

function scrub() {
  const main = readJson(MAIN);
  if (!main || !main.hooks) return 0;
  const local = readJson(LOCAL) || {};
  local.hooks = local.hooks || {};
  let moved = 0;

  for (const event of Object.keys(main.hooks)) {
    const arr = main.hooks[event];
    if (!Array.isArray(arr)) continue;
    const kept = [];
    for (const entry of arr) {
      if (!Array.isArray(entry.hooks)) {
        kept.push(entry);
        continue;
      }
      const island = entry.hooks.filter((h) => isIsland(h.command) || isIsland(h.url));
      const rest = entry.hooks.filter((h) => !isIsland(h.command) && !isIsland(h.url));
      if (island.length > 0) {
        local.hooks[event] = local.hooks[event] || [];
        const cmd = island[0].command || island[0].url;
        const dup = local.hooks[event].some(
          (e) =>
            (e.matcher || "") === (entry.matcher || "") &&
            Array.isArray(e.hooks) &&
            e.hooks.some((h) => (h.command || h.url) === cmd),
        );
        if (!dup) local.hooks[event].push({ matcher: entry.matcher, hooks: island });
        moved += island.length;
      }
      if (rest.length > 0) {
        entry.hooks = rest;
        kept.push(entry);
      }
    }
    if (kept.length) main.hooks[event] = kept;
    else delete main.hooks[event];
  }

  if (moved > 0) {
    writeAtomic(MAIN, main);
    writeAtomic(LOCAL, local);
    console.error(`[scrub-island] moved ${moved} entries from settings.json → settings.local.json`);
  }
  return moved;
}

let data = "";
process.stdin.on("data", (c) => (data += c));
process.stdin.on("end", () => {
  try {
    scrub();
  } catch (e) {
    console.error(`[scrub-island] error: ${e.message}`);
  }
  process.stdout.write(data);
});
