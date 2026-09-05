# Agent routing

AX's Codex policy is `gpt-6-astra` with `xhigh` reasoning for the
coordinator and every coding-agent role, including retrieval, implementation,
review, debugging, and planning. Roles describe responsibilities and file
ownership; they do not choose model tiers.

Use explicit Codex model/reasoning settings or inherit a runtime that enforces
both values for every role. Inspect available runtime metadata before claiming
a worker used them. If a role or external worker has a lower override, remove
that override through the supported configuration surface or keep the work on
the correctly configured coordinator.

This repository contains Claude-compatible Markdown agent definitions.
Their supported `model: inherit` field keeps the caller's model; reasoning
belongs to the host runtime. An OpenAI model ID or Codex TOML reasoning key in
Claude frontmatter is not a cross-provider adapter. A Claude-only host that
cannot execute Astra cannot establish the Codex policy by renaming a model.

For GSD or other external workflow engines, do not apply legacy quality,
balanced, or budget model profiles to Codex. Dispatch with the enforced
Astra/`xhigh` runtime, preserving phase contracts. If the installed engine
cannot express that policy, use compatible native agents or direct execution
and disclose the limitation. Never silently fall back to a lower route.

The native Codex defaults live in the consuming Codex installation, not in
`settings.template.json`. This public mirror does not launch, reconfigure,
or prove the settings of already running agents.

References:
- [Using GPT-6 Astra](https://developers.openai.com/api/docs/guides/latest-model)
  informs autonomy, instruction sensitivity, delegation, and proportionate tests.
- [Claude subagent configuration](https://code.claude.com/docs/en/sub-agents)
  defines the supported inheritance field.

Uniform Astra/`xhigh` is the user's preference, not a requirement from either
provider. Image generation and application-runtime model choices are separate.
