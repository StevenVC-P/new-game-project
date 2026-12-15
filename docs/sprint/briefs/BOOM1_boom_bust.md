# Why boom towns bust (brief BOOM1, 2026-11-29)
Status: proposed (investigation; no game code changed)

## The problem
In TM2 (`docs/sprint/results/TM2_measure.md`), boom towns (`--arrivals=4`) climb to 50-140 people by year 2, then fall to 20-25 by year 6. Three or four of the 12 end near zero in every arm. The harness reports `LIMIT none` in all 60 runs, so it can't see what kills them.

**Short answer: the first big winter kills them, and it does so through firewood.** The town makes enough wood and holds plenty of it, but under the Shared compact the wood sits in the woodcutters' own shares. No one else can reach it, and two rules turn that into a collapse:
- every hearth that draws on the community's wood goes cold on any day the community can't warm them all;
- the hearths' reserve then gives the toolmakers no wood, so no tools are made all winter.

Cold costs working days. With no tools, workplaces drop to hand work, a third of their output, in winter and the next spring, the seasons that yield least. The stores run out in spring.

What kills a town is the cold and the tool wall arriving in the same winter. Either one alone only bends it:
- With hearths switched off, the towns grow on.
- Under the Communal compact the community banks its tools. The first winter is just as cold, but the town gets through it, then collapses a year later, when the toolmakers stand idle for wood again. From then on hunger drives departures, at the cap of one family a month, for 18-24 months. Each family that leaves takes its farm, fishing or woodcutting with it.

