# Why growing towns lose their tools, and with them their food (brief TOOLS1, 2026-11-27)
Status: proposed (investigation only; no game code changed)

## The problem
The growth harness (`tests/sim/growth_pressure_check.gd`) caps balanced towns at 25-39 people, even with `--arrivals=4`. On seed 169371232 at year 8 the town had no toolmaker, 0 tools, 5 farms making 1.5 food a day each, and 162 departures per 100 people a year. Land, woods and travel don't bind.

**Mechanism: the town has tools and wood, but under the shared compact they sit in the wrong families' shares, and no rule moves them to where they're needed.**
1. **A toolmaker can't get wood.** Its input is limited to the community's wood above the hearths' reserve (`TownFuel.get_reserve`), plus its own share (`City.apply_input_output_production`, city.gd:1461). Woodcutters and gatherers keep 40% of what they cut, and that pile reaches 500-1,000 wood. The community's share is burned first, and in the cold seasons the reserve takes all of it. The toolmaker holds no wood (`wd0` every month) and can't buy any, because the market's wants (`TownMarket.get_wants`) cover winter fuel and building sites but not a workshop's inputs. So every winter the toolmaker stands idle.
2. **Tools that are made can't reach upkeep.** A workplace funded by the community (every farm here, and in seed 190248778 even the toolmakers' own workshops) draws upkeep from the community's tools only (`City.get_upkeep_payer`, city.gd:1893; `TownLedger.get_available`). The toolmaker keeps about 35-40% of its output. Nobody buys it, because a family only wants tools for a holding it pays upkeep on itself (`TownMarket.get_wants`, line 53; `HouseholdEffort.get_needs`, line 64). The tools pile up in the toolmakers' own shares while the workplaces fall to hand work, and the toolmakers go hungry holding goods nobody will buy.
3. **An empty toolmaker blinds the town.** When the toolmaker family leaves, its building stays and still counts as a producer (`FamilyInitiative.count_producers`, line 997, counts empty buildings). Narrow shortage recognition (`get_shortage`) therefore reads 0, and every family weighs "others already make tools" (−2.5). No family looks at toolmaking again.

## Evidence (logs in `test-logs/tools1/`; trace `test-logs/tools1/tools1_trace.gd`, an untracked subclass of the harness that only reads state)
- **Seed 169371232, growth stand-in** (`s169_growth_y4_v2.log`, `s169_growth_y5.log`):
  - **First winter, d299-449:** the toolmaker (family 5, road calling, one working adult) is idle for wood on 21-29 days a month. Tools fall 13 → 1; the store holds 71-116 wood, of which the community has 1-6 against a fuel reserve of 5-20.
  - **Second and third winters:** the same pattern. The toolmaker was idle for wood on 148 days of year 2 and 205 days of year 3, so tools went 33 → 2 (d629-809).
  - **Departure:** family 5 stayed through hunger ("keeps its toolmaker: it has built up its toolmaker; tools are running out") and departed at d1109 (hardship 18, threshold 16).
  - **Vacancy:** the toolmaker then stood empty until d1709, with tools at 0. In that time 0 occupation reviews named toolmaking as the alternative (the last was d720), and the `essential_shortage` trigger fired 0 times in 4 years. Proper workplaces worked by hand rose to 11-13 of 14.
- **Seed 169371232, led stand-in** (`s169_led_y5.log`): at d1019-1079 the store holds 116-120 tools, all in toolmaker families' shares (community 0), and about 1,000 wood (community 18-24). Farm upkeep misses 23 of 23 in two months, 15 of 18 proper workplaces go to hand work, food per working adult falls 0.81 → 0.25, and people fall 58 → 22.
- **Seed 190248778** (`tools1_s190.log`): the town grows to 198 people, then at d1079-1139 three toolmaker families hold 13 + 69 + 64 tools. Their own workshops are community-funded (`$comm`), so they go to hand work holding them. The community has 8-9 tools, farms miss 27 of 37 upkeeps, by-hand workplaces go 0 → 25 of 55, and the food ratio falls 1.19 → 0.65. *Caveat:* this run diverged from the archived harness log after d209 (archived: limit at 39 people, d509), most likely because its `--targets=20,40` adds a reading at 40 people. Check: rerun with `--targets=20,100` and `--repeat`.
- **Tools come before food.** On seed 169 food per working adult was 0.63 in year 1 and 0.76 in year 2, then 0.51 in year 3. By year 3 the community's tools averaged 0, and food workplace-days were 25% worn (upkeep missed), 5% by hand, 32% hand work and 12% skipped. In year 2 they were 12%, 0%, 18% and 4%. Seed 190 held 0.94 a working adult at 152 people until its tools were stranded.
- **Fields and soil aren't the first cause.**
  - `tilled_by_families` is 0 because families till only land the player marks (`TownFarmland`), and the growth stand-in marks none. Arable land isn't short either: 128-197 free fertile tiles in reach.
  - Fields stay few because newcomers take hand gardens and don't improve them ("it would spend scarce wood and tools"; the protected tool reserve, 4 + 2 per proper workplace, blocks improvements once tools are low).
  - Soil under fields is 0.84-0.92 at year 4 and 0.69 at year 8, settling toward the designed 0.62. That is a 10-30% drag, not the trigger.
