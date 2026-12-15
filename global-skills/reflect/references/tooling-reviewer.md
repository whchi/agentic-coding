# Tooling

- **Navigation and tool economy.** Trace repeated searches, manual transformations and large CLI or MCP responses to the decision they served. Check existing entry points first. Compare a narrower query against the original for evidence retained, call count and token usage when available.
- **Information access.** Identify the missing fact and what the user had to supply. Check setup, fixtures and available logs. Recommend the smallest reproducible command or read-only access needed. Omit secrets and machine-specific paths.
- **Automated checks.** Trace the relevant lint, typecheck or test command through pre-commit and CI. Check triggers, skipped jobs and ignored failures. Use run logs or a failing example to verify detection and whether failure blocks delivery. Flag missing evidence. Prefer repairing an existing check before proposing another.
