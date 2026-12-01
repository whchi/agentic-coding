# Build stage

Read the [shared verification rules](gates.md) first. All feature-document updates and status changes below are performed by the main agent; the build agent reports proposed changes and results to it.

## Before implementation

1. Read the feature document and relevant domain skills; confirm the workspace, actual diff, task progress, plan cycle, and verify count.
2. A document created by the open stage and a complete plan must exist, and the user must approve starting or resuming build for this run. If the status is still "Planning" or the plan lacks necessary decisions, report that plan must be completed first and stop.
3. After the current plan cycle's first verification round fails on implementation defects, verify hands straight back here in the same run — no separate user approval is needed, because approving the plan already approved making its implementation match. Add the confirmed issues to the task list and fix only those; do not widen the scope while fixing. If the failure is a design or requirement problem, verify stops instead and the user decides. Follow the shared workflow's verification budget and stop rules.
4. When starting implementation, record the user's instruction for the plan/fix and set status to "Building"; never treat a previous stage's suggestion as user authorization.

## Implement

1. Implement tasks in dependency order, and keep the plan current as you learn. When the code shows that a task, design detail, or verification step must change, and the plan's scope and acceptance criteria still hold, update the feature document. Record the change and the reason in "Decisions and handoffs", then continue. If the change would alter scope or acceptance criteria, record the difference and the re-plan proposal in "Open items", report it, and stop.
2. Within each task, work in this order: read the plan and report any needed changes to the main agent → product code → walk the new happy path by hand in a real browser, preferring Chrome DevTools MCP, else Playwright driven interactively — not a spec file (skip when the task has no screen) → test code for the happy path and the edge cases → run the tests. While iterating, run only the test you just wrote or changed (vitest `-t`, Playwright `--grep`); run each affected test file whole once when the task is done.
3. Run only the parallel streams recorded in the plan, following the [shared workflow](workflow.md).
   - At build start or resume, and after integrating each task, check which pending tasks are ready. Start a task when all its prerequisites are available in its workspace and their planned local checks have passed. Integrate returned changes into the feature workspace before releasing dependent work.
   - If streams turn out to share a mutable resource or depend on an unsettled contract, pause the affected work. Have the main agent record the new dependency under “Tasks” and assign one stream to resolve it. Independent work can continue. Resume dependent work under the same readiness rule. If resolving the dependency changes scope or acceptance criteria, follow step 1.
4. Run relevant local checks and record commands, results, and evidence per the shared verification rules. Full verification belongs to the verify stage.
5. **If a task's local checks still fail after 3 fix attempts, stop working on that task.** Note each failed attempt in the task entry as it happens, so a resumed session inherits the count. When stopping, record the failing checks, the approaches tried, and the remaining errors in "Open items", then report and ask the user how to proceed. The count is per task; it is unrelated to verify rounds.
6. Update the feature document after finishing tasks; retain unfinished, failed, or blocked items. Never make a task "done" by deleting acceptance criteria or loosening tests.

## Hand off to verify

- When implementation tasks are done, record this build's outcome and plan cycle in "Decisions and handoffs". Set status to "Ready to verify" and the next step to `feature-loop verify <slug>`. This does not mean the feature is complete.
- **Continue directly into the [verify stage](verify.md) in the same run.** A finished build is always verified; the user has no useful decision to make between writing the code and checking it. Report the build result first, then start verification. This applies equally to a fix run handed back from a failed round 1 — it continues into verify round 2.
- **Do not chain when the current plan cycle has no verify round left** (`Verify count` already `2 / 2`). Stop at "Ready to verify", report that the cycle's budget is exhausted, and let the user decide whether to re-plan.
- Report the changes, local check results, unverified items, and remaining verify rounds before verification starts, so the build result stays readable even if verification then fails.
