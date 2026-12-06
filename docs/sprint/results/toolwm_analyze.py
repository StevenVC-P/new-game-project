#!/usr/bin/env python3
"""TOOLWM analysis: matched OFF / ON / GATE arms, 5 sites x 3 starts x 12 years.

Usage: python toolwm_analyze.py <div_logs_root> <att_logs_root>
  div_logs_root has TOOLWM_OFF, TOOLWM_ON, TOOLWM_GATE (each with <site>_ordinary_<player>.log)
  att_logs_root has the same three folders of <site>_ordinary_<player>_<start>.jsonl
Prints markdown. Definitions are fixed in docs/sprint/briefs/TOOLW_tools_wall.md and OPEN1_trace.md.
"""
import json, os, re, sys, math, statistics as st
from collections import defaultdict

DIV, ATT = sys.argv[1], sys.argv[2]
SITES = ["rocky_highland", "fertile_valley", "forested", "marginal", "balanced"]
PLAYERS = ["none", "policy_open", "policy"]
NAME = {"none": "none", "policy_open": "open", "policy": "wise"}
COLLAPSE = 8          # hardship deaths in one year (OPEN1)
CARD = "Tools will run short"
FOOD = "Food has run out"
WARN_MIN_FOOD_DAYS = 10   # a month counts as "food has run out" when the card shows 10+ days
TOWN = re.compile(r"\[DIV\] TOWN (\S+) \| (\S+) \| (\S+) \| start (\d+) \| year (\d+) \| seed (\d+) \| (\{.*\})")


def load_arm(label):
    """{(site, player, start): {year: dict}}"""
    out = defaultdict(dict)
    # OFF was run in three pieces (TOOLWM_OFF, _b, _c) after the first runner died; merge them.
    for lab in sorted(x for x in os.listdir(DIV) if x == label or x.startswith(label + "_")):
        d = os.path.join(DIV, lab)
        for f in os.listdir(d):
            if not f.endswith(".log"):
                continue
            for line in open(os.path.join(d, f), encoding="utf8", errors="ignore"):
                m = TOWN.match(line)
                if m:
                    out[(m[1], m[3], int(m[4]))][int(m[5])] = json.loads(m[7])
    return out


def load_att(label, key):
    p = os.path.join(ATT, label, f"{key[0]}_ordinary_{key[1]}_{key[2]}.jsonl")
    if not os.path.exists(p):
        return []
    return [json.loads(l) for l in open(p, encoding="utf8") if l.strip()]


def hardship(t):
    return t.get("deaths_hunger", 0) + t.get("deaths_cold", 0)


def collapse_years(town):
    """Years with 8+ hardship deaths (year-end cumulative differences)."""
    ys, prev, out = sorted(town), 0, []
    for y in ys:
        h = hardship(town[y])
        if h - prev >= COLLAPSE:
            out.append(y)
        prev = h
    return out


def sign_p(better, worse):
    n = better + worse
    if n == 0:
        return 1.0
    k = min(better, worse)
    p = sum(math.comb(n, i) for i in range(k + 1)) / 2 ** n * 2
    return min(1.0, p)


def paired(a, b, keys, f, thresh):
    """b minus a per key; returns mean, better, worse, p (changes >= thresh)."""
    d = [f(b[k]) - f(a[k]) for k in keys if k in a and k in b]
    up = sum(1 for x in d if x >= thresh)
    dn = sum(1 for x in d if x <= -thresh)
    return (sum(d) / len(d) if d else 0.0), up, dn, sign_p(up, dn), len(d)


def y12(town):
    return town.get(12) or town[max(town)]


def people12(town):
    return y12(town).get("people", 0)


def per100(towns, keys):
    deaths = sum(hardship(y12(towns[k])) for k in keys)
    py = sum(towns[k][y].get("people", 0) for k in keys for y in towns[k])
    return 100.0 * deaths / py if py else 0.0


def fmt(x, n=1):
    return f"{x:.{n}f}"


