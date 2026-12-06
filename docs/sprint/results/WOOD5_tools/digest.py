"""WOOD5 digest (adapted from WOOD4M's). Usage: python digest.py <wood4m dir> <wood5 dir> <base> <test> -> markdown on stdout.
Arms by name: base = W4_off in the wood4m dir; A = W4_on in the wood4m dir; B = W5_B and C = W5_C in the wood5 dir.
Inside, the comparison's first arm is called "off" and the second "on". Boom (a4) only, 12 towns.
Readings come from the harness's [GROW] WOOD samples (incl. "work" and "reach" rows) and YEAR / SEASON / END lines."""
import json, re, sys, os, statistics
from math import comb
D4, D5, ARM_OFF, ARM_ON = sys.argv[1:5]
D = D4
SPEC = {"base": (D4, "W4_off"), "A": (D4, "W4_on"), "B": (D5, "W5_B"), "C": (D5, "W5_C")}

def sign_p(b, w):
    n = b + w
    if n == 0: return 1.0
    k = min(b, w)
    return min(1.0, 2 * sum(comb(n, i) for i in range(k + 1)) / 2 ** n)

def load(path):
    r = {"year": {}, "seasons": [], "wood": None, "end": None, "limit": False}
    for l in open(path, encoding="utf-8", errors="replace"):
        m = re.match(r"\[GROW\] (\w+) (\{.*\})", l)
        if not m: continue
        d = json.loads(m.group(2)); k = m.group(1)
        if k == "YEAR": r["year"][int(d["year"])] = d
        elif k == "SEASON": r["seasons"].append(d)
        elif k == "WOOD": r["wood"] = d
        elif k == "END": r["end"] = d
        elif k == "LIMIT": r["limit"] = True
    return r

SITES = [(e, k) for e in ("balanced", "forested", "fertile_valley") for k in range(4)]
med = lambda v: statistics.median(v) if v else 0
mean = lambda v: statistics.mean(v) if v else 0
out = []; P = out.append

def errs(name, d):
    p = os.path.join(d, name + ".log.err")
    if not os.path.exists(p): return None
    t = open(p, encoding="utf-8", errors="replace").read()
    return [x for x in t.splitlines() if re.search(r"SCRIPT ERROR|Parse Error|Invalid|Failed to load|Cannot call|Nonexistent|Trying to|ERROR:", x)]

def paired(a, c, rel=False):
    b = w = t = 0; diffs = []
    for x, y in zip(a, c):
        if x is None or y is None: continue
        if rel:
            if x == 0: continue
            d = (y - x) / abs(x)
        else:
            d = y - x
        diffs.append(d)
        if y > x + 1e-12: b += 1
        elif y < x - 1e-12: w += 1
        else: t += 1
    return b, w, t, med(diffs), sign_p(b, w)

def winter_short(r):
    need = got = fd = 0.0
    for s in (r["wood"] or {"samples": []})["samples"]:
        if s["covers_month"] >= 9 and s["covers_day"] > 400:
            h = s["hearth"]; need += h["need"]; got += h["got"]; fd += h["fd"]
    return (max(0.0, need - got) / fd if fd else None)

def winter_cold(r):
    c = f = 0
    for s in r["seasons"]:
        if s["season"] == 3 and s["day"] > 400:
            c += s["cold_family_days"]; f += s["households"] * 90
    return (c / f if f else None)

def winter_food(r):
    # stores.food at winter's end (season 3), winters 2-6 (day > 400), per person
    v = []
    for s in r["seasons"]:
        if s["season"] == 3 and s["day"] > 400 and s["people"] > 0:
            v.append(s["stores"]["food"] / s["people"])
    return mean(v) if v else None

def people(r, y):
    return r["year"][y]["people"] if y in r["year"] else 0

def hunger_rate(r):
    deaths = py = 0
    for y, d in r["year"].items():
        deaths += int(d["deaths"]["by_cause"].get("hunger", {}).get("people", 0)); py += d["people"]
    return 100.0 * deaths / py if py else None

def intake(r):
    return sum(s["work"]["intake_day"] * 30 for s in (r["wood"] or {"samples": []})["samples"] if "work" in s)

