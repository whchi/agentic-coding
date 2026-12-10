"""Check declared dependencies and handoff fields without contacting a tracker."""

import argparse
import json
from graphlib import CycleError, TopologicalSorter
from pathlib import Path


def has_text(value):
    return isinstance(value, str) and bool(value.strip())


def check(cards, allow_legacy=False, require_handoff=False):
    if not isinstance(cards, list):
        raise TypeError("cards must be an array")
    graph = {}
    missing = []
    for card in cards:
        key = card.get("id") if isinstance(card, dict) else None
        if not has_text(key) or key in graph:
            raise ValueError(f"invalid or duplicate card id: {key!r}")
        if "blocked_by" not in card:
            missing.append(key)
        deps = card.get("blocked_by", [])
        if not isinstance(deps, list) or not all(map(has_text, deps)):
            raise ValueError(f"{key}: blocked_by must be an array of card IDs")
        if len(set(deps)) != len(deps):
            raise ValueError(f"{key}: repeated prerequisite")
        graph[key] = deps
        if require_handoff or "delivery" in card:
            if not has_text(card.get("delivery")):
                raise ValueError(f"{key}: delivery must describe the outcome")
        if require_handoff or "blockers" in card:
            blockers = card.get("blockers")
            if not isinstance(blockers, list) or not all(map(has_text, blockers)):
                raise ValueError(f"{key}: blockers must be an array of nonempty strings")
    if missing and (require_handoff or not allow_legacy):
        raise ValueError(f"missing blocked_by: {', '.join(missing)}")
    for key, deps in graph.items():
        for dep in deps:
            if dep not in graph:
                raise ValueError(f"{key}: unknown prerequisite {dep!r}")
    try:
        order = list(TopologicalSorter(graph).static_order())
    except CycleError as exc:
        raise ValueError("dependency cycle: " + " -> ".join(exc.args[1])) from exc
    return missing, order


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("backlog", type=Path)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--allow-legacy", action="store_true",
                      help="report missing blocked_by as unknown")
    mode.add_argument("--require-handoff", action="store_true",
                      help="require blocked_by, delivery and blockers on every card")
    args = parser.parse_args()
    try:
        data = json.loads(args.backlog.read_text(encoding="utf-8"))
        if not isinstance(data, dict):
            raise TypeError("expected a cards.json object")
        cards = data.get("cards")
        missing, order = check(cards, args.allow_legacy, args.require_handoff)
    except (OSError, TypeError, ValueError) as exc:
        parser.error(str(exc))
    print("Checked declared dependencies.")
    if missing:
        print("Unknown prerequisites (legacy): " + ", ".join(missing))
    else:
        print("Publication order: " + ", ".join(order))
    for card in cards:
        for field in ("delivery", "blockers"):
            if field not in card:
                print(f"{card['id']}: unknown {field} (legacy)")
        for blocker in card.get("blockers", []):
            print(f"{card['id']}: blocked by {blocker}")
