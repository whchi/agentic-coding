# Jira MCP Operations

Invoke only the tools and parameters exposed by the active Jira MCP connection; tool names below illustrate common conventions and should be adapted to the live schema.

- Call `getAccessibleAtlassianResources` to identify the target site, then inspect the project's available parent and subtask issue types, required fields, and workflow statuses. Do not assume the initial backlog status is literally `To Do`—verify it against the board.
- Scope JQL searches to the target project and paginate to exhaustion. Reconcile against source-card identifiers, recorded keys, titles, and parent–child relationships, including unlabeled or closed legacy issues. Explicitly request all required fields—including the story-point custom field—when reading individual issues.
- Pass site, project, issue type, summary, and description per `createJiraIssue`'s live schema, using Markdown when supported, along with configured `assignee`, `parent`, `labels`, and custom fields. Create subtasks only after the parent key has been backfilled. If the server rejects a parameter with an explicit error hint, correct it and retry once.
- Fetch the latest issue state before updating. Because multi-value fields can overwrite the entire set, preserve labels added by others. When an existing description contains images, attachments, or rich formatting that cannot be preserved losslessly, skip modifying the description and report the omission. Apply status changes strictly through valid workflow transitions.
- Read back every touched issue to confirm site, project, parent–child links, source-card marker, description, status, labels, assignee, and story points, counting parent cards and subtasks separately when verifying totals.
