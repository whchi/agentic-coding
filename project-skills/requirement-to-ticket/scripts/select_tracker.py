"""Resolve live capability probes against the destination of an existing backlog."""

import argparse
import json
import re
from pathlib import Path


PROVIDERS = ("jira", "github")


def destination(data):
    if not isinstance(data, dict):
        raise ValueError("expected a cards.json object")
    meta = data.get("meta")
    if meta is None:
        meta = {}
    if not isinstance(meta, dict):
        raise ValueError("expected a meta object")
    target = meta.get("target")
    if target is None:
        target = {}
    cards = data.get("cards")
    if not isinstance(target, dict) or not isinstance(cards, list):
        raise ValueError("expected a meta.target object and a cards array")
    systems = set()
    if target.get("system"):
        systems.add(target["system"])
    projects = set()
    hosts = set()
    repos = set()
    if target.get("cloudId") or target.get("projectKey"):
        systems.add("jira")
    if target.get("projectKey"):
        projects.add(target["projectKey"].upper())
    if target.get("host"):
        systems.add("github")
        hosts.add(target["host"].lower())
    if target.get("repo"):
        systems.add("github")
        host = (target.get("host") or "github.com").lower()
        hosts.add(host)
        repos.add(f"{host}/{target['repo'].lower()}")

    for card in cards:
        if not isinstance(card, dict):
            raise ValueError("each card must be an object")
        tasks = card.get("tasks")
        if tasks is None:
            tasks = []
        if not isinstance(tasks, list):
            raise ValueError(f"tasks must be an array on {card.get('id')}")
        for item in [card, *tasks]:
            if not isinstance(item, dict):
                raise ValueError(f"each task must be an object on {card.get('id')}")
            key = item.get("key")
            if key is None:
                continue
            if not isinstance(key, str):
                raise ValueError(f"check the existing issue reference on {card.get('id')}")
            jira = re.fullmatch(r"([A-Za-z][A-Za-z0-9_]*)-[1-9][0-9]*", key)
            github = re.fullmatch(r"https://([\w.:-]+)/([^/?#\s]+/[^/?#\s]+)/issues/[1-9][0-9]*/?", key)
            if jira:
                systems.add("jira")
                projects.add(jira[1].upper())
            elif github:
                systems.add("github")
                host = github[1].lower()
                hosts.add(host)
                repos.add(f"{host}/{github[2].lower()}")
            else:
                raise ValueError(f"check the existing issue reference on {card.get('id')}")

    if len(systems) > 1 or len(projects) > 1 or len(hosts) > 1 or len(repos) > 1:
        raise ValueError("conflicting destinations in meta.target or issue keys; reconcile before publishing")
    if systems.difference(PROVIDERS):
        raise ValueError("unsupported meta.target.system")
    return next(iter(systems), None)


def select(data, available, requested=None):
    saved = destination(data)
    if saved and requested and saved != requested:
        raise ValueError("requested tracker conflicts with the recorded destination")
    chosen = requested or saved
    if chosen:
        return ("use " if chosen in available else "setup ") + chosen
    if len(available) == 1:
        return "use " + next(iter(available))
    return "choose" if available else "choose-and-setup"


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cards", type=Path, nargs="?", help="cards.json (omit only for setup)")
    parser.add_argument("--available", choices=PROVIDERS, action="append", default=[],
                        help="tracker verified by the calling agent, repeat for each")
    parser.add_argument("--requested", choices=PROVIDERS)
    args = parser.parse_args()
    try:
        data = json.loads(args.cards.read_text(encoding="utf-8")) if args.cards else {"cards": []}
        print(select(data, set(args.available), args.requested))
    except (OSError, ValueError, TypeError, KeyError, AttributeError) as exc:
        parser.error(str(exc))
