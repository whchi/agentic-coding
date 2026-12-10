# Clarification and Scenario Review

Consult the source material, recorded decisions, and actual codebase behavior before questioning the user. Ask only about genuinely open judgments, prioritizing upstream decisions that constrain downstream options; batch independent questions together. Present concrete options, trade-offs, and a recommendation, and carry forward answers already settled. Where a requirement cannot be resolved on paper alone, propose the smallest executable check or example that would settle it.

Record unresolved questions, responsible decision-makers or missing evidence, provisional estimation assumptions, risks, and affected card IDs under **Source Gaps** in `breakdown.md`. Mirror every item that blocks implementation onto the affected cards' `blockers` array, and update scenarios, estimates, and blockers once answers arrive. Reuse the project glossary or a topic-level `CONTEXT.md` for canonical terms, and document consequential architectural trade-offs as ADRs per project convention.

## Auditing Every Scenario in Scope

- Verify consistency of actors, domain terms, and states; confirm that initial states are reachable and outcomes satisfy the Goal, shared preconditions, and design mocks.
- Check coverage of applicable happy paths, alternative flows, and rejection cases—particularly authorization, timeouts, duplicate submissions, upstream failures, and invariants that must hold under failure.
- Confirm that screens, controls, and outcomes trace back to source material, and that empty, error, and blocked states have observable, testable behavior.
- Confirm that an implementer can tell how to reproduce each scenario, where to observe the result, and what test data or environment is required.

Report findings by scenario ID, stating the defect, its impact, and the recommended revision; group clean scenarios concisely. Deliver findings alone when asked solely for a review; update the affected documents in tandem when edits are authorized.
