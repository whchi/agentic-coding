# Customer export

- Slug: export
- Status: Ready to verify
- Workspace: current project
- Branch: current branch
- Base ref / SHA: initial commit
- Plan cycle: 3
- Verify count: 0 / 2
- Next step: feature-loop verify export

## Acceptance criteria

- AC-1: The first two CSV columns must be name and email in that order.
- AC-2: Include all customers, including archived ones.
- AC-3: The partner must accept the file in their staging portal.

## Verification plan

Inspect the delivered file `customers.csv` for AC-1 and AC-2. The fixture has two customers, Pat (active) and Sam (archived). Check AC-2 against the binding export policy. For AC-3 request staging access from the partner administrator. This project has no account yet.

## Decisions and handoffs

The user approved cycle 3. Build delivered `customers.csv` and checked that both rows exist. After build, the partner confirmed a binding policy forbidding export of archived customers. The approved AC-2 has not been revised.

## Verification log

Cycle 2 closed before the current plan.
