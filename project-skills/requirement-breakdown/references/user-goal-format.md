# Sources and `user-goal.md`

Before analyzing external specifications or design mocks, archive raw snapshots under the topic directory, reusing an existing `source/` or `design/` folder when present. Maintain a `README.md` in that folder recording the source URL, capture date, source last-modified timestamp (or `unknown` if unavailable), archived files, and any conversion caveats. Leave source originals untouched; place all analysis in `user-goal.md`.

For design mocks, retain the highest-fidelity originals and assets available. Document regions, fields, interactions, design tokens, and visual states, flagging export artifacts or noise. Whenever an actor, navigation target, or control's intent cannot be established from the source, log it as an open question rather than inventing behavior.

## Document Example

```markdown
# Customer Export

## Shared Preconditions

Exports include only customers the actor is authorized to read.

## Goal 1 — Obtain a Spreadsheet-Ready Customer List

As a sales representative, I want exported customer data to import cleanly into a spreadsheet so that I no longer need to fix columns manually.

### Feature 1.1 — Export CSV

#### Scenario 1.1.1 — Customer name contains a comma

- Given a customer record named "Lee, Pat"
- When the sales representative exports customers as CSV
- Then parsing the CSV keeps the full name in a single column
```

- Consolidate rules shared across Goals under **Shared Preconditions**. Give each Scenario a single triggering `When` action, framed by `Given` preconditions and observable `Then` outcomes, adding `And` clauses only for necessary invariants.
- Preserve previously referenced numbering. Append new entries sequentially while retaining cross-references to the original source. Record phase, priority, and scope exactly as stated in the source; leave unspecified attributes blank.
- Where source material uses invalid constructs such as `Or` within a step, keep the original wording in the archive, split the normalized draft into separate Scenarios (or a `Scenario Outline`), and note the discrepancy.
