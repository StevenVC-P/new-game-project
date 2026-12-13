"""C2a measure digest (docs/COMMISSIONING_BRIEF.md, Measures): reads two divergence batches played with
tests/sim/divergence_check.gd, the off arm (--meta=c2_player_places: the wise player places the storehouse by
hand) and the on arm (--meta=c2_commissions: the wise player commissions it), and prints markdown tables.
Towns are paired by (environment, condition, player, start, seed). Every number is read from the TOWN lines'
"c2" block (divergence_check.c2_report) or the ordinary measures.

  python -I tests/sim/c2a_digest.py --off test-logs/div/C2A-off --on test-logs/div/C2A-on [--year 10]
        [--base-none test-logs/div/C2A-none-off --new-none test-logs/div/C2A-none-on]
"""
import argparse
import json
import math
import re
import statistics
from pathlib import Path

TOWN = re.compile(r"^\[DIV\] TOWN (.+?) \| (.+?) \| (.+?) \| start (\d+) \| year (\d+) \| seed (-?\d+) \| (\{.*\})\s*$")


def read(path, year):
    towns = {}
    logs = [log for one in path.split(",") for log in sorted(Path(one).glob("*.log"))]
    for log in logs:
        for line in log.read_text(encoding="utf-8-sig", errors="replace").splitlines():
            m = TOWN.match(line)
            if not m:
                continue
            env, cond, policy, start, yr, seed, payload = m.groups()
            if int(yr) != year:
                continue
            towns[(env.strip(), cond.strip(), policy.strip(), int(start), int(seed))] = json.loads(payload)
    return towns


def sign_test(diffs):
    """Two-sided exact sign test on the non-zero differences: (better, worse, p)."""
    pos = sum(1 for d in diffs if d > 0)
    neg = sum(1 for d in diffs if d < 0)
    n = pos + neg
    if n == 0:
        return pos, neg, 1.0
    k = min(pos, neg)
    p = sum(math.comb(n, i) for i in range(0, k + 1)) / 2 ** n * 2
    return pos, neg, min(1.0, p)


def spread(values, digits=2):
    if not values:
        return "n/a"
    v = sorted(values)
    return f"{statistics.median(v):.{digits}f} [{v[0]:.{digits}f} to {v[-1]:.{digits}f}] (mean {statistics.mean(v):.{digits}f}, n={len(v)})"


def project_of(town):
    c2 = town.get("c2") or {}
    projects = c2.get("projects") or {}
    if not projects:
        return None
    return projects[sorted(projects, key=int)[0]]


