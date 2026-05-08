#!/usr/bin/env node
// Reads settings.json from stdin, writes a cleaned copy to stdout with
// vibe-island hook entries removed. Used by the ~/.claude/.git/hooks/pre-commit
// hook so committed settings.json never contains machine-local hook paths.
// Safe to run anywhere: empty hook arrays and empty event keys are pruned.

const MARKERS = ["vibe-island-bridge"];
const isIsland = (x) => MARKERS.some((m) => (x || "").includes(m));

let data = "";
process.stdin.on("data", (c) => (data += c));
process.stdin.on("end", () => {
  let obj;
  try {
    obj = JSON.parse(data);
  } catch (e) {
    // Malformed JSON — pass through unchanged so git surfaces the real error
    process.stdout.write(data);
    process.exit(0);
  }

  if (obj && obj.hooks && typeof obj.hooks === "object") {
    for (const event of Object.keys(obj.hooks)) {
      const arr = obj.hooks[event];
      if (!Array.isArray(arr)) continue;
      const kept = [];
      for (const entry of arr) {
        if (!Array.isArray(entry.hooks)) {
          kept.push(entry);
          continue;
        }
        const rest = entry.hooks.filter(
          (h) => !isIsland(h.command) && !isIsland(h.url),
        );
        if (rest.length > 0) {
          kept.push({ ...entry, hooks: rest });
        }
      }
      if (kept.length) obj.hooks[event] = kept;
      else delete obj.hooks[event];
    }
  }

  process.stdout.write(JSON.stringify(obj, null, 2) + "\n");
});
