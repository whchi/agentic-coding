---
name: feature-loop
description: Open, plan, build, verify or resume a tracked feature in docs/features/.
disable-model-invocation: true
---

# Feature Loop

Read the [shared workflow](references/workflow.md) for stage selection, approvals, verification limits and delegation. Follow the project's instructions. Load the instructions for each stage only when entering it.

| Stage | Invocation | Instructions |
| --- | --- | --- |
| open | `feature-loop open <requirement, slug or card>` | [open.md](references/open.md) |
| plan | `feature-loop plan <slug>` | [plan.md](references/plan.md) |
| build | `feature-loop build <slug>` | [build.md](references/build.md) |
| verify | `feature-loop verify <slug>` | [verify.md](references/verify.md) |

For a selected card, use `feature-loop open path/to/cards.json F01.1`, `feature-loop open TEAM-123` or a GitHub issue URL. Follow the [card handoff](references/card.md) for any stage of a feature sourced from a card.

At each handoff, record the result in the feature document. Report every stage and round, including failures, fixes, remaining work, document path, status, plan cycle, verify count and the next decision. If progress is blocked before a document exists, report the blocker directly.
