"""WOOD3 digest of a --wood-trace jsonl: town months, expected draw vs received, ways open, cold by plan."""
import json, sys, collections
T = [json.loads(l) for l in open(sys.argv[1])]
town = [r for r in T if r["kind"] == "town"]
fam = [r for r in T if r["kind"] == "family" and "out_cold_days" in r and "live_gap" not in r]
print("== town months: day month people comm held coming supply gap_total draw_gap need_now | monthly flows: made need_fuel used built")
prev = None
for r in town:
    f = r["flows"]
    d = {k: f.get(k, 0) - (prev or {}).get(k, 0) for k in ("made", "need_fuel", "used", "built")}
    print(r["day"], r["month"], r["people"], r["community"], r["held_back"], r["coming"], r["supply"], r["gap_total"], r["draw_gap"], r["daily_need_now"], d)
    prev = f
print("== ways open (families with a gap)")
wo = [r for r in T if r["kind"] == "ways_open"]
print("gap family-months", sum(r["gap_families"] for r in wo), "make open", sum(r["make_open"] for r in wo), "buy open", sum(r["buy_open"] for r in wo))
print("== make_out / buy_out reasons")
c = collections.Counter(); b = collections.Counter()
for r in fam:
    if not r["make_ok"]: c[r["make_out"]] += 1
    if not r["buy_ok"]: b[r["buy_out"]] += 1
print(c); print(b)
print("== plans", collections.Counter(r["plan"] for r in fam))
print("== by horizon: rows, mean gap, mean expected cover (share of gap), mean cold days, rows cold>=10")
for h in (1, 3, 6, 12):
    rs = [r for r in fam if r["horizon"] == h]
    if rs:
        print(h, len(rs), round(sum(r["gap"] for r in rs) / len(rs), 1), round(sum(r["cover"] / max(1, r["gap"]) for r in rs) / len(rs), 2),
              round(sum(r["out_cold_days"] for r in rs) / len(rs), 1), sum(1 for r in rs if r["out_cold_days"] >= 10))
print("== 1-month planners in heating months (day-of-year month 6-11,0-2): expected cover vs month's need vs received")
rs = [r for r in fam if r["horizon"] == 1 and r["month"] in (6, 7, 8, 9, 10, 11, 0, 1, 2)]
print(len(rs), "exp cover", round(sum(r["cover"] for r in rs), 0), "gap", sum(r["gap"] for r in rs),
      "received from store", round(sum(r["out_from_store"] for r in rs), 0), "own burn", round(sum(r["out_burned_own"] for r in rs), 0),
      "cold family-months>=10d", sum(1 for r in rs if r["out_cold_days"] >= 10), "of", len(rs))
