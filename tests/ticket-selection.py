"""Exercise the destination choice after the agent probes its current connections."""

import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


SELECT = (Path(__file__).resolve().parents[1] / "project-skills"
          / "requirement-to-ticket/scripts/select_tracker.py")


class TicketSelection(unittest.TestCase):
    def run_selection(self, *available, target=None, key=None, child=None,
                      requested=None, conflict=False):
        card = {"id": "F1", "key": key, "tasks": [{"key": child}]}
        original = json.dumps({"meta": {"target": target or {}}, "cards": [card]})
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "cards.json"
            path.write_text(original)
            command = [sys.executable, str(SELECT), str(path)]
            for provider in available:
                command.extend(["--available", provider])
            if requested:
                command.extend(["--requested", requested])
            result = subprocess.run(command, capture_output=True, text=True)
            self.assertEqual(path.read_text(), original)
            if conflict:
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("conflict", result.stderr)
            else:
                self.assertEqual(result.returncode, 0, result.stderr)
            return result.stdout.strip()

    def test_new_batch(self):
        self.assertEqual(self.run_selection(), "choose-and-setup")
        self.assertEqual(self.run_selection("jira"), "use jira")
        self.assertEqual(self.run_selection("github"), "use github")
        self.assertEqual(self.run_selection("jira", "github"), "choose")
        self.assertEqual(self.run_selection("jira", "github", requested="github"), "use github")
        self.assertEqual(self.run_selection("github", requested="jira"), "setup jira")

    def test_setup_before_a_backlog_exists(self):
        result = subprocess.run([sys.executable, str(SELECT)], capture_output=True,
                                text=True, check=True)
        self.assertEqual(result.stdout.strip(), "choose-and-setup")

    def test_unknown_existing_reference_requires_reconciliation(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "cards.json"
            path.write_text(json.dumps({"cards": [{"id": "F1", "key": "#42"}]}))
            result = subprocess.run([sys.executable, str(SELECT), str(path),
                                     "--available", "github"], capture_output=True, text=True)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("existing issue reference", result.stderr)

    def test_resume_keeps_destination_even_if_access_changes(self):
        self.assertEqual(self.run_selection("github", target={"system": "jira"}), "setup jira")
        self.assertEqual(self.run_selection("jira", "github", child="OPS-2"), "use jira")
        url = "https://git.example.test/Org/Payroll/issues/42"
        target = {"system": "github", "host": "git.example.test", "repo": "org/payroll"}
        self.assertEqual(self.run_selection("github", target=target, key=url), "use github")
        self.assertEqual(self.run_selection("jira", key=url), "setup github")

    def test_conflicts_stop_before_writes(self):
        url = "https://github.com/acme/payroll/issues/42"
        self.run_selection("github", key=url, child="OPS-2", conflict=True)
        self.run_selection("jira", key="OPS-2", requested="github", conflict=True)
        self.run_selection("github", target={"repo": "acme/other"}, key=url, conflict=True)
        self.run_selection("github", target={"host": "git.example.test"}, key=url, conflict=True)
        self.run_selection("jira", target={"system": "jira", "host": "github.com"}, conflict=True)
        self.run_selection("jira", target={"projectKey": "APP"}, key="OPS-2", conflict=True)

    def test_null_host_and_null_tasks_are_tolerated(self):
        url = "https://github.com/acme/payroll/issues/42"
        target = {"system": "github", "host": None, "repo": "acme/payroll"}
        self.assertEqual(self.run_selection("github", target=target, key=url), "use github")
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "cards.json"
            path.write_text(json.dumps({"meta": None, "cards": [{"id": "F1", "key": None, "tasks": None}]}))
            result = subprocess.run([sys.executable, str(SELECT), str(path), "--available", "jira"],
                                    capture_output=True, text=True)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(result.stdout.strip(), "use jira")

    def test_non_string_key_fails_clearly(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "cards.json"
            path.write_text(json.dumps({"cards": [{"id": "F1", "key": 42}]}))
            result = subprocess.run([sys.executable, str(SELECT), str(path), "--available", "github"],
                                    capture_output=True, text=True)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("existing issue reference", result.stderr)


if __name__ == "__main__":
    unittest.main()
