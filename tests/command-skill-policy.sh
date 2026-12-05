#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

assert_file() {
  [[ -f "$1" ]] || fail "expected file: $1"
}

assert_not_exists() {
  [[ ! -e "$1" ]] || fail "expected path not to exist: $1"
}

assert_contains() {
  local file="$1" needle="$2"
  rg -Fq -- "$needle" "$file" || fail "expected $file to contain: $needle"
}

assert_matches() {
  local file="$1" pattern="$2"
  rg -iq -- "$pattern" "$file" || fail "expected $file to match: $pattern"
}

assert_not_contains() {
  local file="$1" needle="$2"
  ! rg -Fq -- "$needle" "$file" || fail "expected $file not to contain: $needle"
}

assert_not_exists "$ROOT/global-skills/frontend-slides"
assert_not_exists "$ROOT/global-skills/write-a-skill"
assert_not_exists "$ROOT/commands/learn.md"
assert_not_exists "$ROOT/commands/build-fix.md"

for needle in frontend-slides write-a-skill; do
  assert_not_contains "$ROOT/README.md" "\`$needle\`"
done
assert_not_contains "$ROOT/README.md" "\`learn\`"
assert_not_contains "$ROOT/README.md" "\`build-fix\`"
assert_contains "$ROOT/setup.sh" 'ALL_PROVIDERS=(codex claude agy)'
assert_contains "$ROOT/setup.sh" "GLOBAL_SKILLS_DIR=\"\$HOME/.gemini/config/skills\""
assert_contains "$ROOT/setup.sh" "GLOBAL_COMMANDS_DIR=\"\$HOME/.gemini/config/skills\""
assert_contains "$ROOT/setup.sh" 'PROJECT_SKILLS_REL=".agents/skills"'
assert_contains "$ROOT/setup.sh" 'PROJECT_COMMANDS_REL=".agents/skills"'
assert_not_contains "$ROOT/setup.sh" "antigravity-cli"

assert_contains "$ROOT/global-skills/debugging-playbook/SKILL.md" "For diagnosis-only requests, report the cause and proposed fix without changing application code"
assert_contains "$ROOT/global-skills/debugging-playbook/SKILL.md" "already-authorized fix"
assert_not_contains "$ROOT/global-skills/debugging-playbook/SKILL.md" "Fix the confirmed cause"

assert_contains "$ROOT/commands/skill-authoring.md" "Review mode"
assert_contains "$ROOT/commands/skill-authoring.md" "Extract mode"
assert_contains "$ROOT/commands/skill-authoring.md" "Do not trigger for method analysis alone"
assert_contains "$ROOT/commands/skill-authoring.md" "Draft mode"
assert_contains "$ROOT/commands/skill-authoring.md" "Save-ready mode"

assert_contains "$ROOT/commands/code-review.md" "git status --short --branch -uall"
assert_contains "$ROOT/commands/code-review.md" "git rev-parse --show-toplevel"
assert_contains "$ROOT/commands/code-review.md" "inspection and safe verification"
assert_contains "$ROOT/commands/code-review.md" "staged, unstaged, and untracked"
assert_contains "$ROOT/commands/code-review.md" "git rev-parse --verify"
assert_contains "$ROOT/commands/code-review.md" "git merge-base"
assert_contains "$ROOT/commands/code-review.md" "AGENTS.md"
assert_contains "$ROOT/commands/code-review.md" "Spec specialist"
assert_contains "$ROOT/commands/code-review.md" "Standards specialist"
assert_contains "$ROOT/commands/code-review.md" "Always perform a direct review"
assert_contains "$ROOT/commands/code-review.md" "Ready to merge:"
assert_matches "$ROOT/commands/code-review.md" "empty (diff|scope|change set)|no changes to review"
assert_matches "$ROOT/commands/code-review.md" "(cite|citation).*standard"
assert_matches "$ROOT/commands/code-review.md" "(cite|citation).*(spec|requirement)"
assert_matches "$ROOT/commands/code-review.md" "(validate|verify) every candidate finding"
assert_matches "$ROOT/commands/code-review.md" "deduplicat.*specialist finding"
assert_matches "$ROOT/commands/code-review.md" "do not claim.*passed unless"

