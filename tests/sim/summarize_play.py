# How often a player decides, and how much play matters (docs/FAMILIES_LEAD_PLAY.md). Reads one or
# more run_divergence.ps1 batches: the divergence check's TOWN lines and the attention observer's
# monthly lines (--attention-log). At the owner's pace one game month is one real minute.
#
#   python tests/sim/summarize_play.py --div=test-logs/div/FLP0 --att=test-logs/att/FLP0 --year=5 [--label=FLP0]
# (--div and --att take comma-separated folders, for a batch run in parts; "folder#name" adds
# "+name" to that folder's players, to set a variant beside them, e.g. FLD3#no_callings)
#
# Rhythm, per player, over minutes 0-30 and 30-60: new decisions per 10 minutes (cards offering an
# action, petitions and councils included, new when not shown at all the minute before, as the
# attention report counts them), the share of minutes with a new decision, the longest stretch of
# minutes with none, and the player's acts per 10 minutes. Medians across towns.
# Play, at the last year: towns ok and people per player; the owner's test (docs/FOUNDING_AND_
# LEADERSHIP.md): at one site, the spread (standard deviation) of people across players, against the
# spread across sites for one player; and each player paired with no player on the same site.
import json
import re
import statistics
import sys
from pathlib import Path

ENVIRONMENTS = ["rocky_highland", "fertile_valley", "forested", "marginal", "balanced"]


def arg(name, default=None):
    for a in sys.argv[1:]:
        if a.startswith(f"--{name}="):
            return a.split("=", 1)[1]
    return default


def split_folder(entry: str):
    folder, _, name = entry.partition("#")
    return Path(folder), ("+" + name if name else "")


def load_towns(folder: Path, year: int, suffix: str = "") -> dict:
    towns = {}
    for log in folder.glob("*.log"):
        for line in log.read_text(encoding="utf-8", errors="replace").splitlines():
            if "[DIV] TOWN" not in line:
                continue
            head, _, body = line.partition("| {")
            parts = [p.strip() for p in head.split("|")]
            if f"year {year}" not in parts:
                continue
            environment = parts[0].split()[-1]
            towns[(parts[2] + suffix, environment, parts[3])] = json.loads("{" + body)
    return towns


def parse_label(label: str):
    for env in ENVIRONMENTS:
        if label.startswith(env + "_"):
            rest = label[len(env) + 1:]
            condition, _, rest = rest.partition("_")
            policy, _, start = rest.rpartition("_")
            return env, condition, policy, start
    return None


def load_attention(folder: Path, suffix: str = "") -> dict:
    by_policy = {}
    for path in sorted(folder.glob("*.jsonl")):
        months = [json.loads(line) for line in path.read_text(encoding="utf-8").splitlines() if line.strip()]
        parsed = parse_label(path.stem)
        if parsed is None or not months:
            continue
        by_policy.setdefault(parsed[2] + suffix, []).append(months)
    return by_policy


def card_key(title):
    return re.sub(r"\d+", "N", title)


# A month's new decisions as the attention report counts them (tests/sim/attention_report.gd,
# month_openings): decision cards shown this month that weren't shown at all the month before, so a
# card flickering day to day counts once.
def new_decisions(months, m):
    before = {card_key(t) for t in months[m - 1]["cards"]} if m > 0 else set()
    return {card_key(t) for t, card in months[m]["cards"].items() if card["decision"] and card_key(t) not in before}


# Petitions and councils by their card titles (TownPetitions.describe), against the older cards.
PETITION_TITLES = re.compile(r"council$|would settle here|if the town builds one|asks for food from the stores|has nowhere to build a home|if the town backs it|has arrived and asks to stay")


def petition_share(towns_months, first, last):
    petitions = other = 0
    for months in towns_months:
        if len(months) < last:
            continue
        for m in range(first, last):
            for key in new_decisions(months, m):
                if PETITION_TITLES.search(key):
                    petitions += 1
                else:
                    other += 1
    return petitions / (petitions + other) if petitions + other else 0.0


def longest_quiet(counts):
    longest = run = 0
    for n in counts:
        run = run + 1 if n == 0 else 0
        longest = max(longest, run)
    return longest