def main():
    arms = {a: load_arm("TOOLWM_" + a) for a in ("OFF", "ON", "GATE")}
    keys = {a: sorted(arms[a]) for a in arms}
    P = lambda s: print(s)
    P("## Machine-generated tables (toolwm_analyze.py)\n")
    for a in arms:
        full = [k for k in keys[a] if 12 in arms[a][k]]
        P(f"- {a}: {len(keys[a])} towns, {len(full)} with a year-12 line")
    P("")

    # per-town record
    def info(a, k):
        t = arms[a][k]
        cy = collapse_years(t)
        return {"cy": cy, "p12": people12(t), "hh12": y12(t).get("households", 0),
                "ext": people12(t) == 0, "maxhh": max(v.get("households", 0) for v in t.values())}

    # outcomes
    P("### Outcomes by arm and player (15 towns each for none/open/wise)\n")
    P("| Arm | Player | Year-12 people | Median [range] | Extinct | Towns with a collapse | Collapse-years | Hardship deaths /100 person-yrs | Founders' share (survivors) | Households y12 |")
    P("|---|---|---|---|---|---|---|---|---|---|")
    for a in ("OFF", "ON", "GATE"):
        for pl in PLAYERS:
            ks = [k for k in keys[a] if k[1] == pl]
            if not ks:
                continue
            inf = [info(a, k) for k in ks]
            ppl = [i["p12"] for i in inf]
            fs = [y12(arms[a][k]).get("policies", {}).get("founders_share", 0) for k in ks if people12(arms[a][k]) > 0]
            P(f"| {a} | {NAME[pl]} | {sum(ppl)} | {st.median(ppl)} [{min(ppl)}-{max(ppl)}] | {sum(i['ext'] for i in inf)} | "
              f"{sum(1 for i in inf if i['cy'])} of {len(ks)} | {sum(len(i['cy']) for i in inf)} | {fmt(per100(arms[a], ks), 2)} | "
              f"{fmt(sum(fs)/len(fs), 3) if fs else '-'} | {sum(i['hh12'] for i in inf)} |")
    P("")

    # people by year
    P("### People by year (sum over the 15 towns)\n")
    P("| Arm | Player | " + " | ".join(f"y{y}" for y in range(1, 13)) + " |")
    P("|---|---|" + "---|" * 12)
    for a in ("OFF", "ON", "GATE"):
        for pl in PLAYERS:
            ks = [k for k in keys[a] if k[1] == pl]
            if ks:
                P(f"| {a} | {NAME[pl]} | " + " | ".join(str(sum(arms[a][k].get(y, {}).get("people", 0) for k in ks)) for y in range(1, 13)) + " |")
    P("")

    # Target 1
    P("### Target 1: open, ON vs OFF (paired by site and start)\n")
    ko = [k for k in keys["ON"] if k[1] == "policy_open" and k in arms["OFF"]]
    m, up, dn, p, n = paired(arms["OFF"], arms["ON"], ko, people12, 5)
    P(f"- Year-12 people: OFF {sum(people12(arms['OFF'][k]) for k in ko)} -> ON {sum(people12(arms['ON'][k]) for k in ko)}; mean change {fmt(m)}; better/worse by 5+: {up}/{dn}; sign p {fmt(p, 3)} (n={n}).")
    cOFF = {k: len(collapse_years(arms["OFF"][k])) for k in ko}
    cON = {k: len(collapse_years(arms["ON"][k])) for k in ko}
    fe = sum(1 for k in ko if cON[k] < cOFF[k]); fw = sum(1 for k in ko if cON[k] > cOFF[k])
    P(f"- Collapse-years per town: OFF total {sum(cOFF.values())} -> ON {sum(cON.values())}; towns with fewer / more: {fe}/{fw}; sign p {fmt(sign_p(fe, fw), 3)}. Towns with any collapse: OFF {sum(1 for v in cOFF.values() if v)} -> ON {sum(1 for v in cON.values() if v)}.")
    P(f"- Open hardship deaths /100 person-years: OFF {fmt(per100(arms['OFF'], ko), 2)} -> ON {fmt(per100(arms['ON'], ko), 2)}.")
    P("")
    P("| Site | Start | OFF y12 | ON y12 | GATE y12 | OFF collapse yrs | ON collapse yrs | GATE collapse yrs | OFF max hh | ON max hh |")
    P("|---|---|---|---|---|---|---|---|---|---|")
    for k in sorted(ko):
        g = arms["GATE"].get(k)
        P(f"| {k[0]} | {k[2]} | {people12(arms['OFF'][k])} | {people12(arms['ON'][k])} | {people12(g) if g else '-'} | "
          f"{collapse_years(arms['OFF'][k])} | {collapse_years(arms['ON'][k])} | {collapse_years(g) if g else '-'} | {info('OFF', k)['maxhh']} | {info('ON', k)['maxhh']} |")
    P("")
    for pl in ("none", "policy"):
        kk = [k for k in keys["ON"] if k[1] == pl and k in arms["OFF"]]
        if kk:
            m, up, dn, p, n = paired(arms["OFF"], arms["ON"], kk, people12, 5)
            P(f"- Side check, {NAME[pl]} ON vs OFF year-12 people: {sum(people12(arms['OFF'][k]) for k in kk)} -> {sum(people12(arms['ON'][k]) for k in kk)}; mean {fmt(m)}; {up}/{dn}; p {fmt(p, 3)}.")
    P("")

    # Target 2 and 3 from attention logs
    P("### Target 2: lead time (ON, collapsing towns; all three players, open reported first)\n")
    P(f"Collapsing town = any year with {COLLAPSE}+ hardship deaths. F = first month, from 12 months before the collapse year to its end, with the '{FOOD}' card shown {WARN_MIN_FOOD_DAYS}+ days. T = the first onset of '{CARD}' at or before F (any time earlier in the run). Lead = F - T.\n")
    P("| Player | Site | Start | Collapse yr | F (month) | T (month) | Lead (months) | Card first shown any time (month) |")
    P("|---|---|---|---|---|---|---|---|")
    leads = defaultdict(list)
    for pl in ("policy_open", "policy", "none"):
        for k in sorted(k for k in keys["ON"] if k[1] == pl):
            cy = collapse_years(arms["ON"][k])
            if not cy:
                continue
            att = load_att("TOOLWM_ON", k)
            if not att:
                continue
            Y = cy[0]
            lo, hi = max(1, 12 * (Y - 1) - 11), 12 * Y
            F = next((r["month"] for r in att if lo <= r["month"] <= hi and r["cards"].get(FOOD, {}).get("days", 0) >= WARN_MIN_FOOD_DAYS), None)
            first = next((r["month"] for r in att if r["cards"].get(CARD, {}).get("onsets", 0) > 0), None)
            if F is None:
                P(f"| {NAME[pl]} | {k[0]} | {k[2]} | {Y} | none | - | - | {first} |")
                continue
            T = next((r["month"] for r in att if r["month"] <= F and r["cards"].get(CARD, {}).get("onsets", 0) > 0), None)
            lead = (F - T) if T is not None else None
            leads[pl].append(lead)
            P(f"| {NAME[pl]} | {k[0]} | {k[2]} | {Y} | {F} | {T} | {lead if lead is not None else 'no card'} | {first} |")
    P("")
    for pl in ("policy_open", "policy", "none"):
        L = leads[pl]
        if L:
            ok = sum(1 for x in L if x is not None and x >= 12)
            P(f"- {NAME[pl]}: {ok} of {len(L)} collapsing towns had a lead of 12+ months ({fmt(100*ok/len(L), 0)}%; bar is 2/3). Median lead {st.median([x for x in L if x is not None]) if any(x is not None for x in L) else 'n/a'}.")
    allL = [x for v in leads.values() for x in v]
    if allL:
        ok = sum(1 for x in allL if x is not None and x >= 12)
        P(f"- All players: {ok} of {len(allL)}.")
    P("")

    P("### Target 3: crying wolf (ON, towns that never collapse)\n")
    P("A month counts when the card shows on any day. Months counted while the town has people.\n")
    P("| Player | Non-collapsing towns | Pooled % of months with the card | Median town % | Towns above 25% |")
    P("|---|---|---|---|---|")
    tot_all = [0, 0]
    for pl in ("policy_open", "policy", "none", "ALL"):
        pcts, on, tot = [], 0, 0
        for k in sorted(keys["ON"]):
            if (pl != "ALL" and k[1] != pl) or collapse_years(arms["ON"][k]):
                continue
            att = load_att("TOOLWM_ON", k)
            months = [r for r in att if r.get("people", 0) > 0]
            if not months:
                continue
            c = sum(1 for r in months if r["cards"].get(CARD, {}).get("days", 0) > 0)
            pcts.append(100 * c / len(months)); on += c; tot += len(months)
        if pcts:
            P(f"| {NAME.get(pl, pl)} | {len(pcts)} | {fmt(100*on/tot)} | {fmt(st.median(pcts))} | {sum(1 for x in pcts if x > 25)} |")
    # same for the old "Workplaces stand empty" card, for context
    P("")

    # Target 4
    P("### Target 4: the wall stays for the unled (ON none)\n")
    for a in ("OFF", "ON"):
        kk = [k for k in keys[a] if k[1] == "none"]
        big = [k for k in kk if info(a, k)["maxhh"] >= 25]
        cr = [k for k in big if info(a, k)["cy"] or info(a, k)["ext"]]
        P(f"- {a} none: {len(big)} of {len(kk)} towns reach 25+ households; of those {len(cr)} collapse (a {COLLAPSE}+ death year or extinct): {[(k[0], k[2]) for k in cr]}.")
    P("")
    P("Led/unled gap (open minus none, wise minus none), pooled over 15 towns:\n")
    P("| Arm | Gap | Year-12 people | Hardship deaths /100 person-yrs |")
    P("|---|---|---|---|")
    for a in ("OFF", "ON"):
        sp = {pl: sum(people12(arms[a][k]) for k in keys[a] if k[1] == pl) for pl in PLAYERS}
        dp = {pl: per100(arms[a], [k for k in keys[a] if k[1] == pl]) for pl in PLAYERS}
        for pl in ("policy_open", "policy"):
            P(f"| {a} | {NAME[pl]} - none | {sp[pl]-sp['none']:+d} | {dp[pl]-dp['none']:+.2f} |")
    P("")
    P("Paired (per site and start) led minus none, year-12 people, sign test on 5+:\n")
    for a in ("OFF", "ON"):
        for pl in ("policy_open", "policy"):
            d = [people12(arms[a][(k[0], pl, k[2])]) - people12(arms[a][k]) for k in keys[a] if k[1] == "none" and (k[0], pl, k[2]) in arms[a]]
            up, dn = sum(1 for x in d if x >= 5), sum(1 for x in d if x <= -5)
            P(f"- {a} {NAME[pl]} - none: mean {fmt(sum(d)/len(d))}, {up}/{dn}, p {fmt(sign_p(up, dn), 3)}")
    P("")

    # Target 5
    P("### Target 5: no dominant setting (ON)\n")
    P("| Player | Year-12 people (mean) | Hardship deaths /100 py | Founders' share (survivors) |")
    P("|---|---|---|---|")
    rows = {}
    for pl in PLAYERS:
        ks = [k for k in keys["ON"] if k[1] == pl]
        fs = [y12(arms["ON"][k]).get("policies", {}).get("founders_share", 0) for k in ks if people12(arms["ON"][k]) > 0]
        rows[pl] = (sum(people12(arms["ON"][k]) for k in ks) / len(ks), per100(arms["ON"], ks), sum(fs) / len(fs) if fs else 0)
        P(f"| {NAME[pl]} | {fmt(rows[pl][0])} | {fmt(rows[pl][1], 2)} | {fmt(rows[pl][2], 3)} |")
    best_p = max(rows, key=lambda p: rows[p][0]); best_d = min(rows, key=lambda p: rows[p][1]); best_f = max(rows, key=lambda p: rows[p][2])
    P(f"\nBest on people: {NAME[best_p]}; fewest deaths: {NAME[best_d]}; highest founders' share: {NAME[best_f]}. None dominates all three: {best_p == best_d == best_f == 'none'}.\n")

    # Target 6
    P("### Target 6: GATE vs ON, open\n")
    kg = [k for k in keys["GATE"] if k in arms["ON"]]
    if kg:
        m, up, dn, p, n = paired(arms["ON"], arms["GATE"], kg, people12, 5)
        same = sum(1 for k in kg if people12(arms["GATE"][k]) == people12(arms["ON"][k]))
        P(f"- Year-12 people: ON {sum(people12(arms['ON'][k]) for k in kg)} vs GATE {sum(people12(arms['GATE'][k]) for k in kg)}; GATE minus ON mean {fmt(m)}; GATE better/worse by 5+: {up}/{dn}; p {fmt(p, 3)}; identical in {same} of {n} towns.")
        P(f"- Collapse-years: ON {sum(len(collapse_years(arms['ON'][k])) for k in kg)}, GATE {sum(len(collapse_years(arms['GATE'][k])) for k in kg)}; towns with any collapse ON {sum(1 for k in kg if collapse_years(arms['ON'][k]))}, GATE {sum(1 for k in kg if collapse_years(arms['GATE'][k]))}.")
        m, up, dn, p, n = paired(arms["OFF"], arms["GATE"], kg, people12, 5)
        P(f"- GATE vs OFF (open): year-12 people {sum(people12(arms['OFF'][k]) for k in kg)} -> {sum(people12(arms['GATE'][k]) for k in kg)}; mean {fmt(m)}; {up}/{dn}; p {fmt(p, 3)}.")
        tp = lambda a: [sum(arms[a][k].get(y, {}).get("tools_petitions", {}).get(x, 0) for k in kg for y in [12]) for x in ("brought", "backed", "taken_up")]
        P(f"- Tools petitions (brought/backed/taken up), open, by year 12: ON {tp('ON')}, GATE {tp('GATE')}, OFF {tp('OFF')}.")
    P("")

    # Costs
    P("### Costs to watch\n")
    P("| Arm | Player | Food made / need y12 (cum., survivors) | Farms y12 (mean, survivors) | Farms y6 (mean) | Food days y12 (mean) | Work petitions per council (all) | Toolmakers y12 (mean, survivors) | Town-years with 0 toolmakers (alive) | Town-years with 3+ | Tools petitions brought / backed / taken up (y12 total) | Median day ms |")
    P("|---|---|---|---|---|---|---|---|---|---|---|---|")
    for a in ("OFF", "ON", "GATE"):
        for pl in PLAYERS:
            ks = [k for k in keys[a] if k[1] == pl]
            if not ks:
                continue
            surv = [k for k in ks if people12(arms[a][k]) > 0]
            ratios = []
            for k in surv:
                fl = y12(arms[a][k]).get("flows", {}).get("food", {})
                if fl.get("need_food"):
                    ratios.append(fl.get("made", 0) / -fl["need_food"])
            farms = [y12(arms[a][k]).get("buildings", {}).get("farm", 0) for k in surv]
            farms6 = [arms[a][k].get(6, {}).get("buildings", {}).get("farm", 0) for k in ks if 6 in arms[a][k]]
            fd = [y12(arms[a][k]).get("food_days", 0) for k in surv]
            work = sum(sum(v for n_, v in y12(arms[a][k]).get("petitions", {}).items() if n_.startswith("work:")) for k in ks)
            council = sum(y12(arms[a][k]).get("petitions", {}).get("council:held", 0) for k in ks)
            tmk = [y12(arms[a][k]).get("toolmakers", y12(arms[a][k]).get("buildings", {}).get("toolmaker", 0)) for k in surv]
            tyr = [(arms[a][k][y].get("buildings", {}).get("toolmaker", 0)) for k in ks for y in arms[a][k] if arms[a][k][y].get("people", 0) > 0]
            tp = [sum(y12(arms[a][k]).get("tools_petitions", {}).get(x, 0) for k in ks) for x in ("brought", "backed", "taken_up")]
            ms = [arms[a][k][y].get("day_ms_mean", 0) for k in ks for y in arms[a][k]]
            P(f"| {a} | {NAME[pl]} | {fmt(sum(ratios)/len(ratios), 3) if ratios else '-'} | {fmt(sum(farms)/len(farms)) if farms else '-'} | {fmt(sum(farms6)/len(farms6)) if farms6 else '-'} | "
              f"{fmt(sum(fd)/len(fd)) if fd else '-'} | {fmt(work/council, 2) if council else '-'} ({work} / {council}) | {fmt(sum(tmk)/len(tmk)) if tmk else '-'} | "
              f"{sum(1 for x in tyr if x == 0)} of {len(tyr)} | {sum(1 for x in tyr if x >= 3)} | {tp} | {fmt(st.median(ms), 1) if ms else '-'} |")
    P("")


main()
