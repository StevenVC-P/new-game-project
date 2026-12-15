"""WOOD2M digest. Usage: python digest.py <test-logs/woodm dir>  -> markdown on stdout."""
import json, re, sys, os, statistics
from math import comb
D = sys.argv[1]
NEVER = 99999

def sign_p(b, w):
    n = b + w
    if n == 0: return 1.0
    k = min(b, w)
    return min(1.0, 2 * sum(comb(n, i) for i in range(k + 1)) / 2 ** n)

def load(name):
    r = {"year": {}, "seasons": [], "wood": None, "end": None}
    for l in open(os.path.join(D, name + ".log"), encoding="utf-8", errors="replace"):
        m = re.match(r"\[GROW\] (\w+) (\{.*\})", l)
        if not m: continue
        d = json.loads(m.group(2))
        k = m.group(1)
        if k == "YEAR": r["year"][int(d["year"])] = d
        elif k == "SEASON": r["seasons"].append(d)
        elif k == "WOOD": r["wood"] = d
        elif k == "END": r["end"] = d
    return r

def measures(r):
    m = {}
    for y in (2, 4, 6):
        m["people_y%d" % y] = r["year"][y]["people"] if y in r["year"] else 0
    m["cold_fd"] = sum(s.get("cold_family_days", 0) for s in r["seasons"])
    w = [s for s in r["seasons"] if s["season"] == 3]
    m["tools_winter"] = sum(s.get("tools_made", 0) for s in w)
    m["food_winter_end"] = statistics.mean([s["stores"]["food"] for s in w]) if w else 0
    wd = r["wood"]
    sm = wd["samples"] if wd else []
    fc = wd["first_cold_day"] if wd else -1
    m["first_cold_day"] = fc if fc >= 0 else NEVER
    if sm:
        m["price_max"] = max(s["price"] for s in sm)
        m["months_gt2x"] = sum(1 for s in sm if s["price"] > 2 * s["base_price"])
        m["wood_traded"] = sm[-1]["wood_traded"]
        m["wood_made"] = sm[-1]["wood_made"]
        aut = [s for s in sm if 6 <= s["month"] <= 8]
        m["gather_aut"] = sum(s["gathering"] for s in aut)
        y1 = [s for s in sm if s["day"] == 269]
        m["cutters_y1"] = y1[0]["woodcutters"] if y1 else 0
        m["buy_plans"] = sum(s["buy_plans"] for s in sm)
        m["buy_short"] = sum(s["buy_short"] for s in sm)
        m["buy_broke"] = sum(s["buy_broke"] for s in sm)
        for k in ("make", "buy", "draw", "have"):
            m["aut_" + k] = sum(s["plans"][k] for s in aut)
    return m

def med(v): return statistics.median(v) if v else 0

def paired(arms, base, new, key, lower_better=False):
    b = w = t = 0; diffs = []
    for town in towns(arms[base]):
        x, y = arms[base][town][key], arms[new][town][key]
        diffs.append(y - x)
        if y > x: b += 1
        elif y < x: w += 1
        else: t += 1
    return "%g" % med(diffs), "%d/%d/%d" % (b, w, t), "%.3f" % sign_p(b, w), (b, w, t), diffs

def towns(d): return sorted(d.keys())

SITES = [(e, k) for e in ("balanced", "forested", "fertile_valley") for k in range(4)]
out = []
P = out.append
comps = [("A boom", 4, "A_off", "A_on"), ("A natural", 0, "A_off", "A_on"), ("B boom", 4, "B_off", "B_on")]
KEYS = [("people_y2", "people y2"), ("people_y4", "people y4"), ("people_y6", "people y6"), ("cold_fd", "cold family-days (6y)"),
        ("first_cold_day", "first cold day (99999 = never)"), ("food_winter_end", "food at winter's end (mean of years)"),
        ("tools_winter", "winter tools made"), ("price_max", "wood price max"), ("months_gt2x", "months price > 2x base"),
        ("wood_traded", "wood traded"), ("wood_made", "wood made (cut), cumulative"), ("gather_aut", "gatherer family-months, autumn"),
        ("cutters_y1", "woodcutter families, day 269 of year 1")]
data = {}
bad = []
for arm, arr in (("A_off", 4), ("A_on", 4), ("B_off", 4), ("B_on", 4), ("A_off", 0), ("A_on", 0)):
    for e, k in SITES:
        name = "%s_a%d_%s_s%d" % (arm, arr, e, k)
        if not os.path.exists(os.path.join(D, name + ".log.done")): bad.append(name); continue
        r = load(name); data.setdefault((arm, arr), {})["%s_s%d" % (e, k)] = (measures(r), r)
