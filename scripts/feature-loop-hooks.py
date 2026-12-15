"""Install the project test and worktree guard independently of skills."""

import json
import os
from pathlib import Path
import sys
import tempfile


ROOT = Path(__file__).resolve().parents[1]
SOURCES = [ROOT / "hooks/parallel-limits/pre_tool_use.py",
           ROOT / "project-skills/feature-loop/scripts/limits.py"]
FILES = {"codex": ".codex/hooks.json", "claude": ".claude/settings.json", "agy": ".agents/hooks.json"}
NAME = "feature-loop-limits"


def rule(provider, legacy=False):
    base = {"claude": "$CLAUDE_PROJECT_DIR/.claude", "codex": "$(git rev-parse --show-toplevel)/.codex",
            "agy": ".agents"}[provider]
    folder = "hooks/parallel-limits"
    if legacy:
        base = base.replace("/.codex", "/.agents")
        folder = "skills/feature-loop/scripts"
    command = f'python3 "{base}/{folder}/pre_tool_use.py" {provider}'
    return {"matcher": "run_command" if provider == "agy" else "Bash",
            "hooks": [{"type": "command", "command": command}]}


def merge(config, provider, remove):
    entry = rule(provider)
    old = rule(provider, legacy=True)
    if provider == "agy":
        group = {"PreToolUse": [entry]}
        if NAME in config and config[NAME] not in (group, {"PreToolUse": [old]}):
            sys.exit(f"Conflicting hook: {NAME}")
        if remove:
            config.pop(NAME, None)
        else:
            config[NAME] = group
        return
    hooks = config.get("hooks", {}) if remove else config.setdefault("hooks", {})
    entries = hooks.get("PreToolUse", []) if remove else hooks.setdefault("PreToolUse", [])
    if not isinstance(entries, list):
        sys.exit("Invalid PreToolUse array")
    if old in entries:
        entries.remove(old)
    if remove and entry in entries:
        entries.remove(entry)
    elif not remove and entry not in entries:
        entries.append(entry)


def write(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as output:
        output.write(data)
        if path.exists():
            os.fchmod(output.fileno(), path.stat().st_mode & 0o777)
    os.replace(output.name, path)


def update(root, provider, action, dry):
    path = root / FILES[provider]
    directory = path.parent / "hooks/parallel-limits"
    files = {directory / source.name: source.read_bytes() for source in SOURCES}
    for target in [path.parent, path, directory.parent, directory, *files]:
        if target.is_symlink():
            sys.exit(f"Refusing to edit symlinked hook path: {target}")
    remove = action == "uninstall"
    config = json.loads(path.read_text()) if path.exists() else {}
    before = json.dumps(config)
    merge(config, provider, remove)
    changed = {dest: data for dest, data in files.items()
               if not dest.exists() or dest.read_bytes() != data}
    for dest in changed:
        if dest.exists() and action != "reinstall":
            sys.exit(f"Local hook edits at {dest}. Review before reinstall.")
    print(f"  {'dry-run ' if dry else ''}{action} {NAME}: {path} ({directory})")
    if dry:
        return
    if not remove:
        for dest, data in changed.items():
            write(dest, data)
    if before != json.dumps(config):
        write(path, (json.dumps(config, indent=2, ensure_ascii=False) + "\n").encode())
    if remove:
        for dest in files:
            dest.unlink(missing_ok=True)


if __name__ == "__main__":
    root, provider, action, dry = sys.argv[1:]
    update(Path(root), provider, action, dry == "true")
