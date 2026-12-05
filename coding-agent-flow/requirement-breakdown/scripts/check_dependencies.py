"""Check direct card dependencies without changing a backlog or contacting Jira."""

import argparse
import json
from graphlib import CycleError, TopologicalSorter
from pathlib import Path


def check(cards, allow_legacy=False):
    if not isinstance(cards, list):
        raise TypeError("cards must be an array")
    graph = {}
    missing = []
    for card in cards:
        key = card.get("id") if isinstance(card, dict) else None
        if not isinstance(key, str) or not key.strip() or key in graph:
            raise ValueError(f"invalid or duplicate card id: {key!r}")
        if "blocked_by" not in card:
            missing.append(key)
        deps = card.get("blocked_by", [])
        if not isinstance(deps, list) or any(not isinstance(d, str) for d in deps):
            raise ValueError(f"{key}: blocked_by must be an array of card IDs")
        if len(set(deps)) != len(deps):
            raise ValueError(f"{key}: repeated prerequisite")
        graph[key] = deps
    if missing and not allow_legacy:
        raise ValueError(f"missing blocked_by: {', '.join(missing)}")
    for key, deps in graph.items():
        for dep in deps:
            if dep not in graph:
                raise ValueError(f"{key}: unknown prerequisite {dep!r}")
    try:
        TopologicalSorter(graph).prepare()
    except CycleError as exc:
        raise ValueError("dependency cycle: " + " -> ".join(exc.args[1])) from exc
    return missing


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("backlog", type=Path)
    parser.add_argument("--allow-legacy", action="store_true",
                        help="report missing dependency fields as unknown")
    args = parser.parse_args()
    try:
        data = json.loads(args.backlog.read_text(encoding="utf-8"))
        if not isinstance(data, dict):
            raise TypeError("expected a cards.json object")
        missing = check(data.get("cards"), args.allow_legacy)
    except (OSError, TypeError, ValueError) as exc:
        parser.error(str(exc))
    print("Checked declared dependencies.")
    if missing:
        print("Unknown prerequisites (legacy): " + ", ".join(missing))