def samples(r):
    return (r["wood"] or {"samples": []})["samples"]

def load_all(arr):
    data = {"off": {}, "on": {}}; missing = []; errors = {}
    for arm, key in (("off", ARM_OFF), ("on", ARM_ON)):
        d, pre = SPEC[key]
        for e, k in SITES:
            n = "%s_a%d_%s_s%d" % (pre, arr, e, k)
            p = os.path.join(d, n + ".log")
            if not os.path.exists(p):
                missing.append(n); continue
            txt = open(p, encoding="utf-8", errors="replace").read()
            if "[GROW] END" not in txt and "[GROW] LIMIT" not in txt:
                missing.append(n + " (no END/LIMIT)"); continue
            er = errs(n, d)
            if er: errors[n] = er[:3]
            data[arm]["%s_s%d" % (e, k)] = load(p)
    return data, missing, errors

P("# WOOD5 digest: %s (off column) vs %s (on column)\n" % (ARM_OFF, ARM_ON))
for arr, label in ((4, "BOOM (arrivals=4)"),):
    data, missing, errors = load_all(arr)
    towns = sorted(set(data["off"]) & set(data["on"]))
    if not towns: continue
    P("\n# %s: %d towns paired\n" % (label, len(towns)))
    P("Missing/failed runs: %s" % (missing or "none"))
    P("Runs with error lines in .err: %s\n" % (errors or "none"))
    # T1
    P("## 1. Hearth shortfall per family-day, winters 2-6\n")
    P("| town | off | on | rel | off cold/fd | on cold/fd |\n|---|---|---|---|---|---|")
    so, sn, co, cn = [], [], [], []
    for t in towns:
        a = winter_short(data["off"][t]); c = winter_short(data["on"][t])
        so.append(a); sn.append(c); co.append(winter_cold(data["off"][t])); cn.append(winter_cold(data["on"][t]))
        f = lambda x: "-" if x is None else "%.4f" % x
        rel = "-" if (a in (None, 0) or c is None) else "%+.0f%%" % (100 * (c - a) / a)
        P("| %s | %s | %s | %s | %s | %s |" % (t, f(a), f(c), rel, f(co[-1]), f(cn[-1])))
    b, w, t_, m, p = paired(so, sn)
    mr = paired(so, sn, True)
    P("\nShortfall: on higher %d / lower %d / tied %d; median paired change %.4f; median relative change %+.1f%%; sign p=%.3f (n=%d). Median off %.4f on %.4f (ratio of medians %+.1f%%)" % (
        b, w, t_, m, 100 * mr[3], p, b + w + t_, med([x for x in so if x is not None]), med([x for x in sn if x is not None]),
        100 * (med([x for x in sn if x is not None]) / max(1e-9, med([x for x in so if x is not None])) - 1)))
    b, w, t_, m, p = paired(co, cn)
    P("Cold family-days per family-day winters 2-6: on higher %d / lower %d / tied %d; median paired %.4f; p=%.3f; median off %.3f on %.3f" % (b, w, t_, m, p, med([x for x in co if x is not None]), med([x for x in cn if x is not None])))
    # T2
    P("\n## 2. Price against a short store (store under 10 days of need)\n")
    P("| town | arm | months | above base | share | mean gap to base |\n|---|---|---|---|---|---|")
    towns_ok = {"off": 0, "on": 0}; with_data = {"off": 0, "on": 0}
    allgap = {"off": [], "on": []}
    for arm in ("off", "on"):
        for t in towns:
            n = ab = 0; gaps = []
            for s in samples(data[arm][t]):
                if s["daily_need"] > 0 and 0 <= s["store_days"] < 10:
                    n += 1; g = s["price"] - s["base_price"]; gaps.append(g); allgap[arm].append(g)
                    ab += 1 if g > 1e-9 else 0
            if n:
                with_data[arm] += 1
                towns_ok[arm] += 1 if ab / n >= 0.5 else 0
            P("| %s | %s | %d | %d | %s | %s |" % (t, arm, n, ab, "-" if not n else "%.0f%%" % (100.0 * ab / n), "-" if not n else "%+.3f" % mean(gaps)))
    for arm in ("off", "on"):
        P("\n%s: towns with a short-store month %d; above base in at least half of those months in %d towns; pooled mean gap %+.3f (median %+.3f, n=%d months)" % (arm, with_data[arm], towns_ok[arm], mean(allgap[arm]), med(allgap[arm]), len(allgap[arm])))
    # price with and without work demand (on arm)
    P("\nPrice reading, on arm, all town-months with wood on offer and wanted (real price / market-day-demand price recomputed with work wants / paying-only):")
    pa = []; pp = []; pr = []; ps = []
    for t in towns:
        for s in samples(data["on"][t]):
            w_ = s.get("work")
            if w_ and w_["price_all"] > 0:
                pr.append(s["price"]); pa.append(w_["price_all"]); pp.append(w_["price_pay"]); ps.append(1 if w_["work_demand"] > 0 else 0)
    if pr:
        wk = [i for i in range(len(pr)) if ps[i]]
        P("- months %d; months with work demand %d. All months: median price %.3f, recomputed-with-work %.3f, paying-only %.3f." % (len(pr), len(wk), med(pr), med(pa), med(pp)))
        if wk:
            P("- Months with work demand: median price %.3f, with-work %.3f, paying-only %.3f; with-work above paying-only in %d of %d." % (med([pr[i] for i in wk]), med([pa[i] for i in wk]), med([pp[i] for i in wk]), sum(1 for i in wk if pa[i] > pp[i] + 1e-9), len(wk)))
        short_m = []
        for t in towns:
            for s in samples(data["on"][t]):
                w_ = s.get("work")
                if w_ and w_["price_all"] > 0 and s["daily_need"] > 0 and 0 <= s["store_days"] < 10:
                    short_m.append((s["base_price"], w_["price_all"], w_["price_pay"]))
        if short_m:
            P("- Short-store months (n=%d): with-work above base in %.0f%%, paying-only above base in %.0f%%." % (len(short_m), 100.0 * sum(1 for b_, a_, p_ in short_m if a_ > b_) / len(short_m), 100.0 * sum(1 for b_, a_, p_ in short_m if p_ > b_) / len(short_m)))
    # T3
    P("\n## 3. Plans that were real choices\n")
    for arm in ("off", "on"):
        g = mo = rl = 0; mp = {"make": 0, "buy": 0, "work": 0, "draw": 0}; plans = {"make": 0, "buy": 0, "work": 0, "draw": 0}; ko = {"make": 0, "buy": 0, "work": 0, "draw": 0}
        wo = wno = 0
        for t in towns:
            for s in samples(data[arm][t]):
                c = s["choice"]; g += c["gap_fm"]; mo += c["multi_open"]; rl += c["real"]
                for k in plans: plans[k] += c.get(k, 0)
                for k in mp: mp[k] += c.get("multi_plans", {}).get(k, 0)
                for k in ko: ko[k] += c.get("kinds_open", {}).get(k, 0)
                wo += c.get("work_open", 0); wno += c.get("work_open_not_planned", 0)
        if g:
            P("- %s: gap family-months %d; two or more ways open %d (%.1f%%); of those not draw %d (%.1f%%); of all gap months, not-draw-and-multi %.1f%%." % (arm, g, mo, 100.0 * mo / g, rl, 100.0 * rl / max(1, mo), 100.0 * rl / g))
            P("  plans (all gap months): %s; plans among the multi-open months: %s (largest single way %.0f%%); ways open (family-months): %s" % (plans, mp, 100.0 * max(mp.values()) / max(1, mo), ko))
            if arm == "on":
                P("  work open in the reckoning %d (%.1f%% of gap months); open but not planned as work %d" % (wo, 100.0 * wo / g, wno))
    # per town target-3 count
    # T4 calibration
    P("\n## 4. Calibration, months 6-11 (on and off)\n")
    for arm in ("off", "on"):
        pr_ = rc = 0.0
        for t in towns:
            for s in samples(data[arm][t]):
                c = s["choice"]
                if 6 <= s["covers_month"] <= 11 and c["cal_n"] > 0:
                    pr_ += c["cal_promised"]; rc += c["cal_received"]
        P("- %s: promised %.0f received %.0f ratio %.2f" % (arm, pr_, rc, pr_ / rc if rc else 0))
    # T5
    P("\n## 5. Safety\n")
    P("| town | food/person off | on | hunger/100py off | on | people y6 off | on | intake off | on |\n|---|---|---|---|---|---|---|---|---|")
    fo, fn, ho, hn, p6o, p6n, io, inn = [], [], [], [], [], [], [], []
    for t in towns:
        o, n = data["off"][t], data["on"][t]
        fo.append(winter_food(o)); fn.append(winter_food(n)); ho.append(hunger_rate(o)); hn.append(hunger_rate(n))
        p6o.append(people(o, 6)); p6n.append(people(n, 6)); io.append(intake(o)); inn.append(intake(n))
        f = lambda x: "-" if x is None else "%.2f" % x
        P("| %s | %s | %s | %s | %s | %d | %d | %.0f | %.0f |" % (t, f(fo[-1]), f(fn[-1]), f(ho[-1]), f(hn[-1]), p6o[-1], p6n[-1], io[-1], inn[-1]))
    b, w, t_, m, p = paired(fo, fn, True)
    P("\nFood at winter's end (per person, winters 2-6): median paired relative change %+.1f%% (on higher %d / lower %d / tied %d, p=%.3f; target no worse than -10%%)" % (100 * m, b, w, t_, p))
    b, w, t_, m, p = paired(ho, hn)
    P("Hunger deaths per 100 person-years: on higher in %d towns, lower %d, tied %d (target not higher in more than 8 of 12), p=%.3f; pooled off %.2f on %.2f" % (b, w, t_, p, mean([x for x in ho if x is not None]), mean([x for x in hn if x is not None])))
    P("People y6: sum %d -> %d (%+.1f%%; target no worse than -5%%); towns extinct off %d on %d; paired on higher/lower: %s, p=%.3f" % (sum(p6o), sum(p6n), 100.0 * (sum(p6n) / max(1, sum(p6o)) - 1), sum(1 for x in p6o if x == 0), sum(1 for x in p6n if x == 0), paired(p6o, p6n)[:3], paired(p6o, p6n)[4]))
    P("Towns >5%% lower with on: %s" % [(t, a, c) for t, a, c in zip(towns, p6o, p6n) if c < a * 0.95])
    P("Community wood intake (game's own reading: working woodcutting output x compact rate x season yield, summed over months): sum %.0f -> %.0f (%+.1f%%; target no worse than -15%%); median paired relative %+.1f%%" % (sum(io), sum(inn), 100.0 * (sum(inn) / max(1, sum(io)) - 1), 100 * paired(io, inn, True)[3]))
    # T6 readings
    P("\n## 6. Work readings (on arm)\n")
    made = lapsed = changed = gone = 0
    shares = []; hands = []; cut = []
    contract_months = []; slots_months = []; cold_side_months = []
    ch = {}; work_out = {}
    plan_work = 0
    fw = 0
    for t in towns:
        for s in samples(data["on"][t]):
            w_ = s.get("work")
            if not w_: continue
            made += w_["made"]; lapsed += w_["lapsed"]; changed += w_["changed"]; gone += w_["gone"]
            shares += w_["shares"]; fw += w_["food_for_wood"]
            for k, v in s["choice"].get("work_out", {}).items(): work_out[k] = work_out.get(k, 0) + v
            r = s["reach"]
            winterish = s["covers_day"] > 400 and s["month"] in (9, 10, 11, 0)
            row = (s["day"] // 360, r["slots"], w_["contracts"], r["cold"]["side"], r["gap"]["side"], r["camps_live"], w_["camps_held"], winterish)
            contract_months.append(row)
    P("- contracts: new %d, changed camp %d, lapsed (family still here) %d, family gone %d (family-months in contract: %d)" % (made, changed, lapsed, gone, sum(r[2] for r in contract_months)))
    P("- refusals by cause (work way out for gap family-months; a family with several camps asked counts each camp's reason): %s" % dict(sorted(work_out.items(), key=lambda kv: -kv[1])))
    if shares:
        q = sorted(shares)
        P("- hand's share: median %.2f, quartiles %.2f-%.2f, min %.2f max %.2f (n=%d contract-months); share under 0.2: %.0f%%" % (med(shares), q[len(q) // 4], q[3 * len(q) // 4], q[0], q[-1], len(q), 100.0 * sum(1 for x in shares if x < 0.2) / len(q)))
    P("- community food spent buying wood (WinterOptions food_for_bought, summed): %d" % fw)
    wm = [r for r in contract_months if r[7] and r[0] >= 2]
    if wm:
        P("- winter-ish months, years 2-5 (n=%d town-months): mean contracts %.2f, mean live camps %.2f, mean slots %.2f, mean cold side-time families %.2f, mean gap side-time families %.2f; months with every slot taken %d; months with more cold side-time families than contracts %d" % (
            len(wm), mean([r[2] for r in wm]), mean([r[5] for r in wm]), mean([r[1] for r in wm]), mean([r[3] for r in wm]), mean([r[4] for r in wm]),
            sum(1 for r in wm if r[1] > 0 and r[2] >= r[1]), sum(1 for r in wm if r[3] > r[2])))
        P("- fill: contracts / slots in those months: %.0f%%; contracts / cold side-time families: %.0f%%" % (100.0 * sum(r[2] for r in wm) / max(1, sum(r[1] for r in wm)), 100.0 * sum(r[2] for r in wm) / max(1, sum(r[3] for r in wm))))
    allm = contract_months
    P("- all months: contracts / slots %.0f%%; contracts / cold side-time families %.0f%%" % (100.0 * sum(r[2] for r in allm) / max(1, sum(r[1] for r in allm)), 100.0 * sum(r[2] for r in allm) / max(1, sum(r[3] for r in allm))))
    # culture tallies
    cul = {}
    for t in towns:
        for k, v in (data["on"][t]["wood"] or {"culture": {}})["culture"].items():
            row = cul.setdefault(k, {"make": 0, "buy": 0, "work": 0, "draw": 0})
            for kk in row: row[kk] += v.get(kk, 0)
    P("\nAutumn plans by value held (on arm, family-months with a gap, plan counts):\n")
    P("| key | make | buy | work | draw | work share |\n|---|---|---|---|---|---|")
    for k in sorted(cul):
        v = cul[k]; tot = sum(v.values())
        P("| %s | %d | %d | %d | %d | %.0f%% |" % (k, v["make"], v["buy"], v["work"], v["draw"], 100.0 * v["work"] / max(1, tot)))
    # cost, timber
    P("\nCost (END line, cost_ms; wall-clock, differs run to run; machine is shared):")
    for arm in ("off", "on"):
        dm = [data[arm][t]["end"]["cost_ms"]["day_mean_30"] for t in towns if data[arm][t]["end"]]
        dx = [data[arm][t]["end"]["cost_ms"]["day_max_30"] for t in towns if data[arm][t]["end"]]
        md = [s["month_day_ms"] for t in towns for s in samples(data[arm][t]) if "month_day_ms" in s]
        P("- %s: day mean last 30 days: median %.0f ms (n=%d); day max in last 30 (the month day): median %.0f ms; month-roll day at every monthly sample: median %.0f ms, mean %.0f ms, p90 %.0f ms (n=%d)" % (
            arm, med(dm), len(dm), med(dx), med(md), mean(md), sorted(md)[int(0.9 * len(md))] if md else 0, len(md)))
    # timber at y6
    P("\nStanding timber and camps at the end (END.woods) per arm:")
    for arm in ("off", "on"):
        vals = []
        for t in towns:
            e = data[arm][t]["end"]
            if e and isinstance(e.get("woods"), dict): vals.append(e["woods"])
        if vals:
            keys = list(vals[0].keys())[:12]
            P("- %s: keys %s" % (arm, keys))
            for k in keys:
                xs = [v[k] for v in vals if isinstance(v.get(k), (int, float))]
                if xs: P("  - %s: median %.2f mean %.2f (n=%d)" % (k, med(xs), mean(xs), len(xs)))
print("\n".join(out))
