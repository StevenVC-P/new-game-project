# Work for wood, and why the woods move away (brief WOOD4, 2026-12-04)
Status: proposed. Design only. Builds on `wood_reckoning` (WOOD2, off) and the WOOD3 supply fix that an engineer is
making in `family_wood.gd` in another worktree. This brief does not touch `get_supply` / `count_unclosed`'s draw half;
it adds a fourth way beside them. Evidence: `docs/sprint/results/WOOD3_trace.md`, `WOOD2_measure.md`. Owner direction:
BOARD Decisions 2026-12-03 (WOOD2 answered, WIN1 community wood, POL1d player-first).

## The problem, from the player's seat
In a boom town on balanced land the player watches 20 to 40 families go cold every winter from year 2. The family cards
say why, honestly ("short 163 wood for 12 months; counting on the store; gathering: no woods within reach; buying: no
food to spare"), and the market card says wood is cheap (0.11 to 0.42 food against a base of 1.5). Wood is in the town
(woodcutters hold 190 to 280 of it), the cold families have hands and nothing to pay with, and the price says nothing is
wrong. The player has no reading that tells the trouble is coming and no family that can act on it. WOOD3: of 1,039 gap
family-months, gathering was out in 935, buying in 1,013 (1,001 "no food to spare"); draw was the only way open, so 97%
of plans were draw without being chosen.

Two things are missing: (A) a way for a family to pay with what it does have, its work; (B) an honest account of why the
woods are out of reach.

## (B) "No woods within reach": what the rule is, and what it is
The rule. `HouseholdEconomy.get_woods_land` (household_economy.gd:450) counts tiles with trees within `WOODS_REACH` = 4
tiles of the home's centre (a 9x9 square), full at `WOODS_FULL_TILES` = 6. Zero tiles is zero land, and
`FamilyWood.get_make` (family_wood.gd:151) closes gathering. Woodcutters work by a different rule:
`TownWoodland.nearest_trees` searches the whole map and the yield falls with distance past `WOODCUTTER_FULL_DISTANCE` =
6 (`get_distance_factor`), with no hard edge.

What the trace shows (balanced_s2 boom, gap family-months with gathering open, by year): year 0, 55 of 68 (81%); year 1,
36 of 153 (24%); year 2, 9 of 325 (3%); years 3-5, 0 of 489. Homelessness is not it: the SEASON lines show 0 to 4
families in rough housing. The woods are felled away from the homes: 3 to 4 woodcutters cutting 230 to 300 wood a month
fell about 2 tiles (135 timber each) a month, from the trees nearest their camps, which stand by the town; gathering
cuts the nearest trees too; and woods cannot grow back on fields, paths or plots. Within two years no home has a tree
within 4 tiles.

Verdict: **mostly a real constraint of geography, sharpened by a tuning, with two small bugs.**
- Geography (keep): a growing town strips the woods around it. That is history (the fuel shortages around medieval
  towns, firewood carted in from farther out each generation) and it is good play: a town far from woods depends on its
  woodcutters and on trade, and the player can see it coming.
- Tuning (measure, don't assume): the family's reach is a cliff at 4 tiles while the woodcutter's is a slope. A family
  with woods at 5 tiles gathers nothing; one at 4 gathers in full. Slice 5 tries the woodcutters' slope for gathering
  (walk farther, bring less) as its own arm.
- Bug 1: `get_woods_land` counts kept woods (`TownLand.get_tile_worth` reads `has_trees`), but `take_timber_near` cuts
  only fellable trees (`is_fellable` excludes kept ones). A family beside woods the player keeps for its hunters reads
  "Woods near home: plenty", plans to gather, and gathers nothing (`produce_secondary` zeroes it silently).
- Bug 2 (labels): `get_make` checks woods before it checks the holding, and a family with no home reads 0 woods. So "no
  woods within reach" also covers "no home" and "no work to give side time from". The trace's 935 may include a few of
  those. The player's advice (`WinterOptions.COLD_ANSWERS[NO_WOODS]`) says "mark woods to fell, or homes nearer them":
  marking woods near homes to fell speeds their loss, and keeping them blocks gathering (bug 1). The advice should name
  what works: woods kept near homes (after the fix), a woodcutter, or work for wood.

What the player sees of it today: one word on the family card ("Woods near home: none / few / plenty") and the cold
reason. Nothing at town level shows the woods receding. Proposed (slice 4): the fuel card gains "Homes with woods within
reach: 4 of 38 (19 a year ago)", and a notice when that share halves within a year ("The woods have drawn back from the
homes; families who gathered now look to the woodcutters"). That is the warning with time to act: it comes a winter or
two before the cold.

## (A) Work for wood: the mechanic
The player-facing idea: a family with no food to spare goes to a woodcutter's camp and cuts on shares. The cutter has
the woods within reach, the tools and the path; the family has hands. The haul is split by a bargain each side makes by
its own reckoning and culture. Historically this is how firewood was had by the poor and the landless: cutting "on the
halves" for whoever held the woodlot, and winter was the cutting season (`WOOD_SEASON_YIELD` already gives winter 1.6).

### The fourth way: "work" (in `FamilyWood.reckon`, beside make, buy, draw)
1. **Open when** the family has side time to give (a holding and hands, as gathering needs: `decide_time`'s rule) and
   some woodcutter camp is producing. Out reasons, in order, each its own line: "it has no work of its own to give side
   time from", "no woodcutter works in the town", "no woodcutter will take its hands" (every camp refused, below).
2. **The haul.** A day of side time at a camp fells what gathering would fell (`get_make`'s per_day: tier-0 rate x
   labour factor x woodcutter proficiency x effort) times the camp's felling factor (`TownWoodland.get_felling_factor`,
   the cutter's own distance to trees) instead of the family's woods near home. Cut through the camp's `take_timber`, so
   it comes out of the woods the camp fells and the woods recede faster when hands join. The commute from home to camp
   costs as a worker's does (`TownLogistics` effort).
3. **The bargain (the wage is a share of the haul, no cap or floor).**
   - The family's least share: what that side time would have made at its own work, in wood at today's price
     (`get_make`'s lost food / wood price), over the haul. A family whose own work is pooled gives up nothing of its own
     (least share 0), as gathering already reckons.
   - The cutter's least share is 0 (the hands cost it no work), but the cutter's bargaining weight is its haggle weight
     (`TownMarket.get_haggle_weight`) times wood's price over its base when above base. So when wood is short and dear,
     the cutter keeps more; when it is cheap, the hand's least share is high. Scarcity reaches the wage through
     families, both ways.
   - Share to the hand = least + (1 - least) x w_hand / (w_hand + w_cutter). Equal weights and nothing given up: halves.
     If least >= 1 the time is worth more at home: no deal.
   - The cutter's part is its holding's output and pays the compact's wood rate (`TownCompact.get_rate`) like the rest
     of its cutting; the hand's part is side work, its own, as gathered wood is (`deliver_wood`). So a high wood rate
     makes hands less worth taking: the compact becomes a lever with a visible cost to hiring.
4. **Who takes hands (each camp's own reckoning, scored terms with reasons and seeded noise
   `FamilyInitiative.get_noise(city, cutter, "wood_hands:%d" % hand.id)`):** + the rent its share brings (its part x (1
   - rate) x price, against base); + acquisitive; + sharing, for kin and neighbours (`TownSocial.get_kin` /
   `get_neighbours`); - coin_minded (it wants food, not hands); - insular for anyone not kin or neighbour; + / - for
   values the two families share or clash on (count of held values in common, as POL1f will read fit); - a grievance tie
   ("does not return help", `HouseholdMemory`). At most `WOOD_HANDS_PER_CAMP` = 2 hands a camp (game convention: a
   cutter and two helpers; one family's camp cannot absorb a village). Families ask camps nearest first; camps choose
   among askers by score, ties in id order.
5. **The family's score for "work"** (as make's): - its own cost per wood against base (`WOOD_COST_WEIGHT`); + hands_on;
   + self_reliant and + proud (work is not charity: proud families would rather cut on shares than draw); the uncovered
   share of the gap, as draw has, since side time over the horizon may not cover it all. Cover = its share x haul a day
   x side share x days in its horizon by season. What work leaves uncovered still draws, as buy's shortfall does today.
6. **Carrying it out.** A work plan is pulled into side work through the existing pull (`add_make_term`'s twin,
   `add_work_term`) and the activity is "wood" with a camp: `Household.wood_work_camp` (building id, -1 none) and
   `wood_work_share` (float). `produce_secondary("wood")` cuts at the camp, splits the haul each whole unit (the hand's
   share to the hand, the rest to the cutter through the compact), and notes it in both families' lines. No debt and no
   credit: each unit is split as it is cut, as the market settles on the day. The contract is renewed at each month's
   reckoning or lapses.
7. **Demand.** On market day, wood wanted by work-planners (the gap their plan covers) counts in `TownMarket.hold`'s
   wood demand, as buy-planners' wants do (`FamilyWood.get_buy_want` gains the work gap; such families have no food
   budget, so they take no wood at market). Broke families now count: the price rises when they are many and offers are
   few. Draw-planners still do not count: a family that waits on the store has not offered anything.

### What it reuses
`FamilyWood.reckon` and its pass loop (a fourth way); `get_make`'s haul and cost; `HouseholdEconomy` side work
(`decide_time`, `get_secondary_desire`, `produce_secondary`, `deliver_wood`); `TownWoodland.take_timber` and
`get_felling_factor`; `TownMarket.hold`'s demand and `get_haggle_weight`, `get_market_share` (insular brings less: here,
insular cutters refuse strangers); `TownSocial` kin, neighbours and ties; `TownCompact.get_rate`. The WIN1b barter
(`community_barters_wood`) trades community wood for goods; it is the model for the community as an employer later
(slice 6, owner call 1), not used in V1. Numbers in `economy_balance.gd` (`WOOD_HANDS_PER_CAMP`, `WOOD_WORK_*` weights).
Switch: city meta `work_for_wood`, needs `wood_reckoning`.

### What it does not do
No town-wide wage, no price floor, no guaranteed employer. A town with no woodcutter, or only coin-minded and insular
ones, still has draw only: that is the player's problem to see and answer (back a family into woodcutting, set the wood
rate, keep woods near homes).

## The player's decision, and the information on the cards
Decisions it creates, a few times a year with a spike each autumn:
- **The wood rate of the compact** against hiring: a high rate fills the store, but cutters keep little of a hand's haul
  and take fewer hands; a low rate lets families warm each other and leaves the store thin. No best answer; it depends
  on how many cutters there are and how cold the families are.
- **Which family to back into woodcutting**, and where its camp goes (near woods, near the homes of those who will work
  for it).
- **Which woods to keep** near homes for gathering (after bug 1) against woods the cutters fell.
- Later, with owner call 1: whether the community's store pays wood for work.

What the player sees:
- Family card: "Short 40 wood for 3 months; cutting on shares at Aldric's camp, 3 days in 10, keeping half (Aldric
  haggles hard)." Or the refusal: "Aldric's camp would not take its hands (he wants food, not help)."
