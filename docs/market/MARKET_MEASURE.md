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

## C1: the trace and the fix (2026-12-13, code on feature/c1-market)

**The trace refuted the starving-buyers reading.** Under both BASE and M1, only 0 to 5 families can pay food at market at any year's end. BASE's emergency sales grow later than M1's, but only because its towns are still alive then.

**What the worst towns actually show.** Each run is one town, BASE against M1, with the harness's new market trace (tool flows by cause, occupations).
- *fertile_valley_s2:* under free prices wood falls to 0.12–0.5 food (BASE: 0.8–2.8, held up by the floor). The toolmaker makes 256 and 348 tools in years 2–3 (BASE: 104, 197). A carver and a sculptor take up work, and in year 4 they use 257 of the store's tools. The toolmaker's own workshop goes short of upkeep, so output falls (348 → 120 a year) and farms go to hand work. The food ratio drops to 0.52, and people fall from 59 to 12. BASE never gets a carver here.
- *Across the first 15 towns:* 9 end with carvers or sculptors under M1, against 5 under BASE.

**The fix: work's worth** (meta `market_worth`, `FamilyMarket.inputs_outworth`). No family uses up inputs that fetch more at market than its goods are worth. Inputs are valued at their last market price. The output is valued at the higher of its market price and its worth, so a workshop never stalls on the stale price of a good no one offers. It works through prices only, with no cap or floor.
- *The data:* at worth, carving destroys value (carvings 8 against a tool 10 and wood 1.5), so carving pays only when tools are cheap. Every other workshop makes goods worth more than its inputs.

**What did not help.** In the two worst towns:
- a stand-in that turns on the tool reserve (W1) when it unlocks (`--winter=tools`) fails the same way: the reserve unlocks after the drain, and a carver's own tools are outside it;
- the worth rule alone saves neither town.

Single towns tip either way, so the decision needs the larger measure.

### The 30-town measure (5 environments × 6 starts, 6 years, natural growth, growth stand-in)

| Arm | People | Hunger deaths | Departures | Toolmakers | Tools | Alive |
|---|---|---|---|---|---|---|
| BASE | 1000 | 125 | 704 | 33 | 4419 | 20/30 |
| M1W (family_market + market_worth) | 1070 (+7%) | 125 | 694 | 30 | 4015 | 20/30 |
| M2W (+ market_work) | 1160 (+16%) | 81 (−35%) | 581 (−17%) | 42 (+27%) | 7935 (+80%) | 20/30 |

- *Significance:* none of these is significant by a paired sign test (M2W people higher in 14 towns, lower in 7, p = 0.19).
- *Direction:* nothing moved the wrong way, where M1 without the rule had cost 17% of people on 15 towns.

### Balance review and the crash towns (2026-12-13)

**What the measure supports:** M2W is not harmful on average, and it merits a larger test. It does not support making M2W the default.
- *10 of the 30 towns fail in every arm,* so "alive 20/30" means the 20 viable ones.
- *Three towns carry the +16%:* forested_s2 +84, balanced_s1 +57, forested_s3 +57. Without them the net is negative. Several of the gains are recoveries from tiny BASE towns.
- *The +80% tools is about 8 towns' unused piles,* the same glut that started the trouble.
- *No targets or weights were fixed before this run,* and no `run.txt` records the commit. The batch ran from 15c4228.

**Four towns still lose their tools under M2W.** Traced from these logs:
- *fertile_valley_s2:* sculptors use 231 and 146 tools in years 4–5. Statues are worth 25, more than a tool plus cut stone, so the worth rule allows sculpting.
- *marginal_s0:* carvers use 329 tools in year 4 while the market prices tools at 1.15–2.39. The price is set by families' own tools, while the carvers draw the community's: 180 → 3.
- *forested_s0:* there are no carvers. A short glut drives tools under their worth (2.7), the only toolmaker reads that and leaves the trade (M2), and the tools run out.
- *balanced_s0:* short of tools from year 1 in both arms. Under M2W the toolmakers stand idle at a price of 14–21, and the town falls to 8.

**The common cause:** the market sees only what families hold. Under the shared compact, the community holds most of the town's tools (BASE marginal_s0: 916 of 1026), and workshops draw from it without a market. So the price can say "cheap" while the community's tools run out, and it can say "glut" to the only toolmaker. The next step is C1b: the community's store comes to market. It keeps its own needs and offers the rest, and workshops buy what they draw at the market's price. The worth rule cannot answer this alone.
- *Prices (median last):* tools 5.00 / 10.08 / 6.36, wood 2.17 / 0.94 / 0.93.


