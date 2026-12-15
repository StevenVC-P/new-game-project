"""WOOD3 measure digest. Usage: python digest.py <test-logs/wood3 dir>  -> markdown on stdout.
Arms W3_off / W3_on, boom (a4), 12 towns. Readings come from the harness's [GROW] WOOD samples
(hearth need/got a month, calibration of the month's covers, plans that were real choices, the store in
days and wood's price) and the [GROW] YEAR / SEASON lines."""
import json, re, sys, os, statistics
from math import comb
D = sys.argv[1]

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
        d = json.loads(m.group(2)); k = m.group(1)
        if k == "YEAR": r["year"][int(d["year"])] = d
        elif k == "SEASON": r["seasons"].append(d)
        elif k == "WOOD": r["wood"] = d
        elif k == "END": r["end"] = d
    return r

SITES = [(e, k) for e in ("balanced", "forested", "fertile_valley") for k in range(4)]
data = {"off": {}, "on": {}}
missing = []
for arm in ("off", "on"):
    for e, k in SITES:
        n = "W3_%s_a4_%s_s%d" % (arm, e, k)
        # The runner marks a run FAILED when Godot's stderr holds a parse error of the stale global class cache
        # (ToolOutlook in open1_trace.gd, exit 0, harmless); a run counts when it reached its LIMIT/END line.
        lg = os.path.join(D, n + ".log")
        if not os.path.exists(lg) or "[GROW] LIMIT" not in open(lg, encoding="utf-8", errors="replace").read():
            missing.append(n); continue
        data[arm]["%s_s%d" % (e, k)] = load(n)
towns = sorted(set(data["off"]) & set(data["on"]))
med = lambda v: statistics.median(v) if v else 0

def winter_short(r):
    need = got = fd = 0.0
    for s in (r["wood"] or {"samples": []})["samples"]:
        if s["covers_month"] >= 9 and s["covers_day"] > 400:
            h = s["hearth"]; need += h["need"]; got += h["got"]; fd += h["fd"]
    return (max(0.0, need - got) / fd if fd else None), need, got, fd

def winter_cold(r):
    c = f = 0
    for s in r["seasons"]:
        if s["season"] == 3 and s["day"] > 400:
            c += s["cold_family_days"]; f += s["households"] * 90
    return (c / f if f else None)

def people(r, y): return r["year"][y]["people"] if y in r["year"] else 0

def paired(vals_off, vals_on):
    b = w = t = 0; diffs = []
    for a, c in zip(vals_off, vals_on):
        if a is None or c is None: continue
        diffs.append(c - a)
        if c > a + 1e-12: b += 1
        elif c < a - 1e-12: w += 1
        else: t += 1
    return b, w, t, med(diffs), sign_p(b, w)

out = []; P = out.append
P("# WOOD3 digest (boom, 12 towns per arm)\n")
P("Missing or failed runs: %s\n" % (missing or "none"))

# Target 1
P("## Target 1: hearth wood shortfall per family-day, winters 2-6 (need - burned; ON lower?)\n")
P("| town | off | on | off cold/fd | on cold/fd |\n|---|---|---|---|---|")
so, sn, co, cn = [], [], [], []
for t in towns:
    a, an, ag, af = winter_short(data["off"][t]); c, cn_, cg, cf = winter_short(data["on"][t])
    so.append(a); sn.append(c); co.append(winter_cold(data["off"][t])); cn.append(winter_cold(data["on"][t]))
    f = lambda x: "-" if x is None else "%.4f" % x
    P("| %s | %s | %s | %s | %s |" % (t, f(a), f(c), f(co[-1]), f(cn[-1])))
b, w, t_, m, p = paired(so, sn)
P("\nShortfall per family-day: on higher %d / lower %d / tied %d, median paired change %.4f, sign test p=%.3f (n=%d with both arms in winters 2-6)" % (b, w, t_, m, p, b + w + t_))
vo = [x for x in so if x is not None]; vn = [x for x in sn if x is not None]
P("Median off %.4f, on %.4f" % (med(vo), med(vn)))
b, w, t_, m, p = paired(co, cn)
P("Reference, cold family-days per family-day winters 2-6: on higher %d / lower %d / tied %d, median paired %.4f, p=%.3f; median off %.3f on %.3f" % (b, w, t_, m, p, med([x for x in co if x is not None]), med([x for x in cn if x is not None])))