- Woodcutter's card: "Two families cut on shares here (Brannoc, Ilse): they keep 52%; the camp's part this month 31
  wood, 18 after the community's share."
- Fuel card plan line: "... 6 gather, 2 buy, 9 cut on shares, 14 count on the store (short 380)." Plus the
  woods-within-reach line and notice from (B).
- Market card: wood's price with "9 families would pay in work" beside it, so a rising price has a named cause.
- Trouble seen coming: the price rising above base while the store still holds, and the woods-receding notice.

## Scale
Per family, monthly: one more way in the reckoning; asking at most 3 camps nearest first. Per camp: choosing among
askers (at most `WOOD_HANDS_PER_CAMP` accepted). Daily: unchanged, the side-work loop already runs per family. At 2,000
households with about 100 camps, one month adds about 6,000 cheap scores. Aggregated families (Phase 4) carry their
share of hands as a count per camp; nothing assumes one record is one family.

## Risks
- **Food work lost.** Side time is taken from the holding: a farmer cutting 30% of autumn days makes 30% less food then.
  The cost is real and the family reckons it (its least share), but a town of cold farmers can eat its winter. Watch
  food at winter's end and hunger deaths (safety readings below). Winter is cheaper (farm yield 0.8, felling 1.6):
  expect most work in winter, which is right historically.
