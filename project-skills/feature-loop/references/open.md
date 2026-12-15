# Open stage

Identify the requirement or English kebab-case slug. Inspect Git status, existing worktrees and the contents of `docs/features/<slug>.md` before creating a branch or writing anything. Resolve an ambiguous target with the user.

## Classify the document

- **Tracked feature.** Use the recorded workspace, branch and progress. Check the cycle and count against the handoffs and verification log. Report the next step from the [shared workflow](workflow.md) without changing progress or creating another branch.
- **Incomplete or conflicting tracking history.** Signs include a prior cycle, verification log, build handoff or recorded workspace with missing or conflicting fields. Recover only what the evidence establishes. If uncertain, preserve the document, explain the gap and stop for clarification. Never initialize over prior work.
- **Untracked spec draft or absent document.** Register the feature below. A spec from `to-spec` may already have decisions, task IDs and acceptance criteria. Those alone establish neither tracking history nor permission to build.

## Register the feature

1. Resolve the user's base ref or current HEAD and record the ref and SHA. Stop if Git or the base commit is unavailable. Reuse a branch only when the user explicitly selected it. Otherwise create `feature/<slug>`. When isolation is needed, create the worktree and any new branch together through the [six-worktree limit](workflow.md#parallel-limits). Preserve unrelated work and check the destination for conflicting versions before writing.
2. Use the [feature template](../assets/feature-template.md) for missing structure. For a new document, fill in known requirements or link the authoritative external spec. For a draft at the feature path, extend it in place in the selected workspace. Carry over any uncommitted draft content if changing workspaces. Preserve existing text, IDs, decisions, links and open questions. Add only missing sections and tracking fields. Never replace the draft with the template or duplicate requirements.
3. Record the actual workspace and branch, the opening instruction and the initial state from the shared workflow. Check the resulting document against the original. Leave unresolved design decisions for plan.

Report the workspace, branch and suggested next step. End the open run here.