- **The same ownership problem makes families cold.** Fuel-short days rose 23 → 134 a year with 500 wood held privately. This wasn't traced further.

**Upper-bound probes** (seed 169, 4 years; the trace's `--t1fix`, which changes ownership only and moves goods for free once a month, so it isn't a fix):

| Probe | People, year 3 / 4 | Food ratio, year 4 | Proper workplaces by hand, year 4 | Tools held, community / families, year 4 |
|---|---|---|---|---|
| none | 49 / 29 | 0.79 | 10.7 of 14 | 0 / 0 |
| tools beyond own keep → community | 25 / **69** | **1.19** | **0** of 21 | 135 / 3 |
| 30 days of wood → toolmaker | 54 / 37 | 0.51 | 16.5 of 19 | 0 / 66 (stranded) |
| both | 46 / 30 | 0.85 | 4.3 of 11 | 2 / 1 |

- **Wood alone** gets the toolmaker working (idle-for-wood days 148 → 75 in year 2) but only moves the jam to the tools' ownership.
- **Tools alone** is the clearest gain.
- **These are single runs and chaotic.** In "both", toolmaker family 5 still left at d1259, hungry: the probes feed no one. A real fix must pay the toolmaker in food.

## The player's decision
Today there is none. Tools vanish with no visible cause: the store's total looks fine, as with 116 tools while every farm runs by hand. With the fixes, the existing compact rate and release become the lever, as intended: how much of the craft output is the community's to spend on upkeep.

## Fixes (smallest first; each behind a city meta, default off, so today's behaviour is unchanged)
1. **Upkeep reaches the tools: market wants, and the worker's own share** (meta `upkeep_tools_reach`). Highest value.
   - **What:**
     - (a) `City.update_building_maintenance`: when the community can't cover a community-funded workplace's upkeep, the family working it pays from its own share. This alone frees the toolmakers' own workshops (69 tools idle in one family).
     - (b) `TownMarket.get_wants` and `HouseholdEffort.get_needs`: a family wants 2 upkeeps' worth of tools for its holding whenever the community's tools are below the protected reserve, not only when it pays the upkeep itself. Farmers then buy the toolmakers' tools with food on market day, and the toolmaker eats. That answers its hunger departure.
   - **Expected:** no stranded tools, by-hand workplaces near 0, and the toolmaker staying. The probe's bound is 29 → 69 people at year 4.
   - **Risk:** `city.gd` is a high-risk file (one branch). Poor families may lack the food to buy, so add a test case for that. It changes working to need, which is open owner decision 1. No save fields.
2. **A workshop buys its inputs** (meta `workshop_inputs_at_market`).
   - **What:** `TownMarket.get_wants` (and `HouseholdEffort.get_needs`) adds about 30 days of its workplace's inputs at its pace, for the toolmaker 2 wood a tool, bought from woodcutters' spare wood with the food it earns under fix 1.
   - **Expected:** idle-for-wood winter days roughly halve, as in the wood probe.
   - **Risk:** worth little without fix 1, so build it second and measure the two together. The hearths' reserve stays as is (survival first).
3. **An empty workplace doesn't count as a producer** (meta `vacant_not_producer`).
   - **What:** `FamilyInitiative.count_producers` counts only worked buildings and projects. A town whose toolmaker left then sees "no one makes tools" and its shortage, and the early review can move a family.
   - **Expected:** a 600-day vacancy becomes a review within about 30 days.
   - **Risk:** it changes food and wood counting too, unless limited to tools in its first version.

**First milestone:** fixes 1a and 1b behind `upkeep_tools_reach`. Compare switch on and off on balanced starts 0-4, `--arrivals=4 --years=4`, and natural growth (`--arrivals=0`). Measures:
- people at years 2 and 4;
- tools held by the community and by families;
- by-hand workplaces;
- the toolmaker's tenure;
- food per working adult.

Success means fewer by-hand workplaces and no town past year 2 with more than 20 tools in families' shares while upkeep is missed. Watch for the cost: food leaving farm families' larders.

## Owner calls
- **Fixes 1 and 2 change who may draw on whose goods.** That is the property model's upkeep rule (`PROPERTY_AND_COMMUNAL_RESOURCES.md` §4.2) and the market's wants, so they touch the tax and release direction and open decision 1 (working to need). *Recommended:* build them behind the switch; the owner decides the default after the comparison.
- **Fix 3 is the parked "tool gap"** (HANDOFF, families-lead parked list; `WORKPLACE_CHOICE_INVESTIGATION.md` correction 2). It also changes narrow shortage recognition, an owner-approved default. *Recommended:* build it behind a switch and keep it off until the owner takes up the tool gap. The evidence here: the gap appears in a growing town after its toolmaker leaves, not only at founding.
- **Open decision 3** (a tool reserve for workshops) is marginal here: carvers and sculptors used 17-27 tools a month in seed 190, against 148 stranded.