This is a real dynamic (a boom that outruns its fuel and its tools is history's commonest frontier failure), made far steeper by two rules. **The player gets no warning that points to the cause, and the growth stand-in never uses the levers that answer it.**

## How it was measured
- **Probe:** `ngg-s-runs/test-logs/boom1/boom_probe.gd`, a read-only subclass of `tests/sim/growth_pressure_check.gd`. It prints:
  - a `[BOOM1] M` line each month: people, housing, rungs, contentment, hardship by source, deaths by cause, food and wood stores by owner, flows by cause, cold and fuel-short days, tools, hand work, and occupations (all families and newcomers);
  - a `[BOOM1] GONE` line for every family that leaves or ends: why, its month's short and cold days, its hardship against each part of its threshold, rung, housing, work, and its shares.
- **It changes nothing.** Its `[GROW]` lines match TM2's FIX logs line for line (balanced_2, forested_1).
- **Runs:** build 5e56f48, TM2's FIX arm (`upkeep_tools_reach,vacant_not_producer,arrivals_read_hunger,land_failing_review`), `--arrivals=4 --yearly`, 6 years. Logs and `digest.py` are in `ngg-s-runs/test-logs/boom1/`.

| Town (seed) | Peak (day) | Year 6 | Families gone after the peak (people in them) | Deaths after the peak |
|---|---|---|---|---|
| balanced_2 (323754368) | 68 (d629) | 0, emptied d1739 | 19 departed (40), 6 ended | hunger 24, cold 9 |
| forested_1 (1546917950) | 92 (d659) | 2 | 30 departed (76), 2 ended | hunger 20, cold 1 |
| balanced_3 (2289068894) | 140 (d719) | 4 | 39 departed (88), 5 ended | hunger 54, cold 5 |

## The mechanism, in order (forested_1; the other two match)
1. **The boom runs into autumn.** Families arrived until d629 (3 that month). Every family was housed (the stand-in builds ahead), food stood at 45 days (1,917, 1,712 of it the community's), and the year's food ratio was 1.28. The home ladder had 17 Established homes. Housing, land and food were not short.
2. **The first domino, at the first winter day (d630): hearths go cold with 715 wood in store.**
   - d659: the store holds 721 wood, and 715 of it is the woodcutters' own. The community holds 6.
   - The town *made* 363 wood that month and burned 345, against a need of 435. Wood yields 1.6 in winter (`WOOD_SEASON_YIELD`), so production is not what's short.
   - Even so, the hearths were short of fuel on 29 of 30 days, with 518 of 930 family-days cold.
   - balanced_2 (d659: 588 in store, community 2, cold 432 of 690) and balanced_3 (d659: 1,791, community 65, cold 800 of 1,290) show the same.
   - Why:
     - (a) Under the Shared compact a woodcutter keeps 40% of what it cuts. It burns its own first and can't use the rest.
     - (b) The market moves wood only for food from a family's own share (`TownMarket.get_food_budget`). The cold families, mostly newcomers who eat from the common table, hold 0-1 food each, so they can't buy. The community holds the food (1,712) but never buys.
     - (c) `TownFuel.burn` (town_fuel.gd:105-119): when the community's wood can't cover the day, it burns what it has, and **every hearth that drew on it goes cold**. A town burning 79% of its need is cold in nearly every non-woodcutter home, every day.
   - TOOLS1 saw this ("the same ownership problem makes families cold") and didn't trace it.
3. **The same wood starves the tools.** Workshops draw only the community's wood above the hearths' reserve of 5 days (`City.apply_input_output_production`, city.gd:1542). With the community at 2-17 wood and a reserve of 75-81, tools made were 0 from d630 to d809 in forested_1, d600-809 in balanced_2 and d630-809 in balanced_3. Upkeep went on, and workplaces by hand went 0 → 6 → 18 of 23 (forested_1) and 0 → 26 of 33 (balanced_3). This is TOOLR's "winter tool wall", reached through the hearths.
4. **Food falls in two steps.** Fields drop from 1.4 in autumn to 0.8 in winter (`FARM_SEASON_YIELD`), so food made fell 1,314 → 782. Hand work and cold days took it to 428 (0.31 of need) by the end of winter.
   - forested_1's 45 days of stores were gone by d719. balanced_3 had 98 days (6,107 food) and still ran out at d809, after a winter and a spring at 0.35-0.45 of need.
   - Hunger comes 2-6 months after the cold starts, and it is the stated reason in 31 of 32 departures in forested_1 (cold in 7, alongside it).
5. **The ladder speeds the exodus.** Homes lose "warm" and "tools", then "fed".
   - balanced_3 went from 17 Prosperous and 6 Established homes at d629 to 42 Settlers of 42 at d809. forested_1 had 17 Established at d659 and 0 by d779.
   - Each fall costs a point of contentment, and the rung's endurance (1 a rung, `HomeLadder.get_endurance`). The fallen homes' thresholds drop by 2-5, so hunger's 2 points a month take them out in 2-5 months.
   - The ladder amplifies; it doesn't start the fall. Housing and rough shelter played no part. Every family was housed (at most 3-4 in huts after founding), and the probe counted no `rough_housing` or `unsheltered` hardship in any month. Hardship family-months after founding were all hunger, cold or overwork: balanced_3 had 758 hunger, 506 cold and 12 overwork.
6. **Departures feed back, slowly.**
   - At most one family leaves a month (`HouseholdMigration.resolve_departure`), so the fall is a steady bleed of 3-6 people a month for 18-24 months, plus hunger deaths.
   - Leavers' work goes with them: forested_1 lost 15 farm, 7 fisher, 5 toolmaker and 2 woodcutter families. Food work went from 16 farms to 10 and fishers from 8 to 1, and wood made fell 363 → 17-42 a month.
   - The woodcutter founder (family 0) left starving at d869 holding 598 wood. Its share went back to the community the next month (community wood 7 → 599), too late.
   - Toolmaking restarts in summer (14-22 tools a month) but only matches upkeep, so hand work stays at 60-80% and the next winter repeats it.
7. **Not the cause (checked):**
   - Housing, rough shelter and crowding: see 5.
   - Newcomers' work: newcomers took farms, fishing and herding, and at most 3-4 families had no work in any month. FOOD1 put skill at 5-15%.
   - The arrival gate: arrivals stopped by themselves once the town went short.

**Counterfactual (one run each, with the comparison meta `no_winter_fuel`, which turns hearths off):**

| | FIX | FIX + no_winter_fuel |
|---|---|---|
| forested_1, people y2 / y3 / y4 / y6 | 88 / 45 / 15 / 2 | 70 / 55 / 64 / **153** |
| balanced_3, people y2 / y3 / y4 / y6 | 140 / 75 / 39 / 4 | 172 / **219** / 143 / **165** |

- **Without hearths, neither town collapses.** forested_1 still dips in year 3, because its tools sit stranded in the toolmakers' shares (60-180; TOOLS1, mechanism 2), then regrows to 153. balanced_3 peaks at 219 and settles near 150, with hand work at 17-22 of about 40 workplaces: the next wall, tools, without the cold.
- The arms diverge from year 1, so this bounds the effect rather than measuring it.

**Ownership alone isn't the whole story: forested_1 under `--compact=communal`** (FIX metas, one run):
- People y1-y5 were 27 / 99 / 114 / 24 / 3.
- The community holds all the wood, but none piles up. Building and the toolmakers use everything above the 5-day reserve as it comes.
- **First winter (d630-719):** the hearths were as cold as under Shared (565-776 family-days a month). But the community had banked its tools (156 at autumn's end), so no workplace went to hand work, and the town reached 128.
- **Second winter (d990-1079):** the toolmakers again made nothing for want of wood, and hand work went 0 → 23 of 29. Cold reached 1,073 family-days and hunger 1,073, and the town fell 128 → 3.

So the common cause under both compacts is that **nothing banks wood for the coming winter.** `TownFuel.get_reserve` keeps 5 days at *today's* need, about 15 wood in autumn against a winter need of 1,300 or more. Under Shared, the surplus that does exist piles up where no hearth or toolmaker can reach it.

**Why TM2's harness saw none of this (a harness defect, now fixed).** At 5e56f48, URB1a2 (264ee84) had moved the monthly `fuel_samples` append and the `check_limits` call inside the first-well block (`growth_pressure_check.gd:250-253`). Limits were checked only on the day a well was first found, so every run without `urb1_water` and dug wells reports `LIMIT none`, and `fuel_short_days_last_year` reads all-time. HARN2 fixed this on the sprint base and added departures and deaths by cause, SEASON lines and a `collapse` limit. TM2's LIMIT column is void. The tallies here come from BOOM1's own probe.

One gap remains in HARN2. Its SEASON `stores` give wood only as a total, and `fuel_days` is read from the total (`measure_stores`). That repeats the fuel card's blind spot (below): a town with 715 wood in woodcutters' hands reads about 50 fuel days while its hearths are cold.

## Defect or real dynamic
Both.
- **The dynamic is real and belongs in the game.** A frontier town that takes in families faster than its woodcutters and toolmakers grow meets its first hard winter cold, without tools, and short of food, and bleeds families for two years. Jamestown's "starving time" (winter 1609-10) came after the Third Supply's arrivals doubled the colony in late summer, and about 60 of some 500 survived the spring. Plymouth lost about half its people in its first winter. The player should be able to see this coming in autumn and answer it.
- **Two rules make it steeper than its causes:**
  - The all-or-nothing hearth (2c) turns 79% of the wood needed into almost no warm homes.
  - The market (2b) leaves the community, which holds the food, unable to buy the wood that families hold. The woodcutters then starve beside their wood, and the cold beside the woodcutters.
- **One reading misleads.** The fuel card (`overview_page.gd` `get_fuel_card`) says "the store holds 721" while 99% of that is woodcutters' own and the hearths are cold. That's the calling-trap pattern again (a number that hides the cost), as with FOOD1's food card.

## The player's decision
The decision is **how fast to grow into winter**, with **who holds the firewood** as the lever behind it. It comes up every autumn, and more sharply after a summer of arrivals. Families answer the rest on their own: they gather wood when cold, take up woodcutting, and leave.

Levers that exist today, none of which the growth stand-in uses:
- the newcomer petition (welcome or turn away; the wise stand-in reads food days and departures, never wood);
- the compact's wood rate (`TownCompact`, a separate category: from 0.6 toward 1.0 for wood alone);
- the release (`TownRelease`);
- "Ask families for wood" on the fuel card;
- building another woodcutter.

The right answer depends on the season, the woodcutters in work and whose wood is in store. A town with 700 wood in woodcutters' hands needs the rate raised before winter, not more newcomers.

## Fixes and signals, ranked by player value per cost (each behind its own city meta, default off)
0. **Harness: read the wood by owner** (test code, not game; HARN2 already restored the limit check).
   - What: in `growth_pressure_check.gd` `measure_stores`, add `wood_community` and `wood_families`, and read `fuel_days` from the community's wood. Add a `cold_hearths` limit: hearths short on 20 or more days of a month while families' shares hold more wood than the community.
   - Effect: batches can tell the wood wall from the food and tools walls before the `collapse` limit fires.
   - Risk: none to play.
1. **`fuel_card_shows_holders`** (UI; `overview_page.gd` `get_fuel_card`, as FOOD2's `food_card_shows_holders` does for food).
   - What: when hearths are cold, or the coming season's need passes the community's wood, the card says who holds the wood ("woodcutters' families hold 715 of the town's 721 wood; the community holds 6"). It offers the compact's wood rate (+0.1, `TownCompact.change_rate` through `main.gd`'s `change_compact_rate`) and the release.
   - Effect: in autumn, a newcomer card can carry one line on the winter's wood against the community's, so "welcome" shows its cost.
   - Risk: low, UI only. It is the cheapest change, and it creates the decision above.
2. **`commons_buys_fuel`** (`TownMarket.hold`).
   - What: on market day the community buys hearth wood from families' spare, beyond their own keep (`get_keep`, 90 days of their own winter hearth). It buys up to the coming season's shortfall (`TownFuel.get_need_over` less the community's wood), paying in community food at the market price.
   - Why: the woodcutters are paid in food (in forested_1 they starved holding wood), and the community's wood then also clears the reserve for the toolmakers.
   - Effect: in forested_1 at d629, the community could have bought about 550 wood for roughly 550 food at worth 1 (of its 1,712). That covers the first winter's shortfall (about 90 wood a month) several times, and the toolmakers would have run.
   - Risk: medium. It spends community food that a winter also needs, prices move, and it touches the tax stances (open decision 5). Measure food stores at winter's end.
3. **`hearths_warm_in_part`** (`TownFuel.burn`).
   - What: on a short day, the wood burned warms as many hearths as it covers. Hearths in danger (`TownCommons.is_in_danger`) come first, then the largest families, by a seeded order. Every hearth no longer goes cold alike.
   - Effect: the first winter's cold family-days fall roughly in proportion to the wood shortfall. In forested_1 that would be about 20%, against 56-70% of homes now. It also cuts the cold work days and cold deaths.
   - Risk: low in code. But "every hearth goes short alike" is S3's stated rule (`town_fuel.gd` header), so this is a director call. Hardship stays: wood still runs short.
4. **`fuel_reserve_ahead`** (`TownFuel.get_reserve`).
   - What: from autumn, the hearths' reserve that workshops and craft leave alone grows toward the coming cold season's shortfall: `get_need_over` to winter's end, less the wood work's expected output, capped. Today it is 5 days at today's need. Builders and upkeep are still not held back.
   - Effect: the community banks a winter's wood in autumn. That is what failed under both compacts. The cost is toolmaking and carving in autumn, so pair it with TOOLR's `tool_reserve`, which banks the tools.
   - Risk: medium. It trades autumn tools for winter warmth, which is a real tension, and the card in fix 1 should show it.
5. **Not recommended now:**
   - Raising the one-departure-a-month cap. It makes the bust shorter, not rarer.
   - A wood test in the arrival gate (`HouseholdMigration.get_hunger_blocker`). It takes away the player's decision. Show the cost instead (fix 1).
   - Treating the stranded tools (TOOLS1, mechanism 2) as the first domino. They are the wall that remains once the hearths are off (the year-3 dip, and balanced_3's 17-22 workplaces by hand). TOOLR's `tool_reserve` belongs with fix 4, not instead of it.

## Systems it touches
- `TownFuel.burn`, `TownMarket.hold` and `get_food_budget`, `TownCompact` (wood rate), `TownRelease`.
- `SidebarOverviewPage.get_fuel_card` and the newcomer petition card (`TownPetitions`).
- `City.apply_input_output_production` (reserve; unchanged).
- `HomeLadder` (warm; unchanged).
- Numbers go in `economy_balance.gd`. Goods move through `TownLedger.set_share` and `credit`, as the market does now.

## Scale
- Every fix is a monthly market step or a daily hearth pass over the families already looped (`burn` loops them now). That costs nothing new per family at 20, 200 or 2,000 households.
- `commons_buys_fuel` is one more buyer in an aggregate clearing.
- `hearths_warm_in_part` sorts the cold hearths once on a short day, O(n log n) on those days only.
- Nothing assumes one record is one family.

## First milestone
Fix 0 and fix 1 together. A matched batch would follow: TM2's FIX arm against FIX with a stand-in that raises the wood rate to 1.0 when the card shows holders. That is a test-only "steward" step, like `steward_till`. It measures whether the lever the card offers saves the boom towns.

Measures:
- people at years 3 and 6;
- cold family-days in the first boom winter;
- tools made in winter;
- the new LIMIT lines.

Success: the steward arm keeps at least half its year-2 people to year 4 in most of the 4 collapsing towns, with cold days down by half.

The communal run warns that raising the wood rate alone may only delay the collapse by a winter. Under Communal, no surplus piles up to be reached. So the batch should also have an arm with `fuel_reserve_ahead` (fix 4) and TOOLR's `tool_reserve`.

Fixes 2-4 come after, each measured on its own against that baseline.

## Owner calls
- **The all-or-nothing hearth** (S3 rule; fix 3). Options: keep it, or warm in part. *Recommended:* warm in part, behind the meta, measured. The current rule wastes wood: it is burned and warms no one.
- **The community as a buyer at market** (fix 2) touches open decision 5 (tax stances: hoarders, release) and the compact's meaning (D1: "an agreement among families, not a power to take"). Buying is not taking. *Recommended:* build it behind a meta, and measure after fix 1's steward arm. If raising the wood rate already answers the bust, fix 2 may not be needed.
- **Open decision 3** (TOOLR's tool reserve). BOOM1 adds that in boom towns the toolmakers' winter idleness starts with the hearths' wood, so a tool reserve alone won't carry them (TOOLR's balanced_3 smoke agrees).

## Risks and the cheapest check
- **Riskiest assumption:** that winter wood, not food work, is the first domino in most of TM2's collapsing towns. Wood is either held where no one can reach it or never banked at all, and it fails the hearths and the toolmakers together.
- **What it rests on:** three towns traced, two `no_winter_fuel` counterfactuals and one Communal run, each a single run whose arms diverge from year 1.
- **Cheapest check:** fix 0 on HARN2's harness, then rerun TM2's FIX boom arm (12 towns). Count the towns whose `cold_hearths` limit comes before `collapse`, and the winters where hearths go cold with families' wood above the community's.
- **Coordination:** another engineer's run of `tests/sim/wood_market_probe.gd` (in `ngg-s-toolr`) seems to be tracing the same market gap (TOOLR's open question 2), so compare notes before building fix 2.

## FUEL1 built (2026-12-02): fixes 0, 1, 3 and 4
Status: built on `sprint/2026-11-27/fuel1`, each behind its own city meta, off by default; default play unchanged (FUEL1's autumn-and-winter reference town, `tests/winter_wood_reference_town.gd`, and TOOLR's match field for field). Fix 2 was already built as WOOD1's `community_buys_wood`.

- **Fix 0, harness** (`tests/sim/growth_pressure_check.gd`, test only, readings pure): stores give `wood_community`, `wood_families`, `wood_woodcutters`, `fuel_days_community`, `fuel_days_families` and `fuel_reserve` (`fuel_days` stays the whole store's, comparable with HARN2's logs); SEASON lines give `tools_made`; LIMIT detects `cold_hearths`: hearths short on 20 or more days of a month while families' own wood exceeds the community's, with the month's cold family-days and their share.
- **Fix 1, `fuel_card_shows_holders`** (`SidebarOverviewPage.get_fuel_holders_card`, under a compact): the card weighs the wood that can warm the hearths (the community's, and what each family holds up to its own hearth's need) and the community's part of the coming wood against the coming need; names who holds the town's wood; offers "More wood to the community" (`change_compact_rate`, wood) and "Release more", and the reserve ahead when it holds wood back.
- **Fix 3, `hearths_warm_in_part`** (`TownFuel.burn`, `warm_in_part`). **This changes S3's stated rule** ("every hearth goes short alike"); the director took that call, behind the meta. On a short day the wood that reached non-hoarding hearths warms them one by one, in the order families sharing fuel would keep (director's review): in danger first, then the most cold days this month, then the largest need, then family id (no noise), so the shortfall rotates. A hearth the wood left can't cover is passed over for smaller ones, unless it has been cold more than `HARDSHIP_COLD_DAYS` (10) this month: then no hearth after it is warmed that day. Wood that warmed no one stays in store, so the long-cold hearth is first in line the next day. **The trade, an owner call before any default:** fewer cold deaths and severe cold months, but more families with some cold days (wider cold hardship). The warmth readers read each family's `cold_today` and `cold_days_this_month`, unchanged.
- **Fix 4, `fuel_reserve_ahead`** (`TownFuel.get_reserve_ahead`, worked out once a day by `burn` before the day's production into an unsaved static that `get_reserve` reads): from autumn the reserve is at least the hearths' need from the community to winter's end (each family's own wood off its own hearth), less the wood work's expected output to the community (today's pace, `WOOD_SEASON_YIELD`, the compact's wood rate), capped at `FUEL_RESERVE_AHEAD_CAP_DAYS` (90, the families' own 90-day hearth keep) of the hearths' winter need. Its readers follow: workshops, `TownMarket`'s workshop draw, and `community_buys_wood`'s want (it buys toward the shortfall). Builders and upkeep are not held back.
- Rules: `tests/winter_wood_validation.gd`.

**Smoke** (one run each, direction only; TM2's FIX arm, `--arrivals=4 --years=6`; "on" adds `fuel_card_shows_holders,hearths_warm_in_part,fuel_reserve_ahead,tool_reserve,community_buys_wood`; the arms diverge from year 1). Logs: `test-logs/run/20261202-1847*-smoke-*`.

| | forested_1 FIX | forested_1 on | balanced_3 FIX | balanced_3 on |
|---|---|---|---|---|
| People, years 1-6 | 28/88/45/15/8/2 | 25/90/55/55/42/**37** | 54/140/75/39/13/4 | 42/137/**202**/69/44/29 |
| Cold family-days, winters 2/3/4 | 1,720/143/321 | **93**/93/603 | 2,414/1,985/427 | **0**/3,219/3,409 |
| Tools made, winters 2/3/4 | 0/43/5 | 12/0/0 | 0/0/38 | **150**/0/0 |
| Farms by hand, winter 2 (3) | 7 of 13 (2 of 10) | 3 of 12 (0 of 10) | 4 of 13 (4 of 12) | 0 of 12 (16 of 25) |
| Hunger and cold deaths, years 3-6 (cold) | 20 (0) | 36 (3) | 59 (5) | 141 (48) |
| `cold_hearths` first day | d659 | d1439 | d659 | d1049 |

- **The first boom winter is answered.** In both towns its cold falls to almost nothing and the toolmakers work, and neither town collapses in year 3. balanced_3 grows to 202.
- **The bust is delayed and smaller in forested_1 (37 at year 6 against 2), delayed and bigger in balanced_3.** balanced_3's year-3 winter meets the wood wall again at 202 people: the community holds 29 wood, families 549 (woodcutters 440), cold 3,219 family-days, no tools made, 16 of 25 farms by hand. It falls to 69 with 76 hunger and 21 cold deaths in year 4.
- **The costs:** from year 3 the toolmakers make almost nothing in autumn or winter in both "on" towns (the reserve ahead takes the community's wood first, as the brief warned), so hand work stays high. With hearths warmed in part, cold falls on the same families day after day, and cold deaths rise (balanced_3: 48 against 5 over years 3-6). Not traced: whether the fixed order concentrates cold into severe months, or the town is simply larger.
- **Not measured:** each meta alone. The card's lever (the compact's wood rate) needs the steward arm from "First milestone".

**Second smoke, after the review's rotating order** (same arms and seeds; the FIX arm is unchanged, since nothing changed with the metas off). Logs: `test-logs/run/20261202-1904*-smoke2-*`. Totals over the 6 years; the arms diverge from year 1, so direction only.

| | forested_1 FIX | first on | rotating on | balanced_3 FIX | first on | rotating on |
|---|---|---|---|---|---|---|
| People, years 1-6 | 28/88/45/15/8/2 | 25/90/55/55/42/37 | 25/90/53/47/45/**42** | 54/140/75/39/13/4 | 42/137/202/69/44/29 | 49/120/82/37/57/**49** |
| Cold deaths | 1 | 3 | **0** | 8 | 48 | **21** |
| Hunger deaths | 21 | 34 | 27 | 55 | 93 | 29 |
| Cold family-days, all seasons (winter 2) | 3,304 (1,720) | 3,201 (93) | 1,959 (111) | 11,250 (2,414) | 24,391 (0) | 8,957 (182) |
| Departures by cause, people | hunger 83 | hunger 83 | hunger 71 | hunger 77, cold 18 | hunger 64, cold 30 | hunger 66, cold 12 |
| Tools made, winters 1-3 | 20/0/43 | 21/12/0 | 21/11/0 | 144/0/0 | 165/150/0 | 14/0/0 |
| `cold_hearths` first day | d659 | d1439 | d1079 | d659 | d1049 | d779 |

- **Rotating the cold cuts cold deaths** (forested_1: 0; balanced_3: 21 against 48), and both towns end larger than in either earlier arm (42 and 49).
- balanced_3 still has more cold deaths than FIX (21 against 8), in a run that diverged from year 1 and never boomed past 120. Its toolmakers made almost nothing in winter from year 2 (the reserve ahead's cost again).

