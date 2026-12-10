# Jira Mapping

Query the site, project, issue types, custom fields, and workflow statuses through Jira MCP, then store the confirmed batch settings in `meta.target`. Populate actual site values following the shape below:

```json
{
  "system": "jira",
  "cloudId": "<site id>",
  "projectKey": "<project key>",
  "issue_type": "Feature",
  "subtask_issue_type": "Subtask",
  "label": "export",
  "assignee": null,
  "story_point_field": "<custom field id>",
  "status": "To Do",
  "sprint": null
}
```

- Populate parent issues from `summary` and the [shared ticket description](card-contract.md#shared-ticket-description). Set product labels, assignee `accountId`, and story points when configured. Verify that the estimate unit matches the site's custom field; clarify before writing if units diverge.
- Create each `tasks[]` entry as a subtask under the parent issue using its exact title and the parent's product label, keeping points solely on the parent. Reconcile subtasks by parent, title, and recorded `key`; clarify duplicate titles first.
- Write Jira issue keys back to `key` on both parent cards and subtasks. Enrich prerequisite sections in descriptions with resolved issue keys, and verify the site's supported link types and direction before creating native issue links.
- Confirm the project's default backlog status for newly created issues. Leave new tickets in the backlog by default, preserving existing sprint assignments and workflow progress on already-published issues.

Read [Jira MCP Operations](jira-mcp.md) when executing searches, creations, or updates.
