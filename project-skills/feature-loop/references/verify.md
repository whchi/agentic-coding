# Verify stage

Use the [shared workflow](workflow.md#plan-cycles-and-verification-rounds) to handle interruptions, check the budget and record a fresh round before running checks. For a fresh round, confirm the latest build handoff matches the current plan cycle and actual diff in the recorded workspace. If build is incomplete, report what is missing and stop without spending a round.

## Gather evidence

1. Review the feature diff since the base, including committed, staged, unstaged and new files. If an independent reviewer is warranted under the shared workflow, confirm each finding yourself. Report only issues supported by code or reproducible evidence.
2. Follow the [shared verification rules](gates.md). Independently run all applicable checks in the feature's verification plan. Log commands, locations, results and reasons for failures or omissions. Keep product code and tests unchanged.
3. Match each acceptance criterion to observed evidence for the recorded snapshot. For UI changes, include planned interactions and relevant design mocks.
4. Distinguish defects that build can fix under the approved plan (including missing scripts, mocks or seed data) from changes to the plan itself. Identify required checks blocked by resources outside the repo, such as access, an account, a device or a service instance.
5. Close the round with the [ordered outcome table](workflow.md#close-a-verification-round). Preserve the original evidence. Any check of a repaired build belongs to a new round.

## Setup hint

For each missing external prerequisite, record it in "Open items" and end the report with the affected check or criterion, the specific resource or permission, why build cannot supply it and how to provide it. Include the actual next decision or command and the remaining rounds. Never suggest a retry beyond the limit.