def paired_row(label, off_values, on_values, digits=2, lower_is_better=None):
    """One table row: the arms' medians [range] and the paired change (on - off) with its sign test."""
    diffs = [b - a for a, b in zip(off_values, on_values)]
    pos, neg, p = sign_test(diffs)
    better = ""
    if lower_is_better is not None:
        up = neg if lower_is_better else pos
        down = pos if lower_is_better else neg
        better = f"{up} better / {down} worse / {len(diffs) - pos - neg} same"
    else:
        better = f"{pos} up / {neg} down / {len(diffs) - pos - neg} same"
    return f"| {label} | {spread(off_values, digits)} | {spread(on_values, digits)} | {spread(diffs, digits)} | {better}; sign p={p:.3f} |"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--off", required=True)
    ap.add_argument("--on", required=True)
    ap.add_argument("--year", type=int, default=10)
    ap.add_argument("--policies", default="wise,led_wise")
    ap.add_argument("--base-none")
    ap.add_argument("--new-none")
    args = ap.parse_args()
    policies = args.policies.split(",")
    off = read(args.off, args.year)
    on = read(args.on, args.year)
    keys = sorted(set(off) & set(on))
    print(f"Towns paired (year {args.year}): {len(keys)} of off {len(off)}, on {len(on)}\n")

    for policy in policies:
        ks = [k for k in keys if k[2] == policy]
        if not ks:
            continue
        print(f"## Player `{policy}` ({len(ks)} towns)\n")
        # --- What happened to the storehouse in each arm
        def state_of(t):
            p = project_of(t)
            c2 = t.get("c2") or {}
            if "decision" not in c2:
                return "no decision"
            if p is None:
                return "no project"
            return p["state"]
        for name, arm in (("off (player-placed)", off), ("on (commissioned)", on)):
            counts = {}
            for k in ks:
                s = state_of(arm[k])
                counts[s] = counts.get(s, 0) + 1
            print(f"- {name}: {', '.join(f'{v} {s}' for s, v in sorted(counts.items()))}")
        # --- Commons built with no placement
        bad = 0
        total = 0
        for k in ks:
            for pr in ((on[k].get("c2") or {}).get("projects") or {}).values():
                total += 1
                if pr["commission_id"] < 0 or pr["requested_by"] != "town":
                    bad += 1
        placed_off = sum(1 for k in ks for pr in ((off[k].get("c2") or {}).get("projects") or {}).values() if pr["requested_by"] == "player")
        placed_on = sum(1 for k in ks for pr in ((on[k].get("c2") or {}).get("projects") or {}).values() if pr["requested_by"] == "player")
        print(f"- storehouse projects in the on arm: {total}; without a commission or not requested by the town: {bad}; player placements on: {placed_on}, off: {placed_off}")
        print()

        # --- Decision: sites, from the same town state (both arms are identical until the decision day)
        dec = [(k, on[k]["c2"]["decision"]) for k in ks if "decision" in (on[k].get("c2") or {})]
        same_day = sum(1 for k, d in dec if k in off and (off[k].get("c2") or {}).get("decision", {}).get("day") == d["day"])
        print(f"Decisions: {len(dec)} on, same decision day in off for {same_day}. Areas: " + ", ".join(f"{a} {sum(1 for _, d in dec if d['area'] == a)}" for a in ("homes", "anywhere")))
        print(f"Family chose the same tile as the player-placed rule: {sum(1 for _, d in dec if d['same_tile'])} of {len(dec)}; no clear site found: {sum(1 for _, d in dec if not d['family'])}")
        print()
        print("| Site quality, family's site against the player-placed site, same town state (tiles) | player-placed | family-sited | family - placed | worse by more than 1 tile |")
        print("|---|---|---|---|---|")
        rows = [(k, d) for k, d in dec if d["family"] and d["hand"]]
        for label, key in (("Load-weighted carrying walk after the storehouse", "carry_walk_after"), ("Mean distance to workplaces", "to_workplaces_mean"), ("Mean distance to homes", "to_homes_mean"), ("Distance to the stockpile", "to_stockpile"), ("Homes within reach (more is better)", "homes_near"), ("Carrying saved per day, tiles (more is better)", "haul_saved")):
            hand_v = [d["hand"][key] for _, d in rows]
            fam_v = [d["family"][key] for _, d in rows]
            diffs = [f - h for f, h in zip(fam_v, hand_v)]
            sign = -1 if key in ("homes_near", "haul_saved") else 1
            worse = sum(1 for x in diffs if sign * x > 1.0) if sign == 1 else sum(1 for x in diffs if -x > 1.0)
            print(f"| {label} | {spread(hand_v)} | {spread(fam_v)} | {spread(diffs)} | {worse} of {len(diffs)} |")
        print()
        worse_towns = [(k, d) for k, d in rows if d["family"]["carry_walk_after"] - d["hand"]["carry_walk_after"] > 1.0 or d["family"]["to_workplaces_mean"] - d["hand"]["to_workplaces_mean"] > 1.0 or d["family"]["to_homes_mean"] - d["hand"]["to_homes_mean"] > 1.0]
        for k, d in worse_towns:
            print(f"- worse by more than 1 tile on some walk: {k[0]} start {k[3]}: card says \"{d['family_note']}\"; family {d['family']['to_workplaces_mean']}/{d['family']['to_homes_mean']}/{d['family']['carry_walk_after']} against placed {d['hand']['to_workplaces_mean']}/{d['hand']['to_homes_mean']}/{d['hand']['carry_walk_after']} (workplaces/homes/carry)")
        print()
        print("Searching cost (ms, one siting): family " + spread([d["family_us"] / 1000 for _, d in dec], 1) + "; player-placed rule " + spread([d["hand_us"] / 1000 for _, d in dec], 1))
        print()

        # --- Build time and cost, both arms done
        both = [k for k in ks if state_of(on[k]) == "done" and state_of(off[k]) == "done"]
        print(f"Built in both arms: {len(both)} of {len(ks)} towns. Built only on: {sum(1 for k in ks if state_of(on[k]) == 'done' and state_of(off[k]) != 'done')}; only off: {sum(1 for k in ks if state_of(off[k]) == 'done' and state_of(on[k]) != 'done')}.\n")
        print("| Measure (towns built in both arms) | off | on | on - off | |")
        print("|---|---|---|---|---|")
        def col(arm, f):
            return [f(project_of(arm[k]), arm[k]["c2"]["decision"]) for k in both]
        def add(label, f, digits=1, lower=True):
            if both:
                print(paired_row(label, col(off, f), col(on, f), digits, lower))
        add("Days, commission to done", lambda p, d: p["done_day"] - d["day"])
        add("Days, project requested to done", lambda p, d: p["done_day"] - p["created_day"])
        add("Days supplying (waiting on materials)", lambda p, d: p["supplying_days"])
        add("Days with a crew at work", lambda p, d: p["building_days"])
        add("Days with no crew", lambda p, d: p["idle_days"])
        add("Builders (families)", lambda p, d: len(p["crew"]), 1, None)
        add("Build work required (family-days)", lambda p, d: p["work_required"], 1, None)
        add("Timber cost", lambda p, d: p["cost"].get("wood", 0), 1, None)
        if both:
            off_days = [p - 0 for p in col(off, lambda p, d: p["done_day"] - d["day"])]
            on_days = [p - 0 for p in col(on, lambda p, d: p["done_day"] - d["day"])]
            mo, mn = statistics.median(off_days), statistics.median(on_days)
            print(f"\nMedian days commission to done: off {mo}, on {mn} ({(mn - mo) / mo * 100 if mo else float('nan'):+.0f}%).")
        # waiting on a site
        waits = [(k, (on[k]["c2"]["commissions"] or [None])[0]) for k in ks if (on[k].get("c2") or {}).get("commissions")]
        siting = [r["sited_day"] - r["day"] for _, r in waits if r and r["sited_day"] >= 0]
        print(f"Days from commission to a family siting it: {spread(siting, 1)} ({len(siting)} sited of {len(waits)} commissions); still unsited at year end: {sum(1 for _, r in waits if r and r['state'] == 'waiting')}; open at year end (waiting or building): {sum(1 for _, r in waits if r and r['state'] in ('waiting', 'building'))}.\n")

        # --- Regard
        print("| Regard (towns built in both arms; trust is level plus progress) | off | on | on - off | |")
        print("|---|---|---|---|---|")
        if both:
            print(paired_row("Builders' trust change", col(off, lambda p, d: p["builders_trust_change"]), col(on, lambda p, d: p["builders_trust_change"]), 3, None))
            print(paired_row("Other families' trust change", col(off, lambda p, d: p["others_trust_change"]), col(on, lambda p, d: p["others_trust_change"]), 3, None))
            print(paired_row("Homes with a built_together memory at completion", col(off, lambda p, d: p["built_together_homes"]), col(on, lambda p, d: p["built_together_homes"]), 1, None))
            sit = [p.get("requester_trust_change") for p in col(on, lambda p, d: p) if "requester_trust_change" in p]
            standing = [p.get("requester_standing") for p in col(on, lambda p, d: p) if "requester_standing" in p]
            print(f"\nSiting family (on only): trust change {spread(sit, 3)}; standing at completion {spread(standing, 2)}.\n")
        # --- Town outcomes, paired over all towns
        print("| Town outcome, all towns of this player | off | on | on - off | |")
        print("|---|---|---|---|---|")
        def pair(label, f, digits=1, lower=None):
            print(paired_row(label, [f(off[k]) for k in ks], [f(on[k]) for k in ks], digits, lower))
        pair("People", lambda t: t["people"], 0, False)
        pair("Households", lambda t: t["households"], 0, False)
        pair("Hunger deaths", lambda t: t["deaths_hunger"], 0, True)
        pair("Households departed", lambda t: t["departed"], 0, True)
        pair("Short days (food shortage)", lambda t: t["short_days"], 0, True)
        pair("Food spoiled", lambda t: (t.get("c2") or {}).get("food_spoiled", 0), 0, True)
        pair("Mean trust", lambda t: t["trust"], 3, False)
        pair("Tick ms per day", lambda t: t["tick_ms_mean"], 2, True)
        print(f"\nTowns ok (success): off {sum(1 for k in ks if off[k].get('success'))} of {len(ks)}, on {sum(1 for k in ks if on[k].get('success'))} of {len(ks)}; failed (below founders): off {sum(1 for k in ks if off[k].get('failure'))}, on {sum(1 for k in ks if on[k].get('failure'))}.\n")

    # --- Outcomes year by year (a town that has died stays at 0, so the late years are floor-limited)
    for policy in policies:
        print(f"## Outcomes by year, player `{policy}` (all paired towns)\n")
        print("| Year | towns ok off / on | people off median | people on median | on - off median | better / worse / same (sign p) | hunger deaths on - off (median) | food spoiled on - off (median) | mean trust on - off (median) |")
        print("|---|---|---|---|---|---|---|---|---|")
        for y in range(1, args.year + 1):
            o, n = read(args.off, y), read(args.on, y)
            ks = [k for k in sorted(set(o) & set(n)) if k[2] == policy]
            if not ks:
                continue
            d = [n[k]["people"] - o[k]["people"] for k in ks]
            pos, neg, p = sign_test(d)
            med = lambda f: statistics.median([f(n[k]) - f(o[k]) for k in ks])
            print(f"| {y} | {sum(1 for k in ks if o[k].get('success'))} / {sum(1 for k in ks if n[k].get('success'))} of {len(ks)} | {statistics.median([o[k]['people'] for k in ks]):.0f} | {statistics.median([n[k]['people'] for k in ks]):.0f} | {statistics.median(d):.0f} | {pos} / {neg} / {len(d) - pos - neg} (p={p:.2f}) | {med(lambda t: t['deaths_hunger']):.0f} | {med(lambda t: (t.get('c2') or {}).get('food_spoiled', 0)):.0f} | {med(lambda t: t['trust']):.2f} |")
        print()

    # --- The led against unled gap
    if "wise" in policies and "led_wise" in policies:
        print("## The led against unled gap (led_wise - wise, people at the end)\n")
        print("| | off | on | on - off | |")
        print("|---|---|---|---|---|")
        for y in sorted({3, 5, args.year}):
            o, n = read(args.off, y), read(args.on, y)
            gaps_off, gaps_on = [], []
            for k in sorted(set(o) & set(n)):
                if k[2] != "wise":
                    continue
                kl = (k[0], k[1], "led_wise", k[3], k[4])
                if kl in o and kl in n:
                    gaps_off.append(o[kl]["people"] - o[k]["people"])
                    gaps_on.append(n[kl]["people"] - n[k]["people"])
            if gaps_off:
                print(paired_row(f"Year {y}: people gap, led_wise minus wise, per matched town", gaps_off, gaps_on, 1, False))
                print(f"| (mean gap, year {y}) | {statistics.mean(gaps_off):+.1f} | {statistics.mean(gaps_on):+.1f} | | n={len(gaps_off)} |")
        print()

    # --- Inert players: on against default off, no storehouse placed by either
    if args.base_none and args.new_none:
        b = read(args.base_none, args.year)
        n = read(args.new_none, args.year)
        ks = sorted(set(b) & set(n))
        same = 0
        for k in ks:
            keep = ("people", "households", "deaths_hunger", "departed", "short_days", "buildings", "stores", "flows", "trust", "success")
            if all(b[k].get(x) == n[k].get(x) for x in keep):
                same += 1
        print(f"## Inert check: players that never commission (default off against c2_commissions on)\n\n{same} of {len(ks)} towns identical in people, households, deaths, departures, short days, buildings, stores, flows, trust and success.\n")


if __name__ == "__main__":
    main()