## C1b: the smoke run and its diagnosis (2026-12-13, feature/c1b-community-market)

The first C1b build (`community_market` with workshops paying for the community's inputs) was a disaster on the four crash towns (`test-logs/c1b_smoke`): marginal_s0 made no tool in six years, fertile_valley_s2 died in its second year, balanced_s0 fell to 5. Traced with `tests/sim/c1b_trace.gd` on the same seeds:

**marginal_s0: the toolmaker could never buy its first wood.** Its family (household 3) held 0 food of its own on every traced day of year 1, against a food keep of 60, so its market budget was 0 and `FamilyMarket.get_affordable_output` cut every day's output to 0. Under the shared compact a toolmaker's food is its share of what it makes, so a toolmaker that has made nothing can never pay: a lock, not a price. Under M2W the same family, also with 0 food, made tools from the community's wood from day 20. The founding tools were not sold: the community offered 10 of its 14 on day 0, but no tool traded all year (no family could pay). All 14 went to building (4) and upkeep (10), with nothing made to replace them.

**fertile_valley_s2: the community sold the hearths' winter wood in summer.** Its wood keep was only the hearths' reserve, which is 0 outside winter, so it offered 44–63 of its 54–78 wood from day 59 on, against a month of its hearths and toolmakers of 20–120 (`get_community_wood_target`). Wood read as a glut (0.56–0.76). And the community's one spare tool, against families wanting 40, priced tools at 31.62 (6× their worth) on day 29, where under M2W no tool was offered and no price existed until day 239. Under market_work the woodcutter turned toolmaker by day 119 and the quarry family by day 168; no wood was cut from day 117 to day 339. Winter began with the community holding 10 wood (0 by day 279; 327 cold family-days), the toolmaker stood idle without wood, tools ran out by day 309 and farms went short of upkeep. Food made fell from 941 in autumn to 409 in winter, against 713 eaten: that is the ~300 food. It was eaten, not paid out or carried off. Departures for cold and hunger followed (18 to 11 by day 359). With the workshops-pay half off the town fails the same way, so this half is the market's.

**What changed:**
- *The workshops-pay half is its own switch,* `community_inputs_paid` (needs `community_market`, off in every arm; the M2CP arm in `batch.ps1`). Besides the lock above, it double-charges under the shared compact, which already takes most of a workshop's output for supplying its inputs. The code stays.
- *The community's wood keep, when it sells, is the month it supplies* (`get_community_wood_target`). It still buys only to the hearths' reserve unless W2 is on: buying ahead is the player's W2 setting, not a hidden one.
- *Not changed:* the community's offer of tools beyond the protected reserve. No tools were lost to it, and W1 stays a player setting (owner, 2026-12-03).

**The smoke again** (`test-logs/c1b_smoke2`, table in `table.md` there; 6 years, natural growth, the growth stand-in; built by `docs/market/tools/year_table.py`). BASE and M2W match the first smoke row for row, so nothing changed with `community_market` off. People at the end of year 6:

| Town | BASE | M2W | M2C before | M2C now |
|---|---|---|---|---|
| balanced_s0 | 67 | 8 | emptied day 1199 | 12 |
| fertile_valley_s2 | 76 | 31 | emptied day 479 | emptied day 479 |
| forested_s0 | 79 | 31 | 43 | 73 |
| marginal_s0 | 114 | 46 | 35 | 61 |

- *Tools at the end of year 6 (the community's):* marginal 562 (323) / 71 (0) / 1057 (844); forested 463 (297) / 2 (0) / 0 (0); balanced 101 (51) / 0 / 0. In marginal, M2C's toolmakers now make 833 tools in year 6, and no carver ever works there.
- *M2C now beats M2W on three of the four towns, and is still below BASE on all four.* It is not ready to be a default.

**What still fails, traced on fertile_valley_s2 with both changes:**
- *The hearths' month is 0 in spring.* The community still offers 35–63 wood until about day 110, and wood reads 0.64.
- *One spare tool sets a price for forty unpaid wants.* On day 59 the community offered 1 tool beyond its reserve while families wanted about 40, and the price became 31.62 (6.3 times its worth). Almost none of those families had food to pay (2 food held by all families together). With no seller after that, the price stood unchanged until day 149. Under M2W no tool was offered, so there was no price, and families judged the work by head count.
- *So the woodcutter turned toolmaker on day 114, and the quarry family by day 162.* Nobody cut wood until day 342. The two toolmakers used the community's 78 wood by day 209, winter began with no wood, and the town emptied on day 479 as before.
- *Neither cause is in C1b's own code.* The price is set from wanted units, whether or not anyone can pay (M1's `TownMarket.hold`), and the work choice reads a stale price (M2). C1b only gives that rule its first seller. What to do about it is a market-rule question for the owner and director, so it is reported here, not changed.
- *marginal_s0, year 1 (not traced, read from the year table):* the toolmaker left in year 1. Only 11 tools were made, against 115 under BASE, while the community offered its founding tools beyond the reserve (10 of 14 on day 0) and tools priced at 3.54, under their worth. This is the "glut to the only toolmaker", now coming from the community's spare. W1 stays a player setting, so no reserve was added.

### C1c: paying demand (2026-12-13)

Under `family_market` a price now reads paying demand (`docs/MARKET_MODEL.md`, M1). Supply with no paying demand falls to 0.01 food, and wants with no supply keep the last price. The smoke again (`test-logs/c1b_smoke3`, table in `table.md` there): BASE matches smoke2 row for row. M2W and M2C change, because the rule is the family market's.

| Town | BASE | M2W (smoke2 → now) | M2C (smoke2 → now) |
|---|---|---|---|
| balanced_s0 | 67 | 8 → 14 | 12 → 18 |
| fertile_valley_s2 | 76 | 31 → emptied day 1439 | emptied day 479 → emptied day 1889 |
| forested_s0 | 79 | 31 → 37 | 73 → 25 |
| marginal_s0 | 114 | 46 → 34 | 61 → 134 |

- *Tools at year 6 (the community's):* marginal M2C 200 (83), with 2 toolmakers and 224 made. balanced, forested and fertile M2C made **0 tools in every year after the first**; their price stood at 0.01 for five years, with the stock at 0.
- *The trap the two rules make together:* the community offers its founding tools on the first market days, when no family can pay or wants them, so tools fall to 0.01. Under M2 a toolmaker reads "tools fetch only 0.01" as about nine halvings under worth, and leaves the trade. Once the tools run out nothing is offered, so "wants with no supply keep the last price" holds 0.01 for good, and no family ever takes up toolmaking. Wood fell to 0.01 the same way on its first market days.
- *Paying demand did its job where buyers could pay:* fertile's one-spare-tool price no longer reaches 6× worth, and marginal_s0 under M2C ends at 134 people against BASE's 114. But the zero-paying-demand rule, combined with the stale case, is worse than the problem it fixed on three of the four towns. It needs a director's call: keep the last price when no buyer can pay, let wants with no supply raise the price, or both.

**marginal_s0's year-1 toolmaker (traced, `tests/sim/c1b_trace.gd`, year 1):**
- *Before C1c (69d5698):* the toolmaker left on about day 100, **before tools had any price**: the first tools price came on day 119. Families then held 14 food among them, and the family went to farming. So the founding tools did not glut it out. The 3.54 price came afterwards: on day 119 the community offered 7 spare tools against about half as many wanted. No one took up toolmaking while the community's tools drained from 16 to 0 by day 225. After that nothing was offered, so 3.54 stood all year while the community wanted 14.
- *Under C1c:* tools and wood fell to 0.01 on day 29, when the community offered 10 founding tools and no family wanted or could pay. The woodcutter left on day 111 and the toolmaker on day 126. A family's spare tools came to market as the community's ran short: tools sold at 17.32 on day 209 and 33.17 on day 299, and a toolmaker returned by day 269. Paying demand did not keep the toolmaker. It made the community's spare founding tools read as worthless, which is the glut-out the question asked about, though only now.
- W1 stays the player's: nothing here reserves tools.

### C1d: the price moves only on demand that can pay (2026-12-13)

With no paying demand the last price stands, and paying wants with nothing offered raise the price against a nominal supply of one (`docs/MARKET_MODEL.md`, M1). The smoke again (`test-logs/c1b_smoke4`, table in `table.md` there): BASE matches smoke3 row for row.

| Town | BASE | M2W | M2C (smoke3 → now) | M2C tools at year 6 (community) |
|---|---|---|---|---|
| balanced_s0 | 67 | 48 | 18 → 13 | 1 (0); BASE 101 (51) |
| fertile_valley_s2 | 76 | 9 | emptied day 1889 → 98 | 5 (0), 7 toolmakers; BASE 395 (264) |
| forested_s0 | 79 | 27 | 25 → 106 | 36 (15); BASE 463 (297) |
| marginal_s0 | 114 | 56 | 134 → 66 | 1077 (882), 8 toolmakers; BASE 562 (323) |

- *No town empties* in any arm.
- *M2C is at or above BASE on two of the four towns* (fertile 98 against 76, forested 106 against 79). It is well below on balanced (13 against 67) and marginal (66 against 114).
- *The mirror trap, marginal_s0:* tools never traded in six years under M2C. Their price, 26.46, was set in year 1 by paying wants with nothing offered. It then stood for five years while the community's spare grew to 882 tools, because the families who could pay (2 to 4 at each year's end) wanted none. Under M2 the price read 5.3 times worth, and toolmakers grew from 1 to 8 in a town of 66. M2W shows the same at 20.0. A price with no trade, frozen high through a glut, is the C1c trap with the sign reversed.
- *Other prices unchanged with no trade for 2 or more years:* forested M2C tools at 10.0 (years 2–4); fertile M2C stone blocks at 0.33 (years 4–6); in M2W, fertile tools at 5.77 for five years and forested stone blocks at 0.36.

### Premise test: the price rule or the compact's thin market? (2026-12-13)

C1c and C1d each fixed one trap and made its mirror. Both rest on one assumption: that a monthly barter can find prices where, under the shared compact, the community holds most of the food and goods. Smoke5 reruns smoke4 on the C1d code (2284d46) with `--compact=private` in every arm (`test-logs/c1b_smoke5_private`, table in `table.md` there). No game code changed. Traps are from `docs/market/tools/traps.py`: a price unchanged with no trade for two years or more.

| Town | Shared: BASE / M2W / M2C | Private: BASE / M2W / M2C |
|---|---|---|
| balanced_s0 | 67 / 48 / 13 | 11 / emptied day 419 / emptied day 1529 |
| fertile_valley_s2 | 76 / 9 / 98 | 14 / 15 / 45 |
| forested_s0 | 79 / 27 / 106 | 16 / 15 / 17 |
| marginal_s0 | 114 / 56 / 66 | 27 / 10 / 27 |

- *Traps:* six under shared in the price arms (M2W and M2C, three each; two last five years). None under private. BASE's prices steer nothing, so its traps don't count.
- *Who can pay:* about the same share of families under both compacts. At year ends, 0–4 of 7–29 households in shared M2C fertile, and 0–4 of 7–15 under private. Private families hold more food each, and the community holds almost none (0–120 against up to 2,402).
- *Trade:* under private, what is offered is what families made, so supply follows production. Marginal M2C traded 133 tools under private and none under shared.
- *Private is a harsh baseline:* BASE private is 11–27 people. The price arms are at or above it on fertile, forested and marginal, but balanced empties under both M2 arms (hunger in years 1–4) where BASE holds at 11 people in 3–5 households.

**Balanced M2C under shared (13 people, against 48 under M2W), traced in year 1** (`tests/sim/c1b_trace.gd`):
1. In summer the community's wood keep fell to 16, because the season's wood target was 0, so it offered 51 spare wood. With few wants, wood fell to 0.3 on day 179, and every family farmed.
2. In autumn the keep rose to 164. Fuel, a building (9) and the new toolmaker took the community's wood from 65 to 1 by day 264.
3. The community's shortfall is never a want: it only offers. With no paying demand for wood, 0.3 stood until families themselves wanted wood: 2.02 on day 239, 8.62 on day 269.
4. The first woodcutter came on day 312, 50 days after the community ran out. By then the community's food had fallen from 212 to 2 (day 318), and hunger followed in year 2.

Under M2W the community doesn't offer at all, and its wood ended year 1 at 54.

**Verdict: the compact's thin market, not the rule's arithmetic.** The community holds the stock but deals one way: it offers its spare above a seasonal keep and never wants. So supply swings with that keep, not with anyone's making. The town's largest user (fuel, building, workshops) is missing from demand, and a handful of families set the price for the whole town. The same rule finds prices under private. It still costs the tiniest town (balanced private) its families. That is M2's work choice in a 3–5 household town, not a trap; it is not traced.

**Sketch, not built: the community reckons as a family does.** On each market day, for each good:
1. *Keep:* the community's keep is its own need, looking a season ahead. It is the larger of this month's wood target and the coming season's, so it doesn't sell in summer the wood it will burn in autumn.
2. *Selling and buying:* held above the keep, it offers the spare (as now). Held below the keep, it wants the shortfall, as one more buyer in C1d's paying-demand price. Its budget is its food above its own food keep. A need it can't pay for doesn't raise the price.
3. *Payment:* the food it pays goes to the selling family's share. Trade then moves the compact's food into families' hands, so more families can pay.
4. *Tools:* the community wants only the tools its own sites and commissions use, never a stockpile. W1 stays the player's setting.
5. *Switch:* a meta, `community_buys`, that works only with `community_market`. With it off, play is C1d exactly.
6. *Test:* the smoke4 towns again. It passes with no two-year traps under shared, M2C at or above BASE on three of four towns, and no extinction BASE doesn't have.

### C1e: the community keeps a season ahead (2026-12-13)

Under `community_buys`, the community's wood keep for selling is the larger of this month's target and the coming season's (`docs/MARKET_MODEL.md`, C1e). What it buys is unchanged, because buying wood ahead is W2's, a player setting. The smoke: `test-logs/c1e_smoke`, the same four towns over 6 years under the shared compact, after develop was merged in. BASE and M2C match smoke4 exactly.

| Town | BASE | M2C | M2C + community_buys |
|---|---|---|---|
| balanced_s0 | 67 | 13 | 13 |
| fertile_valley_s2 | 76 | 98 | 24 |
| forested_s0 | 79 | 106 | 82 |
| marginal_s0 | 114 | 66 | 67 |

- *It fails the pass mark.* community_buys is at or above BASE in one town of four (forested). There are three two-year traps, as many as M2C has:
  - marginal tools at 26.46 for 5 years;
  - forested tools at 10.0 for 2 years;
  - forested stone blocks at 0.23 for 3 years.
- *No extinctions.* fertile's fall from 98 to 24 starts after day 899 (one seed).
- *Why it changed nothing on balanced (trace, year 1):* in summer the keep rose from 16 to 34, so the community offered 33 wood instead of 51. Wood still fell to 0.34, against 0.3 before: a little wood against almost no wants prices it low either way. From autumn the keep was 106–169 against 65 held. That shortfall is not demand, since the community wants only its hearths' reserve, so wood stood at 0.34 until day 239. The first woodcutter came late, as before.
- *What would test the sketch fully:* the community bidding for its season-ahead shortfall. For wood that is buying ahead, which is W2's, a player setting (owner, 2026-12-03). It needs that decision before it is built.

### Premise test with W2 on (2026-12-13)

Does the market work when the player uses the lever the owner made theirs? W2 (the community buys families' spare wood, meta `community_buys_wood`) is on from the first day, standing in for a player who chooses it. The smoke: `test-logs/c1e_smoke_w2`, the same four towns over 6 years under the shared compact. No game code changed. The columns without W2 are from `test-logs/c1e_smoke`.

| Town | BASE | BASE+W2 | M2C | M2C+W2 | M2CB | M2CB+W2 |
|---|---|---|---|---|---|---|
| balanced_s0 | 67 | 12 | 13 | 15 | 13 | 10 |
| fertile_valley_s2 | 76 | 80 | 98 | 76 | 24 | 63 |
| forested_s0 | 79 | 82 | 106 | 92 | 82 | 92 |
| marginal_s0 | 114 | 122 | 66 | 144 | 67 | 144 |

- *Traps (two years or more):*
  - M2C+W2: 1 (forested stone blocks at 0.44 for 4 years).
  - M2CB+W2: 2 (that one, and fertile tools at 5.77 for 2 years).
  - Without W2: 3 each.
  - Marginal's 26.46 tools trap is gone under W2.
- *No extinctions* in any arm.
- *Against BASE+W2:*
  - M2C+W2 is at or above it in 3 of 4 towns (all but fertile, 76 against 80).
  - M2CB+W2 is at or above it in 2 of 4.
  - BASE+W2's balanced is 12, against 67 without W2, which flatters the comparison. Against plain BASE, M2C+W2 is also at or above in 3 of 4 (fertile ties at 76).
- *What W2 does:*
  - With BASE, W2 changes the towns by −55, +4, +3 and +8 (balanced, fertile, forested, marginal).
  - With M2C, it changes them by +2, −22, −14 and +78.
  - Summed over the four towns, W2 costs BASE 40 people and gains M2C 44. Town by town it is mixed. It turns marginal around (66 to 144) and costs fertile and forested.
- *Does the community's bid reach the price? Late, and not a season ahead* (balanced, M2CB+W2, traced in year 1).
  - W2 bids for this month's target, not the season-ahead keep. On the autumn market days (179, 209) the community held as much as this month's target and bid nothing, so wood stood at 0.34.
  - Its first bid came on day 239: wood went to 2.15 and 16 traded, the same day the price rose without W2.
  - From day 269 it bid for 77–164 wood, and wood read 8.2. Families held 26 wood among them and offered none, so nothing traded. By day 329 no family had taken up woodcutting.

## C1f: families act on prices (2026-12-14)

**The premise behind C1b–C1e was wrong.** Each round tuned the price. Traced on balanced_s0 under M2CBW2 (`tests/sim/work_choice_trace.gd`, year 1), the price was not what failed: no family was prompted to read it.

| Day | Wood's price | Nearest family's wish to cut wood over its own work | Families that reviewed their work since the last line |
|---|---|---|---|
| 180 | 0.34 | -2.9 | 1 (backed for toolmaking) |
| 210 | 0.34 | -3.1 | 0 |
| 240 | 2.15 | +4.1 | 0 |
| 270 | 8.22 | +9.5 | 0 |
| 300 | 7.79 | +9.3 | 0 |
| 330 | 7.35 | +7.8 | 5 (cold hearths), 1 changed to wood |

A family needs a gap of 2.0 to change. Reviews came of hunger, cold, a calling, a shortage or failing land, never of a price, so the market steered only families that looked for another reason.

**What changed** (meta `market_review`, off by default; director's decisions under the owner's word of 2026-12-14, "run with your own judgement"):
- *A live price is news.* Another good at twice its worth or more, or the family's own at half or less, has it look again (a season between reviews, one change a month in the town, as for other dangers). Not for a good some family is already setting up to make.
- *A price no one has paid for a season tells nothing.* Families then judge the work by who else does it. This retires the frozen-price traps of C1c and C1d without another price rule.
- *The player's W2 bids a season ahead* (with `community_buys`). The town never does so by itself: buying ahead is a player's decision, and a town that plays the good answer unled leaves the player less to do (LEAD1).

**The measure, fixed before running:** 15 towns (five land kinds, starts 0–2), 6 years, natural growth, the growth stand-in, shared compact. Arms BASE, BASEW2, M2CBW2 (before C1f), M2R and M2RW2. Compared: M2R with BASE, and M2RW2 with BASEW2 (the same player). It passes if, in both comparisons:
1. people at the end of year 6 are not down (paired sign test on changes of 5 or more people, p < 0.05 counts as down);
2. no more towns empty than in the comparison arm;
3. M2RW2's median is at or above M2CBW2's.

### Result: C1f misses its mark (2026-12-15)

75 runs at 96328e6, none failed.

| Arm | People, year 6 | Median | Towns alive | Deaths (hunger) | Left |
|---|---|---|---|---|---|
| BASE | 663 | 30 | 12 of 15 | 160 (93) | 381 |
| BASEW2 | 620 | 32 | 12 | 141 (80) | 423 |
| M2CBW2 | 1,144 | 85 | 12 | 70 (14) | 320 |
| M2R | 866 | 66 | 12 | 111 (50) | 329 |
| M2RW2 | 1,145 | 78 | 14 | 91 (41) | 303 |

- **Mark 1 holds:** M2R against BASE is up in 7 towns and down in 6 (p = 1.0); M2RW2 against BASEW2, up in 10 and down in 4 (p = 0.18). Neither gain is firm.
- **Mark 2 holds:** 12 against 12, and 14 against 12.
- **Mark 3 fails:** 78 against 85. C1f isn't proposed as the default.
- **Correction to the plan above:** M2CBW2 is not "before C1f". It runs the same code, so W2 already bids a season ahead there. M2RW2 against M2CBW2 tests the reviews and stale prices alone: up in 6 towns, down in 5, with hunger deaths 41 against 14.
- Both review arms collapse in fertile_valley_0 (0 and 1 people, against 66) and fertile_valley_2 (11 and 10, against 98).

**Why, traced** (`tests/sim/work_change_trace.gd`, which prints each change of work and what prompted it; the traced towns end as in the measure). The first guess, that dear tools pull farmers off the land, was wrong: no traced farmer left for toolmaking.
- *fertile_valley_2: a cheap good sent its makers away.* Wood stood at 0.12 to 0.37 (worth 1.50) because families couldn't pay more, while the community's wood fell from 223 to 72. Woodcutters left for farming one after another (days 1439 to 1499, one of them on the price alone), and no one cut wood after. Community wood reached 7, tools made fell from 155 a season to 7, up to half the farms were worked by hand, and hunger followed.
- *fertile_valley_0: a dear good called a family from food work.* On day 59 one of three fishers left for woodcutting on the price alone, with 0.1 days of food in the town. Food has no market price, so nothing in the comparison spoke for staying.

## C1g: dear goods call, cheap goods don't send away (2026-12-15)

Same meta (`market_review`), one rule removed and one added:
- A good at half its worth or less no longer has its makers look again. A price falls when buyers are poor as much as when there is plenty. It still weighs on a family that looks for another reason.
- A dear good doesn't call a family from food work while the town's food is insecure (`FamilyInitiative.get_food_insecurity` at `SHORTAGE_TRIGGER` or more).

**The measure, fixed before running.** C1g was made from the failures of starts 0 to 2, so it is judged on 15 fresh towns: the same five land kinds, starts 3 to 5, 6 years, all five arms.
- *C1g passes* on the same three marks as C1f: M2R against BASE and M2RW2 against BASEW2 not down in people, no more towns empty in either, and M2RW2's median at or above M2CBW2's.
- *If C1g fails*, the market without reviews is judged on the same runs: M2CBW2 against BASEW2, marks 1 and 2. If that passes, it is the candidate and `market_review` stays a switch.
- A gain is called a gain only at p < 0.05 on the fresh towns.
- M2R and M2RW2 are also rerun on starts 0 to 2, reported apart. They show whether the traced failures are gone and decide nothing.

### Result: C1g passes on fresh towns (2026-12-15)

105 runs at d8b17c9, none failed. The 15 fresh towns, which decide:

| Arm | People, year 6 | Median | Towns alive | Deaths (hunger) | Left |
|---|---|---|---|---|---|
| BASE | 337 | 6 | 8 of 15 | 106 (32) | 323 |
| BASEW2 | 350 | 14 | 9 | 135 (30) | 305 |
| M2CBW2 | 722 | 39 | 8 | 83 (12) | 166 |
| M2R | 551 | 9 | 8 | 102 (19) | 253 |
| M2RW2 | 762 | 39 | 10 | 124 (34) | 175 |

- **Mark 1 holds:** M2R against BASE, up in 5 towns and down in 2 (p = 0.45). M2RW2 against BASEW2, up in 8 and down in 2 (p = 0.11).
- **Mark 2 holds:** 8 towns alive against 8, and 10 against 9.
- **Mark 3 holds, as a tie:** 39 against 39.

**What it does not show.**
- No gain is firm at p < 0.05, so this is "no harm, and it leans well", not "towns grow more".
- The reviews add nothing measurable over the market without them: M2RW2 against M2CBW2 is up in 3 and down in 2. What they add is that families act on the prices the player sees.
- The fresh towns are harsher than starts 0 to 2. Five empty in every arm (forested_5, marginal_4 and 5, rocky_highland_3 and 5). The market saves none of them.
- Without the player buying wood, M2R's median is 9: most of the lean comes with W2 on. That is the player's lever mattering.

**Starts 0 to 2 again** (reported apart, decides nothing): the traced collapses are gone. fertile_valley_0 ends at 20 and 66 people (M2R, M2RW2) where it ended at 0 and 1, and fertile_valley_2 at 51 and 55 where it ended at 11 and 10. Two towns C1f had kept alive are lost again: rocky_highland_1 (99 and 135 people to 0 and 0). M2RW2 totals 1,215 people with 15 hunger deaths, against 1,145 with 41 under C1f.

**Decision (director, under the owner's word of 2026-12-14):** the market with reviews (M2R's metas) is the candidate for the default, with W2 left to the player. Before it can be, its switches need a saved field, as the save audit asked (2026-12-13).
