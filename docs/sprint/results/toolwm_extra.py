"""TOOLWM extra reading: how much of the card's time is the first year, and lead time from the
continuous run of the card (gaps up to 2 months allowed) that reaches the famine month F."""
import json, os, sys, re
sys.argv = [sys.argv[0]] + sys.argv[1:]
DIV, ATT = sys.argv[1], sys.argv[2]
CARD, FOOD = "Tools will run short", "Food has run out"
TOWN = re.compile(r"\[DIV\] TOWN (\S+) \| (\S+) \| (\S+) \| start (\d+) \| year (\d+) \| seed (\d+) \| (\{.*\})")
towns = {}
d = os.path.join(DIV, "TOOLWM_ON")
for f in os.listdir(d):
    if f.endswith(".log"):
        for l in open(os.path.join(d, f), encoding="utf8", errors="ignore"):
            m = TOWN.match(l)
            if m: towns.setdefault((m[1], m[3], int(m[4])), {})[int(m[5])] = json.loads(m[7])
def cy(t):
    prev, out = 0, []
    for y in sorted(t):
        h = t[y]["deaths_hunger"] + t[y]["deaths_cold"]
        if h - prev >= 8: out.append(y)
        prev = h
    return out
def att(k):
    p = os.path.join(ATT, "TOOLWM_ON", f"{k[0]}_ordinary_{k[1]}_{k[2]}.jsonl")
    return [json.loads(l) for l in open(p)] if os.path.exists(p) else []
print("Non-collapsing towns: share of card-months that fall in months 1-12 (small towns), and pooled % after month 12")
a = b = tot = tot2 = 0
for k, t in sorted(towns.items()):
    if cy(t): continue
    for r in att(k):
        if r.get("people", 0) <= 0: continue
        on = r["cards"].get(CARD, {}).get("days", 0) > 0
        if r["month"] <= 12: tot += 1; a += on
        else: tot2 += 1; b += on
print(f"months 1-12: {a}/{tot} = {100*a/max(tot,1):.1f}%; after month 12: {b}/{tot2} = {100*b/max(tot2,1):.1f}%")
print("\nLead from the continuous card run reaching F (gaps <= 2 months allowed)")
print("| Player | Site | Start | F | Run start | Lead | Run starts in first 12 months |")
print("|---|---|---|---|---|---|---|")
res = {}
for k, t in sorted(towns.items(), key=lambda kv: (kv[0][1] != "policy_open", kv[0][1], kv[0])):
    c = cy(t)
    if not c: continue
    A = att(k); Y = c[0]
    F = next((r["month"] for r in A if max(1, 12*(Y-1)-11) <= r["month"] <= 12*Y and r["cards"].get(FOOD, {}).get("days", 0) >= 10), None)
    if F is None: continue
    on = {r["month"]: r["cards"].get(CARD, {}).get("days", 0) > 0 for r in A}
    m = F
    while m > 0 and not on.get(m, False) and F - m < 3: m -= 1   # card must be on at or just before F
    if not on.get(m, False):
        print(f"| {k[1]} | {k[0]} | {k[2]} | {F} | none | none | |"); res.setdefault(k[1], []).append(None); continue
    gap = 0; start = m
    while start > 0:
        if on.get(start - 1, False): start -= 1; gap = 0
        elif gap < 2 and start - 1 > 0: start -= 1; gap += 1
        else: break
    while not on.get(start, False): start += 1
    lead = F - start
    res.setdefault(k[1], []).append(lead)
    print(f"| {k[1]} | {k[0]} | {k[2]} | {F} | {start} | {lead} | {'yes' if start <= 12 else 'no'} |")
for p, v in res.items():
    print(f"\n{p}: lead >= 12 in {sum(1 for x in v if x is not None and x >= 12)} of {len(v)}")
