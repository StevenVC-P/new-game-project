"""Do different ways of playing make different towns? Lines 4 and 13 of docs/DEFINITION_OF_DONE.md.

  python scripts/dev/tell_towns_apart.py <since, e.g. 20261227-1300> [folder of runs]

Reads the [CAMP] RECORD lines of tests/sim/campaign.gd (what each town had become: tests/sim/town_portrait.gd) from every
run since then, and answers, each beside its mark:
  - whose town is it? Each town's view is guessed from the towns of the other worlds (mark: 5 in 10; guessing gets 1);
  - how far apart are towns that differ in one thing only: the view, the company, the land, or luck;
  - which views thrive on some land, and is any the best on all of them;
  - how much of their stories do ten different games share.
The guess uses only the town's people, stores and story, never what its leader set ("rules"): that is reported beside it.
"""
import glob, itertools, json, math, sys
from collections import Counter, defaultdict

GROUPS = {"size": 1.0, "work": 1.0, "values": 1.0, "events": 1.0}


def load(since, folder):
    rows = []
    for run in sorted(glob.glob(folder + "/*campaign*")):
        if run.replace("\\", "/").split("/")[-1][: len(since)] < since:
            continue
        for line in open(run + "/godot.log", encoding="utf8", errors="replace"):
            if line.startswith("[CAMP] RECORD "):
                rows.append(json.loads(line[14:]))
    return rows


def features(row, rules):
    """A town as numbers, by group: {group: {name: value}}."""
    town = row["town"]
    made = {"size": town["size"], "work": town["work"], "values": town["values"]}
    made["events"] = {kind: math.sqrt(n) for kind, n in Counter(e.split("@")[0] for e in town["events"]).items()}
    if rules:
        r = town["rules"]
        made["rules"] = {"release": r["release"], "compact": r["compact"]}
        made["rules"].update({x: 1.0 for x in r["wisdoms"] + ["law " + l for l in r["laws"]] + ["aim " + c for c in r["charter"]]})
    return made


def scale(rows, rules):
    """Each number against how much it varies over all towns, so that none counts for more by its unit."""
    seen = [features(r, rules) for r in rows]
    names = {(g, n) for f in seen for g in f for n in f[g]}
    out = [dict() for _ in rows]
    per_group = Counter(g for g, _ in names)
    for g, n in names:
        column = [f[g].get(n, 0.0) for f in seen]
        mean = sum(column) / len(column)
        spread = math.sqrt(sum((x - mean) ** 2 for x in column) / len(column))
        if spread > 1e-6:
            for o, x in zip(out, column):
                o[(g, n)] = (x - mean) / spread / math.sqrt(per_group[g])
    return out


def apart(a, b):
    return math.sqrt(sum((a[k] - b[k]) ** 2 for k in a))


def guess(rows, points):
    """Each town against the middle of every view's towns in the other worlds; what varies much within a view counts less."""
    right, near, confused = 0, 0, Counter()
    for i, row in enumerate(rows):
        others = [j for j, r in enumerate(rows) if r["seed"] != row["seed"]]
        by_view = defaultdict(list)
        for j in others:
            by_view[rows[j]["view"]].append(points[j])
        middle = {v: {k: sum(p[k] for p in ps) / len(ps) for k in ps[0]} for v, ps in by_view.items()}
        within = {k: sum((p[k] - middle[v][k]) ** 2 for v, ps in by_view.items() for p in ps) / len(others) for k in points[i]}
        floor = sum(within.values()) / len(within) + 1e-6
        order = sorted(middle, key=lambda v: sum((points[i][k] - middle[v][k]) ** 2 / (within[k] + floor) for k in points[i]))
        right += order[0] == row["view"]
        near += row["view"] in order[:3]
        if order[0] != row["view"]:
            confused[tuple(sorted((row["view"], order[0])))] += 1
    return right, near, confused


