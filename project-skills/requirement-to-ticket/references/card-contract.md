# Shared Card Contract and Description

## Required Fields and Validation

- `meta.subject` and `cards[].id` together form the stable source-card identifier (`<meta.subject>/<card.id>`). Express `meta.source` and `goals[].source_ref` relative to the topic directory.
- Store non-secret tracker configuration under `meta.target` (`{}` while unset; `"system"` set to `"jira"` or `"github"` once confirmed). Store a Jira issue key or full GitHub issue URL in `key` on both parent cards and `tasks[]`, or `null` while unpublished.
- Every `cards[]` entry requires a unique `id`, unique `summary`, valid `goal`, positive `points`, complete `acceptance_criteria` and `gherkin`, and totals reconciling with `meta.totals`. Every Goal must have at least one card.
- `delivery` states the observable behavior, key decisions, boundaries, and verification approach. `blocked_by` lists direct prerequisite card IDs within the same backlog; `blockers` lists non-card obstacles (both must be arrays of non-empty strings, using `[]` only when confirmed clear).
- Represent each `tasks[]` entry as `{"title": "...", "key": null}`; count points once on the parent card.
- Run [check_dependencies.py](../scripts/check_dependencies.py) from this skill directory with Python 3.9+: pass `--require-handoff` for new backlogs; for legacy backlogs, omit `--require-handoff` when only `delivery` or `blockers` is missing, and pass `--allow-legacy` only when `blocked_by` is also absent, treating omitted fields as unknown and flagging gaps.

## Shared Ticket Description

Populate tracker descriptions in the following order, flagging missing legacy fields as pending confirmation and keeping source links accessible to the implementer:

1. First line: `Source card` followed by a space and the stable identifier in inline code, e.g. Source card `export/F01.1` (recognize legacy markers such as `來源卡` + `` `<subject>/<id>` `` when reconciling existing issues).
2. Delivery outcome, Goal code and title, and source references (`meta.source` and `goal.source_ref`).
3. Acceptance criteria checklist and a fenced Gherkin code block.
4. Direct prerequisite card IDs, titles, and existing keys or URLs, followed by non-card blockers and their resolution conditions.
5. Estimate with unit and required subtasks, respecting the target tracker's native fields and subtask representation.