- **Exploitation loops.** (1) Cutters grow rich on rent while hands stay cold: read the hand's median share and the
  cutters' share of families' wood; a share under 0.2 in most deals is a loop to look at, not to tune away. (2) Rent
  dodges the compact: it doesn't (the cutter's part pays the rate), but the community's wood intake is a safety reading.
  (3) Faster felling: hands strip the woods sooner and every camp's felling factor falls (no floor, S13). Read standing
  timber and the camps' felling factor at year 6. (4) Price spiral: work demand raises the price, the hand's least share
  falls, the cutter's weight rises; bounded because a hand never takes less than its least share and can always draw.
- **Double counting.** A hand's haul must not enter the camp's `get_expected_cutting` (that is the cutter's own work)
  nor the WOOD3 community intake (side work is the families'). The cutter's part, after the rate, is the community's
  intake as any cutting is.
- **Determinism.** Asking and choosing in id order; noise keyed by both ids; the bargain is arithmetic on saved state. A
  loaded game must plan the same: same as WOOD2's rule.
- **Saves.** Two plain Household fields (`wood_work_camp`, `wood_work_share`) save automatically; old saves load as -1 /
  0 (no contract). The plan string gains "work". A contract whose camp is gone or no longer produces lapses on the next
  day. No object-valued fields, no GameState line needed; check that `secondary_activity` "wood" with a camp restores
  mid-month.
- **Interaction with WOOD3's fix.** Built after it merges. The draw half (`get_supply_over`, its cover) is the
  engineer's; WOOD4 only adds a work bucket to `count_unclosed` (a work plan is unclosed by what its cover leaves, or by
  its gap while it has no camp).

## Measurement (fixed before running; nothing tuned to chase it)
TM3's design: balanced / forested / fertile_valley x starts 0-3, 6 years, `--yearly --seasonal --targets=20,100,500`,
growth stand-in; boom (`--arrivals=4`) and natural (`--arrivals=0`), 12 towns each; paired per town, two-sided exact
sign tests, b/w/t reported. Base arm: FIX + `wood_reckoning` + the WOOD3 fix, `hearths_warm_in_part` set the same in
both arms. On arm: + `work_for_wood`. 48 runs. Judge by per-family-day readings, not absolute counts (WOOD3).
1. **Hearth shortfall per family-day, winters 2-6** (wood needed minus burned, own + store): boom, lower in at least 9
   of 12 towns and median down 10% or more. Natural: median change not above 0. Cold family-days per family-day, winters
   2-6, beside it.
2. **Price answers a short store**: of months with the community store under 10 days of the hearths' need, the share
   with wood's price above base, and the mean gap to base. Target: above base in at least half of such months in at
   least 8 of 12 boom towns (WOOD3's town: never).
3. **Plans that were real choices**: of gap family-months, the share with two or more ways open, and of those, the share
   not planned as draw. Targets: two or more ways open in at least 40% (WOOD3: about 10%), not draw in at least 25% of
   those, and no one way above 80% of them.
4. **Calibration** (WOOD3's reading, reported, the fix's target not this one's).
5. **Safety, all must hold or `work_for_wood` stays off:** food at winter's end, median paired change no worse than
   -10%; hunger deaths per 100 person-years not higher in more than 8 of 12 towns; people y6 sum no worse than -5% and
   no more towns extinct than the base arm; community wood intake no worse than -15%.
6. **Readings, no target:** hand's share (median, spread), refusals by cutter value, work plans by family value (proud,
   self-reliant, hands-on), cutters' share of families' wood, standing timber and camps' felling factor at y6, homes
   with woods in reach by year and site, gap families with no holding (whose only way is still draw).
Size: 12 towns an arm; only large effects show. One trace (balanced_s2 boom, WOOD3's harness) on the on-arm to read why
deals were refused.

## Slices (sonnet engineer; [opus review] where systems cross)
- **S0, harness readings** (`tests/sim/growth_pressure_check.gd`, no game code): readings 1-3 and 6, `--wood-trace`
  fields for home woods, holding and work offers. Re-read WOOD3's town to fix the baseline. Cheap check of the riskiest
  assumption first: in WOOD3's trace town, how many gap families have a holding and side time (the families work can
  help) and how many camps stand within reach of them by the camp's felling factor.
- **S1, reach bugs** (`household_economy.gd`, `family_wood.gd`, `winter_options.gd`): count only fellable trees in
  `get_woods_land`; check home and holding before woods in `get_make` with their own reasons; correct
  `COLD_ANSWERS[NO_WOODS]`. Verify GROW lines identical on TM3's sites (the stand-in keeps no woods); if any differ, put
  the woods count behind a meta.
- **S2, the work way [opus review]** (`family_wood.gd`, `household_economy.gd`, `town_woodland.gd`, `household.gd`): the
  fourth way, the bargain, camps choosing hands, cutting at the camp and splitting the haul, the compact on the cutter's
  part, `count_unclosed`'s work bucket. Unit tests: a hand's least share from a known state; a coin-minded cutter
  refuses; same state plans the same twice and after save and load.
- **S3, demand at market [opus review]** (`town_market.gd` `hold`, `FamilyWood.get_buy_want`): work-planners' gaps count
  in wood demand and take nothing at market. Unit test: price rises with work demand and no change to who pays food.
- **S4, cards and notices** (UI text through the existing card lines): family, woodcutter, fuel and market lines; homes
  with woods in reach; the receding notice.
- **S5, gathering on a slope** (separate meta `gather_walk`, its own 24-run boom measure after WOOD4M): families gather
  from the nearest fellable trees within `HUNTER_REACH`-like 10 tiles at `get_distance_factor`'s fall-off from 4.
  Measured separately so it does not mix with work's effect.
- **S6, community as employer** (waits on owner call 1) [opus review]: a Winter option paying store wood for days on
  communal sites or at a communal camp, from wood beyond `get_wood_keep`, at the market's price.
- **WOOD4M** (sim-scientist): the measure above.

## Owner calls (direction only)
1. **May the community's store pay wood for work?** The owner named four uses of community wood (sell, barter, donate,
   offer freely). Work for the store's wood would be a fifth, chosen by the player. Recommendation: yes, as a Winter
   option after V1 is measured; in V1 only families hire.
2. **May a family with no holding work for others full-time?** That is a wage-labour livelihood, which GAME_VISION
   places at Town stage ("taxes, wages"). Recommendation: not in V1 (side time only, for families with work of their
   own); revisit once S0 shows how many cold families have no holding.
3. **Should geography stay hard?** A town that has felled its woods depends on its woodcutters and trade, with no
   rescue. Recommendation: yes; test only whether families may walk farther for less (S5), the same rule woodcutters
   have.