def middle(values):
    values = sorted(values)
    return values[len(values) // 2] if values else float("nan")


def verdict(ok):
    return "MET" if ok else "NOT MET"


def main():
    rows = load(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else "test-logs/run")
    plain = [r for r in rows if r["luck"] == 0 and r["chosen"] < 0 and r["view"] != "alone"]
    alone = {r["seed"]: r for r in rows if r["view"] == "alone"}
    views = sorted({r["view"] for r in plain})
    print(f"{len(rows)} games: {len(plain)} for {len(views)} views on {len({r['seed'] for r in plain})} worlds\n")

    for rules in (False, True):
        right, near, confused = guess(plain, scale(plain, rules))
        said = "with its leader's own rules shown" if rules else "by its people, stores and story"
        print(f"Whose town, {said}: {right} of {len(plain)} right, {near} among the first three guessed" + ("" if rules else f"  (mark: half) {verdict(right * 2 >= len(plain))}"))
        print("   most often taken for each other:", ", ".join(f"{a}/{b} {n}" for (a, b), n in confused.most_common(5)))

    points = scale(rows, False)
    at = {(r["seed"], r["view"], r["luck"], r["chosen"]): p for r, p in zip(rows, points)}
    company = {(r["seed"], r["view"], r["luck"], r["chosen"]): r["company"] for r in rows}
    pairs = defaultdict(list)
    for (one, p), (two, q) in itertools.combinations(at.items(), 2):
        if "alone" in (one[1], two[1]):
            continue
        same = [one[i] == two[i] for i in range(4)]
        name = {(True, False, True, True): "view", (False, True, True, True): "land and company", (True, True, False, True): "luck", (True, True, True, False): "company"}.get(tuple(same))
        if name and not (name == "company" and company[one] == company[two]):
            pairs[name].append(apart(p, q))
    print("\nHow far apart two towns are that differ only in:")
    for name, values in pairs.items():
        print(f"   {name:18} {middle(values):.2f}  ({len(values)} pairs)")
    if pairs["luck"] and pairs["view"]:
        print(f"   line 4, two views at least twice as far as luck: {verdict(middle(pairs['view']) >= 2 * middle(pairs['luck']))}")
    if pairs["land and company"] and pairs["view"]:
        print(f"   line 13, the view at least as far as the land: {verdict(middle(pairs['view']) >= middle(pairs['land and company']))}")

    print("\nWhere each view thrives (alive, hunger under 3%, a quarter more people than the same town left alone, and life there not harsh):")
    best, thriving = Counter(), 0
    for seed in {r["seed"] for r in plain}:
        best[max((r for r in plain if r["seed"] == seed), key=lambda r: r["people"])["view"]] += 1
    for view in views:
        mine = [r for r in plain if r["view"] == view]
        good = [r for r in mine if r["town"]["alive"] and r["hungry"] < 3.0 and not r["town"].get("harsh", False) and r["people"] >= 1.25 * alone.get(r["seed"], {"people": 0})["people"]]
        thriving += bool(good)
        print(f"   {view:15} thrives in {len(good):2} of {len(mine)}, dead {sum(not r['town']['alive'] for r in mine)}, people {middle([r['people'] for r in mine])}, hunger {middle([r['hungry'] for r in mine])}%, the biggest in {best[view]}")
    print(f"   {thriving} of {len(views)} thrive somewhere (mark: 7) {verdict(thriving >= 7)}; none is the biggest everywhere {verdict(max(best.values()) < len({r['seed'] for r in plain}))}")

    seeds = sorted({r["seed"] for r in plain})

    def share(name):
        shared = []
        for turn in range(len(views)):
            games = [next((r for r in plain if r["seed"] == s and r["view"] == views[(i + turn) % len(views)]), None) for i, s in enumerate(seeds)]
            kinds = [Counter(name(e) for e in g["town"]["events"]) for g in games if g]
            for a, b in itertools.combinations(kinds, 2):
                whole = sum((a | b).values())
                shared.append(sum((a & b).values()) / whole if whole else 1.0)
        return sum(shared) / max(1, len(shared))

    whole = share(lambda e: e.split("@")[0])
    print(f"\nTwo games with nothing in common share {100 * whole:.0f}% of their main events (mark: a third at most) {verdict(whole <= 1 / 3)}")
    print(f"   {100 * share(lambda e: e.split('@')[0].split(':')[0]):.0f}% if every hall is one kind of event, every law, every weather")
    told = Counter(e.split("@")[0] for r in plain for e in set(r["town"]["events"]))
    print("   told in most games:", ", ".join(f"{e} {sum(any(x.split('@')[0] == e for x in r['town']['events']) for r in plain)}" for e, _ in told.most_common(14)))


main()