# Minutes [first, last): the attention report's windows (0-30, 30-60).
def rhythm(towns_months, first, last):
    per10, share, quiet, acts, busy, busiest = [], [], [], [], [], []
    for months in towns_months:
        if len(months) < last:
            continue
        counts = [len(new_decisions(months, m)) for m in range(first, last)]
        minutes = last - first
        per10.append(10.0 * sum(counts) / minutes)
        share.append(sum(1 for n in counts if n > 0) / minutes)
        quiet.append(longest_quiet(counts))
        acts.append(10.0 * sum(int(months[m].get("player_acts", 0)) for m in range(first, last)) / minutes)
        # Spikes: minutes bringing three or more new decisions at once, and the busiest minute.
        busy.append(sum(1 for n in counts if n >= 3) / minutes)
        busiest.append(max(counts))
    if not per10:
        return None
    return statistics.median(per10), statistics.median(share), statistics.median(quiet), max(quiet), statistics.median(acts), statistics.median(busy), statistics.median(busiest)


def sd(values):
    return statistics.pstdev(values) if len(values) > 1 else 0.0


def main():
    year = int(arg("year", "5"))
    label = arg("label", "")
    div = arg("div")
    att = arg("att")
    print(f"## {label} (year {year})\n")
    if att:
        attention = {}
        for entry in att.split(","):
            for policy, towns_months in load_attention(*split_folder(entry)).items():
                attention.setdefault(policy, []).extend(towns_months)
        print("### How often the player has something new to decide (medians across towns)\n")
        print("| Player | Minutes | New decisions per 10 min | Of them petitions or councils | Minutes with a new decision | Minutes with 3+ new | Busiest minute | Longest quiet stretch (median / worst) | Acts per 10 min |")
        print("|---|---|---|---|---|---|---|---|---|")
        for policy in sorted(attention, key=lambda p: (p != "none", p)):
            for first, last in [(0, 30), (30, 60)]:
                r = rhythm(attention[policy], first, last)
                if r:
                    print(f"| {policy} | {first}-{last} | {r[0]:.1f} | {petition_share(attention[policy], first, last):.0%} | {r[1]:.0%} | {r[5]:.0%} | {r[6]:.0f} | {r[2]:.0f} / {r[3]} min | {r[4]:.1f} |")
        print()
    if div:
        towns = {}
        for entry in div.split(","):
            folder, suffix = split_folder(entry)
            towns.update(load_towns(folder, year, suffix))
        policies = sorted({k[0] for k in towns}, key=lambda p: (p != "none", p))
        sites = sorted({(k[1], k[2]) for k in towns})
        print("### How much play matters\n")
        print("| Player | Towns ok | People (sum) | People (median) | Paired vs none: mean change (better / worse by 5+) |")
        print("|---|---|---|---|---|")
        for policy in policies:
            rows = [towns[(policy, e, s)] for (e, s) in sites if (policy, e, s) in towns]
            ok = sum(1 for t in rows if t.get("success"))
            people = [int(t.get("people", 0)) for t in rows]
            pairs = [int(towns[(policy, e, s)]["people"]) - int(towns[("none", e, s)]["people"]) for (e, s) in sites if (policy, e, s) in towns and ("none", e, s) in towns]
            better = sum(1 for d in pairs if d > 5)
            worse = sum(1 for d in pairs if d < -5)
            paired = f"{statistics.mean(pairs):+.1f} ({better} / {worse})" if pairs and policy != "none" else "-"
            print(f"| {policy} | {ok} of {len(rows)} | {sum(people)} | {statistics.median(people) if people else 0:.0f} | {paired} |")
        print()
        across_players = [sd([int(towns[(p, e, s)]["people"]) for p in policies if (p, e, s) in towns]) for (e, s) in sites]
        print(f"- **At one site, across players:** the spread of people averages {statistics.mean(across_players):.1f} (standard deviation, {len(sites)} sites).")
        for policy in policies:
            across_sites = [int(towns[(policy, e, s)]["people"]) for (e, s) in sites if (policy, e, s) in towns]
            print(f"- **For {policy}, across sites:** {sd(across_sites):.1f}.")
        print()
        petitions = {}
        for (policy, _, _), town in towns.items():
            for key, n in town.get("petitions", {}).items():
                petitions.setdefault(policy, {}).setdefault(key, 0)
                petitions[policy][key] += n
        if petitions:
            print("### Petitions and councils, by how they ended (sums)\n")
            for policy in sorted(petitions, key=lambda p: (p != "none", p)):
                parts = ", ".join(f"{k} {v}" for k, v in sorted(petitions[policy].items()))
                print(f"- **{policy}:** {parts}")
            print()


if __name__ == "__main__":
    main()
