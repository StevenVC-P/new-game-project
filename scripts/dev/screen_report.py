"""What a player who had only the screen could and couldn't tell (docs/SCREEN_QUESTIONS.md).

    python scripts/dev/screen_report.py <session folder> [more sessions] [--json]

Reads each session's <folder>-judge/questions.jsonl, written by tests/visual/remote_play.gd. Worst first:
  misread    an answer was given and it was wrong: the screen misled them
  not found  they said they couldn't find it, or never answered
  slow       right, but it took more looking than it should
  clear      right, as quickly as it should be
Not for the player: it shows the truth.
"""
import json
import pathlib
import sys

ORDER = ["misread", "not found", "slow", "clear"]


def read(folder: str) -> list[dict]:
    path = pathlib.Path(folder.rstrip("/\\") + "-judge") / "questions.jsonl"
    if not path.exists():
        print("no questions were asked in", folder)
        return []
    return [json.loads(line) for line in path.read_text(encoding="utf-8-sig").splitlines() if line.strip()]


def verdict(line: dict) -> str:
    if line["mark"] == "wrong":
        return "misread"
    if line["mark"] != "right":
        return "not found"
    return "slow" if line["used"] > line["looks"] else "clear"


def plain(value) -> str:
    return str(int(value)) if isinstance(value, float) and value.is_integer() else str(value)


def main() -> int:
    folders = [a for a in sys.argv[1:] if not a.startswith("--")]
    if not folders:
        print(__doc__)
        return 1
    lines = [line for folder in folders for line in read(folder)]
    for line in lines:
        line["verdict"] = verdict(line)
    lines.sort(key=lambda line: (ORDER.index(line["verdict"]), line["id"]))
    if "--json" in sys.argv:
        print(json.dumps(lines, indent=1))
        return 0
    counts = {name: sum(line["verdict"] == name for line in lines) for name in ORDER}
    print(f"SCREEN {len(lines)} questions in {len(folders)} session(s): " + ", ".join(f"{counts[name]} {name}" for name in ORDER))
    for line in lines[:36]:
        said = "never answered" if line["mark"] == "left open" else f'said "{line["said"]}"'
        if line["verdict"] in ("misread", "not found"):
            said += f', was {plain(line["truth"]["is"])}'
        where = f' ({line["where"]})' if line["where"] else ""
        print(f'{line["verdict"]:<9} {line["id"]:<12} {said}{where}; looks {plain(line["used"])}, should take {plain(line["looks"])}; pictures {plain(line["picture"])}-{plain(line["answered_picture"])}')
    if len(lines) > 36:
        print(f"and {len(lines) - 36} more: --json")
    return 0


if __name__ == "__main__":
    sys.exit(main())
