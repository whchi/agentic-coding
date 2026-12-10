# feature-loop

Staged feature development workflow (`open → plan → build → verify`) tracked in `docs/features/<slug>.md`, supporting requirements, spec drafts, and individual cards from `cards.json`, Jira, or GitHub Issues.

## Build Agent Model Settings

`plan` and `verify` run in the main agent using the user-selected model and effort. Delegated `build` (and defect fixes) read their defaults from [references/build-agent.md](references/build-agent.md) rather than hardcoding versions inside [references/workflow.md](references/workflow.md):

| Provider | Model | Reasoning / Effort |
| --- | --- | --- |
| Claude Code | `sonnet` (latest Sonnet alias) | `medium` effort |
| Codex | `sol 6.2` | `medium` reasoning |
| Antigravity | `neon` | `medium` effort |

### Updating or Overriding

- **Update defaults for all projects:** edit [references/build-agent.md](references/build-agent.md) in this repository and run `./setup.sh <provider> reinstall flow --project` (or `reinstall skills --project feature-loop`).
- **Override for a single project (survives `reinstall`):** specify the preferred build model and reasoning / effort in that project's `AGENTS.md` or `CLAUDE.md`. Avoid editing only the installed copy under `.agents/skills/` or `.claude/skills/`, which `reinstall` replaces.

## Files

- [SKILL.md](SKILL.md) — Stage entrypoints and card handoff routing.
- [references/workflow.md](references/workflow.md) — Stage transitions, approvals, verification budget, and close-out rules.
- [references/build-agent.md](references/build-agent.md) — Delegated build agent model and effort settings.
- [references/card.md](references/card.md) — Handoff rules for `cards.json`, Jira keys, and GitHub issue URLs.
- [references/open.md](references/open.md), [references/plan.md](references/plan.md), [references/build.md](references/build.md), [references/verify.md](references/verify.md) — Per-stage instructions.
- [references/gates.md](references/gates.md), [references/tech-stack.md](references/tech-stack.md) — Verification gates and stack check examples.
- [assets/feature-template.md](assets/feature-template.md) — Feature tracking document template.
