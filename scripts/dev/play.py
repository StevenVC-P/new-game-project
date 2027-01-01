"""Sends one command to a game started by tests/visual/remote_play.gd and waits for its picture.

    python scripts/dev/play.py <session folder> click 800 450
    python scripts/dev/play.py <session folder> wait 20

Prints the picture's path, and a question when one is waiting for its answer. The commands are listed at the top of tests/visual/remote_play.gd.
"""
import pathlib
import sys
import time

WAITS = 240.0


def tell_question(folder: pathlib.Path, number: int) -> None:
    waiting = folder / f"{number:04d}.question.txt"
    if waiting.exists():
        print("QUESTION:", waiting.read_text(encoding="utf-8"))


def is_unopened(folder: pathlib.Path, latest: int) -> bool:
    """Whether a question waits that the player hasn't seen: none of its pictures opened yet. Players send commands in
    batches, and those already on their way when it came were counted as looking for the answer. Known only for the
    blind-player agent, whose guard notes each picture it opens (blind_player_guard.py)."""
    opened = folder.with_name(folder.name + "-judge") / "opened.txt"
    if not opened.exists() or not (folder / f"{latest:04d}.question.txt").exists():
        return False
    first = latest
    while (folder / f"{first - 1:04d}.question.txt").exists():
        first -= 1
    return not any(int(number) >= first for number in opened.read_text(encoding="utf-8").split())


def main() -> int:
    if len(sys.argv) < 2:
        print(__doc__)
        return 1
    folder = pathlib.Path(sys.argv[1])
    taken = [int(p.stem) for p in folder.glob("[0-9]*.png") if p.stem.isdigit()]
    if not taken:
        print("no game is running in", folder)
        return 1
    latest = max(taken)
    if len(sys.argv) == 2:
        print(folder / f"{latest:04d}.png")
        tell_question(folder, latest)
        return 0
    if sys.argv[2:] != ["quit"] and is_unopened(folder, latest):
        print("not sent: you are asked something. Open this picture first, then look for the answer.")
        print(folder / f"{latest:04d}.png")
        tell_question(folder, latest)
        return 1
    number = latest + 1
    command = " ".join(sys.argv[2:])
    (folder / "ask.txt").write_text(f"{number} {command}\n", encoding="utf-8", newline="\n")
    if command == "quit":
        return 0
    picture = folder / f"{number:04d}.png"
    until = time.monotonic() + WAITS
    while time.monotonic() < until:
        if picture.exists():
            note = folder / f"{number:04d}.txt"
            if note.exists():
                print("not understood:", note.read_text(encoding="utf-8"))
            print(picture)
            tell_question(folder, number)
            return 0
        time.sleep(0.05)
    print("the game did not answer")
    return 1


if __name__ == "__main__":
    sys.exit(main())
