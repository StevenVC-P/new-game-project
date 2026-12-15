# What becomes hard at each size, and what carries households there (brief SCALE2, 2026-11-29)
Status: proposed (analysis only; no game code changed). Answers the mission's priority 5 with this sprint's evidence.

## The question, and the rules of the answer
For about 20, 100, 500, 2,000, 10,000, 50,000, 250,000 and 1,000,000 people: what gets hard and which relationship it grows from, what the game models now (or tests behind a switch), what it lacks, what the player does at that size, where the code turns superlinear, and the cheapest fix that keeps every family a `Household`. Bound by GAME_VISION (Families At Scale, scale guardrails), the master roadmap's settled decisions (2: sectors; 3: no guarantees; 5: grouped families; 6: millions), and no population penalties: every difficulty below comes from where homes stand, who holds what, what families share, or how many sources serve them. Nothing reads the head count. **Phase 4 (grouped families, weighted records) is off-limits.** Where a band needs it, this brief says so and lists only what Phase 4 would have to preserve, as requirements drawn from evidence. It doesn't design records.

## What the evidence says today
- **Ceiling: the low hundreds.** No balanced town grows past 25-39 under the old rules (SCALE1). Today's build reaches 196 (PERF1 seed), 328 at most in 60 TM1 growth runs, and 408 in FOOD1's forested_2 trace. None reaches 500. Boom towns pass 100 and then collapse (TM1). In natural growth no town reaches 100.
- **What binds is coordination, not scarcity.** Goods sit in the wrong shares under the compact (TOOLS1: 116 tools held by toolmakers, community 0, 15 of 18 workplaces by hand). The winter tool wall hits at 130-400 people (FOOD1: 21 of 36 farms by hand with 114 tools held by toolmakers). The arrival gates misread the town: the table shows "shortage" while families hold 91-95% of the food, and 127 arrivals were turned away while production ran at 0.94-0.99. Hunters stay on spent woods. Land, soil, labour share, effort and spoilage don't bind at 50-300.
- **Cost in real towns is worse than in the synthetic one.** Synthetic: about 50 ms a day fixed, 365 ms at 800 households, growth exponent 1.22 above 400 households (P1-5). Real town at 59 families (196 people): the month's turn fell from 49 s to 2.5 s (PERF1, an O(H³) ranking), the worst review month from 26 s to 8 s (PERF2), and every fifth day still costs about 1 s (`FamilyInitiative.advance`). At 1x a game day has 2 s. **A real 200-person town already overruns 1x on its heavy days.**
- **Map:** 64×44 = 2,816 tiles. The planning numbers (MAP_SCALE_ARCHITECTURE: 12 built tiles a household plus 3×3 farms for 8 people) fill it at roughly 400-700 people. FOOD1 saw the first "no fertile land near homes" at 352-408 people.
- **Geography decides early.** 15 of 20 pool sites have no surface water (URB1a step 0). With `urb1_water` on, a dry site's first decision is a well. One well serves 250 people comfortably.
- **Attention:** policies are the player's scaling answer so far. Rules answer 75% of hamlet petitions, newcomer asks reaching the player fall from 1.21 to 0.12 a town-year, and 96% of cards come in council months (POLM). Policy players lead (+7.1 people a town against no player, p = 0.23, not significant).

