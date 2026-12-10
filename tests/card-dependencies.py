import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

CHECK = (Path(__file__).resolve().parents[1] / "project-skills"
         / "requirement-breakdown/scripts/check_dependencies.py")
TICKET_CHECK = (Path(__file__).resolve().parents[1] / "project-skills"
                / "requirement-to-ticket/scripts/check_dependencies.py")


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
        order = next(line for line in result.stdout.splitlines()
                     if line.startswith("Publication order: ")).split(": ", 1)[1].split(", ")
        self.assertCountEqual(order, ["A", "B", "C"])
        self.assertLess(order.index("A"), order.index("C"))
        self.assertLess(order.index("B"), order.index("C"))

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
        self.assertNotIn("Publication order:", result.stdout)

    def test_old_graph_does_not_imply_all_decisions_are_settled(self):
        cards = [{"id": "A", "blocked_by": []}]
        result = self.run_check(cards)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("blockers", result.stdout)
        self.assertIn("delivery", result.stdout)
        self.assertNotEqual(self.run_check(cards, "--require-handoff").returncode, 0)

    def test_valid_handoff_can_still_have_blockers(self):
        cards = [{"id": "A", "blocked_by": [], "delivery": "Submit leave",
                  "blockers": ["HR must decide when to debit the balance"]},
                 {"id": "B", "blocked_by": ["A"], "delivery": "Approve leave",
                  "blockers": []}]
        result = self.run_check(cards, "--require-handoff")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("HR must decide", result.stdout)

    def test_missing_handoff_fields(self):
        card = {"id": "A", "blocked_by": [], "delivery": "Submit leave", "blockers": []}
        for field in ("delivery", "blockers", "blocked_by"):
            with self.subTest(field=field):
                incomplete = {k: v for k, v in card.items() if k != field}
                result = self.run_check([incomplete], "--require-handoff")
                self.assertNotEqual(result.returncode, 0)
                self.assertIn(field, result.stderr)

    def test_bad_declared_fields_fail_even_in_legacy_mode(self):
        for field, value in [("delivery", " "), ("delivery", []),
                             ("blockers", None), ("blockers", "pending"),
                             ("blockers", [" "]), ("blockers", [2])]:
            with self.subTest(field=field, value=value):
                result = self.run_check([{"id": "A", field: value}], "--allow-legacy")
                self.assertNotEqual(result.returncode, 0)
                self.assertIn(field, result.stderr)


    def test_bundled_ticket_copy_matches_breakdown_script(self):
        self.assertEqual(TICKET_CHECK.read_bytes(), CHECK.read_bytes())


if __name__ == "__main__":
    unittest.main()
