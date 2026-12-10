---
name: requirement-to-ticket
description: Detect and select Jira MCP or GitHub Issues to check tracker readiness, reconcile, create, or update tickets from cards.json, backfill issue keys, and supply feature-loop handoff commands; does not handle requirement breakdown or general issue browsing.
disable-model-invocation: true
---

# Ticket Publication and Handoff

Publishing or reconciling tickets requires a `cards.json` path. Connection checks and tracker setup may start without one. Each backlog binds to a single site and project or repository. Script paths below are relative to this skill directory; manifest paths belong to the user's project.

## Select Tracker

Inspect user instructions, project settings, `meta.target`, and existing `key` values across parent cards and subtasks first. Perform read-only capability probes per [setup and probes](references/setup.md). When a destination is already specified, probe only that tracker; otherwise probe both. Verify that available capabilities match the requested operation—never create a test issue to probe permissions.

Run `python3 scripts/select_tracker.py <cards.json>` (omitting the manifest for setup-only checks). Pass `--available jira` and/or `--available github` once for each tracker verified usable. When the user or project settings specify a tracker, pass `--requested jira` or `--requested github`; if those sources conflict with each other, stop and clarify first.

| Script output | Action |
| --- | --- |
| `use jira` or `use github` | Select automatically. If multiple sites, projects, or repositories match, ask only for the missing target. |
| `choose` | Present both usable targets and ask the user to choose one. |
| `choose-and-setup` | Explain what each tracker lacks, ask which one to adopt, and provide both copyable setup prompts. |
| `setup jira` or `setup github` | Provide the targeted repair or installation prompt and re-probe once connected. |
| Conflict error | Report the discrepancy and stop until original ticket ownership is clarified. |

Report interruptions, permission denials, or tool errors explicitly. Never silently switch away from a recorded destination, and write to only the selected tracker even when both are accessible. If the selected tracker's tools are unavailable, wait for setup rather than falling back to direct REST calls, CSV exports, or browser automation.

## Reconcile and Publish

1. Validate sources, scope, points, and subtasks against the [shared card contract](references/card-contract.md). Run `python3 scripts/check_dependencies.py <cards.json>` with Python 3.9+: pass `--require-handoff` for new backlogs; for legacy backlogs, omit `--require-handoff` when only `delivery` or `blockers` is missing, and pass `--allow-legacy` only when `blocked_by` is also absent, preserving existing links and flagging gaps. Clarify before writing if publication order cannot be established.
2. Verify target metadata, fields, permissions, and existing issues per [Jira mapping](references/cards-json-format.md) or [GitHub Issues](references/github.md). Query across all states—including closed issues—with complete pagination. Match by recorded `key` first, then by the stable source-card identifier (`<meta.subject>/<card.id>`). Where legacy issues lack that marker, corroborate via title, sources, and body. Stop on ambiguous matches, truncated queries, or uncertain identity.
3. Present the target, per-card creations or updates, point totals, blockers, subtasks, dependency links, and overall counts. External writes require explicit scoped authorization (reusing prior authorization that covers the exact same scope). Read-only previews stop after reporting. Immediately before creating or updating tickets, persist the confirmed non-secret `meta.target` back to `cards.json`.
4. Process cards sequentially in topological order, with a single writer per backlog. Create only tickets confirmed missing. After each creation or matched lookup, immediately verify and backfill the `key` into `cards.json` and confirm the file write before proceeding. On an uncertain response or failed write-back, stop and query the tracker to recover the original issue before resuming—never blindly retry creation. Re-read before updating, modifying only authorized fields while preserving external edits.
5. Preserve prerequisites and open blockers in the ticket body per the template. Create native blocking links only when covered by authorization and after both endpoints have keys, then read back link direction (`B` blocked by `A` means `A` blocks `B`). Preserve existing links and report any platform limitations or unfinished edges.
6. Read back and verify content, keys, status, estimates, subtasks, and relationships. Report verified, failed, and pending items separately. Evaluate actual prerequisite completion and open blockers per card to classify each as ready to start, blocked, or awaiting confirmation; a published key alone proves only that a ticket exists.

## Hand Off to Development

For each ready card, supply the manual launch command `feature-loop open <path/to/cards.json> <card.id>` (or the Jira key / GitHub issue URL) and let the user choose which card to start. Once verification finishes, post the summary and evidence link back to the source ticket when authorized, and follow project policy on whether to close it.
