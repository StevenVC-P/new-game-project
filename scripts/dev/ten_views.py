"""The ten-view measure (docs/PLAYSTYLES.md; lines 4 and 13 of docs/DEFINITION_OF_DONE.md), in one command.

    python scripts/dev/ten_views.py [--worlds=388-397] [--trial] [--dry]

Plays every view for ten years on each world, three of them with their luck dealt again, one with each founding company,
and each world's town left alone, then prints scripts/dev/tell_towns_apart.py's verdicts. --trial then plays the same games
without each rule on trial and prints them side by side. Runs in the folder it is started in, which must stay untouched
until it ends: 85 games of two worlds take about five hours four at a time, --trial about three more.
"""
import glob
import json
import os
import pathlib
import subprocess
import sys
import threading
import time
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor

ROOT = pathlib.Path(__file__).resolve().parents[2]
ROADS = {"commune": "culture", "open_house": "culture", "free_town": "culture", "old_ways": "culture", "refuge": "culture",
         "guild": "trade", "provider": "trade", "merchant_lord": "trade", "march": "conquest", "strong_office": "conquest"}
LUCK_AGAIN = ["commune", "merchant_lord", "march"]
# What is on trial, and the views it is left out for.
ON_TRIAL = {"word_home": ["commune"], "pol1f_cohesion": ["commune", "march", "provider"], "lived_by,great_quarrels": ["commune", "march", "provider"]}
_starting = threading.Lock()


def view(name: str, more: str = "") -> str:
    return f"--view={name} --road={ROADS[name]}{more}"


def play(arguments: str) -> None:
    # Apart from each other, as a run's folder is named by the second it starts.
    with _starting:
        time.sleep(3)
    result = subprocess.run(["powershell.exe", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "scripts/dev/godot_run.ps1", "tests/sim/campaign.gd",
                             "-ScriptArgs", arguments, "-Filter", "CAMP. END", "-TimeoutSec", "7000", "-MaxLines", "1"], cwd=ROOT, capture_output=True, text=True, errors="replace")
    said = [line for line in result.stdout.splitlines() if line.startswith("RUN")]
    print(time.strftime("%H:%M"), arguments, "|", said[0][:70] if said else f"exit {result.returncode}", flush=True)


def play_all(games: list[str], pairs: list[str]) -> str:
    since = time.strftime("%Y%m%d-%H%M%S")
    with ThreadPoolExecutor(4) as pool:
        list(pool.map(play, [f"--world-seeds={pair} --years=10 --site=any {game}" for pair in pairs for game in games]))
    return since


def read(since: str, until: str) -> dict:
    found = defaultdict(dict)
    for path in sorted(glob.glob(str(ROOT / "test-logs/run/*campaign*/godot.log"))):
        if not since <= os.path.basename(os.path.dirname(path))[:15] < until:
            continue
        record = None
        for line in open(path, encoding="utf8", errors="replace"):
            if "[CAMP] RECORD" in line:
                record = json.loads(line.split("RECORD ", 1)[1])
            elif "[CAMP] END" in line and record:
                without = json.loads(line.split("END ", 1)[1]).get("no", "")
                found[without][(record["seed"], record["view"], record["chosen"], record["luck"])] = record
                record = None
    return found


def compare(since: str, trial_since: str) -> None:
    whole = read(since, trial_since)[""]
    feuds = lambda games: sum(any(e.startswith("feud") for e in g["town"].get("events", [])) for g in games)
    middle = lambda values: sorted(values)[len(values) // 2]
    print(f"\nWith everything: a feud in {feuds(whole.values())} of {len(whole)} games (mark: a quarter to six in ten)")
    for without, games in read(trial_since, "9").items():
        keys = [key for key in games if key in whole]
        print(f"\nWithout {without}, the same games:")
        for name in sorted({key[1] for key in keys}) + ["all"]:
            mine = [key for key in keys if name in (key[1], "all")]
            on, off = [whole[key] for key in mine], [games[key] for key in mine]
            people = [sum(g["people"] for g in part) for part in (on, off)]
            print(f"   {name:14} {len(mine):2} games, people {people[0]} with, {people[1]} without ({100 * people[0] / max(1, people[1]) - 100:+.0f}%, mark: no worse than -10%), "
                  f"hunger {middle([g['hungry'] for g in on])}% / {middle([g['hungry'] for g in off])}%, feuds {feuds(on)} / {feuds(off)}, dead {sum(not g['town']['alive'] for g in on)} / {sum(not g['town']['alive'] for g in off)}")


def main() -> None:
    worlds = [388, 397]
    for argument in sys.argv[1:]:
        if argument.startswith("--worlds="):
            worlds = [int(end) for end in argument.split("=")[1].split("-")]
    pairs = [",".join(str(world) for world in range(first, min(first + 2, worlds[1] + 1))) for first in range(worlds[0], worlds[1] + 1, 2)]
    games = [view(name) for name in ROADS] + [view(name, " --luck=1") for name in LUCK_AGAIN] + [view("commune", f" --company={kind}") for kind in range(3)] + ["--road=alone"]
    trial = [view(name, f" --no={rule}") for rule, names in ON_TRIAL.items() for name in names] + [view("commune", f"{more} --no=word_home") for more in (" --company=1", " --company=2", " --luck=1")]
    if "--dry" in sys.argv:
        print(len(games) * len(pairs), "runs,", len(trial) * len(pairs), "more with --trial")
        print("\n".join(games + trial))
        return
    since = play_all(games, pairs)
    subprocess.run([sys.executable, "-X", "utf8", "scripts/dev/tell_towns_apart.py", since], cwd=ROOT)
    if "--trial" in sys.argv:
        compare(since, play_all(trial, pairs))


if __name__ == "__main__":
    main()
