# Connection Probes and Setup Prompts

Always run read-only probes using the tools available in the current session, checking connectors and lazily loaded tools first. Stop to clarify if explicit settings, recorded issue keys, and project instructions disagree on the destination. Config files and Git remotes yield candidate targets only, never proof of live access.

## Jira

Requires a connected Jira MCP server. List accessible sites and query target projects and issues through MCP to confirm that the required search, create, or update tools are exposed, checking project permissions per the active tool schemas. Read-only access permits reconciliation only. Prompt the user to re-authenticate expired sessions or list any missing permissions.

Copyable setup prompt:

> Check whether this AI tool is already connected to Jira MCP and reuse an existing working connection if present. Otherwise, configure the remote MCP server for this tool following the [Atlassian MCP Server guide](https://github.com/atlassian/atlassian-mcp-server) (`https://mcp.atlassian.com/v2/mcp` for Atlassian Cloud; confirm the endpoint first for self-managed instances). Guide me through browser authorization if login is required. Run read-only queries to verify the site, project key, readable issues, and ticket-creation capability, and list any missing permissions. Complete setup only—do not create or modify any issues.

## GitHub Issues

Requires a confirmed `OWNER/REPO`, hostname, and authenticated account. Check candidate targets in order: explicit user target, recorded issue URLs, project configuration, and the repository's GitHub remotes, asking the user to choose if multiple candidates exist. Prefer a GitHub connector capable of issue operations, or fall back to an authenticated GitHub CLI.

Use the active tool to confirm the repository, whether Issues are enabled, archive status, and visible permissions, and actually read the issue list (an empty list is valid). With `gh`, use `gh auth status --hostname HOST`, `gh repo view HOST/OWNER/REPO --json nameWithOwner,hasIssuesEnabled,isArchived`, and `gh issue list --repo HOST/OWNER/REPO --limit 1`. Publishing requires a write-capable tool, Issues enabled, and write permission on the repository. State any permission uncertainty explicitly and stop on denial.

Copyable setup prompt:

> Help me set up GitHub Issues for this project. Identify the project's GitHub repository first and ask me to clarify `HOST/OWNER/REPO` if ambiguous. Prefer an available GitHub connector; otherwise install `gh` following the [GitHub CLI guide](https://cli.github.com/) and walk me through browser login against the right host. Run read-only checks to confirm the repository, that Issues are enabled, that issues can be listed, and whether issue creation is permitted. If an admin needs to enable Issues or grant access, list the exact steps. Report the confirmed target and wait for my backlog path. Complete setup only—do not create or modify any issues.

Tailor either prompt with known targets and specific probe failures before presenting it. Installation, authentication, and permission changes require the user's explicit selection and approval. Follow project approval rules and never solicit or expose credentials.