## The bands
Households are counted at about 3.5 people each (P1-5's towns). The historical analogues are approximate, widely cited figures, given for shape only; ask the historian before any of them sets a rate.

### About 20 people (4-6 households): camp and hamlet
- **Hard:** shelter, the first harvest, the first winter. One family's labour is a fifth of the town, so its departure decides the year. Relationships: labour per family against needs; a single supplier of each good.
- **Modelled:** all of it (camp → hamlet stages, larders, compact, tools upkeep, cold). Dry sites: the well (URB1a, off).
- **Player:** answers each petition personally, which teaches the readings (FL2/FL3 councils).
- **Cost:** about 8 ms a day. No wall.

### About 100 (25-30 households): the village. Today's binding band
- **Hard:** stranded goods under the shared compact (tools in the toolmaker's share, wood in the woodcutters'), toolmaker vacancy that nobody reads as a shortage, arrival gates reading the table instead of hunger, and a frontier boom outrunning tools (boom and bust). Water on dry sites. Relationships: *ownership* (who holds a good) against *need* (who uses it); seasonal yield (winter 0.8) against tool upkeep.
- **Modelled / experiments:** TOOLS2 (`upkeep_tools_reach`, `vacant_not_producer`: peak 81.5 → 101, p = 0.07), FOOD2 (`arrivals_read_hunger`, `land_failing_review`, `food_card_shows_holders`, `field_fertile_share`), URB1a wells. TM2 decides the defaults. **Lacks:** a fix for the winter tool wall (open decision 3).
- **Player:** petitions → hamlet standing policies (POL1a). The decisions that answer the walls exist (compact food rate, release, Till/Clear, tools appeals), and FOOD2's card now points to them.
- **Cost wall:** not pairwise *counts*. It is town-wide reads repeated inside per-family decisions: the influence ranking per appeal (fixed), the site search per trade (memoized), `get_receptiveness` still 17 ms a call. **Fix:** per-pass memos, byte-identical (PERF2's pattern).

### About 500 (140-150 households): large village / early town (cf. English small towns, a few hundred to 2,000 people c. 1300)
- **Hard (expected; only 328-408 seen):**
  - **The winter tool wall at full size.** FOOD1 traces it at 130-400.
  - **Land within walking reach.** Fields' reach and the stand-in's tilling bind from about 350 (FOOD1). `field_fertile_share` makes land bind at 100-300.
  - **One well per 250 people:** the second source, and where homes go relative to it.
  - **The store walk and the commute grow with √homes** (travel share 4-14% and rising; capped at 0.6).
  - **"Everyone judges everything" breaks:** a grant or an honour is judged by every household in town (`TownSocial.judge_distribution`, town_social.gd:1101; `recognize`, :917; `ask_for_land`'s observers, :900). Each judgement writes memories and ties. At 150 households that is 150 trust changes per grant: a social relationship at the scale of a band, past the ~150 people one community knows (Dunbar 1992).
  - **The map fills** (above).
- **Modelled:** travel share, storehouses (`get_store_tiles`), roads, path wear, wells, the land-failing review (off). Partly: congestion (traffic is tallied but has no capacity). **Lacks:** a second store's or market place's effect as a decision, fouled water (URB1b), fire (URB1c), districts, and a social scope smaller than the town.
- **Player:** village by-laws with their institution, the meeting hall (POL1b). Attention moves to wells and where homes go, jars and the store (IND1b), and workshop supply. A dry site's first well comes from its families (URB1a2).
- **Cost wall:** O(H²) reads (table below). Synthetic 400 households: 157 ms a day. Real towns run at several times their synthetic cost per family. **Fix:** indexes plus per-pass memos, byte-identical, first; then the scope of judgements as a measured design change.

### About 2,000 (550-600 households): the market town
- **Hard:**
  - **Food from beyond walking reach.** Farms 3×3 for 8 people means about 2,250 farm tiles, more than the 64×44 map holds with homes on it. Families whose fields lie far from home pay the travel share, so outlying hamlets and farmsteads near their fields make sense. Those are satellites from the travel relationship, not from a rule.
  - **Several wells** (8+ at 250 each). Fouled water where homes, middens and sources crowd together (the early-modern "urban penalty"; URB1 grounding: 1.3-2× a hamlet's deaths per head when left unanswered).
  - **Fire** in contiguous timber blocks, a spacing percolation threshold (URB1c).
  - **A single market day** where each family's market reads every other family (`TownMarket.get_obtainable`, town_market.gd:175, is O(H) per call, called per family per trade).
  - **The gathering** and one Speaker for 600 households.
- **Modelled:** none of the town-scale answers yet. A town this size can't exist on today's map.
- **Player:** Early Town offices (POL1c): delegation to the Speaker, one stores budget, culture-reading rules. Then the first decisions per district: which quarter gets the next well, store or market place; residential land by water or by fields.
- **Cost wall:** synthetic 800 households 365 ms a day at exponent 1.22, inside 1x but not 10x. **Fix that keeps households:** the comparisons that matter locally (the market's offers, regard, sharing, middle wealth and merit) take the *district* as their scope. Each family is still simulated; it compares with its quarter, not the whole town. Also a larger town map (behind a switch; an owner call). **This is the last band with every family as a `Household`, simulated daily.**

### ----- Phase 4 begins here (about 1,000 households; evidence to set it) -----
P1-5: per-household cost turns superlinear at 400-800 households, and full detail stops scaling at about a thousand households a town. Real towns cost more per family than the synthetic one, so today's honest line is somewhere between 2,000 and 4,000 people. The items below aim to make real towns follow the synthetic curve, so that the line can be *measured*. Monthly forms of daily production and consumption are Phase 4's first item (roadmap), so this sprint doesn't build them.

### About 10,000 (about 2,900 households): the regional city (cf. large provincial towns c. 1300)
- **Hard:** a hinterland 199 tiles across with farms (MAP table), where only 6-34% of open land is arable, so the city depends on satellites and carting. Water needs conduits or carriers (URB1's later item 4). Sickness makes the city a demographic sink that migration has to refill. Specialised trades each have many families, so replaceability becomes real.
- **Needs:** Phase 4 grouping (labour first), Phase 5 sectors and roads, and E13 V4 regional value. **Lacks:** all of it.
- **Player:** districts and infrastructure: mark land use, build wells, conduits, roads and stores. The player answers district petitions by policy, not families' petitions one by one.

### About 50,000 (about 14,000 households): the city (cf. London c. 1300, about 80,000)
- **Hard:** several markets and districts with their own culture mixes. Hinterlands approach the neighbours': two settlements meet at about 100,000 (MAP). Regional supply chains, so a lost route or supplier hurts several districts.
- **Needs:** Phase 5 (community record shared by towns, districts and satellites; supplier cascades), Phase 6 Patterned districts.
- **Player:** regions: roads, satellites, trade and law. Districts govern their own petitions through institutions.

### About 250,000 (about 71,000 households): the metropolis
- **Hard:** a whole region's land (500,000 ≈ a region, MAP). Opening time (15 s at 500,000, linear in land). Satellites are necessary for food.
- **Needs:** Phase 6 (opening by sector, far-view legibility), packed land-use records.

### About 1,000,000 (about 285,000 households): the great city (cf. Rome c. AD 1, Edo c. 1720)
- **Hard:** overflows a region. 10,400 regional tiles of built land.
- **Measured:** packed records at weight 1 take 7.7 MB with a 34 ms monthly pass. `Household` objects would take 2.9 GB, a dead end. Frames cost 1.41 ms; opening takes 33.6 s.
- **Needs:** Phases 4-6 together. The representation of the million-person city is deferred (settled decision 7).

## Where the code turns superlinear today (H = households)
| Path (file:line) | Order | Behaviour-preserving fix |
|---|---|---|
| `get_receptiveness` → `TownRegard.get_ranked` per appeal (family_initiative.gd:922; up to 4·H appeals a month) | O(H² × ties) a month after PERF1; 17 ms a call at 59 families | rank once per pass (memo cleared when regard or ties change), as PERF2 did for sites |
| `TownMarket.get_obtainable` (town_market.gd:175), per family per trade from `FamilyInitiative` (:670, :726) | O(H²·trades) on initiative days | a day's offers total per good, minus the asker's own |
| `TownMarket.is_wealthy` (:372) sorts all wealth per call, through `TownSocial.is_prosperous`; `get_middle_merit` (town_social.gd:1026); `judge_distribution`'s median (:1103) | O(H log H) per call, ×H per pass | the middle once per pass |
| `judge_distribution`, `recognize`, `ask_for_land` observers: every household (town_social.gd:1108, :929, :900) | O(events × H); events grow with H | **not identical:** scope to known households (ties, kin, the neighbour grid, as `TownRegard.notice` already does), behind a meta |
| `TownErrands.get_kin` (town_errands.gd:221), each family scans all | O(H²) a month | children index by parent, as `TownSocial.get_kin` already has |
| `sell_for_food` buyers filter (town_market.gd:342) | O(H) per seller | sorted buyer list per day |
| `FamilyInitiative.advance` (5-day), `HouseholdEffort`/`HouseholdEconomy.advance_month` | about 1 s a fifth day at 59 families | extend PERF2's memo to these passes (PERF2's "Left") |
| Routes, paths (fixed ~50 ms a day; first day 1.5-2.3 s) | in map area | partial route updates (MAP Phase 2 "Room to grow") |
| `HouseholdMemory.get_tie` linear | O(ties) per read; ties grow with known households | index ties per household |
| 64×44 hard-coded (`main.gd`, `BuildingPlacement`, `CityBuildingOverlay`, generator and shader; 43 lines in 17 files index `local_map`) | a hard bound | a larger window around the same heart, behind a switch (position-pure land: the proving test found 0 differences for 64×44 inside 256×256) |

## What Phase 4 would need from this evidence (requirements, not records)
1. **Ownership stays separate where the compact keeps it separate.** The probe that pooled stranded tools moved year-4 people from 29 to 69 (TOOLS1), more than any rule tested this sprint. A grouping that pools its members' shares would hide the winter tool wall. Gate case: a shared-compact town at 130-400 people through a winter.
2. **The distribution of food holdings survives, not its mean.** The gates and the food card read who holds food and who is short (FOOD1: 91-95% in families' shares with an empty table).
3. **Seasonal and monthly timing survives.** The tool wall is a winter event, and the month's turn carries lifecycle, market and review. Phase 4's monthly forms must be validated across a winter at the sizes where tools fail.
4. **Single suppliers stay able to fail and be missed.** At 100-400 people a town has 0-2 toolmakers (TM1 YEAR lines). A vacancy went 600 days unread before `vacant_not_producer`. Below about 500 people almost no craft family is replaceable, so only farm labour (62-77% of households, FOOD1) is a candidate for grouping (P1-5 finding 3: small towns barely compress).
5. **Location stays a distribution.** Every URB rule reads (home tile, people): water load per source, fouling, fire spread, travel (URB1 Scale). A group needs its members' tiles, not a centroid.
6. **Social reach stays bounded and structured.** Regard, disputes and the Speaker read known households (ties, kin, grid). The town-wide judges above must be scoped before grouping, or a group's weight would multiply trust swings.
7. **Members still choose differently.** Scored terms with seeded noise. FOOD1's 9-13 hunters on spent woods who never reconsider show that a group mustn't move all together or never.
8. **A baseline exists to compare against.** Checkpoint 4 compares a town of a few hundred families grouped against the same town ungrouped. The largest town this sprint made is about 115 families, so the items below come first. Booms are chaotic (TM1), so gates compare distributions over matched seeds, not one run's equality, and the harness must report censored and failed runs (TOOL0).

## Next buildable items (not Phase 4), ranked by how far they move the measurable ceiling
| # | Item | What | Expected evidence (fixed before running) | Cost |
|---|---|---|---|---|
| 1 | **HARN2: measure big towns truthfully** | Whole-year food ratio and by-hand count per season in YEAR (FOOD1 fix 0); the stand-in tills when the no-land card shows; failed and censored runs reported (TOOL0); per-system ms and ground used in SNAP at 100/200/400 | TM2-style readings with no winter artefact; names which wall binds first at 300-500 people | S |
| 2 | **TOOLR: the winter tool wall** (open decision 3, a workshop tool reserve, behind a switch, with TOOLS2's metas) | Upkeep tools reserved like the hearths' wood | Winter by-hand food workplaces at 130-400 people from about 60% (21/36) to under 15%; fewer post-peak collapses; median boom peak above TM1's 101; the first town past 500 | S-M |
| 3 | **PERF3: memos and indexes, byte-identical** | The first, second, third, fifth and seventh rows of the cost table, with PERF2's proof (SNAP, END, LIMIT identical; rules test) | Month's turn ≤ 1 s and the fifth day ≤ 300 ms at 59 families; a 400-person town inside 1x on every day; real-town exponent ≤ 1.0 to 150 households | M |
| 4 | **SOC1: who hears of a deed** (behind a meta) | Observers of grants, honours and land taken are the known households, plus everyone present at the gathering that decided it | ≤ 15 households: within noise of off (everyone known). 100+: fewer trust swings per grant, Speaker tenure unchanged ±10%; cost O(H × known) | S-M |
| 5 | **DIST1a: districts as a reading** (read-only) | Quarters from home tiles sharing a nearest store and water source, on a lens with each one's trades and values | Kill rule: if a 300-400-person town is one quarter, defer DIST1b. Pass: ≥ 2 quarters with distinct trade mixes | S |
| 6 | **DIST1b + URB1d: the quarter as comparison scope, a second store and congestion** (behind a switch) | Market offers and wants, and the middle wealth and merit, by quarter; store errands cost time (URB1a's mechanism); tile traffic capacity | A second storehouse recovers ≥ half the store-walk loss at 300+ people; the decision gap ≥ 5% food per working adult; synthetic exponent ≤ 1.0 at 800 households | M |
| 7 | **MAP-W: a larger town window for sims** (owner call) | 128×88 around the same heart, test-only, not saved | The land wall moves past 400 people; the first measured 1,000-2,000-person town; route cost against area | L |
| 8 | **Packed land-use record** (P1-5 finding 6) | `LandUseRecord.tiles` from a Dictionary of Arrays to packed | Doesn't raise the town ceiling; removes Phase 5's dead end (0.13 MB against 3.1 MB per million). Do it before satellites | M |

URB1b (fouled water) and URB1c (fire) don't raise the ceiling: they are what makes a 500-2,000 town different from a big village. Build them once item 2 lets towns reach that size. Their targets are in URB1.

## Owner calls
- **MAP-W** sits beside Phase 5's sectors (settled decision 2: no rectangular bounds in the end). *Recommended:* a sim-only switch, never in saves or play, used to measure the walls past 400. Sectors stay Phase 5's.
- **Open decision 3** (tool reserve): *recommended yes behind a switch* (HANDOFF; now backed by FOOD1 and TM1).
- **SOC1** changes the approved social defaults (who judges a grant). *Recommended:* behind a meta, default off until measured.
- **The Phase 4 line** needs no decision now. This brief proposes nothing past it, and monthly forms stay in Phase 4.

## Risks and the cheapest check
- **Riskiest: that the winter tool wall is what stops towns at 300-500**, rather than land or the boom's own chaos. Check: HARN2's per-season by-hand count on TM2's logs. If winter by-hand doesn't come before each collapse, rerank TOOLR below MAP-W.
- **That districts form on their own at 300-400.** Check: DIST1a's read-only clustering on FOOD1's 408-person save before any behaviour.
- **That the synthetic benchmark's curve is reachable in real towns.** Check: PERF3's per-system ms at 100, 200 and 400 against P1-5's table.
