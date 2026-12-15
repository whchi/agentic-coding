"""Coordinate feature-loop commands across linked Git worktrees on one host."""

import argparse
import fcntl
import os
from pathlib import Path
import subprocess
import sys
import time


MAX_WORKTREES = 6
MAX_TESTS = 2


def execute(command, lock):
    # Keep the lease through exec so signals and exit codes reach the caller directly.
    os.set_inheritable(lock.fileno(), True)
    os.execvp(command[0], command)


def add_worktree(directory, arguments):
    with (directory / "worktrees.lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        listing = subprocess.check_output(["git", "worktree", "list", "--porcelain", "-z"])
        # Git lists the primary checkout (or bare repository) first.
        linked = sum(field.startswith(b"worktree ") for field in listing.split(b"\0")) - 1
        if linked >= MAX_WORKTREES:
            sys.exit(f"Worktree limit reached ({linked}/{MAX_WORKTREES} linked). Defer creation.")
        execute(["git", "worktree", "add", *arguments], lock)


def try_lock(handle):
    try:
        fcntl.flock(handle, fcntl.LOCK_EX | fcntl.LOCK_NB)
        return True
    except BlockingIOError:
        return False


def register(directory, active):
    # With N live tickets at least one of the first N+1 files is reusable.
    for index in range(len(active) + 1):
        lease = (directory / f"ticket-{index}").open("a+")
        if try_lock(lease):
            position = max(active, default=0) + 1
            lease.truncate(0)
            lease.write(str(position))
            lease.flush()
            return lease, position
        lease.close()
    sys.exit("Cannot register a test slot. Check shared file locking.")


def run_test(directory, command):
    # Only locked tickets are live, even after a waiting or running process dies.
    lease = None
    while True:
        with (directory / "queue.lock").open("a") as mutex:
            fcntl.flock(mutex, fcntl.LOCK_EX)
            active = []
            for path in directory.iterdir():
                if not path.name.startswith("ticket-") or (lease and path == Path(lease.name)):
                    continue
                with path.open("r+") as handle:
                    if not try_lock(handle):
                        active.append(int(handle.read()))
            if lease is None:
                lease, position = register(directory, active)
                if len(active) >= MAX_TESTS:
                    print("Waiting for a test slot...", file=sys.stderr, flush=True)
            if sum(other < position for other in active) < MAX_TESTS:
                execute(command, lease)
        time.sleep(0.2)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=["test", "worktree"])
    parser.add_argument("arguments", nargs=argparse.REMAINDER)
    args = parser.parse_args()
    if not args.arguments:
        parser.error("expected a test command or git worktree add arguments")
    common = subprocess.check_output(["git", "rev-parse", "--git-common-dir"])
    directory = Path(os.fsdecode(common.removesuffix(b"\n"))) / "feature-loop"
    directory.mkdir(exist_ok=True)
    if args.action == "worktree":
        add_worktree(directory, args.arguments)
    else:
        run_test(directory, args.arguments)


if __name__ == "__main__":
    try:
        main()
    except (OSError, subprocess.CalledProcessError) as error:
        sys.exit(f"feature-loop: {error}")
