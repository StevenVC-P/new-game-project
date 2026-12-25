"""How different the harness's players really are (docs/PLAYSTYLES.md).

  python scripts/dev/playstyle_spread.py <godot.log> [year]

Reads divergence_check's TOWN lines for --policies=style_*. Prints each player's town, then each pair's
distance: in what they did (share of acts of each kind that differs, 0 the same to 1 nothing alike) and in what
their towns work at (the same over families' trades). Pairs under 0.25 in acts are named: one player twice.
"""
import itertools, json, re, sys
from collections import defaultdict

log, year = sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 3
towns = defaultdict(dict)
for line in open(log, encoding="utf8", errors="ignore"):
    head = re.match(r"\[DIV\] TOWN (\S+) \| \S+ \| style_(\S+) \| start (\d+) \| year (\d+)", line)
    if head and int(head[4]) == year:
        towns[head[2]][head[1] + head[3]] = json.loads(line[line.index("{"):])


def apart(one, two):
    a, b = sum(one.values()), sum(two.values())
    if not a or not b:
        return 0.0 if a == b else 1.0
    return 0.5 * sum(abs(one.get(k, 0) / a - two.get(k, 0) / b) for k in {*one, *two})


for name, rows in towns.items():
    for site, r in rows.items():
        why = sorted(r.get("trust_why", {}).items(), key=lambda x: -abs(x[1]))[:3]
        print(f"{name:22}{site:18}{r['living']:7} people {r['people']:4} left {r['departed']:3} hunger {r['deaths_hunger']:3} food {r['food_days']:6.0f}d trust {r['trust']:5.2f} spread {r['holding_gini']:.2f} "
              f"families/common {r['family_worth']}/{r['community_worth']} traded {r['market_units']} acts {sum(r['acts'].values())} | {r['trades']} | {[(k, round(v, 1)) for k, v in why]}")
pairs = []
for a, b in itertools.combinations(towns, 2):
    sites = towns[a].keys() & towns[b].keys()
    if sites:
        mean = lambda key: sum(apart(towns[a][s][key], towns[b][s][key]) for s in sites) / len(sites)
        pairs.append((mean("acts"), mean("trades"), a, b))
pairs.sort()
print(f"\n{len(pairs)} pairs; apart in acts: median {pairs[len(pairs) // 2][0]:.2f}; apart in the town's trades: median {sorted(p[1] for p in pairs)[len(pairs) // 2]:.2f}")
print("closest:", *(f"{a} / {b}: acts {x:.2f}, trades {y:.2f}" for x, y, a, b in pairs[:8]), sep="\n  ")
print("one player twice (acts under 0.25):", [f"{a}/{b}" for x, _, a, b in pairs if x < 0.25] or "none")
