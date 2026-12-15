# Why grown towns can't feed themselves (brief FOOD1, 2026-11-28)
Status: proposed (investigation; no game code changed)

## The problem
TOOLS2 (`docs/sprint/results/TOOLS2_measure.md`) read boom towns at a food ratio of about 0.55 by year 6, with `arrivals_food_shortage` the first binding limit in 9 of 12 towns. FOOD1 traced where the food goes, month by month, on reproducible seeds.

**Short answer: grown towns do feed themselves over a year.** The "half" comes from three things. The reading is taken in winter. Tools run out in winter. And two gates block arrivals, reading the commons table and production rather than hunger or stores. A drag (lodges on felled woods) adds to the first two. Land, soil, labour share, effort and spoilage aren't what binds at 50-300 people.

How it was measured: a read-only probe (`test-logs/food1/food_probe.gd`) extends `tests/sim/growth_pressure_check.gd` and prints one line a month. Each line holds every food workplace's output factors (the same ones `City.apply_building_output_modifiers` multiplies), the stores by owner, the shortage flag days, the days families went short, effort stages, the arrival blocker and the estimates. It is confirmed not to change a town: the plain harness and the probe give identical lines (`plain_balanced0_y1.log` against `smoke_balanced0_y1.log`), and two probe versions give identical towns. All runs used `--arrivals=4 --meta=upkeep_tools_reach,vacant_not_producer --yearly` at sprint base 203506a, plus another agent's uncommitted guard at `household_economy.gd:220`. Balanced seeds therefore diverge from the TM logs. forested_2 matches TM ONTOOLS to day 1289. Logs and `digest.py` are in `test-logs/food1/`.

| Town (seed) | Year | People | Food made / eaten, whole year | Winter only (what YEAR reports) | Days of food stored at year end |
|---|---|---|---|---|---|
| balanced_1 (190248778) | 3 | 100→203 | 1.27 | 0.96 | 78 |
| balanced_1 | 4 | 213→295 | 1.07 | **0.56** | 69 |
| forested_2 (2487541759) | 5 | 155→268 | 1.12 | 0.87 | 46 |
| forested_2 | 6 | 275→408 | 1.05 | **0.73** | 41 |
| balanced_3 (2289068894) | 2 | 54→132 | 1.21 | **0.61** | 63, then 0 by day 839 |

## The mechanism, in order
1. **The reading is a winter reading (harness).** The YEAR line's `food_ratio` covers the last 90 days of each year (`growth_pressure_check.gd` `measure_year`, day % 360 == 359), and those days are always winter. Fields yield 0.8 of their mean in winter (`FARM_SEASON_YIELD`). A town at 1.05-1.27 over the year reads 0.56-0.96.
2. **First domino of the late fall: tools run out in winter.** At 130-400 people the community's tools run dry while toolmaker families hold the rest, and proper workplaces drop to hand work (a third of their output) in the season that yields least anyway.
   - balanced_1, day 1439: 21 of 36 farms by hand; community tools 7, toolmakers holding 114; 70 food made against 145 eaten.
   - balanced_3, days 689-809: 18 of 26 food workplaces by hand; community tools 95 → 6. 106 days of stores drained to 0 by day 839, then hunger and departures (132 → 73 people).
   - forested_2, year 6: community tools 515 → 12; farms at 0.68 of full upkeep by day 2159.
   The TOOLS2 fixes delay this but don't stop it. That is the TOOLS line's problem, not food's (open owner decision 3, a tool reserve for workshops).
3. **The gate on newcomers reads the commons table, not hunger** (`HouseholdMigration.get_arrival_blocker`, line 202). `food_shortage` is set whenever the open table can't cover a family (`TownCommons.feed_from_table`, `town_short = true` before larder, neighbours and market). Under the Shared compact, the food stays with the farm families who grew it. In the months the flag was up, families' own shares held 91-95% of all stored food, and 6 of 17 (balanced_1) and 9 of 21 (forested_2) of those months had no family short at all. Example: forested_2, day 719, flag up 28 of 30 days, 0 family-days short, 263 food stored, 244 of it families' own.
4. **The production gate ignores stores and the newcomer's hands** ("farms can't feed more", same function). It compares `estimate_daily_food_production` with eating after the arrival, as though a newcomer only eats. In these towns 62-77% of households work food. In balanced_1 it blocked in 10 of 10 months with 30 or more days stored. Days 1289-1349: 86-111 days stored, autumn yielding 216 a day against 140 eaten, arrivals blocked. In forested_2, years 1-3 (32-52 people, 12 households, all working), the town grew only by births. The two gates turned away 127 arrivals (to day 1079) while production ran at 0.94-0.99 of eating.
5. **A labour sink: hunters' lodges on felled or shared woods.** A lodge's yield depends on the woods within its reach (`TownLand.get_land_factor`), and those are shared with rival lodges and felled by woodcutters, even when the town's game stock is full (0.99). balanced_1: 9-13 hunting families make 1-3 food a day at 2-8% of a lodge's output. forested_2, year 6: 21 hunting holdings (28% of food workplaces) at 0.28-0.56, making 19% of the food.
   Two reasons they stay:
   - `OccupationReview.get_triggers` has a failing-land trigger only for timber, so a lodge at 0% never starts a review.
   - `FamilyInitiative.get_improve_desire` (line 805) improves a snare line into a lodge on "proper work yields three times as much", without looking at the land. Family 9 improved at reach 0.12 and has sat at 0.00 for 510 days.

