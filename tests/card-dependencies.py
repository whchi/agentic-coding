import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

CHECK = (Path(__file__).resolve().parents[1] / "coding-agent-flow"
         / "requirement-breakdown/scripts/check_dependencies.py")


class Dependencies(unittest.TestCase):
    def run_check(self, cards, *flags):
        with tempfile.TemporaryDirectory() as root:
            path = Path(root) / "cards.json"
            original = json.dumps({"cards": cards})
            path.write_text(original)
            result = subprocess.run([sys.executable, str(CHECK), str(path), *flags],
                                    capture_output=True, text=True, check=False)
            self.assertEqual(path.read_text(), original)
            return result

    def test_parallel_prerequisites_and_forward_references(self):
        cards = [{"id": "C", "blocked_by": ["A", "B"]},
                 {"id": "B", "blocked_by": []}, {"id": "A", "blocked_by": []}]
        result = self.run_check(cards)
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_invalid_graphs(self):
        for deps, other, reason in [
            (["B"], ["A"], "cycle"), (["A"], [], "cycle"),
            (["C"], [], "unknown"), (["B", "B"], [], "repeated"),
            ("B", [], "array"), (None, [], "array"),
        ]:
            with self.subTest(deps=deps):
                result = self.run_check([{"id": "A", "blocked_by": deps},
                                         {"id": "B", "blocked_by": other}], "--allow-legacy")
                self.assertNotEqual(result.returncode, 0)
                self.assertIn(reason, result.stderr)
        duplicate = {"id": "A", "blocked_by": []}
        self.assertIn("duplicate", self.run_check([duplicate, duplicate]).stderr)

    def test_legacy_missing_is_unknown(self):
        cards = [{"id": "A"}]
        self.assertNotEqual(self.run_check(cards).returncode, 0)
        result = self.run_check(cards, "--allow-legacy")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("Unknown prerequisites (legacy): A", result.stdout)


if __name__ == "__main__":
    unittest.main()
