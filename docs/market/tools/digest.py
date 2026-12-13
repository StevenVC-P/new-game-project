"""Digest of the family market's matched runs (docs/market/MARKET_MEASURE.md).

    python docs/market/tools/digest.py test-logs/market [--arms BASE,M1,M2]

Reads each run's [GROW] YEAR and END lines (tests/sim/growth_pressure_check.gd), one run per arm per
town, and prints per arm: towns alive at the end, people, deaths and departures (people, by cause),
working toolmakers and tools at the end, and the last market prices and units traded by good; then
paired comparisons against the first arm with an exact two-sided sign test.
"""
import json
import math
import re
import sys
from pathlib import Path

LINE = re.compile(r"^\[GROW\] (YEAR|END) (\{.*\})\s*$")


def read_run(path):
    years, end = [], None
    with open(path, encoding="utf-8", errors="replace") as handle:
        for raw in handle:
            match = LINE.match(raw.strip())
            if not match:
                continue
            data = json.loads(match.group(2))
            if match.group(1) == "YEAR":
                years.append(data)
            else:
                end = data
    if not years and end is None:
        return None
    last = years[-1] if years else {}
    run = {
        "people": int((end or last).get("people", 0)),
        "alive": int((end or last).get("people", 0)) > 0 and (end or {}).get("at") != "emptied",
        "years": len(years),
        "toolmakers": int(last.get("toolmakers", 0)),
        "tools": int((last.get("tools") or {}).get("stock", 0)),
        "prices": last.get("market_prices", {}) or {},
        "traded": last.get("market_traded", {}) or {},
        "deaths": 0, "departures": 0, "death_causes": {}, "departure_causes": {},
    }
    for year in years:
        for kind in ("deaths", "departures"):
            tally = year.get(kind) or {}
            run[kind] += int(tally.get("people", 0))
            for cause, entry in (tally.get("by_cause") or {}).items():
                key = kind[:-1] + "_causes" if kind == "deaths" else "departure_causes"
                run[key][cause] = run[key].get(cause, 0) + int(entry.get("people", 0))
    return run


def sign_test(diffs):
    up = sum(1 for d in diffs if d > 0)
    down = sum(1 for d in diffs if d < 0)
    n = up + down
    if n == 0:
        return up, down, 1.0
    k = min(up, down)
    tail = sum(math.comb(n, i) for i in range(k + 1)) / 2 ** n
    return up, down, min(1.0, 2 * tail)


def median(values):
    values = sorted(values)
    if not values:
        return float("nan")
    mid = len(values) // 2
    return values[mid] if len(values) % 2 else (values[mid - 1] + values[mid]) / 2


def main():
    folder = Path(sys.argv[1] if len(sys.argv) > 1 else "test-logs/market")
    arms = ["BASE", "M1", "M2"]
    if "--arms" in sys.argv:
        arms = sys.argv[sys.argv.index("--arms") + 1].split(",")
    runs = {arm: {} for arm in arms}
    for path in sorted(folder.glob("*.log")):
        arm, _, town = path.stem.partition("_")
        if arm in runs:
            run = read_run(path)
            if run is not None:
                runs[arm][town] = run
    towns = sorted(set.intersection(*(set(r) for r in runs.values()))) if runs else []
    print(f"towns with every arm: {len(towns)}")
    for arm in arms:
        rs = [runs[arm][t] for t in towns]
        if not rs:
            continue
        deaths = {}
        for r in rs:
            for cause, people in r["death_causes"].items():
                deaths[cause] = deaths.get(cause, 0) + people
        prices = {}
        traded = {}
        for r in rs:
            for good, price in r["prices"].items():
                prices.setdefault(good, []).append(float(price))
            for good, units in r["traded"].items():
                traded[good] = traded.get(good, 0) + int(units)
        print(f"\n{arm}: alive {sum(r['alive'] for r in rs)}/{len(rs)}, people {sum(r['people'] for r in rs)} (median {median([r['people'] for r in rs])}),"
              f" deaths {sum(r['deaths'] for r in rs)}, departures {sum(r['departures'] for r in rs)}, toolmakers {sum(r['toolmakers'] for r in rs)}, tools {sum(r['tools'] for r in rs)}")
        print("  deaths by cause: " + ", ".join(f"{c} {n}" for c, n in sorted(deaths.items(), key=lambda x: -x[1])))
        print("  last prices (median over towns): " + ", ".join(f"{g} {median(p):.2f}" for g, p in sorted(prices.items())))
        print("  units traded: " + ", ".join(f"{g} {n}" for g, n in sorted(traded.items(), key=lambda x: -x[1])))
    base = arms[0]
    for arm in arms[1:]:
        print(f"\n{arm} against {base}, paired over {len(towns)} towns:")
        for field in ("people", "deaths", "departures", "toolmakers", "tools"):
            diffs = [runs[arm][t][field] - runs[base][t][field] for t in towns]
            up, down, p = sign_test(diffs)
            total_base = sum(runs[base][t][field] for t in towns)
            total_arm = sum(runs[arm][t][field] for t in towns)
            change = (total_arm - total_base) / total_base * 100 if total_base else float("nan")
            print(f"  {field}: {total_base} -> {total_arm} ({change:+.1f}%), higher in {up}, lower in {down}, p = {p:.3f}")
        alive_base = sum(runs[base][t]["alive"] for t in towns)
        alive_arm = sum(runs[arm][t]["alive"] for t in towns)
        print(f"  alive: {alive_base} -> {alive_arm}")


if __name__ == "__main__":
    main()
