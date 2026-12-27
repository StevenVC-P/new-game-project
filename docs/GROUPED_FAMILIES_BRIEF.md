# Grouped Families (brief C5, 2026-12-12)

**Replaced 2026-12-26 by `docs/CITY_QUARTERS.md`**, which says why. Kept for its reasoning on what must not be lost when families are counted together.

Status: **approved** (owner, 2026-12-14: the nine calls take their recommendations). Building waits until played towns pass about 300 people (owner, 2026-12-12). This brief changes no code.

Sources it builds on, not restated here: `docs/MASTER_ROADMAP.md` (settled decision 5, decision 6, Phase 4, Rules for every phase), `docs/GAME_VISION.md` (Families At Scale, Scale guardrails), `docs/phase1/P1-3_foundations.md` (`TownDemographics`, `CultureObserver`), `docs/phase1/P1-5_scale.md` (the scale check and benchmark).

## For the owner, in brief

- **A grouped record is several families of the same livelihood who live alike, kept as one record with a count.** Twelve weaver families who hold the same values and are in about the same circumstances become one record of twelve. Each family keeps its name, its people (adults, children), its home and its holding. What they share is everything else: their values, larder, hardships, rung on the home ladder, skill, trust.
- **Families who differ stay apart.** Weavers with different values are different records, so the town's mix of cultures, and its rare combinations, survive. A family that starts to differ (another choice of work, a new child, a bad winter its neighbours escaped) leaves its record at the month's end.
- **Some families never fold:** the founders' lines, a family that is one of only a few at a stage of a production line (the town's only smith), and anyone with a role right now (a petition open, a project, the Speaker). They stay individual because they can't be replaced. It changes how they are kept, never what happens to them: no protection, no bonus.
- **Grouping must change nothing you can see in the outcome.** The test is that a town grouped and the same town ungrouped, from the same seed, grow, starve, quarrel and prosper alike. Births, deaths and departures are still rolled family by family, so a group of three charcoal burners can still lose all three.
- **What you'd see:** petitions come from groups ("the Millers and eleven other weaver families ask..."), so a town of 300 families brings you about as many cards as a town of 80, and each answer touches more people. The Families page shows each trade's families in their groups, by name.
- **Why:** today's town slows sharply past about 400–800 families, because families compare themselves with every other family. Grouping is what lets towns become cities.
- **Two milestones:** P1 proves the record in a test harness (a group of one is exactly a family; nothing is created or lost when families fold). P2 groups families by livelihood in real towns, behind a switch, and you play one beside the same town ungrouped.
- **Nine decisions** wait for you at the end; each has a recommendation.

## The problem

