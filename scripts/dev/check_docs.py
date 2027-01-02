"""Checks the docs' own map: every doc path cited somewhere exists, and every doc at the top of docs/ is in docs/README.md,
and every row of docs/BACKLOG.md has an id of its own, a status status.ps1 can read, and a number below the next free one.

    python scripts/dev/check_docs.py

Reads only. Prints what is broken and quits with 1 when anything is. Records are left out as places that cite (docs/archive,
docs/sprint, docs/agent-runs): they say what was true then. What counts as a citation is a path that starts at docs/, or a link.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DOCS = ROOT / "docs"
RECORDS = ("docs/archive/", "docs/sprint/", "docs/agent-runs/")
SKIPPED = (".git", ".godot", "test-logs", "addons", "builds")
CITED = re.compile(r"(?<![\w/.-])(docs/(?:[\w.-]+/)*[\w-]+\.md)\b|\]\(((?!https?:)[^)#\s]+\.md)")


def cites(path: Path):
    for number, line in enumerate(path.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
        for match in CITED.finditer(line):
            yield number, match.group(1) or match.group(2)


ROW = re.compile(r"^\| ([FGMIO])(\d+) \| ([^|]+) \|")
STATUS = re.compile(r"open|(?:in work|built|waits): \S.*")


def backlog_faults():
    path = DOCS / "BACKLOG.md"
    text = path.read_text(encoding="utf-8") if path.exists() else ""
    taken_up_to = {kind: int(number) for line in text.splitlines() if "Take the next one" in line
                   for kind, number in re.findall(r"\b([FGMIO])(\d+)\b", line)}
    seen = set()
    for number, line in enumerate(text.splitlines(), 1):
        match = ROW.match(line)
        if not match:
            continue
        kind, count, status = match.group(1), int(match.group(2)), match.group(3).strip()
        if (kind, count) in seen:
            yield f"docs/BACKLOG.md:{number}  {kind}{count} is used twice"
        if count >= taken_up_to.get(kind, 0):
            yield f"docs/BACKLOG.md:{number}  {kind}{count}: raise the next free number in 'How to use it'"
        if not STATUS.fullmatch(status):
            yield f"docs/BACKLOG.md:{number}  status '{status}': use open, in work: <branch>, built: <branch> or waits: <for what>"
        seen.add((kind, count))


def main() -> int:
    broken = []
    for path in sorted(ROOT.rglob("*")):
        inside = path.relative_to(ROOT).as_posix()
        if path.suffix not in (".md", ".gd", ".py") or inside.split("/")[0] in SKIPPED or inside.startswith(RECORDS):
            continue
        for number, cited in cites(path):
            if not any((base / cited).exists() for base in (ROOT, DOCS, path.parent)):
                broken.append(f"{inside}:{number}  {cited}")
    index = DOCS / "README.md"
    listed = {Path(cited).name for _, cited in cites(index)} if index.exists() else set()
    missing = [doc.name for doc in sorted(DOCS.glob("*.md")) if doc.name not in listed and doc != index]
    rows = list(backlog_faults())
    for title, lines in (("cited but not there", broken), ("not in docs/README.md", missing), ("rows out of form in the backlog", rows)):
        if lines:
            print(f"{len(lines)} {title}:")
            print("\n".join("  " + line for line in lines))
    if not broken and not missing and not rows:
        print("docs ok")
    return 1 if broken or missing or rows else 0


if __name__ == "__main__":
    sys.exit(main())