**Not binding at 50-300 (checked):**
- **Labour share** rises from 0.44 to 0.77 as towns grow.
- **Effort** (working to need) stays at "dedicated", factor 0.96-1.00, the whole time. Families never hold 90 days of their own food.
- **Newcomers' skill** costs about 5-15% (farm proficiency averages 0.82-0.97).
- **Travel** takes 4-14% and rises with size.
- **Soil** under fields averages 0.84-0.97.
- **Spoilage** is 0.4-2.4% of eating.
- **Land:** 76-115 free fertile tiles remain in reach.

**Question 1 (the stand-in):** the growth stand-in never marks land to till (only the `led`/steward players do, through `Divergence.steward_till`). That doesn't bind before about 350 people. It first shows in forested_2 at 352-408 people, where 2-8 families want gardens and find no fertile land near their homes, which raises the "Families find no land" card (`overview_page.gd` `get_no_land_cards`, with the Till and Clear tools). One defect delays this wall:
- `TownLand.get_fertility_at` averages the field's 9 tiles, and tiles that aren't farmland count as fertility 1.0 and never tire.
- `building_placement.gd:67` needs only one fertile tile.
- So fields stand on 3-5 fertile tiles out of 9 at full yield, and S12's tiring touches about half the field.

## The player's decision
The decisions that answer this already exist; the growth stand-in uses none of them:
- the compact's food rate, or the release (fills the commons table);
- Till and Clear (land);
- the hunting-grounds card (keep the woods around lodges);
- the tools appeals.

The cards don't point to them where it matters:
- "Food has run out" (`get_food_causes`) fires on the empty table while no one is hungry, and lists only production causes. It doesn't say who holds the food or name the compact rate.
- The newcomer card doesn't say the gate is shut, or why.

## Fixes, ranked by player value (each behind a city meta, default unchanged)
0. **Measurement first (harness, not game).** Add a whole-year food ratio (360-day window) to YEAR. Give the growth stand-in the steward's till step when the no-land card shows. File: `growth_pressure_check.gd`. Effect: TOOLS2's 0.55 reads as 0.75-0.9 a year, and the land wall becomes visible. Risk: none to play.
1. **`food_card_shows_holders`** (UI, `overview_page.gd` `get_food_causes`, food responses): when the table is empty but families hold N days of their own, the card says so and offers the compact food rate and the release. It says "Food has run out" only when families actually go short. Effect: the player sees a real lever at the moment it matters (the calling-trap lesson). Risk: low, UI only.
2. **`arrivals_read_hunger`** (`HouseholdMigration.get_arrival_blocker`).
   - (a) The shortage blocker reads families actually short this month, not `resources.food_shortage`.
   - (b) The production blocker passes when all food held (community, families' shares, larders) covers the town's deficit plus the newcomer's eating for about 120 days. The number is a game convention, its first harvest.
   Effect: stalled small towns grow by arrivals, as in forested_2 years 1-3, and the welcome petition becomes the player's call. Risk: towns reach the winter tool wall sooner and fall harder. That is real fragility, but measure it.
3. **`land_failing_review`** (`OccupationReview.update_strain`/`get_triggers`): a failing-land trigger for woods, water and pasture work, like timber's (yield at or below the failing card's 0.67 of its peak, held 3 months). Also, `get_improve_desire` weighs the yield of the land under the work before improving into a proper lodge. Effect: in balanced_1, 9-13 families move from about 2 food a day to fields, roughly +25-35 food a day at 300 people (about +20%). Risk: work churn, and a demand for fertile land that pulls the till decision forward (that pull is the point).
4. **`field_fertile_share`** (`TownLand.get_fertility_at`): tiles in a field that aren't farmland yield nothing, so a field yields by its fertile share and S12 tires all of it. Effect: land binds at 100-300, and Till/Clear becomes the food decision of a growing town. Risk: a large balance shift and fewer food-secure foundings. Only worth doing once fix 0 lets the stand-in till.

