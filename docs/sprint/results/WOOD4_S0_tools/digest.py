# WOOD4 S0 digest: python digest.py <logdir>. Reads the [GROW] WOOD line of each S0_on log; sums the monthly "reach" readings.
import json, sys, glob, os, collections
d = sys.argv[1]
KEYS = ["n","cutter","no_home","no_holding_or_hands","side","side_woods_near","side_camp10","side_camp20","side_camp_any","side_camp_f50","side_no_woods_camp10"]
def agg(rows):
    t = collections.Counter()
    for r in rows:
        for k in KEYS: t[k] += r[k]
    return t
runs = {}
for f in sorted(glob.glob(os.path.join(d, "*.log"))):
    name = os.path.basename(f)[:-4]
    for line in open(f, encoding="utf-8", errors="replace"):
        if line.startswith("[GROW] WOOD "):
            runs[name] = json.loads(line[len("[GROW] WOOD "):])
def show(title, sel):
    print("==", title)
    tot = {"gap": collections.Counter(), "cold": collections.Counter()}
    camps = []
    for name, w in runs.items():
        for s in w["samples"]:
            r = s.get("reach")
            if not r or not sel(s): continue
            for g in ("gap", "cold"): tot[g].update(agg([r[g]]))
            camps.append((r["camps_live"], r["slots"], r["camps_f50"], r["gap"]["side"], r["cold"]["side"]))
    for g in ("gap", "cold"):
        t = tot[g]; n = max(1, t["n"]); s = max(1, t["side"])
        print(f"{g}: family-months {t['n']}; cutter {t['cutter']}, no_home {t['no_home']}, no holding/hands {t['no_holding_or_hands']}, side time {t['side']} ({100*t['side']/n:.0f}%)")
        print(f"   of side time: woods near {100*t['side_woods_near']/s:.0f}%, camp<=10t {100*t['side_camp10']/s:.0f}%, camp<=20t {100*t['side_camp20']/s:.0f}%, any live camp {100*t['side_camp_any']/s:.0f}%, camp factor>=.5 {100*t['side_camp_f50']/s:.0f}%, no woods & camp<=10t {100*t['side_no_woods_camp10']/s:.0f}%")
    if camps:
        m = len(camps)
        print(f"camps: months {m}; mean live camps {sum(c[0] for c in camps)/m:.1f}; mean helper slots {sum(c[1] for c in camps)/m:.1f}; mean f>=.5 camps {sum(c[2] for c in camps)/m:.1f}; mean gap families with side time {sum(c[3] for c in camps)/m:.1f}; cold with side time {sum(c[4] for c in camps)/m:.1f}")
        slots_short = sum(1 for c in camps if c[4] > c[1]); print(f"months where cold side-time families outnumber slots: {slots_short} of {m} ({100*slots_short/m:.0f}%)")
print("runs:", len(runs))
show("all months", lambda s: True)
for y in range(6): show(f"year {y}", lambda s, y=y: s["day"] // 360 == y)
show("winter-ish months years 2-5 (day%360 in 300..360 or <90)", lambda s: s["day"] // 360 >= 2 and (s["day"] % 360 >= 270 or s["day"] % 360 < 90))
print("== per run (all months): gap fm / side % / camp<=10t % / mean live camps / mean slots")
for name, w in runs.items():
    rows = [s["reach"] for s in w["samples"] if s.get("reach")]
    t = agg([r["gap"] for r in rows]); c = agg([r["cold"] for r in rows]); s_ = max(1, t["side"]); cs = max(1, c["side"])
    print(f"{name}: gap {t['n']} side {100*t['side']/max(1,t['n']):.0f}% camp10 {100*t['side_camp10']/s_:.0f}% | cold {c['n']} side {c['side']} camp10 {100*c['side_camp10']/cs:.0f}% | camps {sum(r['camps_live'] for r in rows)/max(1,len(rows)):.1f} slots {sum(r['slots'] for r in rows)/max(1,len(rows)):.1f}")
