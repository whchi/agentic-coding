"""Reject common direct test and worktree commands before shell execution."""

import json
from pathlib import Path
import re
import shlex
import sys


def classify(words):
    while words and (words[0] in {"env", "command", "exec", "time", "sudo", "nohup"}
                     or re.match(r"^[A-Za-z_]\w*=", words[0])):
        words = words[1:]
    if not words:
        return
    exe = Path(words[0]).name
    args = words[1:]
    if exe in {"sh", "bash", "zsh", "dash"}:
        for index, flag in enumerate(args[:-1]):
            if flag.startswith("-") and "c" in flag:
                return inspect_shell(args[index + 1])
    if exe == "git":
        if any(args[i:i+2] == ["worktree", "add"] for i in range(len(args))):
            return "worktree"
    if exe in {"pytest", "py.test", "jest", "vitest", "phpunit", "pest", "mocha",
               "rspec", "playwright-test", "bats", "nosetests"}:
        return "test"
    if exe in {"npm", "npx", "pnpm", "pnpx", "yarn", "bun", "bunx", "corepack",
               "uv", "poetry", "pipenv", "bundle", "composer", "turbo", "nx"}:
        for index, arg in enumerate(args):
            if arg in {"playwright", "cypress"}:
                if args[index+1:index+2] in (["test"], ["run"]):
                    return "test"
                break
            if arg in {"install", "add", "remove", "list", "why", "info", "view", "build", "lint"}:
                break
            if re.fullmatch(r"(test|tests|e2e|unit|integration)([:.-].*)?|t|vitest|jest|mocha|pytest|phpunit|pest|rspec", arg):
                return "test"
    if exe.startswith("python"):
        if args[:2] in (["-m", "pytest"], ["-m", "unittest"], ["manage.py", "test"]):
            return "test"
        if args and (args[0].startswith("tests/") or Path(args[0]).name.startswith("test_")):
            return "test"
    if exe == "php" and (args[:2] == ["artisan", "test"] or
                         (args and Path(args[0]).name in {"phpunit", "pest"})):
        return "test"
    if exe in {"go", "cargo", "dotnet", "deno", "make", "playwright", "gradle",
               "gradlew", "mvn", "mvnw", "flutter", "mix", "swift"} and "test" in args:
        return "test"
    if (exe == "node" and "--test" in args) or (exe == "cypress" and "run" in args):
        return "test"


def inspect_shell(command):
    lexer = shlex.shlex(command, posix=True, punctuation_chars=";&|()\n")
    lexer.whitespace = " \t\r"
    lexer.whitespace_split = True
    lexer.commenters = ""
    words = []
    for token in lexer:
        if re.fullmatch(r"[;&|()\n]+", token):
            action = classify(words)
            if action:
                return action
            words = []
        else:
            words.append(token)
    return classify(words)


def main():
    agy = sys.argv[1] == "agy"
    try:
        event = json.load(sys.stdin)
        command = event["toolCall"]["args"]["CommandLine"] if agy else event["tool_input"]["command"]
        action = inspect_shell(command)
        if not action:
            print("{}")
            return
        path = shlex.quote(str(Path(__file__).resolve().with_name("limits.py")))
        suffix = "arguments after git worktree add" if action == "worktree" else "original test command"
        reason = f"Use the shared feature-loop limits. Run python3 {path} {action} <{suffix}>."
    except (KeyError, TypeError, ValueError):
        reason = "Cannot parse the shell command. Submit separate simple commands."
    if agy:
        print(json.dumps({"decision": "deny", "reason": reason}))
    else:
        print(json.dumps({"hookSpecificOutput": {
            "hookEventName": "PreToolUse", "permissionDecision": "deny",
            "permissionDecisionReason": reason,
        }}))


if __name__ == "__main__":
    main()
