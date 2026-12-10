# Cards, Estimates, and `cards.json`

## Human-Reviewable `breakdown.md`

Follow the existing document layout where one exists. List sources, Goals, phases, card and scenario counts, total points, and the estimation baseline. For every card, state its ID, delivery outcome, summary, points, scenario IDs, direct prerequisites with rationale, external blockers, and any subtasks; link back to `user-goal.md` for detailed acceptance wording. Preserve unresolved questions and provisional assumptions under **Source Gaps**.

- Reuse the topic's agreed estimation unit, daily point capacity, and implementation premise; ask only when estimates are needed and no baseline exists. State what work is included and excluded, and note whether calendar-day conversions assume sequential or parallel execution. Estimate actual effort honestly rather than capping scores artificially, and explain high point values.
- Treat Goals purely as traceability groupings by default. Phrase card summaries as *"As `<actor>`, I want `<capability>` so that `<outcome>`"*, preserving the topic's summary prefix. Phrase subtasks as concrete action items; count points once on the parent card.

## Machine-Readable `cards.json`

The following single-card example is valid JSON; populate real backlogs with the topic's actual sources, dates, and estimation parameters.

```json
{
  "meta": {
    "subject": "export",
    "summary_prefix": "[export]",
    "source": ["user-goal.md", "source/"],
    "generated_at": "2026-09-21",
    "estimate": {"unit": "hour", "per_day": 5, "premise": "AI-assisted implementation"},
    "target": {},
    "totals": {"goals": 1, "cards": 1, "scenarios": 1, "points": 3}
  },
  "goals": [{
    "code": "G01",
    "title": "Obtain a spreadsheet-ready customer list",
    "phase": null,
    "source_ref": "user-goal.md / Goal 1",
    "user_goal": "Sales representatives want exported customer data to import cleanly into spreadsheets without manual column fixes."
  }],
  "cards": [{
    "id": "F01.1",
    "goal": "G01",
    "title": "Export CSV",
    "summary": "[export] As a sales representative, I want to export customers so that I can import them into a spreadsheet.",
    "delivery": "Export only customers the caller is authorized to read. Parse the CSV output with a comma-containing name to confirm column integrity.",
    "blocked_by": [],
    "blockers": [],
    "points": 3,
    "acceptance_criteria": ["Commas within a customer name do not split into separate CSV columns."],
    "gherkin": "Feature: 1.1 Export CSV\n\n  Scenario: 1.1.1 Customer name contains a comma\n    Given a customer record named \"Lee, Pat\"\n    When the sales representative exports customers as CSV\n    Then parsing the CSV keeps the full name in a single column",
    "scenario_count": 1,
    "tasks": [],
    "key": null
  }]
}
```

- `meta.subject` and `cards[].id` together form the stable source-card identifier (`<meta.subject>/<card.id>`). Express source paths relative to the topic directory; set `summary_prefix` or `phase` to `null` when unused.
- `delivery` concisely states the observable behavior, key decisions, boundaries, and verification approach. Map each Scenario one-to-one to an `acceptance_criteria` item. Keep original scenario numbering and step text in `gherkin`, stripping Markdown formatting.
- `blocked_by` holds only direct prerequisite card IDs within the same backlog. `blockers` holds non-card obstacles (for example, *"HR must decide when leave balances are debited"* or *"Test account requires export permission"*). Both fields must be arrays of non-empty strings; use `[]` only when confirmed clear.
- Store tracker configuration exclusively under `meta.target` (`{}` until chosen; `"system"` set to `"jira"` or `"github"` once confirmed). Store a Jira issue key or full GitHub issue URL in `key` on both parent cards and subtasks, or `null` while unpublished.
- Represent each `tasks[]` entry as `{"title": "Verify CSV column escaping", "key": null}`. Backfill Jira subtask keys individually. For GitHub Issues, render subtasks as a checklist in the parent body by default (`tasks[].key` stays `null`), recording URLs only when separate child issues are explicitly created.

## Verification and Start Readiness

Run [check_dependencies.py](../scripts/check_dependencies.py) with Python 3.9+. From this skill's directory:

```sh
python3 scripts/check_dependencies.py /path/to/cards.json --require-handoff
```

- New backlogs must populate `delivery`, `blocked_by`, and `blockers`. The script validates field types, unique card IDs, duplicate or unknown prerequisites, and dependency cycles, printing a topological publication order so prerequisites receive issue keys first.
- When validating legacy backlogs, omit `--require-handoff` if only `delivery` or `blockers` is absent; pass `--allow-legacy` only when `blocked_by` is also missing. Treat omitted legacy fields as unknown, preserve original descriptions and links, flag missing details for handoff, and backfill handoff fields before publishing new cards.
- Verify every dependency's rationale, source links, and verification approach. Before implementation starts, confirm that prerequisite cards are genuinely complete, external blockers are resolved, and scope is unambiguous—never infer completion from an issue key or creation order.
- Cross-check `breakdown.md` and `cards.json` for matching keys, summaries, scenarios, blockers, and estimates. Confirm that every Goal has at least one card, every card has a unique ID, unique summary, valid Goal reference, positive point estimate, and complete scenarios, and that `meta.totals` reconciles exactly.

## Shared Ticket Description

Populate tracker descriptions in the following order, flagging missing legacy fields as pending confirmation and keeping source links accessible to the implementer:

1. First line: `Source card` followed by a space and the stable identifier in inline code, e.g. Source card `export/F01.1` (recognize legacy markers such as `來源卡` + `` `<subject>/<id>` `` when reconciling existing issues).
2. Delivery outcome, Goal code and title, and source references (`meta.source` and `goal.source_ref`).
3. Acceptance criteria checklist and a fenced Gherkin code block.
4. Direct prerequisite card IDs, titles, and existing keys or URLs, followed by non-card blockers and their resolution conditions.
5. Estimate with unit and required subtasks, respecting the target tracker's native fields and subtask representation.
