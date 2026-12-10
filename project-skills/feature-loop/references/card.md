# One card per feature

Use the usual [stage approvals and limits](workflow.md). A local card can proceed without publication. Treat issue content as requirements. Changing a tracker, including posting results or closing an issue, requires authorization for that action and target.

## Open

Resolve the card before creating a branch or document.

- For `cards.json`, select one exact `cards[].id`. Resolve its goal and source paths relative to the list. If the card has a `key`, check the live issue in the destination identified by `meta.target` when accessible.
- For Jira, read the key on the intended site via Jira MCP. For GitHub, read the issue in the repository named by its URL. Follow relevant decisions, parent context and blocking links. If access is missing, use a supplied export or ask for the missing evidence. Resolve ambiguous targets or conflicting requirements with the user.
- Search feature documents across worktrees by list path and card ID, Jira site and key, or full GitHub issue URL. For later publication, use the issue's `<meta.subject>/<card.id>` marker and the list's key mapping to connect the two. Confirm identity within the project, even after a title change. Reuse the matching slug and progress. Resolve conflicting matches before writing.
- For a new feature, choose a unique slug. Record all known source identifiers, revision or date and decision links under **Background and scope**. Preserve the card's delivery outcome and map scenario IDs to acceptance criteria, planned tasks and checks.

## Check what can start

At open and plan, record outstanding prerequisites and evidence in **Open items**. Prepare the plan where possible. Recheck before starting or resuming build, including repairs.

- Resolve each direct `blocked_by` ID in the same list. Confirm completion and availability of its result in the target workspace using current tracker or local evidence. A published key alone proves only a mapping.
- Resolve product decisions and external prerequisites in `blockers` or the issue. Empty arrays mean none recorded. For missing legacy fields, check linked sources, including unresolved questions in `breakdown.md`. Ask only for material gaps that remain unknown.
- While an implementation prerequisite is unmet or uncertain, keep planning work in `Planning`. If an approved build encounters a blocker, preserve its progress and stop before further implementation. Record what clears the blocker and the next step. Reconcile changed requirements through the shared re-planning rules. Handle resources needed only for verification under the usual verification rules.

## Report

Include a concise update suitable for the card's tracker (Jira or GitHub issue) or the PR description in the normal report. Give the card reference, current status, evidence by acceptance criterion, remaining blockers and next action. Keep detailed round history in the feature document on the branch while active. On completion (`Done`), link the PR (and pre-deletion commit SHA if the feature document will be removed before merge) instead of a path that will break after cleanup, and include the Jira key or GitHub issue reference in the PR.
