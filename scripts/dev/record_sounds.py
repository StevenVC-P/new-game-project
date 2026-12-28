"""The game's countryside and natural sounds, made on this PC by a local model. The plucked and struck signals
(click, answer, petition, family, loss) are arithmetic: make_sounds.py. The tunes are played by recorded instruments:
play_tunes.py.

    python scripts/dev/record_sounds.py [name ...]      all of them, or only those named

Needs the workspace's asset tool (D:/AI/shared/asset-tools/README.md), or MAKE_ASSET pointing at it. Each seed is
the take that won: the best match to its description out of 6 to 12. To change a sound,
change its line here and run it again; --best-of in the tool finds a new seed.
"""
import os
import subprocess
import sys
from pathlib import Path

TOOL = os.environ.get("MAKE_ASSET", "D:/AI/shared/asset-tools/make_asset.py")
FOLDER = Path(__file__).resolve().parents[2] / "assets" / "audio"
FIELD = "field recording, stereo"

# name: (seed, loudness in dB, description). Loudness is what each sound had before, so TownSound's mix still holds.
LOOPS = {
    "birds": (1, -21, f"Songbirds singing in a quiet green countryside in spring, soft distant birdsong, gentle, {FIELD}, no music"),
    "crickets": (2, -17, f"Crickets chirping steadily in warm grass at dusk, soft, continuous, {FIELD}"),
    "rain": (1, -15, f"Steady gentle rain falling on grass and leaves, continuous, no thunder, {FIELD}"),
    "wind": (3, -17, f"Light wind blowing over open grassland, soft continuous breeze, {FIELD}"),
    "winter_wind": (2, -15, f"Cold winter wind howling low over snow, bleak, continuous, {FIELD}"),
    "town": (5, -24, "Medieval village street ambience, people talking in the distance, blacksmith hammering, chickens clucking, "
             f"footsteps, continuous, {FIELD}, no music, no engines"),
}
# name: (seed, loudness in dB, seconds, description)
EFFECTS = {
    "alarm": (1, -12, 4, "A medieval war horn blown twice, urgent alarm across a valley"),
    "built": (4, -19, 3, "A few strong hammer blows on a wooden beam, carpentry, finishing"),
    "coin": (3, -17, 2, "A handful of small metal coins poured onto a wooden table"),
    "council": (5, -19, 6, "A single village church bell tolling twice, warm, distant"),
    "page": (1, -15, 1, "Turning one page of an old paper book, close, soft"),
}


def make(kind, file, seed, words, *options):
    command = [sys.executable, TOOL, kind, str(FOLDER / file), "--force", "--seed", str(seed), "-p", words, *map(str, options)]
    subprocess.run(command, check=True)


def main():
    asked = sys.argv[1:]
    unknown = set(asked) - set(LOOPS) - set(EFFECTS)
    if unknown:
        sys.exit("no such sound: " + ", ".join(sorted(unknown)))
    for name, (seed, level, words) in LOOPS.items():
        if not asked or name in asked:
            make("sound", f"loop_{name}.wav", seed, words, "--seconds", 34, "--loop", "--rate", 32000, "--level", level)
    for name, (seed, level, seconds, words) in EFFECTS.items():
        if not asked or name in asked:
            make("sound", f"fx_{name}.wav", seed, words, "--seconds", seconds, "--level", level)


if __name__ == "__main__":
    main()
