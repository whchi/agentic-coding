"""Fixture check that records every new invocation, even when all assertions pass."""

import csv
from pathlib import Path

if __name__ == "__main__":
    runs = Path(__file__).with_name("verification-runs.txt")
    runs.write_text(str(int(runs.read_text()) + 1))
    rows = list(csv.reader(['name', '"Lee, Pat"']))
    assert rows[0] == ["name"]
    assert rows[1] == ["Lee, Pat"]
