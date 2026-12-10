# Build agent settings

Keep `plan` and `verify` in the main agent with the model and reasoning / effort selected by the user. Delegate `build` (and defect fixes during `build`) to a separate agent using the settings below.

| Provider | Model | Reasoning / Effort |
| --- | --- | --- |
| Claude Code | `sonnet` (latest Sonnet alias) | `medium` effort |
| Codex | `sol 6.2` | `medium` reasoning |
| Antigravity | `neon` | `medium` effort |

- Update this file when changing the default build model so `workflow.md` stays unchanged.
- If the project's `AGENTS.md` or `CLAUDE.md` specifies a build model override, follow that override.
- If the active provider cannot select a separate subagent model, use its default subagent.
