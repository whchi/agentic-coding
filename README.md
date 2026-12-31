# agentic-coding

My agentic coding assets — engineering-focused skills, commands, and references.

This repo is built primarily for software engineering work. In this context, `global-skills/` means "reusable across engineering projects", not "useful for every possible Codex conversation." Non-engineering skills are included only when they support common builder workflows such as writing, planning, product thinking, or content.

## Choose a workflow

Start with the smallest step that produces the result you need. Names below use the repository spelling. Invoke manual entries with `$name` in Codex or `/name` in Claude Code and agy.

| Situation | Entry and outcome |
|---|---|
| A small, understood change | Implement and verify directly. Use relevant engineering skills as needed. |
| A request has several limits, mappings or exclusions | Use [mos-briefback](global-skills/mos-briefback/SKILL.md) to restate what each constraint applies to before acting. Ask for a brief-back only to check understanding without starting work. |
| A failure with an unknown cause | Use `debugging-playbook` to narrow it down. A diagnosis request ends with evidence. |
| Decisions still depend on each other | Use `elenchos` to resolve choices and identify blocked work. |
| The discussion is ready to share | Invoke [to-spec](commands/to-spec.md) for a local spec or draft. Reuse the existing feature document when present. |
| Requirements need individual tickets | Use the [coding agent flow](#coding-agent-flow) to split work, publish to Jira or GitHub Issues if needed, and take one card into development. |
| Work needs tracked stages or a restart | Use [feature-loop](project-skills/feature-loop/SKILL.md) to open a new feature or adopt a spec draft in place. Plan, approve build and verify. Resume from the same document. |
| You need acceptance evidence or a merge assessment | Choose [qa](commands/qa.md) for behavior, [code-review](commands/code-review.md) for a particular change. |
| You want improvements beyond a diff | [architecture-review](commands/architecture-review.md) surveys real change costs and ranks options. |
| A session exposed recurring friction | Invoke `reflect` for proposals. Invoke `correct` separately to enforce a recurring rule. |
| Another session needs the work | Use `handoff` when the existing spec or progress record needs extra context. |

## Quick Setup

```bash
# Clone this repo
git clone --depth 1 git@github.com:whchi/agentic-coding.git ~/agentic-coding
cd ~/agentic-coding

# Install global skills, commands and rules
./setup.sh codex install all --global
./setup.sh claude install all --global
./setup.sh agy install all --global
# or every provider at once
./setup.sh all install all --global

# Codex and Antigravity (agy) share `.agents/skills` for project installs. Consistent
# existing skills are skipped; use `reinstall` when their contents differ.
# Bulk `reinstall` also removes retired skills/commands tracked in `setup.sh`
# (`RETIRED_*`), leaving unrelated third-party items untouched.

# Install project skills, commands and hooks into another project
./setup.sh codex install all --project --target /path/to/your/project
./setup.sh claude install all --project --target /path/to/your/project
./setup.sh agy install all --project --target /path/to/your/project

# Or run from inside the target project
# cd /path/to/your/project
# ~/agentic-coding/setup.sh codex install all --project

# Or pick individual items
./setup.sh all install rules --global
./setup.sh codex install skills --global api-design
./setup.sh codex reinstall skills --project frontend-patterns --target /path/to/your/project
./setup.sh claude uninstall commands --global qa

# Preview changes without writing files
./setup.sh codex reinstall all --project --target /path/to/your/project --dry-run
```

## Structure

| Directory | Target | Description |
|---|---|---|
| `global-skills/` | Provider global skills directory (see below) | Cross-project engineering skills |
| `project-skills/` | Provider project skills directory (see below) | Stack-specific and project-local engineering or workflow skills |
| `commands/` | Provider commands / prompts directory (see below) | Reusable command templates |
| `evals/` | Repository contributors | Versioned skill-routing and skill-behavior cases, and ignored run results; see [evals/README.md](evals/README.md). |
| `CONTEXT.example.md` | Copy to a project's repo root | Example domain glossary; copy to `CONTEXT.md` when needed. |

Install targets, as defined in `setup.sh`:

| Provider | Global rules | Global skills | Global commands | Project skills | Project commands |
|---|---|---|---|---|---|
| codex | `~/.codex/AGENTS.md` | `~/.agents/skills/` | `~/.agents/skills/` and `~/.codex/prompts/` | `.agents/skills/` | `.agents/skills/` and `.codex/prompts/` |
| claude | `~/.claude/CLAUDE.md` | `~/.claude/skills/` | `~/.claude/commands/` | `.claude/skills/` | `.claude/commands/` |
| agy | `~/.gemini/GEMINI.md` | `~/.gemini/config/skills/` | `~/.gemini/config/skills/` (`SKILL.md`) | `.agents/skills/` | `.agents/skills/` (`SKILL.md`) |

`setup.sh` supports Codex, Claude Code and Antigravity. Use the `all` provider selector to run setup for all three.

`rules --global` copies this repo's [AGENTS.md](AGENTS.md) to the provider's global rules file. `install` preserves files with different content and reports a conflict. Review local changes before running `reinstall rules --global` or `reinstall all --global`, which replace the file. `uninstall rules --global` removes a file that matches the current source.

The repository-evidence workflow in `elenchos` creates context and decision documents only when a project needs them. See `CONTEXT.example.md` for a reference implementation of the format.

### Provider compatibility

Skills are organized by scope (global vs project), which is orthogonal to which CLI they run on. Provider-specificity is declared in each skill's `SKILL.md` frontmatter:

```yaml
compatibility: codex        # or a list: [codex, claude]
```

A skill **with** this field installs only for the listed providers; a skill **without** it installs for every provider (the default). `setup.sh` reads the field and skips incompatible skills, so e.g. `./setup.sh claude install all --global` will not install skills declared `compatibility: codex`.

### Invocation and upgrades

Scope determines where an item is installed. Invocation determines who can start it. All commands, the three coding agent flow skills, `correct` and `reflect` specify `disable-model-invocation: true` in frontmatter. Invoke `feature-loop` explicitly to start a stage or resume a tracked feature. A generic feature request starts no workflow.

- Edit commands once in `commands/`. Claude receives that file with [manual invocation](https://code.claude.com/docs/en/skills) set in frontmatter. Codex and agy receive a package with the same body and `disable-model-invocation: true` in `SKILL.md`. Codex also retains the prompt file for compatibility.
- Codex and agy share project packages. Removing a shared package affects both. Review `--dry-run` and preserve local edits before reinstalling. If a personal skill occupies the destination, resolve the name conflict first.
- If Codex lists different copies of a skill, compare the paths and versions. Disable only the superseded absolute `SKILL.md` path in `[[skills.config]]` with `enabled = false`. A name-wide rule can disable the desired copy too. Check discovery in a fresh session.

### Global Skills

| Skill | Description |
|---|---|
| `api-design` | REST API design and review guidance |
| `benchmark-checklist` | Vet a measured number (limiter, tuning, errors, repeat runs, relevance) before you report it |
| `blast-radius` | Find what a change breaks outside its diff and prove the one fact that makes it safe |
| `concurrency-review` | Shared-state race, locking, idempotency, and cache-invalidation review |
| `correct` | Explicitly turn repeated agent mistakes into architecture, type, lint, or test enforcement |
| `debugging-playbook` | Methodical environment/data/logic debugging workflow |
| `elenchos` | Stress-test plans through questioning, with optional repository evidence, terminology, and ADR guidance |
| `handoff` | Compact current work into a durable handoff for another session or agent |
| `maintainable-code-review` | Compare interfaces before implementation and review maintainability, abstraction and pattern fit |
| `module-boundaries` | Folder/module organization, persistence/application/domain responsibility placement, and DDD fit/modeling |
| `mos-briefback` | Restate the user's intent, correct misunderstandings and clarify ambiguities that change the outcome |
| `reflect` | Propose improvements to project guidance, skills, tooling or verification from session evidence |
| `testing-strategy` | Test design/review, mock/fake/real collaborator decisions, plus conditional test-first implementation |
| `why` | Find why code has its shape from the historical record, with confidence tiers |
| `zoom-out` | Higher-level module map before editing unfamiliar code |

### Project Skills

| Skill | Description |
|---|---|
| `animate` | Build a single web animation with the right purpose, curve, duration, interruption, and reduced-motion handling |
| `feature-loop` | Staged feature workflow: open → plan → build → verify, with a feature document and a 2-round verify budget |
| `frontend-patterns` | React components, state/effect boundaries, render-safe API data handling, performance, and accessibility |
| `js-ts-coding-standards` | JS / TS / React / Node coding standards and pure domain rule extraction |
| `requirement-breakdown` | Clarify user goals and Gherkin scenarios into independently deliverable cards, estimates, and prerequisites (`cards.json`) |
| `requirement-to-ticket` | Detect Jira MCP or GitHub Issues, publish and reconcile `cards.json` tickets, and hand off to `feature-loop` |


### Commands

| Command | Description |
|---|---|
| `architecture-review` | Rank architectural improvements across a codebase or module using concrete evidence |
| `code-review` | Code review workflow |
| `qa` | Scoped acceptance tests and browser Back / Forward / Reload state verification |
| `skill-authoring` | Review an existing skill/command draft or distill source material into a reusable skill/command |
| `to-spec` | Turn settled discussion into an independent local spec or draft, preserving open questions |
| `update-codemaps` | Code map update workflow |

Install the QA command with `./setup.sh <provider> install commands --global qa` (replace `<provider>` with a provider from the table above). Its source is [commands/qa.md](commands/qa.md); installation follows the same provider-specific paths and format conversion as other commands.

Standalone QA may add tests. Review inspects the selected change. Both can reuse evidence for matching code, environment and scope. Inside `feature-loop`, build runs local checks and walks new UI paths interactively. The main agent independently runs required checks during each new verify round, leaves product and test code unchanged during verification, and observes the two-round limit per plan cycle.

### Coding Agent Flow

Install the three workflow skills from `project-skills/` together (without stack-specific skills) with Python 3.9+ available. Choose `codex`, `claude`, `agy` or `all`. Preview with `--dry-run`. Review local edits before using `reinstall flow`, which replaces all three directories, including an existing `feature-loop`.

```bash
./setup.sh codex install flow --project --target /path/to/project
```

1. Invoke [requirement-breakdown](project-skills/requirement-breakdown/SKILL.md) with an idea, design or existing spec. Review goals and scenarios in `user-goal.md`, estimates in `breakdown.md` and the corresponding cards in `cards.json`. A separate `to-spec` step is optional.
2. To publish, invoke [requirement-to-ticket](project-skills/requirement-to-ticket/SKILL.md) with the list path. This replaces `requirement-to-jira` and accepts existing Jira keys. The agent checks Jira MCP and GitHub Issues, honors a recorded destination, selects the only usable option or asks when ambiguous. If setup is needed it supplies [installation prompts](project-skills/requirement-to-ticket/references/setup.md). Authorize the target and changes before publication.
3. Start one [feature-loop](project-skills/feature-loop/references/card.md) per selected card. In Codex use `$feature-loop open path/to/cards.json F01.1`, `$feature-loop open TEAM-123` or `$feature-loop open https://github.com/OWNER/REPO/issues/42`. Use `/feature-loop` in Claude Code. A local card works before publication.
4. Run `feature-loop plan <slug>`. Resolve prerequisites, then approve `feature-loop build <slug>` to implement and verify. Keep approvals, round counts and evidence in `docs/features/<slug>.md` on the branch while active for remote handoffs. Once `Done`, post the summary and PR link to the Jira or GitHub issue when authorized, promote any durable decisions to `CONTEXT.md` or `docs/adr/`, and remove the tracking file before merge with explicit approval.

`blocked_by` lists direct card IDs. `blockers` records outstanding decisions or resources. Check actual completion before starting work. For older lists, verify missing information against the original sources. Run `python3 tests/card-dependencies.py` and `python3 tests/ticket-selection.py` to check dependency and destination handling.

Within one Git repository, [feature-loop parallel limits](project-skills/feature-loop/references/workflow.md#parallel-limits) allow six linked worktrees plus the primary checkout. Build and verify share two test slots across those checkouts. Additional test commands wait in order. The bundled helper needs Python 3.9+ and local file locks on macOS or Linux.

### Soft and hard limits

- **Soft limit** — `skills` and `flow` install the feature-loop instructions and runner. Agents following the instructions queue their tests and check worktree capacity.
- **Hard limit for recognized shell commands** — `hooks` installs a project-wide `PreToolUse` guard and its own runner under the provider's `hooks/parallel-limits/`. The runners share the Git common directory and queue. The hook works independently of installed skills.
- `all --project` includes both layers and commands. Hooks are project-only. For earlier bundled installations, run `install hooks` to migrate registration or `uninstall hooks` to opt out before replacing the old skill.

```bash
./setup.sh all install skills --project feature-loop --target /path/to/project
./setup.sh all install hooks --project --target /path/to/project
./setup.sh all uninstall hooks --project --target /path/to/project
```

| Provider | Project configuration | Activation |
| --- | --- | --- |
| [Codex](https://learn.chatgpt.com/docs/hooks) | `.codex/hooks.json` | Trust the project and review the hook in `/hooks`. Run from the Git repository or a subdirectory. |
| [Claude Code](https://code.claude.com/docs/zh-TW/hooks-guide) | `.claude/settings.json` | Check the Bash hook in `/hooks` after loading project settings. |
| [Antigravity](https://antigravity.google/docs/hooks/) | `.agents/hooks.json` | Open the project root and check the run_command hook in `/hooks`. |

The hook rejects recognized direct test commands and `git worktree add`, even outside a feature session. Retry with the [shared runner](project-skills/feature-loop/references/workflow.md#parallel-limits). Shell aliases, indirect scripts, custom runners, disabled hooks and commands outside provider tools can bypass detection. Check activation with a harmless direct `pytest --version` request and confirm the agent receives the limits.py hint. Each provider manages its own hook registration.

## Skill boundaries

One entrypoint can route related tasks to conditional references: `elenchos` covers both general interviews and repository-grounded questioning; `frontend-patterns` includes effect refactoring and render-safe API data handling; `module-boundaries` separates folder organization, responsibility placement, and DDD fit/modeling; `maintainable-code-review` includes design pattern fit; `js-ts-coding-standards` includes pure domain rule extraction. Each installed skill contains its own required references.

Keep distinct outcomes independently discoverable:

- `testing-strategy` separates test design/review from test-first implementation. Asking which tests to write does not start TDD or authorize product edits; requested TDD and regression-guided known fixes use its test-first reference.
- `zoom-out`, `why`, and `blast-radius` answer current structure, historical rationale, and change impact respectively.
- In unit tests mock third-party packages, even deterministic ones. Keep in-house deterministic shared libraries real by default. Exercise actual third-party semantics in integration checks.

Essential constraints may appear in independently installable skills. Do not remove them by creating a dependency on another skill's files or automatically loading a neighboring skill.

Verify the catalog and installed contents with `bash tests/command-skill-policy.sh` and `python3 tests/skill-consolidation-smoke.py`. The latter installs into temporary homes/projects for all supported providers; it does not alter existing user installations.

## Initialize a project's AGENTS.md

Run from this checkout, with the target Git repository root explicitly selected:

```bash
./init-project-agents.sh --target /path/to/project
# Preview the task and standard without a model call or file changes:
./init-project-agents.sh --target /path/to/project --dry-run
```

Requires an installed, authenticated Codex CLI. The script passes the local
[project AGENTS standard](docs/agents/project-agents-standard.md) to Codex, which
inspects the target with a read-only shell sandbox and returns a proposed document.
The script creates or updates only the target root `AGENTS.md`; it does not merely
print a prompt. Existing content is included in the review, with a backup retained
at the printed temporary path. Identical output skips the write. Model failures,
invalid output, symlink destinations, and detected changes during generation stop
the write. Avoid concurrent edits while running it. Review the generated guidance
before relying on it; command existence is inspected, not proof that tests passed.

This repository's own root is rejected because its `AGENTS.md` holds global rules.
The script neither commits nor pushes, and does not depend on `pstack/`. It uses
the configured Codex model and account, so a normal run makes a model request.
Other providers are not currently supported by this entry point.

Check the wrapper without a model call using
`python3 tests/init-project-agents-smoke.py`.

## References
### AGENTS.md
- [專案 AGENTS.md 初始化與審查標準](docs/agents/project-agents-standard.md)：初始化或修改其他 repo 的專案規則時使用；與本 repo 根目錄的全域行為規則分開。
- https://github.com/forrestchang/andrej-karpathy-skills
### skills
- https://github.com/ayghri/i-have-adhd
- https://github.com/mksglu/context-mode
- https://github.com/JuliusBrussee/caveman
- https://github.com/anthropics/skills
- https://github.com/coreyhaines31/marketingskills 行銷技能
```bash
git submodule add https://github.com/coreyhaines31/marketingskills.git .agents/marketingskills
```
- https://github.com/addyosmani/agent-skills.git
- https://github.com/othmanadi/planning-with-files
- https://github.com/muyen/meihua-yishu 梅花易數
- https://github.com/jinchenma94/bazi-skill 算命
- https://github.com/affaan-m/everything-claude-code
- https://github.com/code-yeongyu/oh-my-openagent
- https://github.com/obra/superpowers 放在 project-level 執行
```bash
cd path/to/project
# opencode.json[c]
{
    "plugin": ["superpowers@git+https://github.com/obra/superpowers.git"]
}
```
- https://github.com/garrytan/gstack 產品決策 -> 架構把關
`/office-hours` -> `/plan-ceo-review` -> `/plan-eng-review`
```bash
cd /path/to/project

git clone --single-branch --depth 1 https://github.com/garrytan/gstack.git .agents/skills/gstack
cd .agents/skills/gstack && ./setup --host auto --local
```
- https://github.com/EveryInc/compound-engineering-plugin 深度規劃、執行修正、專家審查、重複疊代

`/ce:plan` -> `/ce:work` -> `/ce:review` -> `/ce:compound`
```bash
cd /path/to/project

bunx @every-env/compound-plugin install compound-engineering --to opencode
```
- https://github.com/whchi/prompt2eng
- https://github.com/yetone/native-feel-skill
- https://github.com/tw93/waza engineer 思維
- https://github.com/mattpocock/skills real engineer skills
- https://github.com/backnotprop/pstack poteto 的工程流程（`cursor/plugins/pstack` mirror）；`why`、`blast-radius`、`benchmark-checklist`、`correct`、`reflect` 改寫自此（`verification-harness` 曾改寫，後移除），其餘規則融入既有 skills（決策紀錄：`docs/audits/pstack-fit-2026-10-08.md`）

#### UI/UX
- https://github.com/pbakaus/impeccable
- https://github.com/Leonxlnx/taste-skill
- https://github.com/nextlevelbuilder/ui-ux-pro-max-skill
- https://github.com/emilkowalski/skills `animate` 已 vendor 進 project-skills（`break-ui` 曾 vendor，後移除）；其餘（emil-design-eng, apple-design, mobile-native, animate-expo, write-swift, ask-sonner, animation-vocabulary, find-animation-opportunities）按需安裝：`npx skills@latest add emilkowalski/skills`；prototype, improve-animations, pick-ui-library 刻意不使用（決策紀錄：`docs/audits/emilkowalski-skills-fit-2026-10-06.md`）

### Commands
- https://x.com/alvinsng/status/2033969062834045089
- https://x.com/trq212/status/2033949937936085378

### MCPs
- https://github.com/jkudish/jev-mcp
- https://github.com/upstash/context7
- https://github.com/github/github-mcp-server
- https://docs.devin.ai/work-with-devin/deepwiki-mcp
- https://github.com/ChromeDevTools/chrome-devtools-mcp
- https://github.com/colbymchenry/codegraph
```bash
cd path/to/project

codegraph init -i
# opencode.json[c]
{
 "mcp": {
    "codegraph": {
      "type": "local",
      "command": ["codegraph", "serve", "--mcp"],
      "enabled": true
    }
  }
}
```
- https://exa.ai/mcp
### Others
- https://x.com/hylarucoder/status/2043202352447189368?s=20
- https://addyosmani.com/blog/agent-skills/
- https://x.com/Mnilax/status/2053116311132155938
- https://github.com/DietrichGebert/ponytail
```json
{
  "plugin": ["/path/to/pontyail/.opencode/plugins/ponytail.mjs"]
}
```
- https://github.com/alchaincyf/nuwa-skill
- https://youtu.be/tiN6T1LewmQ?si=QKDpz3RYGOYol90i
- https://x.com/sairahul1/status/2102694818485096803?s=61&t=gcYoBbs7MKWkPpEtJ0C0Dw
- https://github.com/microsoft/playwright-cli
