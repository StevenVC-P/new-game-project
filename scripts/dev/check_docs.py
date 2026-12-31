"""Checks the docs' own map: every doc path cited somewhere exists, and every doc at the top of docs/ is in docs/README.md.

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
    for title, lines in (("cited but not there", broken), ("not in docs/README.md", missing)):
        if lines:
            print(f"{len(lines)} {title}:")
            print("\n".join("  " + line for line in lines))
    if not broken and not missing:
        print("docs ok")
    return 1 if broken or missing else 0


if __name__ == "__main__":
    sys.exit(main())
