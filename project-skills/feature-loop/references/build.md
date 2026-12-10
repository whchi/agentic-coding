# Build stage

Read the [shared verification rules](gates.md). The main agent owns the feature document. The build agent reports changes and results to it.

## Before implementation

1. Check the registered workspace, diff, current plan, task progress, cycle and verify count. For work from a card, [recheck its prerequisites](card.md#check-what-can-start). Require a complete plan and authority to start or resume under the [shared workflow](workflow.md). Report missing prerequisites and stop.
2. Record the user's instruction or the verification handoff authorizing this work. For a repair, add the confirmed defects to the tasks and limit fixes to the approved plan. Set `Building`.

## Implement

1. Implement tasks in dependency order. Record changes to implementation details or verification steps and their reasons in "Decisions and handoffs". If a change would alter scope, an approved design decision or acceptance criteria, record the difference and the re-plan proposal in "Open items", report it and stop.
2. Read the task and its prerequisites. Report plan changes to the main agent. Work one observable behavior at a time.
   - Normally implement the behavior, walk the happy path on screen when applicable, then cover the happy path and relevant edge cases with tests.
   - For explicit test-first work or an authorized regression fix with a cheap local reproduction, start with the smallest failing check. Confirm the intended failure, implement, rerun and refactor while green. Use `testing-strategy` if available. Report missing before evidence if reproduction is impractical.
   - In either order, walk new UI happy paths interactively in a real browser after implementation. Prefer Chrome DevTools MCP, otherwise drive Playwright interactively. An automated spec alone cannot establish this walkthrough. Skip it for tasks without a screen.
   - During iteration run the focused test (e.g. vitest `-t`, Playwright `--grep`). Run each affected test file whole once when the task is done. Return the outcome, checks and any blocked work by task ID.
3. Run only the parallel streams recorded in the plan, following the [shared workflow](workflow.md).
   - At build start or resume, and after integrating each task, check which pending tasks are ready. Start a task when all its prerequisites are available in its workspace and their planned local checks have passed. Integrate returned changes into the feature workspace before releasing dependent work.
   - If streams turn out to share a mutable resource or depend on an unsettled contract, pause the affected work. Have the main agent record the new dependency under “Tasks” and assign one stream to resolve it. Independent work can continue. Resume dependent work under the same readiness rule. Apply step 1 to any plan change.
4. Run relevant local checks and record commands, results, and evidence per the shared verification rules. Full verification belongs to the verify stage.
5. **If a task's local checks still fail after 3 fix attempts, stop working on that task.** Note each failed attempt in the task entry as it happens, so a resumed session inherits the count. When stopping, record the failing checks, the approaches tried, and the remaining errors in "Open items", then report and ask the user how to proceed. The count is per task; it is unrelated to verify rounds.
6. Update the feature document after finishing tasks; retain unfinished, failed, or blocked items. Never make a task "done" by deleting acceptance criteria or loosening tests.

## Hand off to verify

When tasks are complete, record the build outcome and plan cycle in "Decisions and handoffs". Set `Ready to verify`. Report changes, local checks, unverified items and remaining rounds. Apply the [same-run rules](workflow.md#when-to-continue-in-the-same-run).
