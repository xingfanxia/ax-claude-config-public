# Verification Command

Run comprehensive verification on current codebase state.

## Instructions

Execute verification in this exact order:

1. **Build Check**
   - Run the build command for this project
   - If it fails, report errors and STOP

2. **Type Check**
   - Run TypeScript/type checker
   - Report all errors with file:line

3. **Lint Check**
   - Run linter
   - Report warnings and errors

4. **Test Suite**
   - Run all tests
   - Report pass/fail count
   - Report coverage percentage

5. **Console.log Audit**
   - Search for console.log in source files
   - Report locations

6. **Secret Scan (when included in the selected mode)**
   - Use the project's configured scanner on the requested diff or source scope.
   - Report the command, scope, outcome, and limitations; do not print secret values.
   - If unavailable or not run, report NOT RUN with the reason. A grep for logs,
     a passing build, or no visible credentials is not secret-scan evidence.

7. **Git Status**
   - Show uncommitted changes
   - Show files modified since last commit

## Output

Produce a concise verification report:

```
VERIFICATION: [PASS/FAIL]

Build:    [OK/FAIL]
Types:    [OK/X errors]
Lint:     [OK/X issues]
Tests:    [X/Y passed, Z% coverage]
Secrets:  [PASS: no findings in scanned scope / FAIL / NOT RUN / SKIPPED by mode]
Logs:     [OK/X console.logs]

Ready for PR: [YES/NO]
```

If any critical issues, list them with fix suggestions.

Every result must reflect an executed check. Mark checks omitted by the chosen
mode as SKIPPED, checks prevented by failure or unavailable tools as NOT RUN, and
coverage as NOT MEASURED unless measured. Do not report PR readiness when a
required check remains unrun or failed. A clean secret scan covers only the
reported scope and scanner capabilities.

## Arguments

$ARGUMENTS can be:
- `quick` - Only build + types
- `full` - All checks (default)
- `pre-commit` - Checks relevant for commits
- `pre-pr` - Full checks plus security scan
