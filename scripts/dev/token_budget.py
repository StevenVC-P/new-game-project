"""Token split by kind of work, against the owner's budget (writing 70%, planning 20%, testing 10%).

Reads Claude Code session logs (a session's .jsonl and its subagents' folder). Each model call's
weighted tokens go to the kinds of tool call it made, split evenly; a call with no tool call is
planning (thinking and reporting). A shell command that edits a project file counts as writing, and one
that edits and then tests counts half to each: most edits are made that way, not with the Edit tool. Weights: input 1, cache write 1.25, cache read 0.1, output 5.

    python scripts/dev/token_budget.py [--since 2026-12-14T00:00] [paths...]

With no paths it reads every session log of this project under ~/.claude/projects.
"""
import argparse, glob, json, os, re, sys
from collections import defaultdict

BUDGET = {"writing": 70, "planning": 20, "testing": 10}
WEIGHT = {"input_tokens": 1.0, "cache_creation_input_tokens": 1.25, "cache_read_input_tokens": 0.1, "output_tokens": 5.0}
# Running the game or tests, waiting on them, and reading their logs all count as testing.
TESTING = re.compile(r"gate\.ps1|godot_run|batch\.ps1|run_tests|validate_project|_check\.gd|--headless|test_guard"
                     r"|Start-Sleep|\bsleep\b|Wait-Process|test-logs|\.log\b|year_table|traps\.py|last_gate", re.I)

# A file of the project, as commands name it: from the worktree's root, so scratch files don't match.
PROJECT_FILE = r"(?<![\w/.-])(?:\.[\\/])?(?:(?:scripts|tests|docs|scenes|shaders|release|assets|\.claude)[\\/][\w.\\/-]+|AGENTS|CLAUDE|README|project)\.(?:gd|md|py|ps1|tscn|tres|gdshader|gdshaderinc|json|godot)\b"
# Ways a command changes one: in place, by redirection, through a Python script (the sessions' own `ed` helper
# included), or with PowerShell. Between the command and the file, nothing that would end the command.
EDITS = [re.compile(p, re.S) for p in (
    r"\bsed\s+(?:-\w+\s+)*-i[^\n]*?" + PROJECT_FILE,
    r"\b(?:cat|tee|printf|echo)\b[^\n|;]*>\s*[\"']?" + PROJECT_FILE,
    r"(?:Set-Content|Add-Content|Out-File|WriteAllText)[^\n;|]*?" + PROJECT_FILE,
)]
PYTHON_WRITES = re.compile(r"\bimport ed\b|\.write\(|write_text\(|write_bytes\(")
QUOTED_FILE = re.compile(r"[\"']" + PROJECT_FILE + r"[\"']")


def is_edit(command: str) -> bool:
    if any(p.search(command) for p in EDITS):
        return True
    return bool("python" in command and PYTHON_WRITES.search(command) and QUOTED_FILE.search(command))


def buckets(part: dict) -> list:
    name, inp = part.get("name", ""), part.get("input") or {}
    if name in ("Edit", "Write", "NotebookEdit"):
        return ["writing"]
    if name == "Monitor":
        return ["testing"]
    kinds = []
    if name in ("Bash", "PowerShell"):
        command = inp.get("command", "")
        if is_edit(command):
            kinds.append("writing")
        if TESTING.search(command):
            kinds.append("testing")
    return kinds or ["planning"]  # reading, searching, git, delegating


def default_paths() -> list:
    root = os.path.expanduser("~/.claude/projects")
    return [p for p in glob.glob(os.path.join(root, "*new-game-godot*")) + glob.glob(os.path.join(root, "*ngg-*"))]


def log_files(paths: list) -> list:
    files = []
    for p in paths:
        files += glob.glob(os.path.join(p, "**", "*.jsonl"), recursive=True) if os.path.isdir(p) else [p]
    return files


def main() -> None:
    sys.stdout.reconfigure(encoding="utf-8")
    ap = argparse.ArgumentParser()
    ap.add_argument("--since", default="", help="ISO time (UTC); only calls from then on")
    ap.add_argument("paths", nargs="*")
    args = ap.parse_args()
    calls = {}  # one model call is logged as several entries sharing a message id
    for f in log_files(args.paths or default_paths()):
        for line in open(f, encoding="utf-8", errors="replace"):
            try:
                d = json.loads(line)
            except ValueError:
                continue
            msg = d.get("message") or {}
            if d.get("type") != "assistant" or not msg.get("id") or d.get("timestamp", "") < args.since:
                continue
            c = calls.setdefault((f, msg["id"]), {"usage": None, "kinds": []})
            c["usage"] = c["usage"] or msg.get("usage")
            c["kinds"] += [buckets(p) for p in msg.get("content") or [] if isinstance(p, dict) and p.get("type") == "tool_use"]
    total, n = defaultdict(float), 0
    for c in calls.values():
        if not c["usage"]:
            continue
        n += 1
        tokens = sum((c["usage"].get(k) or 0) * w for k, w in WEIGHT.items())
        uses = c["kinds"] or [["planning"]]
        for kinds in uses:
            for k in kinds:
                total[k] += tokens / len(uses) / len(kinds)
    grand = sum(total.values()) or 1
    print(f"{grand / 1e6:.1f}M weighted tokens over {n} calls" + (f" since {args.since}" if args.since else ""))
    for k, target in BUDGET.items():
        print(f"  {k:9s} {100 * total[k] / grand:5.1f}%   (budget {target}%)")


if __name__ == "__main__":
    main()