P("Runs missing or failed: %s" % (bad or "none"))
raw = {}
for (arm, arr), v in data.items(): raw[(arm, arr)] = {t: x[0] for t, x in v.items()}
for label, arr, base, new in comps:
    arms = {base: raw[(base, arr)], new: raw[(new, arr)]}
    P("\n## %s: %s vs %s (b/w/t = new higher / lower / tied)\n" % (label, base, new))
    P("| measure | base median | new median | median paired change | b/w/t | p |\n|---|---|---|---|---|---|")
    for key, nm in KEYS:
        if key not in raw[(base, arr)]["balanced_s0"] and key not in raw[(new, arr)]["balanced_s0"]: continue
        a = [arms[base][t].get(key, 0) for t in towns(arms[base])]; c = [arms[new][t].get(key, 0) for t in towns(arms[new])]
        for t in towns(arms[base]):
            arms[base][t].setdefault(key, 0); arms[new][t].setdefault(key, 0)
        d, bwt, p, _, _ = paired(arms, base, new, key)
        P("| %s | %g | %g | %s | %s | %s |" % (nm, med(a), med(c), d, bwt, p))
    s0 = sum(arms[base][t]["people_y6"] for t in arms[base]); s1 = sum(arms[new][t]["people_y6"] for t in arms[new])
    rat = [arms[new][t]["people_y6"] / arms[base][t]["people_y6"] for t in arms[base] if arms[base][t]["people_y6"] > 0]
    P("\nPeople y6 sum %d -> %d (ratio %.3f); median per-town ratio (towns with base>0) %.3f; towns below 0.95: %s" % (
        s0, s1, s1 / max(1, s0), med(rat), [(t, arms[base][t]["people_y6"], arms[new][t]["people_y6"]) for t in arms[base] if arms[base][t]["people_y6"] > 0 and arms[new][t]["people_y6"] / arms[base][t]["people_y6"] < 0.95]))
    fb = [arms[base][t]["first_cold_day"] for t in arms[base]]; fn = [arms[new][t]["first_cold_day"] for t in arms[new]]
    later = sum(1 for t in arms[base] if arms[new][t]["first_cold_day"] > arms[base][t]["first_cold_day"])
    tie_never = sum(1 for t in arms[base] if arms[new][t]["first_cold_day"] == arms[base][t]["first_cold_day"] == NEVER)
    earlier = sum(1 for t in arms[base] if arms[new][t]["first_cold_day"] < arms[base][t]["first_cold_day"])
    P("First cold month later or never: later %d, both never %d, earlier %d, same day %d (of 12). Towns with a cold day: %d -> %d" % (
        later, tie_never, earlier, 12 - later - tie_never - earlier, sum(1 for x in fb if x < NEVER), sum(1 for x in fn if x < NEVER)))
    if new.endswith("_on"):
        tot = {k: sum(arms[new][t].get("aut_" + k, 0) for t in arms[new]) for k in ("make", "buy", "draw", "have")}
        bp = sum(arms[new][t].get("buy_plans", 0) for t in arms[new]); bs = sum(arms[new][t].get("buy_short", 0) for t in arms[new]); bb = sum(arms[new][t].get("buy_broke", 0) for t in arms[new])
        P("Autumn family-months by plan (on arm, summed): %s. Buy plans (all months) %d; could not pay the whole gap %d (%.0f%%); had no food to spare %d (%.0f%%)" % (tot, bp, bs, 100 * bs / max(1, bp), bb, 100 * bb / max(1, bp)))
# culture
for (arm, arr), v in sorted(data.items()):
    if not arm.endswith("_on"): continue
    cult = {}
    for t, (m, r) in v.items():
        for key, row in (r["wood"]["culture"] if r["wood"] else {}).items():
            c = cult.setdefault(key, {"make": 0, "buy": 0, "draw": 0})
            for k in c: c[k] += row[k]
    P("\n## Culture check: %s arrivals=%d (autumn family-months with a gap, pooled over towns; not independent)\n" % (arm, arr))
    P("| split | make | buy | draw | share make | share draw |\n|---|---|---|---|---|---|")
    for key in sorted(cult):
        c = cult[key]; n = max(1, sum(c.values()))
        P("| %s | %d | %d | %d | %.3f | %.3f |" % (key, c["make"], c["buy"], c["draw"], c["make"] / n, c["draw"] / n))
# per-town table
P("\n## Per town (people y6, cold family-days, first cold day)\n")
P("| town | arrivals | off y6 | on y6 | off cold-fd | on cold-fd | off 1st cold | on 1st cold |\n|---|---|---|---|---|---|---|---|")
for arr in (4, 0):
    for t in sorted(raw[("A_off", arr)]):
        a, b = raw[("A_off", arr)][t], raw[("A_on", arr)][t]
        P("| %s | %d | %d | %d | %d | %d | %s | %s |" % (t, arr, a["people_y6"], b["people_y6"], a["cold_fd"], b["cold_fd"], "never" if a["first_cold_day"] == NEVER else a["first_cold_day"], "never" if b["first_cold_day"] == NEVER else b["first_cold_day"]))
print("\n".join(out))
