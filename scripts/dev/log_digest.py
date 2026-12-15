"""Digest of Godot and test logs, so an agent reads a screenful instead of thousands of lines.

Errors and warnings are deduplicated with a count and the first script location after them
(Godot prints "   at: func (res://file.gd:123)" under an error; a test's failed check is a
push_error, so it shows here too). Lines matching --filter are listed in order, and the tail
leaves out household log noise. The full logs stay in their files.

  python scripts/dev/log_digest.py <log> [<log> ...] [--filter REGEX] [--max N] [--tail N] [--json]

Exit code 0 always; it reports, it doesn't judge (the runner's exit code does that).
"""
import argparse
import json
import re
import sys
from pathlib import Path

ANSI = re.compile(r"\x1b\[[0-9;]*m")
ERROR = re.compile(r"^(SCRIPT ERROR|USER ERROR|ERROR|Parse Error|FAILED|FAIL)\b:?\s*(.*)")
WARNING = re.compile(r"^(USER WARNING|WARNING|SCRIPT WARNING)\b:?\s*(.*)")
FRAME = re.compile(r"([\w.]+)?\s*\((res://[^\s)]+)\)|(res://[^\s)]+)")
# Lines that are never worth a tail line: the household lifecycle log and Godot's banner.
NOISE = re.compile(r"^\[HouseholdLifecycle\]|^Godot Engine v|^\s*$|^\[\s*\d+% \]|^\[ DONE \]")


def read_lines(path):
    try:
        text = Path(path).read_text(encoding="utf-8-sig", errors="replace")
    except OSError as exc:
        return [f"(unreadable: {exc})"]
    return [ANSI.sub("", line.rstrip("\r")) for line in text.split("\n")]


def digest(paths, filter_re=None, max_lines=40, tail=6):
    errors, warnings, matched, tail_lines, sizes = {}, {}, [], [], {}
    for path in paths:
        lines = read_lines(path)
        sizes[str(path)] = len(lines)
        pending = None  # the last error or warning; its indented lines hold the script frames
        frames = []
        for number, line in enumerate(lines, 1):
            if pending is not None and line[:1] in (" ", "\t"):
                found_frame = FRAME.search(line)
                if found_frame and len(frames) < 2:
                    name, path_in_call, bare = found_frame.groups()
                    frames.append(f"{name} {path_in_call}" if path_in_call and name else (path_in_call or bare))
                    if not pending["where"] or pending["count"] == 1:
                        pending["where"] = " < ".join(frames)
                continue
            frames = []
            found = ERROR.match(line) or WARNING.match(line)
            if found:
                book = errors if ERROR.match(line) else warnings
                key = line.strip()[:300]
                entry = book.setdefault(key, {"message": key, "count": 0, "first": f"{Path(path).name}:{number}", "where": ""})
                entry["count"] += 1
                pending = entry
                continue
            pending = None
            if filter_re is not None and filter_re.search(line):
                matched.append(line[:400])
            if not NOISE.search(line):
                tail_lines.append(line[:300])
                tail_lines = tail_lines[-tail:]
    return {
        "files": sizes,
        "errors": sorted(errors.values(), key=lambda e: -e["count"]),
        "warnings": sorted(warnings.values(), key=lambda e: -e["count"]),
        "matched": matched[:max_lines],
        "matched_total": len(matched),
        "tail": tail_lines,
    }


def print_text(result, max_lines):
    total = sum(result["files"].values())
    errors, warnings = result["errors"], result["warnings"]
    print(f"{len(result['files'])} file(s), {total} lines; errors {sum(e['count'] for e in errors)} "
          f"({len(errors)} unique), warnings {sum(w['count'] for w in warnings)} ({len(warnings)} unique)")
    budget = max_lines
    for title, book, cap in (("ERRORS", errors, budget), ("WARNINGS", warnings, min(8, budget))):
        if not book:
            continue
        print(f"{title}:")
        for entry in book[:cap]:
            where = f" @ {entry['where']}" if entry["where"] else ""
            print(f"  {entry['count']}x {entry['message'][:220]}{where} [{entry['first']}]")
        if len(book) > cap:
            print(f"  ... {len(book) - cap} more")
    if result["matched_total"]:
        print(f"MATCHED ({result['matched_total']}):")
        for line in result["matched"]:
            print(f"  {line}")
        if result["matched_total"] > len(result["matched"]):
            print(f"  ... {result['matched_total'] - len(result['matched'])} more in the log")
    if result["tail"]:
        print("TAIL:")
        for line in result["tail"]:
            print(f"  {line}")


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("logs", nargs="+")
    parser.add_argument("--filter", default=None, help="regex of lines to list, e.g. '^\\[DIV\\] (SUM|INV)'")
    parser.add_argument("--max", type=int, default=40, help="most matched or error lines to print")
    parser.add_argument("--tail", type=int, default=6)
    parser.add_argument("--json", action="store_true")
    args = parser.parse_args()
    paths = [p for p in args.logs if Path(p).exists()]
    if not paths:
        print("no log files found: " + ", ".join(args.logs))
        return 0
    result = digest(paths, re.compile(args.filter) if args.filter else None, args.max, args.tail)
    if args.json:
        json.dump(result, sys.stdout, indent=1)
        print()
    else:
        print_text(result, args.max)
    return 0


if __name__ == "__main__":
    sys.exit(main())
