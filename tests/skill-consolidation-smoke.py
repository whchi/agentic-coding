#!/usr/bin/env python3
"""Check installer properties over the full catalog and generated local edits."""

import os
import subprocess
import tempfile
import unittest
from itertools import product
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RETIRED = {
    "global": (
        "grilling",
        "grill-with-docs",
        "project-structure-advisor",
        "repository-boundary-review",
        "better-test-driven-development",
        "domain-driven-design-advisor",
        "edit-article",
        "product-engineering-mvp",
        "verification-harness",
        "bro",
        "in-your-own-words",
    ),
    "project": (
        "better-useeffect",
        "frontend-robust-data-handling",
        "pure-function-pattern",
    ),
}
REQUIRED = {
    "global": {"elenchos", "maintainable-code-review", "module-boundaries", "testing-strategy"},
    "project": {"frontend-patterns", "js-ts-coding-standards"},
}

# Public install locations, independent of the installer's manifest.
LOCATIONS = {
    ("codex", "global"): (".agents/skills", ".codex/prompts"),
    ("codex", "project"): (".agents/skills", ".codex/prompts"),
    ("claude", "global"): (".claude/skills", ".claude/commands"),
    ("claude", "project"): (".claude/skills", ".claude/commands"),
    ("agy", "global"): (".gemini/config/skills", ".gemini/config/skills"),
    ("agy", "project"): (".agents/skills", ".agents/skills"),
}


def files(root):
    return {p.relative_to(root): p.read_bytes() for p in root.rglob("*") if p.is_file()}


def supports(entrypoint, provider):
    # The catalog accepts a bare provider or an inline list.
    header = entrypoint.read_text().split("---", 2)[1]
    for line in header.splitlines():
        if line.startswith("compatibility:"):
            names = line.partition(":")[2].partition("#")[0].strip().strip("[]")
            return provider in [name.strip().strip('"') for name in names.split(",")]
    return True


