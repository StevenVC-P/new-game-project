# MKT1 - Does the tax rate make different economies?

Measured by sim-scientist, 2026-12-03. Base fe5f190 (DEF2's four fixes on by default), `tests/sim/growth_pressure_check.gd`, run worktree `ngg-s-runs`. Logs and digest: `ngg-s-runs/test-logs/mkt1/` (digest.py, digest_out.md, batch.ps1, 72 logs). No tuning, no reruns.

## Design (fixed beforehand)
- Arms: `--compact=communal` (rate 1.0 to the community), `shared` (0.6, the default), `private` (0.2). Real preset names from `EconomyBalance.COMPACT_PRESETS`.
- Sites: balanced, forested, fertile_valley x starts 0-3 (same seeds in every arm) x `--arrivals=0` (natural growth) and `--arrivals=2` (mild boom) = 24 sites x 3 arms = 72 runs, 6 years, two at a time. No crashes, timeouts, invariants or script errors in any run.
- Paired sign tests over the 24 sites (12 per arrivals condition, 8 per environment). Medians [range] below; "x/y/z" is shared more/less/tied against the other arm.

## Answer
1. **Yes, the presets make recognisably different economies, but in who owns things and how goods move, much less in how the town does.**
   - Who holds the food: families hold a median 0% of food under communal, 48% under shared, 93% under private (24/0 and 0/24 sign tests, p<0.001, same in every environment and both arrivals conditions). Wood: 4% / 76% / 83%. Tools: 0% / 53% / 70%.
   - Market trades over six years (wood plus tools): 0 / 150 / 636 (communal / shared / private). Shared is above communal in 23 of 24 sites and below private in 20 of 24 (p<0.001). Private trades about four times as much as shared; communal never trades (a pooled town has nothing of its own to trade, by design, `town_market.gd`).
   - **Food is never traded in any arm** (0 food trades in all 72 runs). The market is a wood and tools market at every preset. The WOOD1 finding ("families' food market nearly dead under shared") is therefore not a shared-compact quirk: even private, where families hold 93% of the food, moves no food through the market. Medium of exchange is food, and no family sells it.
   - So the living market vs commons-run contrast is real for wood and tools (private has a living wood market, shared a thin one, communal none) and absent for food.
2. **Outcomes differ in kind at the extremes, not in a clean ranking.** Private is the safest and the smallest: median deaths 5.5 vs 18 (shared), hunger deaths 2 vs 5, cold family-days 1,267 vs 3,555, peak population 38 vs 76 (all shared-vs-private p<0.05). It also grows slowest (year-1 people 15.5 vs 26.5, p<0.001) and holds the most tools per adult (2.7 vs 2.25, tie 12/12). Communal and shared are not separable on population or deaths (all p>0.28).
3. **No preset dominates on every site kind, which is good for the design.** Year-6 people by condition (median): communal wins forested and fertile boom runs (132 and 117 vs shared 38 and 72), shared wins natural-growth fertile (85 vs 3 and 18), private wins balanced boom (36 vs 2 and 18). The best preset by site wins changes with the site (table below). Private is least likely to end empty (2 of 24 end at 5 people or fewer vs 5 shared, 9 communal) and has the lowest deaths, but it has the smallest peaks, so it is "safe and small", not "best".

## Key table, all 24 sites (full tables by arrivals and environment in the digest below)
| measure | communal | shared | private | shared vs communal | shared vs private |
|---|---|---|---|---|---|
| market trades (wood+tools, 6y) | 0 | 149.5 [0-609] | 635.5 [0-1712] | 23/0/1 p<0.001 | 3/20/1 p<0.001 |
| food trades | 0 | 0 | 0 | tie | tie |
| families' share of food / wood / tools | 0 / 0.04 / 0 | 0.48 / 0.76 / 0.53 | 0.93 / 0.83 / 0.70 | 24/0 p<0.001 | 0/24 food p<0.001 |
| people year 1 / 3 / 6 | 26 / 43.5 / 13.5 | 26.5 / 51.5 / 44 | 15.5 / 18 / 28 | none significant | y1 21/2 p<0.001, y3 20/3 p<0.001, y6 tie |
| peak people | 73.5 [0-410] | 76 [14-355] | 37.5 [8-227] | 12/12 | 21/3 p<0.001 |
| deaths (6y) / hunger deaths | 14 / 5.5 | 18 / 5 | 5.5 / 2 | p=0.41 / 0.48 | p<0.001 / p=0.004 |
| departures (people) | 31.5 | 38 | 28.5 | p=0.54 | p=0.035 |
| cold family-days (6y) | 2,387 | 3,555 | 1,267 | p=0.84 | p=0.023 |
| hungry family-days (6y) | 2,100 | 2,800 | 1,878 | p=0.84 | p=0.15 |
| farms by hand in winter (mean per season) | 0.33 | 0.83 | 0.33 | 13/5/6 p=0.096 | p=0.19 |
| tools per working adult (end) | 0.0 | 2.25 | 2.67 | 17/4/3 p=0.007 | 12/12 tie |
| food ratio 365d (end) | 0.74 | 0.81 | 0.90 | p=0.84 | p=0.54 |
| runs that hit a collapse LIMIT | 17/24 | 20/24 | 17/24 | p=0.45 | p=0.45 |
| first LIMIT is cold_hearths | 3/24 | 5/24 | 12/24 | | |

## Costs and cautions, said plainly
- **Shared is the middle preset in cost, not in benefit.** It has the most deaths (median 18), the most cold family-days and departures of the three, and the most runs ending in a collapse (20/24), without a growth edge over communal. Its one clear gain over communal is tools in family hands (p=0.007) and a winter farm-by-hand count that is higher but not significant. Shared is the default and is not shown to be the best on any measure.
- Communal has the lowest tools per working adult (median 0): families hold none (0% of tools), the community's stock goes to its own use. Several end-of-run values are wild (339 tools per adult) because the town had two or three adults left; treat the extremes in those rows as small-denominator noise.
- Private towns hit a cold-hearths limit first in 12 of 24 runs (vs 3 communal, 5 shared) and often by day 59-329: wood is held by families but the market for it does not bring enough fuel to hearths early. This is a different failure mode (fuel, early) not a better town.
- Collapse is common in every arm (17-20 of 24 runs flagged a 1/3 fall from peak at some point); the harness's collapse limit is crude and the towns recover or empty, so the end population has a very wide range [0-410].
- Boom runs (arrivals=2) amplify the differences: under boom, communal grows highest early (year-3 median 111 vs 67.5 shared vs 35 private) and then crashes (year-6 15 vs 18.5 vs 41.5), the opposite order to natural growth. The results by arrivals condition are in the digest.

## Not measured
- Wealth spread (gini) and wealth levels: not logged by the harness (`TownMarket.get_wealth` exists but is not in any [GROW] line). Add it to YEAR if the owner wants "who is rich" compared.
- Per-good prices, who sells to whom, and why no food is offered (the keep rule vs no surplus) are not logged; only `market_traded` (cumulative count by good) is. Reasons for the food result are untested.
- "Winter cold family-days" is the sum of the four seasonal readings over six years (the harness's season lines), and "farms by hand in winter" is the mean over the two winter-adjacent seasons (season index 3 and 0); both are rough.
- 4 sites per environment per arrivals condition; most per-environment tests cannot reach p<0.05 (8 pairs). Only the ownership, trade-volume and private-vs-shared safety results are robust. Hunger-departure and population differences between communal and shared are noise.

## Next most informative run (not done)
Log `get_wealth` and per-good market offers, then rerun one site kind to see why families never offer food even at 93% family ownership.

---
# Digest output (verbatim, `test-logs/mkt1/digest_out.md`)

# MKT1 digest (24 complete triples of 24 sites)

Invariant/crash/timeout lines: none 

## All sites (24 triples)

| measure | communal | shared | private | shared vs communal (more/less/tie p) | shared vs private (more/less/tie p) |
|---|---|---|---|---|---|
| market trades, all goods (6y total) | 0.0 [0-0] | 149.5 [0-609] | 635.5 [0-1712] | 23/0/1 p=0.0 | 3/20/1 p=0.0 |
|   of which food | 0.0 [0-0] | 0.0 [0-0] | 0.0 [0-0] | 0/0/24 p=1.0 | 0/0/24 p=1.0 |
|   of which wood | 0.0 [0-0] | 148.5 [0-536] | 580.5 [0-1617] | 23/0/1 p=0.0 | 3/20/1 p=0.0 |
|   of which tools | 0.0 [0-0] | 8.0 [0-98] | 55.0 [0-161] | 19/0/5 p=0.0 | 3/20/1 p=0.0 |
| people year 1 | 26.0 [0-52] | 26.5 [14-53] | 15.5 [3-38] | 8/14/2 p=0.286 | 21/2/1 p=0.0 |
| people year 3 | 43.5 [0-172] | 51.5 [0-177] | 18.0 [0-127] | 11/13/0 p=0.839 | 20/3/1 p=0.0 |
| people year 6 (end) | 13.5 [0-410] | 44.0 [0-355] | 28.0 [0-175] | 12/11/1 p=1.0 | 13/10/1 p=0.678 |
| peak people | 73.5 [0-410] | 76.0 [14-355] | 37.5 [8-227] | 12/12/0 p=1.0 | 21/3/0 p=0.0 |
| deaths (6y) | 14.0 [0-124] | 18.0 [0-131] | 5.5 [1-29] | 9/14/1 p=0.405 | 19/2/3 p=0.0 |
|   hunger deaths | 5.5 [0-56] | 5.0 [0-96] | 2.0 [0-22] | 7/11/6 p=0.481 | 16/3/5 p=0.004 |
| departures (6y, people) | 31.5 [0-84] | 38.0 [5-95] | 28.5 [4-67] | 14/10/0 p=0.541 | 17/6/1 p=0.035 |
|   hunger departures | 26.5 [0-61] | 29.5 [4-84] | 25.5 [2-52] | 16/7/1 p=0.093 | 16/8/0 p=0.152 |
|   cold departures | 3.0 [0-48] | 6.5 [0-49] | 0.0 [0-23] | 11/8/5 p=0.648 | 13/4/7 p=0.049 |
| cold family-days (6y) | 2386.5 [0-34532] | 3555.0 [162-17156] | 1267.0 [40-7891] | 13/11/0 p=0.839 | 18/6/0 p=0.023 |
| short (hungry) family-days (6y) | 2099.5 [59-18937] | 2799.5 [494-21882] | 1877.5 [258-10731] | 11/13/0 p=0.839 | 16/8/0 p=0.152 |
| farms by hand in winter (mean) | 0.33 [0.0-3.9166666666666665] | 0.83 [0.0-5.916666666666667] | 0.33 [0.0-3.6666666666666665] | 13/5/6 p=0.096 | 14/7/3 p=0.189 |
| tools per working adult (end) | 0.0 [0.0-339.0] | 2.25 [0.0-32.07] | 2.67 [0.0-21.0] | 17/4/3 p=0.007 | 12/12/0 p=1.0 |
| food ratio 365d (end) | 0.74 [0.408-1.362] | 0.81 [0.516-1.14] | 0.9 [0.571-1.233] | 13/11/0 p=0.839 | 10/14/0 p=0.541 |
| families' share of food (mean of seasons) | 0.0 [0.0-0.007754506848306392] | 0.48 [0.25492417440931264-0.8852225987676627] | 0.93 [0.767370382896914-0.982566338591914] | 24/0/0 p=0.0 | 0/24/0 p=0.0 |
| families' share of wood | 0.04 [0.0-0.6259403463483587] | 0.76 [0.41295088114978556-0.9321966158337482] | 0.83 [0.5016680145237166-0.9848249999115453] | 24/0/0 p=0.0 | 7/17/0 p=0.064 |
| families' share of tools | 0.0 [0.0-0.2] | 0.53 [0.1936718729357935-0.8055555555555556] | 0.7 [0.0-0.8861500732458163] | 24/0/0 p=0.0 | 6/18/0 p=0.023 |
| first LIMIT day | 194.0 [119-1379] | 179.0 [89-1139] | 194.0 [59-1259] | 3/11/10 p=0.057 | 12/9/3 p=0.664 |
| collapse (share of runs) | 1.0 [0-1] | 1.0 [0-1] | 1.0 [0-1] | 5/2/17 p=0.453 | 5/2/17 p=0.453 |

## Arrivals 0 (12 triples)

| measure | communal | shared | private | shared vs communal (more/less/tie p) | shared vs private (more/less/tie p) |
|---|---|---|---|---|---|
| market trades, all goods (6y total) | 0.0 [0-0] | 149.5 [2-485] | 510.5 [0-1507] | 12/0/0 p=0.0 | 3/9/0 p=0.146 |
|   of which food | 0.0 [0-0] | 0.0 [0-0] | 0.0 [0-0] | 0/0/12 p=1.0 | 0/0/12 p=1.0 |
|   of which wood | 0.0 [0-0] | 148.5 [2-456] | 486.0 [0-1447] | 12/0/0 p=0.0 | 3/9/0 p=0.146 |
|   of which tools | 0.0 [0-0] | 8.5 [0-98] | 35.0 [0-117] | 10/0/2 p=0.002 | 3/9/0 p=0.146 |
| people year 1 | 24.0 [0-36] | 22.0 [15-31] | 13.0 [3-22] | 3/7/2 p=0.344 | 10/1/1 p=0.012 |
| people year 3 | 35.0 [0-73] | 39.5 [13-70] | 15.5 [0-31] | 7/5/0 p=0.774 | 11/1/0 p=0.006 |
| people year 6 (end) | 11.5 [0-145] | 64.5 [0-95] | 19.0 [0-44] | 8/4/0 p=0.388 | 9/3/0 p=0.146 |
| peak people | 42.0 [0-145] | 71.5 [23-102] | 24.5 [8-44] | 8/4/0 p=0.388 | 12/0/0 p=0.0 |
| deaths (6y) | 6.5 [0-39] | 12.5 [0-41] | 2.5 [1-9] | 6/5/1 p=1.0 | 10/1/1 p=0.012 |
|   hunger deaths | 2.0 [0-11] | 2.0 [0-26] | 2.0 [0-4] | 3/5/4 p=0.727 | 6/2/4 p=0.289 |
| departures (6y, people) | 22.5 [0-59] | 27.0 [5-52] | 10.5 [4-45] | 6/6/0 p=1.0 | 8/3/1 p=0.227 |
|   hunger departures | 8.5 [0-53] | 19.5 [4-49] | 8.5 [2-45] | 7/5/0 p=0.774 | 8/4/0 p=0.388 |
|   cold departures | 0.0 [0-17] | 1.5 [0-19] | 0.0 [0-4] | 4/4/4 p=1.0 | 6/1/5 p=0.125 |
| cold family-days (6y) | 719.5 [0-8110] | 2205.5 [162-4929] | 554.0 [40-1387] | 9/3/0 p=0.146 | 9/3/0 p=0.146 |
| short (hungry) family-days (6y) | 858.5 [59-4404] | 1690.0 [494-7371] | 1027.5 [258-2284] | 6/6/0 p=1.0 | 7/5/0 p=0.774 |
| farms by hand in winter (mean) | 0.0 [0.0-0.8333333333333334] | 0.25 [0.0-2.75] | 0.12 [0.0-0.5833333333333334] | 7/0/5 p=0.016 | 7/4/1 p=0.549 |
| tools per working adult (end) | 0.0 [0.0-339.0] | 2.95 [0.07-32.07] | 3.87 [0.5-21.0] | 9/3/0 p=0.146 | 8/4/0 p=0.388 |
| food ratio 365d (end) | 0.69 [0.447-1.362] | 0.88 [0.549-1.14] | 0.92 [0.571-1.168] | 7/5/0 p=0.774 | 7/5/0 p=0.774 |
| families' share of food (mean of seasons) | 0.0 [0.0-0.007754506848306392] | 0.46 [0.25614296241177587-0.8852225987676627] | 0.92 [0.767370382896914-0.9805031384342504] | 12/0/0 p=0.0 | 0/12/0 p=0.0 |
| families' share of wood | 0.02 [0.0-0.6259403463483587] | 0.77 [0.41295088114978556-0.9215275884109433] | 0.8 [0.5016680145237166-0.9848249999115453] | 12/0/0 p=0.0 | 4/8/0 p=0.388 |
| families' share of tools | 0.0 [0.0-0.007527352337004926] | 0.51 [0.24663874137182407-0.8055555555555556] | 0.65 [0.0-0.8861500732458163] | 12/0/0 p=0.0 | 4/8/0 p=0.388 |
| first LIMIT day | 179.0 [119-809] | 179.0 [89-809] | 194.0 [59-1259] | 1/3/8 p=0.625 | 5/6/1 p=1.0 |
| collapse (share of runs) | 1.0 [0-1] | 1.0 [0-1] | 1.0 [0-1] | 3/2/7 p=1.0 | 2/2/8 p=1.0 |

## Arrivals 2 (12 triples)

| measure | communal | shared | private | shared vs communal (more/less/tie p) | shared vs private (more/less/tie p) |
|---|---|---|---|---|---|
| market trades, all goods (6y total) | 0.0 [0-0] | 146.5 [0-609] | 1130.5 [0-1712] | 11/0/1 p=0.001 | 0/11/1 p=0.001 |
|   of which food | 0.0 [0-0] | 0.0 [0-0] | 0.0 [0-0] | 0/0/12 p=1.0 | 0/0/12 p=1.0 |
|   of which wood | 0.0 [0-0] | 145.5 [0-536] | 1007.5 [0-1617] | 11/0/1 p=0.001 | 0/11/1 p=0.001 |
|   of which tools | 0.0 [0-0] | 7.5 [0-73] | 70.5 [0-161] | 9/0/3 p=0.004 | 0/11/1 p=0.001 |
| people year 1 | 37.0 [6-52] | 31.0 [14-53] | 23.0 [10-38] | 5/7/0 p=0.774 | 11/1/0 p=0.006 |
| people year 3 | 111.0 [1-172] | 67.5 [0-177] | 35.0 [0-127] | 4/8/0 p=0.388 | 9/2/1 p=0.065 |
| people year 6 (end) | 15.0 [0-410] | 18.5 [0-355] | 41.5 [0-175] | 4/7/1 p=0.549 | 4/7/1 p=0.549 |
| peak people | 151.0 [22-410] | 89.0 [14-355] | 49.0 [20-227] | 4/8/0 p=0.388 | 9/3/0 p=0.146 |
| deaths (6y) | 32.0 [8-124] | 28.0 [2-131] | 8.0 [2-29] | 3/9/0 p=0.146 | 9/1/2 p=0.021 |
|   hunger deaths | 19.0 [0-56] | 7.5 [1-96] | 2.0 [0-22] | 4/6/2 p=0.754 | 10/1/1 p=0.012 |
| departures (6y, people) | 48.0 [12-84] | 53.0 [20-95] | 47.5 [12-67] | 8/4/0 p=0.388 | 9/3/0 p=0.146 |
|   hunger departures | 30.0 [0-61] | 44.0 [4-84] | 33.0 [7-52] | 9/2/1 p=0.065 | 8/4/0 p=0.388 |
|   cold departures | 8.5 [0-48] | 10.0 [0-49] | 5.5 [0-23] | 7/4/1 p=0.549 | 7/3/2 p=0.344 |
| cold family-days (6y) | 15056.0 [0-34532] | 6456.5 [498-17156] | 2986.0 [813-7891] | 4/8/0 p=0.388 | 9/3/0 p=0.146 |
| short (hungry) family-days (6y) | 6935.5 [958-18937] | 6163.5 [958-21882] | 2737.5 [1000-10731] | 5/7/0 p=0.774 | 9/3/0 p=0.146 |
| farms by hand in winter (mean) | 1.04 [0.0-3.9166666666666665] | 1.33 [0.0-5.916666666666667] | 0.79 [0.0-3.6666666666666665] | 6/5/1 p=1.0 | 7/3/2 p=0.344 |
| tools per working adult (end) | 0.0 [0.0-8.52] | 0.71 [0.0-3.05] | 1.69 [0.0-9.75] | 8/1/3 p=0.039 | 4/8/0 p=0.388 |
| food ratio 365d (end) | 0.78 [0.408-1.165] | 0.8 [0.516-1.065] | 0.89 [0.605-1.233] | 6/6/0 p=1.0 | 3/9/0 p=0.146 |
| families' share of food (mean of seasons) | 0.0 [0.0-0.0005252794890603542] | 0.51 [0.25492417440931264-0.8807259361022256] | 0.93 [0.8174522831146462-0.982566338591914] | 12/0/0 p=0.0 | 0/12/0 p=0.0 |
| families' share of wood | 0.17 [0.0-0.5451305105132002] | 0.76 [0.7114003045048174-0.9321966158337482] | 0.85 [0.6242686702094555-0.9682616420995401] | 12/0/0 p=0.0 | 3/9/0 p=0.146 |
| families' share of tools | 0.0 [0.0-0.2] | 0.59 [0.1936718729357935-0.7566741975586677] | 0.72 [0.2-0.8760727908455181] | 12/0/0 p=0.0 | 2/10/0 p=0.039 |
| first LIMIT day | 719.0 [149-1379] | 314.0 [119-1139] | 239.0 [59-1019] | 2/8/2 p=0.109 | 7/3/2 p=0.344 |
| collapse (share of runs) | 1.0 [0-1] | 1.0 [0-1] | 1.0 [0-1] | 2/0/10 p=0.5 | 3/0/9 p=0.25 |

## Environment balanced (8 triples)

| measure | communal | shared | private | shared vs communal (more/less/tie p) | shared vs private (more/less/tie p) |
|---|---|---|---|---|---|
| market trades, all goods (6y total) | 0.0 [0-0] | 162.5 [6-476] | 647.0 [119-1507] | 8/0/0 p=0.008 | 2/6/0 p=0.289 |
|   of which food | 0.0 [0-0] | 0.0 [0-0] | 0.0 [0-0] | 0/0/8 p=1.0 | 0/0/8 p=1.0 |
|   of which wood | 0.0 [0-0] | 155.5 [2-456] | 575.0 [99-1447] | 8/0/0 p=0.008 | 2/6/0 p=0.289 |
|   of which tools | 0.0 [0-0] | 10.5 [0-36] | 58.5 [20-136] | 7/0/1 p=0.016 | 1/7/0 p=0.07 |
| people year 1 | 26.0 [8-46] | 25.0 [15-53] | 18.0 [7-33] | 4/4/0 p=1.0 | 8/0/0 p=0.008 |
| people year 3 | 41.5 [1-172] | 30.0 [7-177] | 23.5 [7-127] | 3/5/0 p=0.727 | 6/2/0 p=0.289 |
| people year 6 (end) | 2.0 [0-127] | 20.5 [0-144] | 21.0 [11-81] | 5/2/1 p=0.453 | 4/4/0 p=1.0 |
| peak people | 73.5 [11-172] | 54.5 [28-270] | 33.5 [11-127] | 3/5/0 p=0.727 | 7/1/0 p=0.07 |
| deaths (6y) | 21.0 [1-124] | 17.5 [3-131] | 6.0 [2-28] | 4/4/0 p=1.0 | 7/0/1 p=0.016 |
|   hunger deaths | 13.0 [0-56] | 6.5 [1-96] | 2.0 [0-9] | 3/3/2 p=1.0 | 6/1/1 p=0.125 |
| departures (6y, people) | 31.5 [6-84] | 46.5 [5-90] | 41.0 [4-57] | 5/3/0 p=0.727 | 5/2/1 p=0.453 |
|   hunger departures | 30.0 [0-48] | 34.5 [5-73] | 30.0 [4-52] | 7/0/1 p=0.016 | 5/3/0 p=0.727 |
|   cold departures | 0.5 [0-48] | 6.5 [0-19] | 4.5 [0-16] | 3/3/2 p=1.0 | 3/3/2 p=1.0 |
| cold family-days (6y) | 2693.0 [0-22395] | 3555.0 [1837-17156] | 2124.5 [434-6063] | 6/2/0 p=0.289 | 7/1/0 p=0.07 |
| short (hungry) family-days (6y) | 3785.5 [167-15309] | 3768.0 [549-21882] | 1859.5 [381-3814] | 4/4/0 p=1.0 | 5/3/0 p=0.727 |
| farms by hand in winter (mean) | 0.59 [0.0-3.9166666666666665] | 0.96 [0.16666666666666666-5.916666666666667] | 0.38 [0.08333333333333333-3.6666666666666665] | 6/2/0 p=0.289 | 5/2/1 p=0.453 |
| tools per working adult (end) | 0.0 [0.0-339.0] | 0.54 [0.0-3.0] | 1.46 [0.0-7.91] | 5/1/2 p=0.219 | 3/5/0 p=0.727 |
| food ratio 365d (end) | 0.7 [0.408-1.362] | 0.73 [0.516-1.105] | 0.88 [0.678-1.037] | 5/3/0 p=0.727 | 3/5/0 p=0.727 |
| families' share of food (mean of seasons) | 0.0 [0.0-0.000642791551882461] | 0.47 [0.25492417440931264-0.8807259361022256] | 0.92 [0.8236191174234081-0.982566338591914] | 8/0/0 p=0.008 | 0/8/0 p=0.008 |
| families' share of wood | 0.01 [0.0-0.6259403463483587] | 0.8 [0.5207745645141838-0.9321966158337482] | 0.87 [0.5190221046863464-0.909000710524841] | 8/0/0 p=0.008 | 3/5/0 p=0.727 |
| families' share of tools | 0.0 [0.0-0.1624349953181734] | 0.54 [0.30113252385713557-0.7423600663580163] | 0.75 [0.48474882366203226-0.8760727908455181] | 8/0/0 p=0.008 | 1/7/0 p=0.07 |
| first LIMIT day | 179.0 [119-929] | 179.0 [89-359] | 179.0 [59-1259] | 0/4/4 p=0.125 | 4/3/1 p=1.0 |
| collapse (share of runs) | 1.0 [0-1] | 1.0 [0-1] | 1.0 [0-1] | 2/1/5 p=1.0 | 2/1/5 p=1.0 |

## Environment forested (8 triples)

| measure | communal | shared | private | shared vs communal (more/less/tie p) | shared vs private (more/less/tie p) |
|---|---|---|---|---|---|
| market trades, all goods (6y total) | 0.0 [0-0] | 182.0 [55-311] | 869.0 [465-1689] | 8/0/0 p=0.008 | 0/8/0 p=0.008 |
|   of which food | 0.0 [0-0] | 0.0 [0-0] | 0.0 [0-0] | 0/0/8 p=1.0 | 0/0/8 p=1.0 |
|   of which wood | 0.0 [0-0] | 178.5 [54-298] | 818.0 [350-1600] | 8/0/0 p=0.008 | 0/8/0 p=0.008 |
|   of which tools | 0.0 [0-0] | 10.0 [0-21] | 77.0 [11-149] | 6/0/2 p=0.031 | 0/8/0 p=0.008 |
| people year 1 | 26.5 [20-52] | 30.5 [16-45] | 15.5 [3-38] | 2/4/2 p=0.688 | 6/2/0 p=0.289 |
| people year 3 | 61.5 [23-157] | 63.0 [39-105] | 18.0 [10-97] | 3/5/0 p=0.727 | 8/0/0 p=0.008 |
| people year 6 (end) | 51.5 [2-410] | 42.5 [4-355] | 37.0 [16-175] | 2/6/0 p=0.289 | 3/5/0 p=0.727 |
| peak people | 102.0 [30-410] | 77.5 [60-355] | 41.5 [18-227] | 4/4/0 p=1.0 | 7/1/0 p=0.07 |
| deaths (6y) | 14.0 [0-122] | 22.5 [0-41] | 4.5 [1-29] | 3/4/1 p=1.0 | 6/2/0 p=0.289 |
|   hunger deaths | 10.0 [0-30] | 5.0 [0-29] | 1.5 [0-22] | 2/4/2 p=0.688 | 6/1/1 p=0.125 |
| departures (6y, people) | 35.5 [10-74] | 47.5 [10-95] | 25.0 [4-51] | 6/2/0 p=0.289 | 6/2/0 p=0.289 |
|   hunger departures | 22.5 [0-61] | 38.0 [4-84] | 19.0 [2-51] | 6/2/0 p=0.289 | 7/1/0 p=0.07 |
|   cold departures | 5.0 [0-40] | 10.0 [0-49] | 0.0 [0-16] | 5/2/1 p=0.453 | 6/0/2 p=0.031 |
| cold family-days (6y) | 2033.5 [109-34532] | 4208.5 [162-9328] | 1303.0 [108-3585] | 4/4/0 p=1.0 | 6/2/0 p=0.289 |
| short (hungry) family-days (6y) | 3670.5 [59-16542] | 4034.0 [494-11493] | 1887.0 [611-10731] | 3/5/0 p=0.727 | 6/2/0 p=0.289 |
| farms by hand in winter (mean) | 0.17 [0.0-2.6666666666666665] | 0.92 [0.0-2.75] | 0.54 [0.0-3.25] | 3/1/4 p=0.625 | 5/3/0 p=0.727 |
| tools per working adult (end) | 0.0 [0.0-65.75] | 2.33 [0.5-32.07] | 3.02 [0.45-9.75] | 7/1/0 p=0.07 | 6/2/0 p=0.289 |
| food ratio 365d (end) | 0.9 [0.468-1.208] | 0.82 [0.566-1.14] | 0.9 [0.693-1.233] | 4/4/0 p=1.0 | 4/4/0 p=1.0 |
| families' share of food (mean of seasons) | 0.0 [0.0-0.005220883534136547] | 0.48 [0.25614296241177587-0.8852225987676627] | 0.93 [0.767370382896914-0.9749352143150242] | 8/0/0 p=0.008 | 0/8/0 p=0.008 |
| families' share of wood | 0.13 [0.0-0.5451305105132002] | 0.75 [0.5320728681061643-0.9060712324091402] | 0.8 [0.5648183324313137-0.9682616420995401] | 8/0/0 p=0.008 | 1/7/0 p=0.07 |
| families' share of tools | 0.0 [0.0-0.14285714285714285] | 0.59 [0.1936718729357935-0.7566741975586677] | 0.77 [0.559332440956204-0.8861500732458163] | 8/0/0 p=0.008 | 1/7/0 p=0.07 |
| first LIMIT day | 434.0 [149-1019] | 629.0 [179-1139] | 194.0 [59-839] | 3/2/3 p=1.0 | 6/2/0 p=0.289 |
| collapse (share of runs) | 1.0 [0-1] | 1.0 [0-1] | 1.0 [0-1] | 2/1/5 p=1.0 | 1/0/7 p=1.0 |

## Environment fertile_valley (8 triples)

| measure | communal | shared | private | shared vs communal (more/less/tie p) | shared vs private (more/less/tie p) |
|---|---|---|---|---|---|
| market trades, all goods (6y total) | 0.0 [0-0] | 107.5 [0-609] | 395.5 [0-1712] | 7/0/1 p=0.016 | 1/6/1 p=0.125 |
|   of which food | 0.0 [0-0] | 0.0 [0-0] | 0.0 [0-0] | 0/0/8 p=1.0 | 0/0/8 p=1.0 |
|   of which wood | 0.0 [0-0] | 103.5 [0-536] | 384.5 [0-1617] | 7/0/1 p=0.016 | 1/6/1 p=0.125 |
|   of which tools | 0.0 [0-0] | 4.0 [0-98] | 24.0 [0-161] | 6/0/2 p=0.031 | 2/5/1 p=0.453 |
| people year 1 | 24.0 [0-51] | 22.5 [14-48] | 12.0 [8-25] | 2/6/0 p=0.289 | 7/0/1 p=0.016 |
| people year 3 | 36.5 [0-170] | 39.0 [0-146] | 14.0 [0-86] | 5/3/0 p=0.727 | 6/1/1 p=0.125 |
| people year 6 (end) | 13.0 [0-360] | 85.0 [0-299] | 23.0 [0-136] | 5/3/0 p=0.727 | 6/1/1 p=0.125 |
| peak people | 55.5 [0-360] | 94.5 [14-299] | 28.5 [8-136] | 5/3/0 p=0.727 | 7/1/0 p=0.07 |
| deaths (6y) | 9.5 [2-107] | 14.5 [2-81] | 3.5 [2-17] | 2/6/0 p=0.289 | 6/0/2 p=0.031 |
|   hunger deaths | 3.0 [0-50] | 2.0 [0-62] | 2.0 [0-7] | 2/4/2 p=0.688 | 4/1/3 p=0.375 |
| departures (6y, people) | 33.5 [0-58] | 22.5 [6-81] | 17.5 [6-67] | 3/5/0 p=0.727 | 6/2/0 p=0.289 |
|   hunger departures | 23.0 [0-40] | 16.0 [6-55] | 17.5 [4-42] | 3/5/0 p=0.727 | 4/4/0 p=1.0 |
|   cold departures | 4.5 [0-18] | 2.0 [0-26] | 0.0 [0-23] | 3/3/2 p=1.0 | 4/1/3 p=0.375 |
| cold family-days (6y) | 3570.0 [0-27366] | 3313.5 [498-15580] | 980.0 [40-7891] | 3/5/0 p=0.727 | 5/3/0 p=0.727 |
| short (hungry) family-days (6y) | 2022.5 [625-18937] | 1668.0 [573-16663] | 1690.5 [258-5866] | 4/4/0 p=1.0 | 5/3/0 p=0.727 |
| farms by hand in winter (mean) | 0.17 [0.0-2.5] | 0.42 [0.0-3.9166666666666665] | 0.0 [0.0-1.0] | 4/2/2 p=0.688 | 4/2/2 p=0.688 |
| tools per working adult (end) | 0.0 [0.0-86.67] | 2.66 [0.0-9.4] | 4.52 [0.0-21.0] | 5/2/1 p=0.453 | 3/5/0 p=0.727 |
| food ratio 365d (end) | 0.76 [0.495-1.153] | 0.87 [0.676-1.048] | 0.91 [0.571-1.191] | 4/4/0 p=1.0 | 3/5/0 p=0.727 |
| families' share of food (mean of seasons) | 0.0 [0.0-0.007754506848306392] | 0.5 [0.25979875816447734-0.8635333475415795] | 0.93 [0.8612972970605304-0.9805031384342504] | 8/0/0 p=0.008 | 0/8/0 p=0.008 |
| families' share of wood | 0.03 [0.0-0.28713421599139616] | 0.8 [0.41295088114978556-0.9193368454352587] | 0.79 [0.5016680145237166-0.9848249999115453] | 8/0/0 p=0.008 | 3/5/0 p=0.727 |
| families' share of tools | 0.0 [0.0-0.2] | 0.43 [0.24663874137182407-0.8055555555555556] | 0.57 [0.0-0.7113835782119853] | 8/0/0 p=0.008 | 4/4/0 p=1.0 |
| first LIMIT day | 329.0 [179-1379] | 179.0 [149-689] | 239.0 [59-809] | 0/5/3 p=0.062 | 2/4/2 p=0.688 |
| collapse (share of runs) | 1.0 [0-1] | 1.0 [0-1] | 1.0 [0-1] | 1/0/7 p=1.0 | 2/1/5 p=1.0 |

## Which preset has the most people at year 6, per condition (dominance check)

| arrivals | env | n | communal | shared | private | best preset by wins |
|---|---|---|---|---|---|---|
| 0 | balanced | 4 | 40.5 | 41.0 | 12.5 | communal 2, shared 2, private 0 |
| 0 | forested | 4 | 35.5 | 42.5 | 26.5 | communal 2, shared 2, private 0 |
| 0 | fertile_valley | 4 | 3.0 | 85.0 | 18.0 | communal 0, shared 4, private 0 |
| 2 | balanced | 4 | 2.0 | 18.5 | 36.0 | communal 0, shared 1, private 3 |
| 2 | forested | 4 | 132.5 | 38.5 | 75.5 | communal 3, shared 0, private 1 |
| 2 | fertile_valley | 4 | 116.5 | 72.5 | 39.5 | communal 2, shared 1, private 1 |

## Per-site end people (year 6) and collapse flag

| site | communal | shared | private |
|---|---|---|---|
| a0 balanced s0 | 0 (peak 22, first arrivals_no_empty_house@179, trades 0) | 67 (peak 67, first arrivals_no_empty_house@179, trades 476) | 11 (peak 11, first arrivals_food_shortage@299, trades 474) |
| a0 balanced s1 | 127 (peak 127, first arrivals_no_empty_house@179, trades 0) | 71 (peak 96, first arrivals_no_empty_house@179, trades 130) | 44 (peak 44, first arrivals_no_empty_house@1259, trades 721) |
| a0 balanced s2 | 0 (peak 11, first collapse@119, trades 0) | 15 (peak 30, first cold_hearths@89, trades 140) | 14 (peak 26, first cold_hearths@59, trades 1507) |
| a0 balanced s3 | 81 (peak 81, first arrivals_no_empty_house@179, trades 0) | 0 (peak 43, first arrivals_no_empty_house@179, trades 389) | 11 (peak 22, first cold_hearths@59, trades 119) |
| a0 fertile_valley s0 | 0 (peak 29, first arrivals_no_empty_house@179, trades 0) | 16 (peak 23, first arrivals_no_empty_house@179, trades 103) | 0 (peak 8, first arrivals_no_empty_house@179, trades 0) |
| a0 fertile_valley s1 | 6 (peak 28, first arrivals_no_empty_house@509, trades 0) | 95 (peak 95, first collapse@179, trades 485) | 24 (peak 24, first arrivals_food_production_too_low@449, trades 698) |
| a0 fertile_valley s2 | 0 (peak 0, first collapse@209, trades 0) | 76 (peak 76, first collapse@179, trades 110) | 14 (peak 36, first arrivals_no_empty_house@809, trades 373) |
| a0 fertile_valley s3 | 60 (peak 82, first arrivals_no_empty_house@179, trades 0) | 94 (peak 94, first arrivals_no_empty_house@179, trades 2) | 22 (peak 22, first cold_hearths@89, trades 418) |
| a0 forested s0 | 17 (peak 30, first arrivals_no_empty_house@179, trades 0) | 79 (peak 79, first cold_hearths@719, trades 311) | 16 (peak 18, first arrivals_no_empty_house@179, trades 467) |
| a0 forested s1 | 2 (peak 58, first arrivals_no_empty_house@179, trades 0) | 62 (peak 64, first arrivals_no_empty_house@179, trades 205) | 28 (peak 41, first collapse@149, trades 547) |
| a0 forested s2 | 145 (peak 145, first arrivals_no_empty_house@809, trades 0) | 18 (peak 102, first arrivals_no_empty_house@809, trades 55) | 42 (peak 42, first arrivals_no_empty_house@839, trades 833) |
| a0 forested s3 | 54 (peak 54, first arrivals_no_empty_house@179, trades 0) | 23 (peak 60, first arrivals_no_empty_house@179, trades 159) | 25 (peak 25, first collapse@209, trades 905) |
| a2 balanced s0 | 0 (peak 66, first arrivals_food_shortage@929, trades 0) | 26 (peak 28, first cold_hearths@329, trades 6) | 28 (peak 39, first cold_hearths@329, trades 573) |
| a2 balanced s1 | 0 (peak 41, first arrivals_food_shortage@659, trades 0) | 144 (peak 270, first arrivals_no_empty_house@359, trades 185) | 81 (peak 127, first cold_hearths@1019, trades 1150) |
| a2 balanced s2 | 4 (peak 94, first collapse@179, trades 0) | 4 (peak 37, first collapse@179, trades 260) | 11 (peak 28, first cold_hearths@59, trades 452) |
| a2 balanced s3 | 8 (peak 172, first arrivals_no_empty_house@749, trades 0) | 11 (peak 66, first collapse@119, trades 20) | 44 (peak 44, first cold_hearths@59, trades 1111) |
| a2 fertile_valley s0 | 4 (peak 22, first collapse@449, trades 0) | 0 (peak 14, first cold_hearths@299, trades 0) | 0 (peak 20, first cold_hearths@299, trades 0) |
| a2 fertile_valley s1 | 360 (peak 360, first cold_hearths@1379, trades 0) | 140 (peak 140, first collapse@149, trades 609) | 46 (peak 98, first collapse@179, trades 1712) |
| a2 fertile_valley s2 | 213 (peak 213, first collapse@179, trades 0) | 299 (peak 299, first collapse@179, trades 105) | 136 (peak 136, first arrivals_food_shortage@509, trades 1670) |
| a2 fertile_valley s3 | 20 (peak 145, first arrivals_no_families_in_region@899, trades 0) | 5 (peak 146, first cold_hearths@689, trades 134) | 33 (peak 33, first cold_hearths@59, trades 332) |
| a2 forested s0 | 216 (peak 216, first cold_hearths@1019, trades 0) | 71 (peak 102, first arrivals_food_shortage@809, trades 272) | 112 (peak 112, first cold_hearths@299, trades 1157) |
| a2 forested s1 | 10 (peak 59, first collapse@149, trades 0) | 6 (peak 76, first collapse@179, trades 239) | 35 (peak 54, first collapse@149, trades 465) |
| a2 forested s2 | 410 (peak 410, first arrivals_no_empty_house@809, trades 0) | 355 (peak 355, first arrivals_no_empty_house@1139, trades 159) | 175 (peak 227, first cold_hearths@329, trades 1689) |
| a2 forested s3 | 49 (peak 157, first cold_hearths@689, trades 0) | 4 (peak 72, first arrivals_no_empty_house@539, trades 130) | 39 (peak 39, first cold_hearths@59, trades 1323) |
