"""Compact digest of divergence-check batches (scripts/run_divergence.ps1 output) for deciding
what to do next; the tables that go into a doc still come from scripts/compare_divergence.ps1
or tests/sim/summarize_play.py.

Per batch: towns, ok (housed, fed, founding families kept: the run's "success"), failed (fewer
households than the founders), people median [min-max], deaths, departures, short days, tick cost,
invariant violations and determinism repeats that differed. With --base and --new: the same towns
paired (environment, condition, player, start, seed), the median paired change, how many towns
did better or worse by --margin people or more, and a two-sided sign test, so a difference
inside the noise reads as one.

  python scripts/dev/sim_digest.py test-logs/div/FLD1 [test-logs/div/FLD3 ...] [--by policy] [--year N] [--json]
  python scripts/dev/sim_digest.py --base test-logs/div/B0 --new test-logs/div/S1 [--margin 5] [--json]

Labels without a folder are read as test-logs/div/<label>. The year defaults to each batch's
last measured year.
"""
import argparse
import json
import math
import re
import statistics
import sys
from pathlib import Path

TOWN = re.compile(r"^\[DIV\] TOWN (.+?) \| (.+?) \| (.+?) \| start (\d+) \| year (\d+) \| seed (-?\d+) \| (\{.*\})\s*$")
INV = re.compile(r"^\[DIV\] INV (.*)")
REPEAT = re.compile(r"^\[DIV\] REPEAT (.*)")


def folder(label):
    path = Path(label)
    return path if path.exists() else Path("test-logs/div") / label


def read_batch(label, year=None):
    towns, inv, repeats = {}, [], []
    path = folder(label)
    for log in sorted(path.glob("*.log")):
        for line in log.read_text(encoding="utf-8-sig", errors="replace").splitlines():
            match = TOWN.match(line)
            if match:
                env, cond, policy, start, yr, seed, payload = match.groups()
                try:
                    data = json.loads(payload)
                except json.JSONDecodeError:
                    continue
                towns.setdefault(int(yr), {})[(env.strip(), cond.strip(), policy.strip(), int(start), int(seed))] = data
                continue
            if INV.match(line):
                inv.append(INV.match(line).group(1)[:200])
            elif REPEAT.match(line) and "DIFFERENT" in line:
                repeats.append(REPEAT.match(line).group(1)[:200])
    if not towns:
        return {"label": str(label), "path": str(path), "year": None, "towns": {}, "inv": inv, "repeats": repeats}
    chosen = year if year in towns else max(towns)
    return {"label": str(label), "path": str(path), "year": chosen, "towns": towns[chosen], "inv": inv, "repeats": repeats}


def spread(values):
    values = [v for v in values if v is not None]
    if not values:
        return None
    return {"median": round(statistics.median(values), 1), "min": round(min(values), 1), "max": round(max(values), 1)}


def summarize(towns):
    rows = list(towns.values())
    get = lambda key: [r.get(key) for r in rows if isinstance(r.get(key), (int, float))]
    return {
        "towns": len(rows),
        "ok": sum(1 for r in rows if r.get("success")),
        "failed": sum(1 for r in rows if r.get("failure")),
        "people": spread(get("people")),
        "deaths": sum(get("deaths_hunger")) + sum(get("deaths_cold")),
        "departed": spread(get("departed")),
        "short_days": spread(get("short_days")),
        "day_ms": spread(get("day_ms_mean")),
    }


def sign_test(better, worse):
    n = better + worse
    if n == 0:
        return 1.0
    k = min(better, worse)
    tail = sum(math.comb(n, i) for i in range(k + 1)) / 2 ** n
    return round(min(1.0, 2 * tail), 3)


def compare(base, new, margin):
    keys = sorted(set(base["towns"]) & set(new["towns"]))
    deltas = [new["towns"][k].get("people", 0) - base["towns"][k].get("people", 0) for k in keys]
    better = sum(1 for d in deltas if d >= margin)
    worse = sum(1 for d in deltas if d <= -margin)
    ok_base = sum(1 for k in keys if base["towns"][k].get("success"))
    ok_new = sum(1 for k in keys if new["towns"][k].get("success"))
    p = sign_test(better, worse)
    verdict = "no paired towns" if not keys else ("difference beyond noise" if p < 0.05 else "within noise")
    return {"paired": len(keys), "people_delta": spread(deltas), "better": better, "worse": worse,
            "margin": margin, "ok": [ok_base, ok_new], "sign_p": p, "verdict": verdict,
            "unpaired": len(set(base["towns"]) ^ set(new["towns"]))}


def fmt(s):
    return "-" if not s else f"{s['median']:g} [{s['min']:g}-{s['max']:g}]"


def text_summary(name, s):
    return (f"{name}: towns {s['towns']} | ok {s['ok']} | failed {s['failed']} | people {fmt(s['people'])} | "
            f"deaths {s['deaths']} | departed {fmt(s['departed'])} | short days {fmt(s['short_days'])} | day ms {fmt(s['day_ms'])}")


def grouped(batch, by):
    if by == "none":
        return {"all": batch["towns"]}
    index = {"env": 0, "condition": 1, "policy": 2}[by]
    groups = {}
    for key, value in batch["towns"].items():
        groups.setdefault(key[index], {})[key] = value
    return groups


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("labels", nargs="*")
    parser.add_argument("--base")
    parser.add_argument("--new")
    parser.add_argument("--year", type=int)
    parser.add_argument("--by", choices=["none", "env", "condition", "policy"], default="none")
    parser.add_argument("--margin", type=float, default=5.0)
    parser.add_argument("--json", action="store_true")
    args = parser.parse_args()
    out = {"batches": [], "comparison": None}
    for label in args.labels + [l for l in (args.base, args.new) if l]:
        batch = read_batch(label, args.year)
        entry = {"label": batch["label"], "year": batch["year"], "invariant_violations": len(batch["inv"]),
                 "repeats_differed": len(batch["repeats"]), "groups": {}}
        for group, towns in grouped(batch, args.by).items():
            entry["groups"][group] = summarize(towns)
        entry["inv_examples"] = batch["inv"][:3]
        entry["repeat_examples"] = batch["repeats"][:3]
        out["batches"].append(entry)
    if args.base and args.new:
        out["comparison"] = compare(read_batch(args.base, args.year), read_batch(args.new, args.year), args.margin)
        out["comparison"].update({"base": args.base, "new": args.new})
    if args.json:
        json.dump(out, sys.stdout, indent=1)
        print()
        return 0
    if not out["batches"]:
        print("no batches given")
        return 1
    for entry in out["batches"]:
        print(f"{entry['label']} (year {entry['year']}): invariant violations {entry['invariant_violations']}, "
              f"repeats differed {entry['repeats_differed']}")
        for group, s in entry["groups"].items():
            print("  " + text_summary(group, s))
        for example in entry["inv_examples"] + entry["repeat_examples"]:
            print("  ! " + example)
    c = out["comparison"]
    if c:
        print(f"{c['base']} -> {c['new']}: {c['paired']} paired towns ({c['unpaired']} unpaired); people change {fmt(c['people_delta'])}; "
              f"better {c['better']} / worse {c['worse']} by {c['margin']:g}+; ok {c['ok'][0]} -> {c['ok'][1]}; "
              f"sign test p={c['sign_p']}: {c['verdict']}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