# Target 2
P("\n## Target 2: reckoned cover against wood received, months 6-11 (ON)\n")
P("Promised = the family's cover / its horizon in months (a month's share of the cover); received = what its hearth burned (own and store) that month; gap families with a plan in place. Months are months of the year, 0-based (6 = July .. 11 = December).\n")
P("| town | promised | received | ratio |\n|---|---|---|---|")
tp = tr = 0.0; ratios = []; bymonth = {}
for t in towns:
    pr = rc = 0.0
    for s in data["on"][t]["wood"]["samples"]:
        c = s["choice"]
        if 6 <= s["covers_month"] <= 11 and c["cal_n"] > 0:
            pr += c["cal_promised"]; rc += c["cal_received"]
            a = bymonth.setdefault(s["covers_month"], [0.0, 0.0]); a[0] += c["cal_promised"]; a[1] += c["cal_received"]
    tp += pr; tr += rc
    ratio = pr / rc if rc > 0 else None
    if ratio is not None: ratios.append(ratio)
    P("| %s | %.0f | %.0f | %s |" % (t, pr, rc, "-" if ratio is None else "%.2f" % ratio))
P("\nPooled: promised %.0f, received %.0f, ratio %.2f (within 20%% = 0.80-1.20). Towns within 20%%: %d of %d with data; median town ratio %.2f" % (tp, tr, tp / tr if tr else 0, sum(1 for x in ratios if 0.8 <= x <= 1.2), len(ratios), med(ratios)))
P("By month (pooled over towns): " + ", ".join("%d: %.0f vs %.0f (%.2f)" % (m, v[0], v[1], v[0] / v[1] if v[1] else 0) for m, v in sorted(bymonth.items())))

# Target 3
P("\n## Target 3: plans that were real choices (ON)\n")
g = mo = rl = dr = mk = bu = 0
for t in towns:
    for s in data["on"][t]["wood"]["samples"]:
        c = s["choice"]; g += c["gap_fm"]; mo += c["multi_open"]; rl += c["real"]; dr += c["draw"]; mk += c["make"]; bu += c["buy"]
P("Family-months with a gap: %d. More than one way open: %d (%.1f%%). More than one open and plan not draw: %d (%.1f%% of gap family-months). Plans: draw %d, make %d, buy %d." % (g, mo, 100.0 * mo / max(1, g), rl, 100.0 * rl / max(1, g), dr, mk, bu))

# Target 4
P("\n## Target 4: safety (people at year 6, towns lost)\n")
P("| town | off y6 | on y6 | off y2 | on y2 |\n|---|---|---|---|---|")
p6o, p6n = [], []
for t in towns:
    o, n = data["off"][t], data["on"][t]
    p6o.append(people(o, 6)); p6n.append(people(n, 6))
    P("| %s | %d | %d | %d | %d |" % (t, people(o, 6), people(n, 6), people(o, 2), people(n, 2)))
b, w, t_, m, p = paired(p6o, p6n)
P("\nPeople y6 sum %d -> %d (ratio %.2f); median paired %.1f, on higher %d / lower %d / tied %d, p=%.3f. Towns lost (0 people at year 6): off %d, on %d. Towns more than 5%% lower with on: %s" % (
    sum(p6o), sum(p6n), sum(p6n) / max(1, sum(p6o)), m, b, w, t_, p, sum(1 for x in p6o if x == 0), sum(1 for x in p6n if x == 0),
    [(t, a, c) for t, a, c in zip(towns, p6o, p6n) if c < a * 0.95]))

# Price
P("\n## Reading: wood's price when the store holds under 10 days of the hearths' need\n")
for arm in ("off", "on"):
    pr = []; allp = []; base = None
    for t in towns:
        for s in data[arm][t]["wood"]["samples"]:
            base = s["base_price"]; allp.append(s["price"])
            if s["daily_need"] > 0 and 0 <= s["store_days"] < 10:
                pr.append(s["price"])
    P("- %s: %d town-months with the store under 10 days (of %d); price median %.3f, mean %.3f, max %.3f, share above base %.0f%% (base %.2f); all months: median %.3f, max %.3f" % (
        arm, len(pr), len(allp), med(pr), statistics.mean(pr) if pr else 0, max(pr) if pr else 0, 100.0 * sum(1 for x in pr if x > (base or 0) + 1e-9) / max(1, len(pr)), base or 0, med(allp), max(allp) if allp else 0))
print("\n".join(out))
