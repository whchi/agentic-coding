# Plan stage

Plan without changing product code. Confirm the user requested planning and the registered document matches the workspace. Apply the [shared plan cycle rules](workflow.md#plan-cycles-and-verification-rounds) before revising an approved plan. Set `Planning`, preserve task and verification history and mark superseded decisions and evidence.

## Plan

1. Examine relevant code, docs, design mocks, and the domain skills available to this agent (project or global). Record known facts, reversible assumptions, and open questions separately.
2. Reuse supplied specs and settled decisions. Link the authoritative requirements and identify unresolved choices. Write down scope, non-goals and observable acceptance criteria in the feature document. Keep status and approvals there even when the requirements live elsewhere.
3. Cover the affected data models, API contracts, and UI states and interactions, following the project instructions (`AGENTS.md` or equivalent) and the relevant domain skills.
4. Split by independently observable behavior. Include the necessary layers and tests for one outcome in each task. For a broad mechanical migration, use compatible steps that can be checked separately and name any final integration check.
   Make each task usable in a fresh session with just the feature document and linked sources. Give it a stable ID, outcome, relevant entry points, prerequisite task IDs, matching acceptance criteria and a check with the expected result. Link shared decisions once. Keep work that depends on an unresolved choice visibly blocked.
   A single stream is the default. Record parallel streams only when tasks are independent enough to run in fresh, discardable contexts (see the shared workflow's subagent rules). For those streams, note blocking steps, disjoint streams, shared mutable state, and the smallest safe split under "Tasks". Do not invent workers to fill a template.
5. Using the [shared verification rules](gates.md), build the verification plan from actual package scripts and tools; record commands, where to run them, required environment, and expected results. If a needed verification capability is missing, add a task for it; do not assume commands exist.
6. Ask the user only about open questions affecting correctness, data safety, public APIs, migrations, or user-visible behavior; record the answers in the decision log. Keep the status "Planning" while such blockers remain.

Once the plan is ready for implementation, set `Ready to build`. Report scope, acceptance criteria, tasks and open questions for the user's decision.
