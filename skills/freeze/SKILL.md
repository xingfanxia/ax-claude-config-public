---
name: freeze
description: Restrict agent edits to a user-specified directory for the current session. Use when the user asks to freeze or lock edit scope.
---

# Freeze

Adapted from gstack's /freeze.

Apply the user's requested edit boundary. This is an instruction-level
restriction, not an operating-system sandbox.

## Activation

Activate only when the user requests a scope lock, not when this file is read
for an audit. Reuse a directory already specified in the request; ask only when
the target is missing or ambiguous. Resolve its real path and state the active
boundary once.

## Scope

Before any mutation, resolve the target through symlinks and check that it is
inside the allowed directory at a path-component boundary. For a new file,
resolve the nearest existing ancestor before checking the destination.

Apply the boundary to file tools, shell writes, generated output, and delegated
writers. Reading outside it is allowed unless another permission restricts
reads. Tests and instruction files follow the same edit boundary; do not invent
an exception because they support the frozen module.

If an edit is outside scope, finish useful in-scope work and identify the exact
needed extension. The user can authorize that extension or remove the lock;
no particular slash command or confirmation phrase is required. A task request
that does not clearly change the lock does not silently expand it.

## End or change the lock

An explicit unfreeze/unlock request removes the edit restriction. An explicit
new scope replaces the prior one. The lock is session-scoped; if using guard,
unfreezing leaves its careful component active.

State the resulting boundary or that it has been lifted. Do not claim technical
enforcement beyond what the actual harness provides.