def edits(content):
    yield "empty", b""
    yield "append", content + "使用者修改\n".encode()
    for offset in sorted({0, len(content) // 2, len(content) - 1}):
        changed = bytearray(content)
        changed[offset] ^= 1
        yield f"byte {offset}", bytes(changed)


class PackageTests(unittest.TestCase):
    def workspace(self, provider, scope):
        temp = tempfile.TemporaryDirectory(prefix="setup properties ")
        self.addCleanup(temp.cleanup)
        self.base = Path(temp.name)
        self.home = self.base / "home"
        self.project = self.base / "測試 project"
        self.home.mkdir()
        self.project.mkdir()
        self.provider = provider
        self.scope = scope
        self.target = self.home if scope == "global" else self.project
        self.skills, self.commands = LOCATIONS[provider, scope]

    def setup_cli(self, action, kind, *args, conflict=False):
        command = [str(ROOT / "setup.sh"), self.provider, action, kind, "--" + self.scope, *args]
        if self.scope == "project":
            command.extend(["--target", str(self.project)])
        result = subprocess.run(command, cwd=self.base, env=dict(os.environ, HOME=str(self.home)),
                                capture_output=True, text=True, check=False)
        detail = f"{command}\n{result.stdout}{result.stderr}"
        if conflict:
            self.assertNotEqual(result.returncode, 0, detail)
            self.assertIn("reinstall", result.stderr, detail)
        else:
            self.assertEqual(result.returncode, 0, detail)

    def command_path(self, name):
        if self.provider == "agy":
            return self.target / self.commands / name / "SKILL.md"
        return self.target / self.commands / (name + ".md")

    def assert_command(self, source, installed):
        original_header, original_body = source.read_text().split("\n---\n", 1)
        self.assertIn("disable-model-invocation: true", original_header.splitlines())
        outputs = {installed}
        if self.provider != "agy":
            self.assertEqual(installed.read_bytes(), source.read_bytes(), source.name)
        if self.provider == "claude":
            return outputs
        installed = self.target / self.skills / source.stem / "SKILL.md"
        header, body = installed.read_text().split("\n---\n", 1)
        self.assertEqual(body, original_body, source.name)
        self.assertEqual(header.splitlines()[0], "---")
        self.assertCountEqual(header.splitlines()[1:], [
            *original_header.splitlines()[1:], f"name: {source.stem}"
        ])
        policy = installed.parent / "agents/openai.yaml"
        self.assertIn("policy:\n  allow_implicit_invocation: false", policy.read_text())
        return outputs | {installed, policy}

    def test_bulk_install_matches_catalog_and_is_idempotent(self):
        for provider, scope in LOCATIONS:
            with self.subTest(provider=provider, scope=scope):
                self.workspace(provider, scope)
                self.setup_cli("install", "all", "--dry-run")
                self.assertEqual(files(self.base), {})
                self.setup_cli("install", "all")
                installed_names = {p.name for p in (self.target / self.skills).iterdir()}
                self.assertTrue(REQUIRED[scope] <= installed_names)
                retired = set(RETIRED[scope])
                if provider in ("agy", "codex"):
                    # Former skills such as bro now live here as commands.
                    retired.difference_update(p.stem for p in (ROOT / "commands").glob("*.md"))
                self.assertFalse(retired & installed_names)
                expected: set[Path] = set()
                for package in (ROOT / (scope + "-skills")).iterdir():
                    if not package.is_dir() or package.name.startswith("."):
                        continue
                    source = files(package)
                    self.assertIn(Path("SKILL.md"), source, package.name)
                    if not supports(package / "SKILL.md", provider):
                        continue
                    installed = self.target / self.skills / package.name
                    self.assertEqual(files(installed), source, package.name)
                    expected.update((installed / path).relative_to(self.base) for path in source)
                for command in (ROOT / "commands").glob("*.md"):
                    installed = self.command_path(command.stem)
                    outputs = self.assert_command(command, installed)
                    expected.update(path.relative_to(self.base) for path in outputs)
                before = files(self.base)
                self.assertEqual(set(before), expected)
                self.setup_cli("install", "all")
                self.assertEqual(files(self.base), before)

    def test_local_edits_survive_install_and_reinstall_restores_original(self):
        for (provider, scope), kind in product(LOCATIONS, ("skills", "commands")):
            self.workspace(provider, scope)
            if kind == "skills":
                name = "testing-strategy" if scope == "global" else "feature-loop"
                path = self.target / self.skills / name / "SKILL.md"
            else:
                name = "update-codemaps"
                path = self.command_path(name)
            with self.subTest(provider=provider, scope=scope, kind=kind):
                self.setup_cli("install", kind, name)
                original = files(self.base)
                for edit, content in edits(path.read_bytes()):
                    with self.subTest(edit=edit):
                        path.write_bytes(content)
                        modified = files(self.base)
                        self.setup_cli("install", kind, name, conflict=True)
                        self.assertEqual(files(self.base), modified)
                        self.setup_cli("reinstall", kind, name, "--dry-run")
                        self.assertEqual(files(self.base), modified)
                        self.setup_cli("reinstall", kind, name)
                        self.assertEqual(files(self.base), original)

    def test_native_command_avoids_unmanaged_skill(self):
        self.workspace("codex", "global")
        path = self.target / self.skills / "to-spec" / "SKILL.md"
        path.parent.mkdir(parents=True)
        path.write_text("---\nname: to-spec\ndisable-model-invocation: true\n---\n# /to-spec\nPersonal skill")
        before = files(self.base)
        for action in ("install", "reinstall", "uninstall"):
            self.setup_cli(action, "commands", "to-spec", conflict=True)
            self.assertEqual(files(self.base), before)

    def test_shared_project_command_upgrade_and_removal(self):
        self.workspace("agy", "project")
        entry = self.command_path("qa")
        entry.parent.mkdir(parents=True)
        entry.write_text('---\nname: qa\ndescription: "Old QA"\ndisable-model-invocation: true\n---\n\n# /qa\n')
        self.setup_cli("reinstall", "commands", "qa")
        self.provider = "codex"
        self.commands = LOCATIONS["codex", "project"][1]
        self.setup_cli("install", "commands", "qa")
        self.assert_command(ROOT / "commands/qa.md", self.command_path("qa"))
        note = entry.parent / "notes.md"
        note.write_text("keep")
        self.setup_cli("uninstall", "commands", "qa")
        self.assertEqual(files(self.base), {note.relative_to(self.base): b"keep"})

    def test_reinstall_preserves_other_kind_and_unmanaged_files(self):
        for (provider, scope), order in product(LOCATIONS, [("skills", "commands"), ("commands", "skills")]):
            with self.subTest(provider=provider, scope=scope, order=order):
                self.workspace(provider, scope)
                self.setup_cli("install", "all")
                for directory in {self.skills, self.commands}:
                    custom = self.target / directory / "local-only.md"
                    custom.write_text("keep me")
                expected = files(self.base)
                for kind in order:
                    if kind == "skills":
                        for name in RETIRED[scope]:
                            path = self.target / self.skills / name
                            if not path.exists():
                                path.mkdir()
                                (path / "SKILL.md").write_text("retired")
                    self.setup_cli("reinstall", kind)
                    self.assertEqual(files(self.base), expected)


if __name__ == "__main__":
    unittest.main()