## Owner calls
- Fix 2 touches the arrival rules beside open owner decision 2 (draw newcomers by standing). *Recommended:* build it behind its meta as a separate measure, and don't fold it into decision 2.
- The winter tool wall (mechanism 2) belongs to open owner decision 3 (a tool reserve for workshops). *Recommended:* yes, as the handoff says. FOOD1 adds evidence that toolmakers' own shares hold most tools at 130-400 people.
- Fix 4 changes how S12 reads soil. That's a director call, not an owner decision.
- Nothing here touches decision 1 (working to need): effort wasn't a factor.

## Risks and the cheapest check
Riskiest assumption: that winter tools, not food work, are the main late domino in most of the 12 TM towns. Three seeds were traced; the collapsed TM towns (balanced_2, fertile_valley_3, forested_1/3) were not. Cheapest check: rerun the TM batch with fix 0's whole-year ratio and a by-hand count in each season, then read whether winter by-hand comes before each collapse.

## FOOD2 built (2026-11-28, `sprint/2026-11-27/food2`)
Fixes 1-4, each behind its own city meta, off by default (since DEF2, 2026-12-02, `arrivals_read_hunger` and `land_failing_review` are on by default in the sprint build, off with `no_<meta>`: `docs/ARCHITECTURE.md`, Sprint defaults). With all four off, a 240-day reference town (`tests/food_limit_reference_town.gd`) matches the sprint base (e8c9838) field for field. Rules: `tests/food_limit_validation.gd`. Numbers: `economy_balance.gd`, "The food limit's real causes".
- **`food_card_shows_holders`** (`SidebarOverviewPage.get_food_holders_card`). While the table is bare and families hold food of their own, the card says who holds it ("The families who bring in the food hold 97% of the town's food; the community holds 3%") and how many days it would feed the town. It offers the compact's food rate (`change_compact_rate`, food +1) and the release (`change_release` +1), both through `main.gd`'s existing actions. It's titled "The common table is empty" until a family actually goes short, then "Food has run out", with the usual causes and responses. If no family holds food, the usual card shows.
- **`arrivals_read_hunger`** (`HouseholdMigration.get_hunger_blocker`).
  - The shortage gate reads the families short in the month just closed (`FAMILIES_SHORT_KEY`, counted before the month clears their days) or so far this month. The table's flag no longer counts.
  - The production test adds the newcomer's two working adults at the town's food per working adult (`ARRIVAL_WORKING_ADULTS`).
  - It also passes while all food held (the store with families' shares, plus larders) covers 120 days (`ARRIVAL_STORES_COVER_DAYS`) of the town's own shortfall plus the newcomer's eating.
- **`land_failing_review`**.
  - Woods, water or pasture work at or below 0.67 of its best (`LAND_FAILING_SHARE`) for a season starts an urgent review (`OccupationReview.LAND_FAILING`), as timber's does.
  - `FamilyInitiative.get_improve_desire` weighs the land under the hand work it would improve, with `get_work_desire`'s land term (`LAND_WEIGHT`). A snare line with no game in reach loses about 3 points toward a lodge.
  - Stone and clay are left out: a worked-out pit already lets its family go.
- **`field_fertile_share`** (`TownLand.get_fertility_at`). A field's tiles that aren't farmland yield nothing. A field on 1 fertile tile in 9 yields a ninth, and ten years' cropping takes its yield to 0.64 of fresh (the soil's steady level is 0.63), where the old reading stays at 0.96. This is a large balance shift, and it reads into site choice too (`FamilyInitiative` scores field sites by it). **A director call on S12, to be measured later** (with fix 0's till step, which isn't built). `building_placement.gd`'s one-fertile-tile rule is unchanged.

**Smoke** (one seed, not a measure): balanced_3 (2289068894; `--starts=1 --from=3 --years=3 --arrivals=4 --yearly`, TOOLS2's two metas in both arms), metas 2+3 on against off.

| | Off | On |
|---|---|---|
| People, year 1 / 2 / 3 | 54 / 132 / 73 | 54 / 140 / 75 |
| Arrivals that came (boom) | 31 | 32 |
| Turned away: production / shortage | 20 / 48 | 12 / 52 |
| Food at the end: days stored, made/eaten | 0.2, 0.46 | 0.1, 0.26 |
| `arrivals_food_shortage` binds | day 989 | day 959 |

- This town falls at the winter tool wall (mechanism 2), so its shortage blocks are mostly real hunger, and fix 2 changes little here.
- The production gate turned away 8 fewer families.
- The town grew a little larger and fell a little harder in year 3, the fragility the brief predicted.
- forested_2's stalled years 1-3 are the case fix 2 is for. They aren't measured yet: the matched batch is the next step.

Logs: `test-logs/run/20261128-210212-growth_pressure_check` (off) and `20261128-210216` (on).
