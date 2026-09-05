---
name: security-review
description: Review concrete security risks when a task materially changes identity, permissions, secrets, private data, untrusted uploads, payments, infrastructure exposure, or destructive persistence. Also use for an explicitly requested security audit; ordinary API edits do not trigger a generic checklist.
---

# Security Review

Identify exploitable failures at the boundary actually in scope. A security
review produces findings; implement changes only when the user requests fixes.
This skill is self-contained and does not require a separate review skill.

## Establish the boundary

Name the assets, actors, trusted inputs, entry points, and consequence of
failure. Inspect actual enforcement and data flow before proposing controls.
Preserve existing authorization and required project gates. Do not add a new
approval flow merely because the task mentions authentication or an API.

Select the applicable checks:

- Identity and ownership: enforce authorization on the server for the actual
  object, tenant, and action; inspect both allowed and denied cases.
- Untrusted input: validate at the owning boundary, parameterize queries, and
  encode or sanitize output for its destination.
- Uploads: do not trust filename, extension, or client-supplied MIME alone.
  Apply the product's byte, format, processing, and access constraints.
- Filesystem access: assess containment at the actual file operation, including
  absolute paths, symlinks, and check/use races when attackers can modify the
  filesystem. Normalization or a string-prefix check alone is not containment.
- Outbound requests: validate intended destinations through DNS resolution,
  the actual connection, and every permitted redirect. An initial hostname
  allowlist alone does not prevent SSRF.
- Sessions and browser state: evaluate token storage, cookie scope, CSRF, XSS,
  CORS, and CSP together with the application's actual threat model.
- Secrets and personal data: avoid exposing credentials or sensitive content
  in prompts, logs, URLs, errors, source files, or reports. Use the existing
  approved credential store and preserve account isolation.
- Payments and wallet actions: bind authorization to the intended recipient,
  amount, network, nonce and action where relevant; check replay resistance,
  idempotency, and persisted transaction state. Verify SDK APIs from current
  primary documentation rather than copying a sample verifier.
- Resource abuse and dependencies: assess meaningful cost/exhaustion risks,
  reachable vulnerable dependencies, and artifact provenance. Dependency
  upgrades and new infrastructure controls are scoped changes, not automatic
  outcomes of running an audit.

For changes to IAM, network exposure, cloud storage, CI identity, or recovery,
read the relevant sections of
[cloud-infrastructure-security.md](cloud-infrastructure-security.md).
Its examples and checklists are conditional review aids; adapt them to the
changed boundary and verify operations against current provider documentation.

## Evidence and result

Support findings with a location, trigger, expected boundary, observed failure,
and practical impact. Prioritize concrete correctness or exposure risks.
Distinguish verified behavior, untested hypotheses, and external limitations.

For an authorized fix, use the smallest check that protects the failure mode,
including a denied or malformed case when relevant. Use offline fixtures for
network or exploit cases unless live testing is explicitly authorized.
Complete required project checks and reuse passing results while the relevant
diff is unchanged.

Return the findings or verified changes and remaining limitations. Do not rotate
credentials, alter production permissions, publish a report, contact others,
or claim a clean deployment merely because this review was requested.

For path and outbound-request reviews, consult the primary guidance on
[filesystem traversal and races](https://go.dev/blog/osroot) and
[SSRF prevention](https://cheatsheetseries.owasp.org/cheatsheets/Server_Side_Request_Forgery_Prevention_Cheat_Sheet.html).
