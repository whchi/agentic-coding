---
description: "Turn an existing discussion into a local, independently usable specification."
disable-model-invocation: true
---

# /to-spec

Synthesize the supplied conversation, notes and relevant repository evidence. Use established project terminology. Distinguish agreed behavior from observations, assumptions and suggestions. Resolve factual questions from available sources. Record consequential gaps and what they block without restarting the interview.

Use the project's format. Include only what a new reader needs to implement and verify the change.

- Problem, affected users, intended outcome and explicit exclusions.
- Observable acceptance criteria with stable IDs. Cover failure cases and invariants when relevant.
- Settled decisions, constraints, rationale and links to authoritative sources.
- How to verify each outcome, including prerequisites. Identify work still awaiting a decision.

Respect a requested destination. Otherwise update the matching local spec or feature document when unambiguous. Preserve existing IDs, unrelated material, approvals, status, plan cycles, tasks and verification history. Flag conflicts with approved scope for re-planning. If there is no clear destination, return the complete draft in chat. Keep one authoritative version.

Check that a reader without the conversation can tell what is agreed, what is open and how success will be observed. Check links and review any document diff. Return the location or draft and material gaps. This command alone does not authorize starting a feature, changing code, creating a branch, publishing issues or advancing workflow state.
