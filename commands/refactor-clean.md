# Refactor Clean

Identify dead-code candidates and remove only those supported by evidence and the requested cleanup scope. Analysis or review alone remains read-only.

1. Run dead code analysis tools:
   - knip: Find unused exports and files
   - depcheck: Find unused dependencies
   - ts-prune: Find unused TypeScript exports

2. Report candidates with evidence; use the project's report location if a durable report is useful.

3. Verify ownership and use before classifying a candidate:
   - Check imports, dynamic loading, framework conventions, package scripts, CI discovery, generated-file ownership, and external consumers as applicable.
   - Test files and utilities are not inherently safe to delete. A test runner may discover tests without imports, and removing one can reduce coverage while leaving the suite green.
   - Treat API routes, components, configuration, and entrypoints according to their actual contracts and consumers.

4. Apply only justified removals within the authorized scope. Leave uncertain candidates intact and explain the missing evidence.

5. Verify proportionately:
   - Establish or reuse a relevant passing baseline; distinguish pre-existing failures.
   - Group related removals, then check affected behavior and required project contracts.
   - Run a full suite when shared dependencies or project requirements warrant it, not before every individual deletion.
   - If a removal causes a regression, restore only the agent's own removal without discarding user changes.

6. Show summary of cleaned items

Do not equate a green suite with proof of dead code. Report what was removed, the evidence and checks used, and any remaining coverage gap.
