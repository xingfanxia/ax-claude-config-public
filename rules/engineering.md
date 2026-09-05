# Engineering Standards

## Immutability
Never mutate — spread to create new objects: `return { ...user, name }`, not `user.name = name`.

## File Organization
Many small files > few large files. 200-400 lines typical, 800 max. Organize by feature/domain, not by type.

## Error Handling
Errors must be loud — catch, log with context, rethrow with user-friendly message. No silent failures.

## Input Validation
Validate at system boundaries with Zod (or equivalent). Trust internal code.

## Testing

| Anti-Pattern | Fix |
|--------------|-----|
| Assert on mock elements | Test real component behavior or unmock it |
| Test-only methods in production classes | Move cleanup to test utilities |
| Mock without understanding dependencies | Understand what you're isolating first, mock minimally |
| Incomplete mocks | Mirror real API response shape completely |
| Tests that repeat implementation | Verify observable behavior or a failure mode |

**Mocks are tools to isolate, not things to test.** If your test only proves the mock exists, it proves nothing.

For dependent work, a compact `[step] → verify: [check]` plan can make acceptance clear. Run required checks and tests appropriate to the changed behavior. Reuse passing results until the diff or unresolved risk changes; do not add generic coverage targets or test scaffolding for low-impact reversible edits.

## Security

OWASP hygiene is covered by Claude Code's default system prompt. This rule is for incident response:

If a security issue is found → STOP, invoke **security-reviewer** agent, fix CRITICAL issues before continuing, rotate any exposed secrets.

## Dependencies & Model Versions

Training-data defaults are stale. Before writing a package version, library API import, or LLM model ID:

1. **Check current latest** via registry CLI (`npm view X version`, `pip index versions X`, `cargo search X`, `go list -m -versions X`) or **context7 MCP** for framework docs
2. **For LLM model IDs** specifically: consult **claude-api** skill (Anthropic), **vercel:ai-sdk** skill, or context7 MCP (OpenAI / Gemini / etc.). Never hardcode a model ID from memory — `claude-3-*`, `gpt-3.5-*`, `gemini-1.5-*` are all superseded.
3. **Never copy versions from memory.** Training cutoff is always behind reality.

Required for shipped code. For throwaway scripts, flag the default so the reviewer can override.