## Risks and the cheapest check
**Riskiest assumption: that the market actually moves tools once farmers want them,** which needs farm families to have spare food at market. Cheapest check: rerun the trace with fix 1b only and read `market_traded.tools` and the toolmaker's food share. Also confirm the seed 190 divergence (targets) before using that run for comparisons.

## TOOLS2 built (2026-11-27; branch `sprint/2026-11-27/tools2`)
All three fixes, each behind its own city meta, off by default (since DEF2, 2026-12-02, `upkeep_tools_reach` and `vacant_not_producer` are on by default in the sprint build, off with `no_<meta>`: `docs/ARCHITECTURE.md`, Sprint defaults); with all three off a 240-day reference town plays field for field as before (`tests/tools_reach_validation.gd`). Numbers: `EconomyBalance` "Goods reach the work that needs them".
- **`upkeep_tools_reach`** (fix 1): `City.update_building_maintenance` takes what the community lacks of a community-funded workplace's upkeep from the working family's own tools (the community's go first; through `TownLedger.charge`; another family's never). Only while the community's tools are below the protected reserve, a family keeps and wants 2 upkeeps of tools for its holding (`TownMarket.get_upkeep_tools_keep` in `get_keep`; `wants_upkeep_tools` in `HouseholdEffort.get_needs`), so farmers buy the toolmakers' tools with food. A family with no food beyond its keep buys nothing and stays short.
- **`workshop_inputs_at_market`** (fix 2): a working workshop keeps and wants 30 days of its inputs at its base pace, less what it can draw of the community's beyond the hearths' reserve (`TownMarket.get_workshop_input_need`); inputs outside the market's usual goods (wool) are added to its wants. Not tools (review): a carver or sculptor would want 60 a month against a farm's upkeep of 2.
- **`vacant_not_producer`** (fix 3): `FamilyInitiative.count_producers` counts only worked toolmakers (and projects); food and wood count as before.
- **Harness:** `growth_pressure_check.gd`'s readings now give back the game caches they fill (`take_caches`: TownWoodland's cutting targets, kept until the woods change, and the logistics and land caches), and `--yearly` adds a YEAR line (people, food, tools by owner, workplaces by hand, toolmakers).
- **The seed 190 divergence wasn't `--targets`.** Seed 190248778 (`--arrivals=4`) gives identical END and LIMIT lines with `--targets=20,100` and `--targets=20,40,100` (196 people at day 1079, three years), and `--repeat` is identical (`test-logs/tools2/proof_*.log`). On the unchanged base (d56c26e) `--targets=20,40` and `20,100` also agreed (92 people at two years). So today's build grows this town past 100 people whatever is read; the archived run that stopped at 39 people came from an earlier build (before FL2 changed petition timing). The cache hand-back stays as a guarantee that readings are pure; this run alone doesn't show that a reading ever changed an outcome.

**Smoke** (seed 169371232, balanced start 0, `--arrivals=4 --years=4`; `test-logs/tools2/smoke2_s169_y4_{off,on}.log`, the same yearly lines as the first build's). One seed, so it shows direction only:

| Year | People off / on | Food ratio off / on | Tools community+families off / on | Proper workplaces by hand off / on |
|---|---|---|---|---|
| 1 | 24 / 28 | 0.72 / 0.72 | 0+3 / 0+1 | 1 of 6 / 1 of 6 |
| 2 | 47 / 44 | 0.82 / 0.84 | 0+7 / 17+18 | 0 of 9 / 0 of 11 |
| 3 | 44 / 46 | 0.40 / 0.80 | 0+0 / 0+49 | 2 of 9 / 0 of 10 |
| 4 | 25 / 38 | 0.56 / 0.81 | 0+0 / 0+46 | 3 of 6 / 2 of 8 |

- On, the toolmaker stays and food holds (0.80 against 0.40-0.56 in years 3-4); the town still stops near 40 people (the `arrivals_food_shortage` limit at day 479 on, 449 off).
- **Where the tools sit:** at years 3-4, 43-44 of the 46-49 tools held by families are the toolmaker's own (`families_by_work` in the YEAR line); the farms hold 2-6. That is the toolmaker's surplus beyond what the farms want (2 upkeeps each while the community is short), not a carver's or sculptor's (the town has none). 2 of 8 workplaces still go by hand at year 4 (not traced).
- **Tick cost at equal size** (`smoke2_*`, review build; mean of the 30 days before the town first reached the size, off / on): about 33 people 84 / 234 ms, 24 people 54 / 179 ms, 40 people 244 / 181 ms. On ordinary days both arms cost about 7 ms at 24 people; the gap is the month's one heavy day (5.2 s on against 1.4 s off at 24 people). Whole runs took 246 s off and 235 s on. Both arms ran beside the gate, so the figures are noisy.
