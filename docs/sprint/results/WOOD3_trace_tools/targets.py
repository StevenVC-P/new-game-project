"""WOOD3: alternative targets read off the WOODM logs (SEASON lines): cold family-days per family-day,
winters 2-6 only (year index 1..5 winters; season 3), first-spring cold excluded. Boom arm A."""
import json, sys, math
D = sys.argv[1]
def load(n):
    t = open(f"{D}/{n}.log", encoding="utf8", errors="ignore").read().splitlines()
    return [json.loads(l[len("[GROW] SEASON "):]) for l in t if l.startswith("[GROW] SEASON ")]
towns = [f"{e}_s{k}" for e in ("balanced", "forested", "fertile_valley") for k in range(4)]
def sign_p(b, w):
    n = b + w
    if n == 0: return 1.0
    k = min(b, w)
    return min(1.0, 2 * sum(math.comb(n, i) for i in range(k + 1)) / 2 ** n)
for arr in ("a4", "a0"):
    res = {}
    for t in towns:
        row = {}
        for arm in ("off", "on"):
            S = load(f"A_{arm}_{arr}_{t}")
            # seasons list is in time order; winter = season idx 3; cold_family_days is the season's count
            cold_w = 0; fd_w = 0; cold_all = 0; fd_all = 0
            for s in S:
                fd = s["households"] * 90
                cold_all += s["cold_family_days"]; fd_all += fd
                # first winter is the 4th sample (day ~359); winters 2-6 are later winter samples
                if s["season"] == 3 and s["day"] > 400:
                    cold_w += s["cold_family_days"]; fd_w += fd
            row[arm] = (cold_all, fd_all, cold_w, fd_w)
        res[t] = row
    print("==", arr)
    for name, idx in (("cold family-days, all (absolute)", 0), ("cold per family-day, all", 1), ("winters 2-6 absolute", 2), ("winters 2-6 per family-day", 3)):
        b = w = 0; offs = []; ons = []
        for t, r in res.items():
            def val(x):
                if idx == 0: return x[0]
                if idx == 1: return x[0] / max(1, x[1])
                if idx == 2: return x[2]
                return x[2] / max(1, x[3])
            o, n = val(r["off"]), val(r["on"])
            offs.append(o); ons.append(n)
            if n > o + 1e-9: b += 1
            elif n < o - 1e-9: w += 1
        offs.sort(); ons.sort()
        print(f"{name}: median off {offs[len(offs)//2]:.3f} on {ons[len(ons)//2]:.3f}; on higher {b} lower {w} tied {len(res)-b-w}; p={sign_p(b,w):.3f}")