assert_contains "$ROOT/project-skills/js-ts-coding-standards/references/pure-functions.md" "does not mutate inputs or shared state"
assert_contains "$ROOT/project-skills/js-ts-coding-standards/references/pure-functions.md" "preserve rule order and observable error precedence"
assert_not_contains "$ROOT/project-skills/js-ts-coding-standards/references/pure-functions.md" "No \`vi.mock()\`"
assert_not_contains "$ROOT/project-skills/js-ts-coding-standards/references/pure-functions.md" "export every helper"

for file in "$ROOT"/commands/*.md; do
  head -n 1 "$file" | rg -qx -- '---' || fail "command missing frontmatter: $file"
  sed -n '2p' "$file" | rg -q '^description:' || fail "command description must be on line 2 for installation: $file"
  assert_matches "$file" '^disable-model-invocation: true$'
done

for name in correct reflect; do
  assert_matches "$ROOT/global-skills/$name/SKILL.md" '^disable-model-invocation: true$'
  assert_matches "$ROOT/global-skills/$name/agents/openai.yaml" '^  allow_implicit_invocation: false$'
done

for name in testing-strategy benchmark-checklist; do
  assert_not_contains "$ROOT/global-skills/$name/SKILL.md" 'disable-model-invocation: true'
  policy="$ROOT/global-skills/$name/agents/openai.yaml"
  if [[ -f "$policy" ]]; then
    assert_not_contains "$policy" 'allow_implicit_invocation: false'
  fi
done

for skill_md in "$ROOT"/global-skills/*/SKILL.md "$ROOT"/project-skills/*/SKILL.md; do
  if rg -q '^origin:.*\(MIT\)' "$skill_md"; then
    assert_file "$(dirname "$skill_md")/LICENSE"
  fi
done

python3 - "$ROOT" <<'PY'
from pathlib import Path
import sys

root = Path(sys.argv[1])
setup_lines = (root / "setup.sh").read_text().splitlines()

def setup_array(name):
    start = setup_lines.index(f"{name}=(") + 1
    values = []
    for line in setup_lines[start:]:
        value = line.strip()
        if value == ")":
            return values
        if value:
            values.append(value)
    raise AssertionError(f"unclosed {name}")

expected = {
    "GLOBAL_SKILLS": sorted(p.parent.name for p in (root / "global-skills").glob("*/SKILL.md")),
    "PROJECT_SKILLS": sorted(p.parent.name for p in (root / "project-skills").glob("*/SKILL.md")),
    "COMMANDS": sorted(p.stem for p in (root / "commands").glob("*.md")),
}
for name, actual in expected.items():
    listed = sorted(set(setup_array(name)))
    assert listed == actual, f"{name}: setup={listed}, source={actual}"
    retired = setup_array(f"RETIRED_{name}")
    assert len(retired) == len(set(retired)), f"RETIRED_{name} has duplicates"
    overlap = set(listed).intersection(retired)
    assert not overlap, f"{name} overlaps RETIRED_{name}: {sorted(overlap)}"

readme_lines = (root / "README.md").read_text().splitlines()
sections = {"### Global Skills": "GLOBAL_SKILLS", "### Project Skills": "PROJECT_SKILLS", "### Commands": "COMMANDS"}
readme = {value: [] for value in sections.values()}
section = None
for line in readme_lines:
    if line in sections:
        section = sections[line]
    elif section and line.startswith("### "):
        section = None
    elif section:
        parts = [part.strip() for part in line.split("|")]
        if len(parts) > 2 and parts[1].startswith("`") and parts[1].endswith("`"):
            readme[section].append(parts[1].strip("`"))
for name, actual in expected.items():
    assert sorted(set(readme[name])) == actual, f"{name}: README={readme[name]}, source={actual}"
print("manifest and README consistency passed")
PY

echo "command and skill policy checks passed"
