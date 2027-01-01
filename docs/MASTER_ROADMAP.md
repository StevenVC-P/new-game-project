# Master Roadmap

## The order now (owner, 2026-12-29)

The direction and its reasons: `docs/FAMILY_TO_WORLD.md`. This is the order of all new work. The phases below it are how the game got here: their settled decisions still hold, and their schedules and authorizations are history.

| | Milestone | Done when |
|---|---|---|
| FW1 | **The road runs both ways.** One good, one neighbouring town that lives differently, one family, out and back | The same world played with and without the trade ends with that town changed for years, not months, and with someone at the player's gate because of it who says why. The change shows on the map. Old saves keep their past. **The owner has played it** |
| LW | **How families see the land** (owner, 2026-12-30; `docs/LAND_WAYS.md`). Built: ways, places left alone and the town's signs (LW1); companies, families buying land abroad and a world that shows whose woods fell (LW2); fish and game as goods (LW3). Left: matched runs | A lake town, a northern one and a grain town look unlike each other, and what one generation did to the woods is there for the next to see |
| MO | **Monuments, then ages** (owner, 2026-12-30; `docs/MONUMENTS.md`). Built: stones to the years a town names, whose words the player chooses, and which teach, wear, are argued over and thrown down. Ages by kingdom are built too (`docs/AGES.md`). Left: a town's own chapters; other towns' stones; buildings that keep the look of their age; matched runs | In a game of a hundred years, a player can stand by an old stone and know who raised it, what it used to say, and why it says something else now |
| FIN | **Finish what is there** (owner, 2027-01-01). The faults and gaps in `docs/HANDOFF.md`, "Next", before FW2: lighter years 2 to 10, cities that look like cities, a large realm at full speed, a new Windows build | Every fault listed is gone, line 9 holds, and the owner has the build to play |
| FW2 | **What life is like here.** *Built 2027-01-01, unplayed.* A report for every town, by kind of family, each answer with its cause; families weigh it when they stay, leave or come | Two towns of equal size and stores under different rules read differently, a harsh one can't pass as thriving, and people move by it |
| FW3 | **Places keep their scars.** *Built 2027-01-01, unplayed.* A sacked, starved or enriched place looks it and mends over years; towns the player doesn't rule can be visited | From pictures alone, a fresh reader can tell a sacked town from the same town left in peace, one year on and five |
| FW4 | **A town known for what its families make** (owner's note, 2026-12-28). *Built 2027-01-01, unplayed.* The land sets what is possible; talents and wants decide which of it the town sells. A family's page keeps its last eight decisions (`docs/MENU_REVIEW.md`) | One site settled by different families usually ends with different exports, and the page says why. First, measure how far they differ today |
| FW5 | **Worth depends on who is asking.** *Built 2027-01-01, unplayed; prices differ between towns no more than before.* Peoples value goods by what they believe and how they live | The same load is a good trade in one town and a poor one in another for a reason the player can read, and no single good is the best to sell everywhere |
| FW6 | **Strangers play.** Five people who have never seen it. How to run each hour: `docs/STRANGERS_PLAY.md` | After an hour, most can name three families and say what they did to them. What confuses or bores them is mended before FW8 |
| FW7 | **The great city.** The end game: a city of a million, which is still a city of families (below) | A strong scripted player brings one city to a million in a full campaign, within 20 to 40 hours by its clock; the city opens and moves smoothly (line 9); and in it a player can still name its great families, say what life is like in its quarters, and trace a change on the map to one of them |
| FW8 | **Prove it and release.** The long measures, then the rest of `docs/DEFINITION_OF_DONE.md` | All its lines hold |

Rules for each of them:
- **Something to decide, something to see.** Each brings at least one choice between people the player knows, where neither answer is free, and shows its result on the map as well as in the panel.
- **Small first.** One case followed the whole way and played, then widened.
- **Long measures wait for FW8.** The rules will change until then, so earlier results wouldn't stand. Each milestone gets its tests, one smoke run, and a small matched check of its own "done when".
- **A strange result is traced to its cause** before anything is tuned.

### The great city (FW7)

The owner's goal for the end game (2026-12-29: "million person per city is still the goal"). It comes after FW1 to FW6 because a great city lives off the roads they build: its bread, its newcomers and its rivals all come from places that feel what it does.

Where it stands, from `docs/DEFINITION_OF_DONE.md`, Evidence:
- **In a real campaign,** the biggest city so far had 159,000 people, in a realm of 407,000 at year 60, on rules since replaced.
- **Quarters grown alone** passed a million before fire and fever were in, and peaked at 759,000 with them, needing a river, the laws people want and great works. One deal each.
- **Drawn in the town's own view,** a million people is 375,000 buildings: 26 ms a frame at street zoom, and 18.6 s to open.

What has to be built or found out, in order:
1. What stops a city in a full campaign: bread, the people the roads hold, fever, or room. One long run, traced.
2. Bread and people from other places by FW1's roads, so that a city of a million rests on a whole country, and can starve with it.
3. The city's own families: houses that rise out of the quarters, speak for thousands, and are known by name.
4. Opening and street zoom fast enough for line 9.

Until then **no milestone may close the way to it:** what FW1 to FW5 add is worked out per town or per quarter, never per family of a city.

Carried along, done when a milestone touches them and otherwise in FW8: quarters that send people to the militia, and a realm of 45 towns keeping up at ten times speed (line 9).

## How the game got here: the phases of 2026-11-07

*Approved by the owner on 2026-11-07.* Work is authorized through the end of Phase 1, including Phase 0's integration. The sprints inside that span go ahead without separate permission, but the Phase 0 checkpoint (owner review and playtest) comes before Phase 1 starts. Nothing merges into `develop` or `main` without the owner's review. Settled design decisions don't change, and no new major system starts, without consulting the owner. Each sprint still builds on a branch, runs matched sims and regression checks, and is reported honestly. The doc orders three planning threads into six phases, and the owner playtests after each phase before the next is built.

**2026-12-12 (owner):** `docs/CITIES_DIRECTION.md` orders the next work within Phases 2–6 as milestones C0–C7, each with a playable target. The phases and the settled decisions below still hold. The Phase 4 design brief is authorized now, and its build waits until towns pass about 300 people. Districts (Phases 5–6) open beside the core map, as land in sectors.

Sources (unmerged when this was written; all are on `develop` now):
- **Economic Foundations:** `docs/ECONOMIC_FOUNDATIONS_ROADMAP.md` and `docs/economic_foundations/` on `feature/ef-s5d-wood-margin` (S1a–S9 built). The reserve experiments are on `experiment/ef-reserve-rules`.
- **Map scale:** `docs/MAP_SCALE_ARCHITECTURE.md` on `docs/map-scale-architecture`.
- **Scale Brief 1:** the population, settlement, culture and fragility design (E14/E15), recorded outside the repo. Phase 0 writes its direction into the docs.

## Settled decisions (owner, 2026-11-07)

Don't reopen these without a concrete technical or gameplay contradiction.

1. **Order.** Track C comes before grouped families. E14-P1 does not move ahead of it. A compelling village comes before optimizing systems whose gameplay value isn't yet established.
2. **Map.** Continuous land in sectors (the report's Option C), with the ×4 scale kept provisionally, subject to the proving tests. Requirements:
   - one geographic truth;
   - town and regional maps may look different but agree on geography, footprints, roads, resources and land changes;
   - settlements expand without rectangular bounds;
   - reach and influence grow from roads, travel and real activity;
   - seamless scrolling between settlements is not required.
3. **Generation.** World generation follows terrain, climate, geography and resources, and guarantees nothing. Some sites are excellent; others are marginal, very hard or unsuitable. Generation never injects resources or fertile land, never equalizes starts, and never stops a founding in a poor place. Later scouting and assessment tools reveal conditions and never change them. Difficulty comes from geography and economics.
4. **Callings and food security.** Food security strongly influences specialization. Callings, inherited values and present or expected demand still count. There is no fixed six-month food-security gate. Families can still make culturally motivated choices that harm them economically.

The **no-use fix** from the S4 review stays and is verified (`FamilyInitiative.has_no_use`, `OccupationReview.is_oversupplied`). It counts against stone, brick and similar work when nothing needs the good, no building waits for it, no workshop uses it, and a pile is already in store. A family's own wish to build of that material still gives it a reason to make it. This is separate from S5b's winter-wood term.

Player reserves are respected and never silently overridden to save a town. The Phase 0 values are final: see below.
5. **Grouped families.** Weighted households are the basis of scaling.
   - Labour is the primary grouping, subdivided further as needed.
   - Groups keep their cultural combinations and the spread of them.
   - Values pass through inheritance, circumstance, choice, reproductive success and cultural influence, not a flat inheritance share.
   - Prominent families emerge from influence and from the people or interests they represent.
   - Founding families, historically important lineages and irreplaceable suppliers may stay individual.
   - Aggregation goes by replaceability, not by size or fame.
   - The aim is to keep the cultural and economic simulation at scale, not to replace it with statistics.
   - Thresholds wait until Phase 4.
6. **Scale target.** The architecture must support **millions of inhabitants** across varied settlement patterns, including cities near or above one million. 1–10 million is a working range, not a world ceiling. This is achievable because the simulation runs at the family level, not the person level, with further demographic aggregation as populations grow. Family identity, cultural inheritance and economic consequences survive without simulating every inhabitant. Benchmarks test both **concentrated** populations (a few very large cities) and **distributed** ones (many towns and satellites). A lightweight benchmark starts in Phase 1 and repeats every phase. Core or metropolitan million stays undecided, and neither reading may become an architectural dead end.
7. **Deferred until evidence exists:**
   - inheritance and estate-division mechanics;
   - aggregation budgets and rare-combination thresholds;
   - satellite ownership and regional settlement mechanics;
   - rival acquisition;
   - how a million-person city is represented;
   - minimum hardware and acceptable loading times.

## Rules for every phase

- **Built for weighting from the start (Phases 1–3).** A new household system works through a shared interface rather than its own loop over households:
  - a decision takes a profile and a context;
  - goods go through `TownLedger`;
  - statistics keep distributions;
  - no rule assumes one record is one family.

  Each sprint review counts direct household loops against today's 117. A rise needs a reason in the report.
- **Scale benchmark each phase.** Re-run the Phase 1 benchmark with the systems built so far, and record memory, update cost per game month, save size and render cost.
- **Village review each sprint**, as now: complexity, divergence by land and by player policy, and success and failure from player choices.
- **Owner principles:** household autonomy, indirect player influence, real cultural consequences, economic scarcity.

## Why this order

- **Consolidate first.** The EF chain is 13 sprints deep and unmerged, and every later thread branches from `develop`.
- **Get the land right before anything reads it.** The per-tile land-use record is the keystone for soil, satellites, Summary and districts. Position-pure land and Decision C both change the same generator.
- **Build measuring tools before behaviour changes.** These are the foundations, E13 V0, the experiments and the benchmark.
- **Village depth before aggregation**, written to the rules above.
- **Grouped families before multiple settlements, and Summary before regional value.** E13 V4 and regional trade need Summary.

## Phases

### Phase 0: Consolidate and decide

Decisions: see "Phase 0 decisions" below. They are final and locked.

Phase 0 is complete only when all five of these are done:
1. **Done.** The owner made the S5d and reserve decisions final on 2026-11-07. Carrying the reserve-last rule from the experiment branch onto the chain is integration work, and items 2–4 check it.
2. Full regression: the whole test suite, `validate_project.ps1`, save loading and determinism.
3. Matched sims on the consolidated chain against the `develop` baseline B0 and the recorded S5d tables, with criteria fixed before the run.
4. A consolidated integration review: one report across S1a–S9 that covers interactions, tick cost, the docs to update, and known limits.
5. Owner playtest of the integrated village.

Approving the roadmap does not authorize the merge. Only the owner merges.

Also in this phase:
- **Scale Stage A:** vision text and guardrails in `GAME_VISION.md`, including decisions 2, 3 and 6.
  - Mark where `SIMULATION_SCALE_MODEL.md` and `docs/archive/HOUSES_AND_LINEAGE_MODEL.md` are superseded. Their rewrites belong to the phases that decide them (Houses in Phase 3; districts and player tools in Phases 5–6).
  - Archive `map_and_settlement_scale_audit.md`, which `MAP_SCALE_ARCHITECTURE.md` replaces.
  - Remove "one player settlement" from `HANDOFF.md`.

**Checkpoint 0:** play the merged village. Do the compacts feel different, and are cold sites dangerous but fair? Town maps still have their guaranteed floors at this checkpoint. How viable natural land is can only be judged after Phase 1 removes them.

### Phase 1: Truthful world and instruments (about 4–6 sprints)
- **Map stage 0:** position-pure land, including `add_clay_and_limestone`. Add the per-tile land-use record, and have regional chunks read it so felled woods show.
- **Generation without guarantees:** remove `LocalCityMapGenerator.ensure_floors`. Today it forces 180 buildable, 18 fertile and 90 wooded tiles into every town by clearing rock, making land arable and adding copses. This changes behaviour, so it gets matched sims, and `town_map_validation`'s floor checks change. Saved games keep their land.
- **Stage C foundations:** a demographic record with a labour table, a culture observer, lookups, a stored town heart and stable settlement IDs. Gate: logs identical.
- **E13 V0**, observe only, for the owner to play.
- **S19 scale check**, replacing the stale `docs/archive/HOUSEHOLD_SIM_BENCHMARK.md`.
- **Scale benchmark (first run).** Synthetic family records (households, not people), with plausible labour and value spreads, at 1 and 10 million inhabitants. Each size runs in two patterns: **concentrated** (one or a few cities near or above a million) and **distributed** (many towns and satellites). Measure:
  - memory per record and in total;
  - a monthly update over all records;
  - save size;
  - the world area's land-use record and touched sectors;
  - rendering a 1 million city and a regional view with many settlements;
  - growth behaviour when records split and merge.

  It needs no unfinished gameplay. The owner sets pass criteria before it runs.
- **Experiments:** X1 (current limits and map fill) and X4 (cultural transmission). Record that the map proving tests answered X2.
- **Checkpoint 1:** Does the regional map tell the truth about the town? Do V0's readings match what feels scarce? What does the land look like without floors? Does the benchmark show a dead end at 10 million?

### Phase 2: The land's year (about 6–7 sprints)
- **E13 V1** town reference, then **V2** value in work decisions. V2 also targets the problem that nothing prompts a family to take up missing work. It reads food security from value and demand, and replaces the fixed half-year cutoff (`FamilyInitiative.SECURE_FOOD_DAYS`), in line with decision 4.
- **S10** food kinds → **S11** farming year → **S12** soil (on the land-use record) → **S13** fish and game → **S14** livestock and draft.
- **S13 also reviews `EconomyBalance.LAND_YIELD_FLOOR`.** It currently gives fishers, hunters and herders a quarter of a full yield with no water, woods or pasture in reach. That is a rescue floor, which decision 3 and depleting stocks both rule out.
- Every report records food per worker, because yield sets the real ceiling.
- **Checkpoint 2:** Do villages diverge by climate and by player policy, and is the economy still readable?

### Phase 3: Culture, lineage and tools (about 5–6 sprints)
- **Stage D:**
  - value persistence driven by inheritance, circumstance, choice, reproductive success and influence;
  - wealth inheritance;
  - regional cultural profiles;
  - exact inheritance and estate-division mechanics decided here, on evidence from X4 and Phase 2.
- **S18** rescoped. Prominent families replace Houses in the model docs.
- **Track D:** S15 iron, S16 tool tiers chosen by values, S17 wood species.
- **X3 Keystone Loss.** It measures and never adjusts.
- **Checkpoint 3:** over several generations, do family cultures persist, drift and differ believably? Does losing a key family or supplier hurt for real reasons?

### Phase 4: Grouped families (about 4–5 sprints, highest risk)
- Monthly forms of daily production and consumption, validated against the daily ones.
- **E14-P1** weighted records in the harness. Gate: weight 1 reproduces households exactly, and conservation is exact.
- **E14-P2** mixed towns, grouped by labour first. Gate: no jump when families fold, and the spread of values and value pairs matches.
- Replaceability decides who stays individual: founding families, important lineages and irreplaceable suppliers may. Staying individual changes representation only and never the outcome, so no one gets protection or a bonus.
- Aggregation budgets and rare-combination thresholds are decided here, from evidence.
- **E13 V3** household valuation, serving households and groups alike.
- **Checkpoint 4:** a town of a few hundred families, grouped and ungrouped side by side. Does it still feel like families, and what does a tick cost?

### Phase 5: A living region (about 6–8 sprints)
- Packed sectors, plus land and housing that extend organically past 64×44, with no rectangular bound.
- A community record shared by towns, districts, satellites and Summary settlements. Neutral towns start ticking.
- Supplier records and cascades between settlements, then **E13 V4** regional valuation.
- Roads, with reach and influence that follow travel and activity. Satellites and conserved immigration. Satellite ownership and regional mechanics are decided here, from evidence.
- **E14-P3** prominent families and discrete economic units. Gate: the keystone test matches the full simulation.
- **Checkpoint 5:** Do satellites and neighbours create real dependencies and emigration? Can a Summary town become managed without an invented history?

### Phase 6: The large city and the long climb (6+ sprints)
- **E14-P4** with E15 districts that form organically. Grouped and Patterned representation levels.
- Opening time and far-view legibility. Hardware and load-time targets are set here, from measurements.
- Player tools at scale: mark land use and build infrastructure, and found distant towns. Scouting and assessment tools show land as it is.
- Budget sweep. The benchmark at 1–10 million now runs with the full systems.
- **Checkpoint 6:** a long playthrough. Is pacing on track for 60–80 hours, are the limits natural, and does the world hold millions?

## Phase 0 decisions (owner, 2026-11-07)

**Final and locked.** Treat these like the settled decisions: don't reopen them without a concrete contradiction, and don't hold any work for them.

Evidence: `S5d_wood_margin.md` and `S9c_reserve_rules.md`, from 40 towns (5 lands × 8 starts), ordinary difficulty, no player, year 6.

| # | Decision | Evidence | Decided |
|---|---|---|---|
| 1 | S5d wood need and margin | Against S5c, towns ok rise in all six arrangements. Stored wood stays 14–43% below pre-S5b | **Keep S5d:** need to the end of the next winter, a margin of half the need again (at least 100), urgent review at plenty 0.5 |
| 2 | Reserve order | Hunger deaths: shared 67 → 23, private 31 → 28 | **Reserve last.** A family in danger exhausts its larder, its neighbours' help and the market first. In ordinary times the player's reserve stays protected |
| 3 | Limit on emergency draws | A limit at 0.5 of need raised hunger deaths to 107 and 81 | **No limit.** What the reserve actually holds is the only constraint |
| 4 | 30-day danger window | Little effect | **Deferred.** Its impact doesn't justify another rule yet |
| 5 | Pass criteria | — | **Approved:** regression, save compatibility and determinism pass, and results are reported in full with no survival target |

Known limits that don't block Phase 0:
- A town with no one toolmaking or cutting wood can stay that way. This probably still loses marginal 0, and it is to be traced in Phase 2 with V2.
- Private compacts recover less than the others.

## Owner decisions by phase

| Before | Decisions |
|---|---|
| Phase 0 | Final and locked (table above) |
| Phase 1 | Authorize E13 V0; pass criteria for X1, X4 and the scale benchmark; weighted households as E14's core (direction approved; confirm as the build basis) |
| Phase 2 | V1/V2 timing after playing V0; `LAND_YIELD_FLOOR` in S13 |
| Phase 3 | How intact value combinations stay (after X4); inheritance and estate division; lifetime value change; length of the climb |
| Phase 4 | Aggregation budgets and rare-combination thresholds |
| Phase 5 | Satellite ownership and regional mechanics; rival acquisition, or defer it again |
| Phase 6 | How a million-person city is represented; minimum hardware; acceptable opening wait; Patterned close-up |