- **Full family detail stops scaling at about a thousand families a town** (`P1-5_scale.md`, S19): a day costs 90 ms at 200 households, 157 ms at 400 and 365 ms at 800, with the growth exponent rising to 1.22, because social ties, sharing, the market's buyers and regard compare families with each other. Extrapolated, 2,000 families cost over a second a day.
- **A `Household` object is 13.1 KB** before memories and ties (P1-5). It is fine for a town; one per family is a dead end at a million people.
- **The settled direction** (MASTER_ROADMAP decision 5): weighted households are the basis of scaling, grouped by labour first, keeping the spread of values, by replaceability and never size or fame.
- **The rhythm breaks at size too.** Petitions, regard and the council were tuned on towns of 10–60 families. At 300 families, family-by-family petitions would flood the council (already capped at `PETITION_COUNCIL_MAX`, so most would simply lapse unseen).
- **Hidden one-record-one-family rules.** Today `scripts/` has 169 direct loops over households (148 in `scripts/domain/`; the roadmap's 117 baseline used another count) and 31 uses of `households.size()`. Every one that counts families instead of reading them must count weight. One rule is also a town-size assumption that grouping exposes but must not change: `HouseholdMigration.resolve_departure` lets exactly one family leave a month, the worst off, at any town size.

## The player's decision

Grouping creates **no new decision**; its job is to keep the existing ones light and meaningful at 300+ families:
- **Petitions and councils** (`TownPetitions`): a group brings one petition of a kind per council, naming how many of its families share it, so how often the player decides stays flat as the town grows, while each answer weighs more. The card shows the cost by weight (relief for 12 families costs 12 families' food), so the calling trap doesn't return at scale.
- **Policies** (`TownPolicies`) read groups exactly as families, so a by-law's misfire check stays honest.
- Families still lead their own lives: each family in a group still rolls its own births and deaths, and still chooses its own work by its own noise.

## How it works

### The record

A grouped record is a `Household` with `weight > 1`. One record, many families:

| Kept per family (member rows) | Shared by the record (one value, in bands) |
|---|---|
| id, name, generation, parent ids | livelihood (industry, occupation, holding type): the primary key |
| people: working adults, young, older and adult children | value combination (exact) and value strengths (banded) |
| home building, holding building | larder (days), hardship points, short and cold days, severe months |
| | ladder rung and progress, proficiency (banded), trust and standing (banded) |
| | `stores_share` (the record's total, in whole units), ties and memories (the record's, capped as today) |

- **Weight** is the number of member rows. People, labour and food need are the exact sums of the rows; nothing is averaged that a rule counts.
- **Bands** are the keys a family must match to fold in: same livelihood, same exact value combination, and strengths, larder days, hardship, trust and skill within a band. Band widths are tuning values in `economy_balance.gd` (Grouping section), set from P2's evidence.
- **A group** is what the player sees: a livelihood's records (`TownDemographics.group(OCCUPATION)`, which already indexes by labour). Its spread of values is the set of its records, each with its own combination, so no combination is ever averaged away.
- **Prominent families** (E14-P3, Phase 5) emerge later from what a record represents; this brief only keeps the way open: a family that rises in regard unfolds (below).

### What stays individual

By replaceability, never size or fame (settled decision 5). A family may not fold while any of these holds:
1. **A founding household's head line** (owner call 5).
2. **An irreplaceable supplier:** it is one of fewer than `GROUP_MIN_PEERS` families (candidate 3–5) working a stage of a production line or an essential good (food, wood, tools; C3's ore, charcoal, bloom, iron), or it works a holding no other family could take up (the only workshop on a deposit, `TownDeposits`).
3. **A role now:** an open petition or backed work (`backed_activity`), a project it is building or helping, first claim, the Speaker, an inspiration it is following, a called-up militia family.
4. **New arrivals and new households** until they have lived a year in the town (`GROUP_SETTLED_MONTHS`, candidate 12), so newcomer and settler petitions stay about one family.
5. **Danger:** a family near the death or departure threshold. It stays individual so its fate reads plainly on its own card. It still meets the same rules, so this changes representation only. In a famine many families unfold at once; that costs time for a few months, which P2 measures.

**Staying individual changes representation only.** No rule may read "is individual" or "is grouped" to change an outcome. A lint in P1 (`scripts/dev/`) flags any read of `weight` or the group flag outside the representation code and the counting helpers.

### Folding and unfolding

- **Only at one point of the month**, at the end of `HouseholdMigration.advance_month` (after departures and arrivals), in household id order, from saved state only. Never daily, never from the UI. A player opening a group never unfolds it (owner call 7).
- **Folding (when may and when does).** A family may fold if it is replaceable (above) and matches a record's keys. Whether folding happens at all is set by a record budget per town (`GROUP_RECORD_BUDGET`): below it nothing folds, which is why towns under about 300 people play exactly as today; above it the most replaceable families fold first, into the matching record of the lowest id, or found one (owner calls 3 and 4).
- **Unfolding.** During the month, differences between members accumulate as counts (family-days fed, warm, clothed; members who chose other work). At the month's step, members who no longer match their record's bands split off: into another record they now match, or as individuals. A member also unfolds the moment it takes a role (3 above) or becomes irreplaceable (2 above: a peer at its stage left or died).
- **What unfolding gives back:** the member's own rows exactly (id, name, people, home, holding) and the record's shared state for everything else. Shares split by people with the remainder in member order (`TownMarket.split` already does this), so goods are conserved in whole units.
- **Evidence for the thresholds (decided in Phase 4, MASTER_ROADMAP):** the record count the candidate keys give in grown towns (the snap check, Risks), the tick cost against record count (the P1-5 curve), the no-jump measures below at each candidate band width, and X3 keystone loss with and without grouping.

**The no-jump gate.** Folding and unfolding may never be seen in the outcome. Concretely: (1) a fold then an immediate unfold returns every member's rows exactly and every total exactly; (2) in matched runs, folding at month *m* against never folding, the next 12 months' people, food, deaths, departures, work mix, prices and ladder rungs stay within the seed-to-seed spread, with no step at month *m*.

## Systems it touches

The rule for every system: **a record runs a rule once and its result counts `weight` times; where today's rule rolls or ranks per family, the record rolls or ranks per member, by member id.** Weight 1 is then today's family by construction.

| System (file) | How it reads a record |
|---|---|
| Daily food (`HouseholdEconomy.feed`, `TownCommons.feed_from_table`, `KeptAtWork`) | Need is the members' people times the rate, summed. Today's feeding gives every family the same fed share, so the record is exact. Short family-days accumulate on the record; members split at the month step only if their short days differ (they don't under even feeding). |
| Wood and warmth (`TownFuel.burn`, `FamilyWood`) | The hearths' need sums by member. `warm_in_part` ranks hearths (in danger, most cold days, largest need, id): a record's members enter that ranking one by one, so the shortfall rotates exactly as today. |
| Tools and upkeep (`City.update_building_maintenance`, `TOOLS2`) | Unchanged: upkeep is per building, and buildings stay per building. A building's `assigned_household_id` is its record; `skips_work_today` takes the record's members short today, by building order. `get_household_by_id`'s linear scan becomes an id index in P1 (it is O(buildings × households) today). |
| Work choice (`FamilyInitiative.get_work_desire`, `OccupationReview`) | The desire terms are worked out once per record (the members share every input they read). The noise (`hash([founding_seed, id, week, what])`) is drawn per member, by member id, so each family decides as it would alone. A member that chooses other work unfolds and goes through `take_up_work` as today: site search and building stay family by family, and the map stays honest. |
| Market (`TownMarket.hold`; `FamilyMarket` on `feature/family-market`) | Offers, wants and food budget are per family times weight (the keep's horizon comes from the record's values). Allocation is already pro rata; its remainder (one unit per claimant in id order) treats a record as `weight` claimants in member order, so a record never wins or loses the remainder by being one. Prices come from the totals, unchanged. |
| Ledger (`TownLedger`) | A record's `stores_share` is its members' total, in whole units; credit, charge and raids act on it as on a family. Conservation is exact because shares are integers. |
| Births (`City.advance_household_birth_rolls_season`) | The roll is a hash of the family's id; each member rolls with its own id and its own children, so births are exact. A birth changes a member's rows only; it splits off only if a band it reads (crowding) changes. |
| Deaths (`HouseholdMortality`) | Rolled per member (`hash([seed, member id, month, ...])`) on the record's severe months. A group of three can lose all three. |
| Lifecycle (succession, new households, marriage) | Per member rows, as today. A new household starts individual (4 above). |
| Migration (`HouseholdMigration`) | Hardship is the record's; `resolve_departure` still picks exactly **one family**, the worst margin, ties broken by member id: one member leaves, not the record. Arrivals come as individual families. Attractiveness sums by weight. |
| Home ladder (`HomeLadder.record_day`, `advance_month`) | `ladder_met` counts family-days per need. Clothing and goods are supplied by family id (`get_supplied`), so a record's members are supplied one by one; at the month step members whose rung would differ split off. |
| Petitions (`TownPetitions`) | A record brings at most one petition of a kind per council, its card naming the group, how many families share it and one member by name (owner call 6). The answer applies to the members who share it; trust and memory change on the record. The bringer unfolds while the petition is open (a role), so the card is about real families. |
| Regard and social life (`TownRegard`, `TownSocial`) | The comparisons that make today's cost superlinear run between records, weighted. An achievement is noticed once per record with its weight; ties between records are counts. A member whose merit stands out from its record unfolds first. |
| Production lines (C3) | Rule 2 above keeps every thin stage individual, so the only smith fails as today. A thick stage (ten charcoal burners) folds, but its deaths, departures and work changes are still per member, so it can still thin out and then unfold to individuals before it breaks. X3 keystone loss is the check. |
| Demography and culture (`TownDemographics`, `CultureObserver`) | Count by weight. The observer's value and pair counts must be identical whether the town is grouped or not, at the moment of folding. |

No new goods, rates or production formulas. Every grouping number lives in `economy_balance.gd`.

## Scale

Per family: member rows (about 40 bytes and a name). Per record: everything else (13 KB today). The day's cost follows records, the month's per-member draws follow families (a seeded hash each, far cheaper than a family's decision).

| Town | Records | Day (estimate) |
|---|---|---|
| 20 families | 20 (nothing folds under the budget) | as today, 8–53 ms |
| 200 families | 200 until the budget is passed; about 80–120 after | about today's 100-household day, ~70 ms |
| 2,000 families | the budget, candidate 200–300 | about today's 200–300-household day (90–130 ms) plus about 2,000 holdings' production, which P1 measures |

Estimates from P1-5, to be replaced by P1's measurement. Buildings stay per building, so a large town's per-building costs and the map's fixed ~50 ms remain. At Summary scale (Phase 5–6) member rows can drop to distributions; that is not this brief.

## Grounding

No rates change, so there is nothing historical to ground. Exactness comes from rolling births, deaths and choices per member with today's seeds. The thresholds are game convention, set from measurement.

## First milestone: P1, weighted records in the harness

Switch: city meta `grouped_families`, default off. Harness-only: nothing in play changes, and no save written with the switch off differs.

1. `Household.weight` and member rows, saved (`GameState`: one line if the packed rows don't save automatically); old saves load as weight 1.
2. `City.count_families()` and weight-aware counting helpers; every loop and `households.size()` in `scripts/domain/` classified as "reads each family" or "counts families", the counting ones moved to the helpers. The lint above, plus a loop count per review (the roadmap's rule).
3. The per-member forms of the rules in the table (food, warmth, births, deaths, departure, work noise, market remainder, ladder supply), and the id index for `get_household_by_id`.
4. Fold, unfold and the month-step split, run only by the harness (`tests/sim/grouped_families_harness.gd`), which can force folds.

**Gates:** (a) weight 1 reproduces households exactly: a town of weight-1 records with the switch on ends two years identical to the switch off, whole saved state compared (the P1-3 method); (b) conservation exact: across forced fold, unfold and split sequences, people by stage, every good and every share, larder total (to 1e-6), member ids and names are identical before and after; a fold then unfold restores every member's rows exactly; (c) twelve identical families against one record of twelve run a year identically, with social life off (ties between them are the one thing a record keeps as counts); (d) save and load with folded records is deterministic (`save-determinism-auditor`); (e) cost at 200, 400, 800 and 1,600 families with forced folding, against the P1-5 table.

## Second milestone: P2, mixed towns grouped by labour

Folding turns on by itself in towns past the budget, by livelihood first, under the switch. The Families page shows groups (`scripts/ui/town_sidebar/`), petitions come from groups.

**What the owner sees** (roadmap Checkpoint 4): a town of a few hundred families, grouped, beside the same seed ungrouped. The same weaver families by name, in groups; a petition from "the Millers and eleven other weaver families"; the only smith still a family of its own.

## Measures

Matched runs, switch on against off, same seeds, weights fixed before the run (`matched-runs` skill). 30 towns, natural growth and boom, to year 10 or 300+ people.

| Measure | Success |
|---|---|
| No jump: people, food in store, hunger and cold deaths, departures, work mix, prices, ladder rungs, in the 12 months after each first fold | Within the off arm's seed-to-seed spread; no step at the fold month |
| Culture: households per value, per value pair, per combination (`CultureObserver`), at each fold | Identical at the fold; over years, within noise. Combinations lost to folding: 0 |
| Keystone (X3): the only smith or a thin stage removed | The same consequence on and off |
| Rhythm: petitions per season, council decisions per year | Within noise of off, and flat as the town grows |
| Cost: day and month's turn at 300, 600, 1,200 families | Day growth exponent at or below 1.0 (off: 1.22); records at or under the budget |
| Loops: direct household loops in `scripts/domain/` | No rise without a reason in the report |

## Later Phase 4 pieces (not in this brief's milestones)

Monthly forms of daily production and consumption, validated against the daily ones (needed for Summary towns and districts), and E13 V3 household valuation serving records and families alike. Each gets its own brief from P2's evidence.

## Owner calls

**Decided (owner, 2026-12-14): every recommendation below is accepted.**

1. **What a family keeps of its own inside a group.** (a) Member rows: identity, people, home and holding per family, everything else shared; (b) pure weight: counts and distributions only. **Recommend (a)** at town scale: births, deaths and departures stay exact, unfolding gives back the same family, and P1-5 shows rows of this size fit 10 million people. (b) is for far Summary towns in Phase 5–6.
2. **How a record is stored.** (a) A `Household` with a weight; (b) a new packed record type now. **Recommend (a)** for P1–P2: every system already reads `Household`, so weight 1 is exact by construction. This departs from P1-5 finding 1 ("weighted records must be packed") for town scale only; the packed form comes when Summary towns need it.
3. **Who may fold.** The replaceability rules above (peers at its work, not thin at a stage, no role, settled a year, not a founder's head line, not in danger). **Recommend adopting the rules' form now** and setting the numbers (`GROUP_MIN_PEERS`, `GROUP_SETTLED_MONTHS`, bands) from P2 evidence, as the roadmap reserves for Phase 4.
4. **When folding happens.** (a) A record budget per town: nothing folds below it, the most replaceable fold first above it; (b) everything replaceable folds once a town passes a size. **Recommend (a):** small towns stay exactly as today, and cost is bounded by design rather than by a size switch.
5. **Founders.** (a) The founding households' head lines stay individual for good; (b) founders fold like anyone once replaceable. **Recommend (a):** a handful of records, and the founders are the town's story; younger branches fold normally.
6. **Group petitions.** One petition of a kind per record per council, naming the group, how many share it and one family; the answer applies to the families who share it; the cost shown by weight. **Recommend yes.**
7. **Looking never unfolds.** Opening a group shows its families and their names but never unfolds them, so what the player looks at can't change the outcome. **Recommend yes.**
8. **Rare combinations.** The value combination is an exact key: budget pressure widens circumstance bands, never merges combinations, and if combinations alone exceed the budget, the budget gives way. **Recommend yes** (the roadmap's rare-combination threshold, Phase 4).
9. **When P1 starts.** P1 is harness-only and invisible in play. (a) Start P1 once C3's matched runs reach 300+ people, P2 once a played town does; (b) start both only once a played town passes 300 people. **Recommend (a):** P1 then has real grown towns to measure, and nothing in play changes before the owner's condition holds.

## Risks and the cheapest check

- **Riskiest assumption: that families in the same band can share their circumstances without changing outcomes,** and that the bands still compress enough to matter (P1-5 finding 3: exact keys barely compress small towns). **Cheapest check, before P1, test code only:** in 30 natural-growth towns at years 6–10, (1) count the records the candidate keys would give (compression), and (2) the "snap" run: each month snap every replaceable family's circumstances to its band's mean, changing nothing else, and compare 12 months against unsnapped on the no-jump measures. Divergence beyond noise means the bands are too wide; poor compression means grouping buys little at 300 people and P2 should wait for larger towns.
- **Hidden counts.** Any of the 169 loops or 31 `households.size()` that counts records as families silently changes outcomes in P2. P1's classification, helpers and lint are the defence; the 12-against-one gate (c) catches what they miss.
- **Social ties lose detail.** Ties between folded families become counts between records. Ties feed sharing in shortage and regard. The no-jump measure on hunger deaths and departures is the check; if it fails, ties move into member rows.
- **Per-building costs.** Buildings stay one per holding, so a 2,000-family town still pays for 2,000 holdings a day. P1's cost gate (e) measures it before P2.
- **Smoothing shocks.** If any rule reads a record's average where today's reads a family's threshold, a group would never quite starve. The per-member rule and the X3 keystone measure guard it ("never smooth capacity, keep shocks discrete").
- **Save size and determinism.** Member rows add about 40 bytes a family; fold and unfold read only saved state at one point of the month. The world fingerprint doesn't change, and old saves load as weight 1.
