import select
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


LIMITS = Path(__file__).resolve().parents[1] / "project-skills/feature-loop/scripts/limits.py"


class ParallelLimits(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)
        self.repo = self.root / "main"
        subprocess.run(["git", "init", "-q", str(self.repo)], check=True)
        subprocess.run(["git", "-c", "user.name=Test", "-c", "user.email=test@example.org",
                        "commit", "-qm", "Base", "--allow-empty"], cwd=self.repo, check=True)

    def launch(self, cwd, *args):
        process = subprocess.Popen(
            [sys.executable, str(LIMITS), *args], cwd=cwd, text=True,
            stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
        )
        self.addCleanup(self.finish, process)
        return process

    @staticmethod
    def finish(process):
        if process.poll() is None:
            process.kill()
        process.communicate(timeout=5)

    def expect(self, process, message):
        self.assertTrue(select.select([process.stdout], [], [], 5)[0], message)
        self.assertIn(message, process.stdout.readline())

    def test_concurrent_worktree_creation(self):
        jobs = [self.launch(self.repo, "worktree", "-b", f"task-{i}", str(self.root / str(i)))
                for i in range(8)]
        results = [job.communicate(timeout=15)[0] for job in jobs]
        self.assertEqual(sum(job.returncode == 0 for job in jobs), 6, results)
        self.assertEqual(sum("Worktree limit reached" in output for output in results), 2)
        branches = subprocess.check_output(["git", "branch", "--list", "task-*"], cwd=self.repo)
        self.assertEqual(len(branches.splitlines()), 6)

    def test_queue_across_worktrees(self):
        other = self.root / "linked checkout"
        add = self.launch(self.repo, "worktree", "--detach", str(other))
        self.assertEqual(add.wait(timeout=10), 0)

        def start(cwd, expected):
            job = self.launch(cwd, "test", sys.executable, "-c",
                              "print('running', flush=True); raise SystemExit(int(input()))")
            self.expect(job, expected)
            return job

        first = start(self.repo, "running")
        second = start(other, "running")
        third = start(other, "Waiting")
        cancelled = start(self.repo, "Waiting")
        last = start(self.repo, "Waiting")
        cancelled.kill()
        cancelled.wait(timeout=5)
        first.communicate("7\n", timeout=5)
        self.assertEqual(first.returncode, 7)
        self.expect(third, "running")
        self.assertFalse(select.select([last.stdout], [], [], 0.4)[0])
        second.kill()
        second.wait(timeout=5)
        self.expect(last, "running")
        for job in (third, last):
            job.communicate("0\n", timeout=5)
            self.assertEqual(job.returncode, 0)


if __name__ == "__main__":
    unittest.main()
