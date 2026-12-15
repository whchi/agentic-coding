# Shared loop workflow

Keep one progress record at `docs/features/<slug>.md` alongside the code on the active branch (see [close-out](#close-out-a-finished-feature)). Check the actual workspace when resuming. The loop grants no permission to commit, push, merge, release or remove workspaces.

## Parallel limits

From the target checkout, set `LIMITS` to the absolute path of this skill's [limits.py](../scripts/limits.py). Pass that path and these rules to every delegated agent. Use Python 3.9+ on macOS or Linux with writable Git common storage and local file locks. If coordination is unavailable, report the blocker before starting affected commands.

- **Six linked worktrees per repository**, excluding the primary checkout. For every new worktree, run `python3 "$LIMITS" worktree -b feature/<slug> <path> <base>` with the actual arguments you would give `git worktree add`. At capacity defer new work until a slot opens. Continue existing work without removing, pruning or repurposing another checkout.
- **Two concurrent test commands across all checkouts**, including the primary checkout. Wrap each unit, integration, feature and E2E invocation, including focused runs and retries, with `python3 "$LIMITS" test <command> [args...]`. For example, `python3 "$LIMITS" test pnpm exec vitest run src/cart.test.ts`. Run one foreground test runner per invocation. Queued commands start in registration order as slots free up. Let the existing process wait. Do not launch duplicate retries. Runner-internal workers share that command's slot.

Follow these soft limits even without hooks. Optional project hooks enforce the same limits by rejecting recognized direct commands. On denial retry through the indicated helper. Wrap custom test scripts too. These limits coordinate participants sharing one Git common directory. Independent clones and commands outside the helper do not participate in the queue. Coding, review, lint and builds without tests can proceed while tests wait.

## Choose a stage

Follow the requested stage. Explicit [open](open.md) only locates or registers a feature, including an existing spec draft. Other stages require a registered feature. If registration is missing, suggest open and stop. If the workspace, document or counters conflict, reconcile from evidence and ask about unresolved differences before changing progress. Never assume a missing count is zero.

When resuming work, close any interrupted verification first. Otherwise, for “continue”, use **Status** below and report any stale **Next step**. Continue approves only the indicated stage and its permitted follow-up in this run. Wait if the target or choice of action is unclear, or a blocker in **Open items** still prevents that stage. Carry ordinary draft questions into planning.

| Status | Next step on resume |
| --- | --- |
| Planning | Plan or finish the current plan. |
| Ready to build | Build once the user approves implementing this plan. |
| Building | Resume unfinished tasks with their recorded attempts. |
| Ready to verify | Verify the current build if a round remains. |
| Verifying | Close the interrupted round from its log and stop. |
| Needs fix | Build the recorded fixes once any blockers are resolved. |
| Needs re-plan | Ask for the scope or design decision. Plan again only with approval. |
| Done | No next stage. |
| Verify limit | Stop for the user's decision. Keep unresolved work unverified. |

Write the corresponding `feature-loop <stage> <slug>` in **Next step**, including any prerequisite, or record why the loop stops. Status alone grants no approval. If an earlier stage's output is missing, propose that stage and stop.

## When to continue in the same run

- **Open** and **plan** each report and stop. Starting implementation requires approval of the completed plan.
- **Completed build** records its handoff, reports and proceeds directly to verify if a round remains. Otherwise report the exhausted budget and stop.
- **Verify** follows the outcome table below. Only its automatic fix row can return to build without a new instruction. Approval covers bringing the implementation into line with the agreed plan.
- Stop at every other decision. Do not start background work to bypass a stop.

## Plan cycles and verification rounds

A newly registered feature starts in `Planning`, cycle 1, with `0 / 2` rounds used. Each cycle permits two rounds. Local build checks and per-task fix attempts are separate.

Only an explicit user decision to revise scope, design or acceptance criteria starts a new cycle. At the start of that re-plan, record the reason, increment the cycle once and reset its count to `0 / 2`. Preserve earlier history by cycle. Require a new build handoff. Never re-plan solely to gain rounds. Initial planning, fixes, reopening, resuming and renaming preserve the count.

On entry to verify, handle an existing `Verifying` status first, even at `2 / 2`. Close that interrupted round using only recorded evidence. Mark unfinished checks, apply the table as incomplete, and stop regardless of the result. Run no checks and do not increment again. Any further round needs user approval and remaining budget.

For a fresh round, require a matching completed build and available budget. Before the first check, persist `Verifying`, increment the count, and log cycle, round, time, actual HEAD and the scope of uncommitted changes. Start with the diff review so verification is underway before queuing tests. Waiting for capacity never starts another round or counts as a fix attempt. The round covers this one snapshot and counts even if blocked or interrupted.

## Close a verification round

Record **all** findings and unresolved blockers, even when several apply. Select the **first matching row** for status and action. Report the result before continuing.

| Condition, in priority order | Status | Action |
| --- | --- | --- |
| Completed round with passing evidence for every required check and acceptance criterion, no unresolved failure | Done | Stop. |
| Round 2 failed, incomplete or interrupted | Verify limit | Stop. Report any decision or setup still needed. |
| Resolving a finding requires changing scope, an approved design decision or acceptance criteria | Needs re-plan | Stop for the user's decision. Preserve defects for the revised plan. |
| A required check lacks an external prerequisite that build cannot supply | Needs fix if implementation defects are confirmed, otherwise Ready to verify | Stop until the prerequisite is available. |
| Confirmed implementation defects can be fixed within the plan | Needs fix | For an uninterrupted round, hand the defects directly to build. The completed fix proceeds to the remaining round. |
| Evidence is otherwise incomplete or inconclusive | Ready to verify | Stop. Explain what must be resolved before another round. |

For every external blocker include the [setup hint](verify.md#setup-hint), even when another row decides the status. Keep the next step consistent with that status.

## Close out a finished feature

Keep `docs/features/<slug>.md` tracked on the feature branch while work is active so remote environments and later sessions can resume from it. Once `Status` is `Done`:

- Promote durable domain terms or architectural constraints into `CONTEXT.md` or `docs/adr/` with a reference to the issue or PR.
- Record the concise outcome, evidence per acceptance criterion, and bidirectional issue/PR links in the PR description and, when authorized, on the linked Jira or GitHub issue.
- After those records are in place, offer to remove `docs/features/<slug>.md` before merging so the main branch stays clean. Delete the file only with explicit user approval. Link the PR (and pre-deletion commit SHA if needed) rather than a file path that will be removed.

## One loop, few subagents

Keep plan and verify in the main agent, using the model and reasoning / effort selected by the user. Delegate build (and defect fixes) to a separate agent using the [build agent settings](build-agent.md). The build agent implements the plan and runs local checks, then returns to the main agent for verify.

Spawn additional subagents only when one of these applies, and name the reason in the stage's log:

- **Context bloat:** a broad search or log sweep where only the conclusion is needed, not the raw output.
- **Parallel work:** independent tasks that plan recorded as disjoint streams under "Tasks". Each can run in a fresh context that is thrown away afterwards.
- **Independent review:** verify's diff review, when a read that isn't anchored on build's reasoning is worth the cost. Give the reviewer the diff, plan, and acceptance criteria, not build's conclusions.

A subagent's result is a lossy summary. The main agent owns the feature document, status, counts, and the conversation with the user. It checks every returned conclusion against the code, the diff, or check output before recording it, and it runs verify's required checks itself. Subagents report any feature-document updates to the main agent rather than editing the document or changing status themselves.
