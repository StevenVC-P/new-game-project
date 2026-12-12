# Family market: matched measure

Design: `docs/MARKET_MODEL.md`. Branch `feature/family-market`, worktree `ngg-market`. Tools: `docs/market/tools/` (`batch.ps1`, `digest.py`). Raw logs in `test-logs/market/` (not committed).

## Design (set before running)

Three arms on the same towns, one run per arm per town, paired:
- **BASE:** the build's defaults (SprintDefaults on, as the playtest plays).
- **M1:** + `family_market`. Families reckon food, wood and tools over their values' horizon; no price is capped.
- **M2:** + `family_market`, `market_work`. Work choice also reads market prices, in place of the "others already make it" head counts.

Five site kinds (balanced, forested, fertile_valley, marginal, rocky_highland) × starts 0–2 = 15 towns; natural growth (no arrivals stressor); the growth stand-in; 6 years; `tests/sim/growth_pressure_check.gd --yearly --seasonal`.

### Targets

Safety, for M1 and M2 against BASE:
- people at year 6 within −5% in total;
- no more towns emptied;
- hunger deaths higher in no more than half the towns.

Effect:
- **M1:** prices leave the old 0.5–2× band for some good in at least a third of towns (the cap is gone and families' demand differs from the fixed rules). No outcome target: M1 changes what families bring to market, not what they make.
- **M2:** more working toolmakers at year 6 in at least 9 of 15 towns than BASE, and more tools in store. The tools wall is where grown towns collapse; if dear tools draw families to toolmaking, it shows here.

A result that misses its target is reported as missed, with what the logs show about why.

## Results (2026-12-12, code c290520)

45 runs, all exit 0, no script errors. Runs started while an unrelated M3 edit sat uncommitted in this worktree (13:41 to 13:53) were deleted and run again on the committed code, so every log below is c290520. Towns are small: 6-year median 25 to 43 people. Paired exact sign tests; with 15 towns, nothing below is significant (every p > 0.14).

| | BASE | M1 | M2 |
|---|---|---|---|
| Towns alive at year 6 | 12 | 13 | 12 |
| People at year 6 (total / median) | 663 / 30 | 552 / 43 | 535 / 25 |
| Deaths (hunger, cold) | 160 (93, 35) | 183 (115, 29) | 137 (78, 24) |
| Departures (people) | 381 | 444 | 377 |
| Hungry family-days | 36,717 | 44,772 | 36,150 |
| Cold family-days | 21,372 | 25,153 | 20,426 |
| Working toolmakers at year 6 | 21 | 21 | 21 |
| Tools in store at year 6 | 2,614 | 1,535 | 2,063 |
| Tools made | 18,785 | 17,668 | 15,659 |
| Towns with a price outside 0.5–2× its worth | 0 | 12 | 8 |

### Against the targets

| Target | M1 | M2 |
|---|---|---|
| People within −5% | **missed:** −16.7% (lower in 9, higher in 4; p = 0.27) | **missed:** −19.3% (lower in 7, higher in 6; p = 1.0) |
| No more towns emptied | met (13 alive against 12) | met (12 against 12) |
| Hunger deaths higher in no more than half | **missed:** hunger deaths 93 → 115; deaths higher in 9 of 15 | met: hunger deaths 93 → 78 |
| Prices leave the old band in a third of towns | met: 12 of 15 | (no target) 8 of 15 |
| More toolmakers in 9 of 15 towns, more tools | — | **missed:** toolmakers higher in 5, lower in 5; tools −21% |

### Readings

1. **The old cap hid a glut.** In BASE, tools sat on the 0.5× floor in 8 of 15 towns at year 6: far more tools were offered than wanted, and the price could fall no further. Uncapped, tools fall to 0.23–0.66 of their worth in those towns and rise to 2.3–4.9 in two. Prices now say what is scarce, which the cap prevented.
2. **M1 costs people and adds hunger and cold.** Hungry family-days rise 22% and cold 18%, departures 17%. A likely cause, not verified: under the horizon keep, a family that plans 6 or 12 months keeps that much food back, so fewer families have food to spare to buy from a hungry family selling goods (`TownMarket.sell_for_food` needs buyers with food beyond their keep). The harness doesn't record emergency sales; tracing them is the next check.
3. **M2 undoes most of M1's harm,** with hunger and cold back to BASE and fewer deaths, **but it doesn't draw families to toolmaking.** Toolmakers stay at 21, and tools made fall 17%. Where tools are cheap (most towns), the price term pushes families away from toolmaking, which is what supply following price should do in a glut. The towns where the tools wall bites are not the ones these 6-year natural-growth runs reach: they stay small.
4. **People at year 6 move opposite ways in total and median** (M1: total −17%, median 30 → 43): a few large towns drive the totals. With 15 towns, these runs can't separate the change from site luck.

### What this means

Neither milestone is ready to become the default. M1 does what it was built to do (prices float, families reckon their own needs), and the cap's removal shows real gluts, but the horizon keep starves the emergency food-for-goods trade or something like it. Next steps, in order:
1. Trace emergency sales and food budgets in M1 against BASE on the towns that lost most (one run each), to confirm or refute reading 2.
2. If confirmed: a family's food keep for buying stays its horizon, but a hungry neighbour's sale is weighed against its spare beyond a shorter keep (as kin help works), or food keep follows the horizon only up to the next harvest.
3. Then a larger matched run (30 towns, boom and natural) that reaches the tools wall, for M2's toolmaker target.
