---
name: requirement-breakdown
description: Distill discussions, specifications, or design mocks into user goals, Gherkin acceptance scenarios, scenario reviews, and a tracker-agnostic cards.json with estimates and prerequisites; does not publish tickets.
disable-model-invocation: true
---

# Requirement Breakdown

Pick up from the material already on hand, adhering to the project's directory conventions, domain terminology, and the user's language. Carry out whichever stage is requested—analysis, scenario review, or full backlog decomposition—without redoing completed work.

## From Goals to Scenarios

- Inspect the supplied specification, prior discussion, and relevant codebase. When the source is an existing issue, read its comments as well. Cross-check domain vocabulary, architectural decisions, and existing tests, explicitly distinguishing verified behavior from assumptions and open questions.
- Archive external sources and organize actor-driven outcomes (**Goal**), independently verifiable capabilities (**Feature**), and concrete acceptance cases (**Scenario**) per the [requirement format](references/user-goal-format.md).
- Audit every scenario in scope using the [clarification and review rules](references/review-and-grill.md). Resolve decisions that affect acceptance criteria—or record them as explicit blockers—while advancing independent work.

## Decomposing into Deliverable Cards

Map each Feature to one card by default, encompassing every layer—data model, API, UI, and tests—required to deliver a verifiable outcome. Gauge granularity with three questions:

1. Can a fresh session, reading only this card and its linked sources, complete and demonstrate the outcome end to end? If the scope is too broad, split it into separately verifiable Features; use subtasks only for implementation subdivisions within one outcome.
2. Which cards must finish before work here can begin? Record only direct, genuinely gating prerequisites. Dependencies may cross Goals, while each Goal keeps its own cards. Where preparatory refactoring materially simplifies downstream work, state its cost and rationale before adding a prerequisite card.
3. Which product decisions, permissions, or external resources remain unsettled? Record them on each affected card with clear resolution criteria. Preliminary estimates are acceptable, provided they are revisited before implementation begins.

For wide mechanical renames or cross-system migrations, sequence the work as expand–contract: introduce the compatible replacement first, migrate call sites in bounded batches, and schedule removal of the legacy form as a separate card gated on every migration batch (requiring verification of zero remaining callers and explicit authorization before deletion). Specify the verification check for each batch; where batches can only be validated once combined, add an integration verification card blocked by all batches.

## Delivery

When asked solely for analysis or scenario review, deliver only the requested artifacts or findings and skip card generation. When creating or updating cards, produce `breakdown.md` and `cards.json` per the [card format](references/breakdown-json-format.md), verifying estimates, scenarios, and dependencies. Run [check_dependencies.py](scripts/check_dependencies.py) with Python 3.9+ (script path relative to this skill directory; manifest path in the user's project), passing `--require-handoff` for new lists. On requirement revisions, update only affected entries while preserving existing IDs, issue keys, and tracker configuration.

Present each card in topological order with its delivery outcome, estimate, prerequisites, and open blockers, highlighting candidates to merge or split further and explaining which cards are ready to start immediately. Completing the breakdown does not authorize creating external issues. When ready to publish, instruct the user to invoke `requirement-to-ticket` with the `cards.json` path; to start implementation directly from a local card, use `feature-loop open <path/to/cards.json> <card.id>`.
