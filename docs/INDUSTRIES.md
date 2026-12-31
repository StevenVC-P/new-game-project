# Industries

Crafts that grow out of household needs. Design and measures: `docs/sprint/briefs/IND1_industries.md` (brief IND1). Each milestone sits behind a city meta. A bare test town has none of them; every founded town has cloth and pottery (`docs/PRODUCTION_LINES_AS_BUILT.md`). Code: `scripts/domain/industries.gd` holds the switches; the rules live in the systems they touch.

## IND1a: cloth, and honest soft needs (built 2026-11-27)

Two metas, used together or apart:

- **`ind1_cloth`**: wool is spun and woven before anyone wears it.
  - **The trade.** A hand loom (`hand_loom`, tier 0: free, 2 days to set up, no tools) grows into a weaver's shed (`weaver`: 6 wood and 1 tool, with tool upkeep). The shed makes `WEAVER_CLOTHING_PER_DAY` clothing from `WEAVER_WOOL_PER_CLOTHING` wool each; the hand loom makes a third of that. Neither needs land. Families of the Loom are drawn to it, and families take it up as they take up any trade. It is offered only under the meta.
  - **No raw wool.** Raw wool meets no need (`EconomyBalance.WORKED_BEFORE_USE`, read in `City.get_need_good_amount`). It still counts as what the town lacks for clothing, so herding keeps its reasons.
  - **Side work.** Families spin and weave at home (`HouseholdEconomy`, activity `clothing`, at the hand-loom rate). It takes wool the family can reach, its own first. Its reasons: the home lacks clothing, the town is short, winter is good for it, and autumn's harvest needs the time. The first three yield to hunger and cold: they count for 1 − the greater danger (`HouseholdEconomy.get_comfort`), as a comfort trade's terms do. Under a compact the cloth is the family's own, and practice teaches weaving.
  - **Own cloth first.** A family that holds cloth of its own wears it, a new unit when the last one's 30 days run out (`HomeLadder.wear_own`). Its people drop out of the town's draw, and the town shares out only the community's cloth. This needs the ladder, which needs a town map (`HomeLadder.wears_own_cloth`). Without a map nothing puts cloth on, so every family stays in the draw and all the cloth is shared out.
  - **The weaver's terms** in `FamilyInitiative.add_industry_terms`:
    - "there is no wool to weave" weighs up to −`INPUT_SHORT_WEIGHT`. It compares the wool in reach (own, community, market, and what working folds will make over 90 days) with what the town's workshops and this one would use;
    - "its own home lacks clothing" weighs +`OWN_DEMAND_WEIGHT`, times 1 − the danger of hunger or cold.
  - **Wool demand follows** through the herder's own comfort terms, which yield to hunger: a weaver at work keeps the clothing need that wool serves in view. Wool is never an essential shortage (`FamilyInitiative.get_shortage`), even with a loom at work, so herding can't pull families off farms with a survival-sized reason.
- **`ind1_needs`**: clothing and household goods are counted honestly (`City.resolve_honest_soft_need`).
  - **The draw.** Each day the town draws people / 90 garments and homes / 30 goods. The fraction carries to the next day. A whole unit the store can't give is lost, not owed.
  - **Homes reached.** The share of homes reached is the share of the last 30 days' draw that was met. This trailing window is the keep, and the best-off homes come first.
  - **Example.** A town of 24 draws about 0.27 garments a day.

**Saved state:** `City.soft_need_carry`, `soft_need_window`, `soft_need_share`, `cloth_made`, `own_clothing_worn`, `Household.spun_cloth`, and the own-wear day in `Household.ladder_supplied`. These are all plain fields. The metas themselves are comparison switches: they are set on a town before play and are not saved.

**UI:** the ladder's clothing answer changes under `ind1_cloth` (`HomeLadder.get_answer`), and the treasury already shows clothing. The shed uses the carver's drawing, and the player's build menu does not list it.

**Smoke runs (2026-11-27, balanced and forested, one start each, 3 years, no player; logs in `test-logs/ind1a/`).** These are not measures.
- **First build (7458cc3).** With both metas on, the balanced town did much worse than the same site with none: 10 people against 20, 240 short days against 110, and 1 farm against 3. Its 49 garments all came from side work. The side work and the weaver's own-home term didn't yield to hunger, and wool counted as an essential shortage; review fixes 1-3 changed this.
- **After the review fixes:** both metas on now match no metas in people, departures, short days and farms (balanced 20 people, 1 departed, 110 short days, 3 farms; forested 27, 0, 63, 4), with no invariant violations. No town made any clothing. The balanced town grows less food than it eats, so its families' clothing pulls are near zero; the forested town has no wool. Neither run tests the chain itself: that needs the brief's matched runs (arms A to C, 12 starts) and towns with secure food and a fold.

**Risks.**
- **Cost of side-work wool.** The monthly side-work choice reads `TownLedger.get_available` (wool) for each family, and that sums every family's share. So it is O(households²) a month. That is small today; revisit at scale (Phase 4).
- **Own cloth piles up.** A weaver's own share of cloth can grow: no family buys cloth at market, and a family wears one unit per 30 days.

**Evaluate:** run the rules test `tests/ind1_cloth_validation.gd`. Then run `tests/sim/divergence_check.gd` with `--meta=ind1_needs` (arm B) and `--meta=ind1_needs,ind1_cloth` (arm C), against no meta (arm A), using the brief's runs and targets. With either meta on, the TOWN line adds:
- `clothing_made`, `clothing_by_source` and `wool_used`;
- `weavers`, `spinning_at_home` and `own_clothing_worn`;
- the trailing `clothed_share_window` and `furnished_share_window`;
- today's `clothed_share` and `furnished_share`, and `rungs`.

## IND1b: pottery (built 2026-12-02)

One meta, **`ind1_pottery`**, meant to run with `ind1_needs` (arm D of the brief is arm C plus it). Off, nothing changes: pottery is never made and meets no need, and a reference town on clay plays field for field as before (`tests/ind1_pottery_reference_town.gd`).

- **The trade.** A firing pit (`firing_pit`, tier 0: free, 3 days to set up, no tools) grows into a potter's kiln (`potter`: 8 wood and 1 tool, with tool upkeep). The kiln makes `POTTER_POTTERY_PER_DAY` (2) pots, each from a unit of the clay underfoot and `POTTER_WOOD_PER_POT` (1) wood; the pit makes a third. Both stand on clay like the brickworks (`TownDeposits.DEPOSIT_OF`, reach kind `clay`): they share its deposits, work them out, and a worked-out kiln frees its family. Families of the Deep Earth and the Hearth are drawn to it (a family of the Hearth only where the map has clay, `FamilyAmbitions.land_allows`), and practice at it and at brickmaking teach each other a little (`HouseholdEconomy.RELATED`, only under the meta). It is offered only under the meta, and the player's build menu does not list it (the catalog can't see a town's metas; as the weaver's shed).
- **Wood after the hearths.** A firing takes only the community's wood beyond the hearths' reserve, plus the potter's own (`City.apply_input_output_production`, the workshops' rule). That reserve is `FUEL_RESERVE_DAYS` (5) days of today's need (`TownFuel.get_reserve`), so in summer, when hearths burn little, a kiln takes from what would be the winter stockpile. BOOM1's `fuel_reserve_ahead` (FUEL1, not on this base) would reserve the coming winter from autumn.
- **No firing on a glut** (director's call, IND1b review). A kiln or pit fires only while the town holds fewer than `FamilyInitiative.NO_USE_STOCK` (30) pots beyond the jars its food needs (`City.apply_building_production`, as the deposit caps a quarry). On a glut it makes nothing and burns no wood; it fires again as homes draw pots down. A would-be potter weighs the wood in reach (`get_reachable_wood`) against everything the town will burn and use over the coming season, the hearths first (`get_use`), so in winter the hearths' wood is not the kiln's: "there is no wood to fire pots", up to −`INPUT_SHORT_WEIGHT`.
- **Comfort only.** The potter's pulls ("no one makes pottery", "the town goes without household goods", "its own home lacks household goods") count for 1 − the greater of hunger and cold, as the default branch's comfort terms do. Pottery is never an essential shortage (nothing uses it up), and the deposit trades' food-insecurity term applies.
- **Pots are household goods** (`GOOD_TO_NEED_BUCKETS`, drawn after carvings). They are the tool-free answer where carvers are held back by `tool_reserve`. The ladder's goods answer names the potter (`HomeLadder.GOODS_POTTERY_ANSWER`), and pottery shows in the treasury (`TownLedger.SHOWN_GOODS`).
- **Jars keep food.** Pots in the store are jars (`TownFood`). Food under storehouse roofs counts first; jars cover the rest, `JAR_FOOD_KEPT` (15) each, at `JAR_SPOIL_FACTOR` (0.5) of the open rate. They don't stack.
- **The store keeps its jars** (owner decision 6, 2026-11-28: a rule). The goods draw takes only the pots beyond the jars the store's uncovered food fills (`TownFood.get_jars_wanted`, read by `City.get_need_good_amount`), so homes are furnished from pots the food doesn't need.
- **Jars break.** Jars in use break at `JAR_BREAK_PER_YEAR` (0.25), through `TownLedger.lose`, so everyone with pots in the store bears it. Pots holding no food don't break.

**Saved state:** `City.pottery` (`made` by source, `broken`, the carried `break_owed`), a plain field. The meta is a comparison switch and is not saved. The four reference towns that fingerprint a whole save leave `pottery` out, as they leave out other later fields.

**Evaluate:** `tests/ind1_pottery_validation.gd` (the rules, a save round trip, off unchanged), then `tests/sim/pottery_probe.gd` (`docs/TESTING.md`): the growth check plus a yearly `[IND1b] Y` line.

**Smoke runs:** (2026-12-02, `tests/sim/pottery_probe.gd`, natural growth, 4 years, the two clay sites among the first four starts of each environment (fertile_valley 0 and 1; rocky_highland 1 is the only other), with `ind1_needs,ind1_cloth` and the four FIX metas, with and without `ind1_pottery`; logs in `test-logs/run/*-nat_on`, `*-nat_off`). These are not measures.
- **fertile_valley_1, the chain at work** (with the glut cap; `*-fv1_cap_on`). A firing pit from day 581, then a kiln: 369 pots by year 4 (369 wood burned in firings), one potter family. The store held 78 pots: 50 jars, which kept the food at half the open rate, and 28 beyond them. Every home was furnished (goods share 1.0, against 0.0 without pottery: no carver ever worked). Food spoiled 132 against 346. Hearths short on 20 days in both arms. People 50 against 56, rungs [3, 12, 0] in both. Bricks 102 against 190: the clay is shared. Before the cap the same run made 1,187 pots and burned 1,187 wood, with 897 pots lying unused.
- **fertile_valley_0, a failing town.** Both arms collapsed from hunger in year 2 (day 419 with pottery, 449 without), before any pot was made: the arms had already diverged in their decisions. A firing pit was taken up after the collapse (day 582, food insecurity 0.3, its family not hungry). The town with pottery emptied in year 3; the one without held 13 people. One seed can't tell a cause from divergence.
- A boom run (4 arrivals a month) on fertile_valley_0 starved in both arms (people 15 against 17 at year 3); 20 pots from a pit.

**Risks.**
- **Clay is shared.** Pots and bricks work the same deposits (400 units a tile); a kiln can work out the clay a brickworks needs. Nothing arbitrates; the probe reports bricks made beside pots.
- **Jars are a stock, not a flow.** The store keeps up to one jar for every 15 uncovered food. A town with a large food store keeps every pot it makes until that is filled, so homes see pots only after the store is jarred.
- **A kiln outruns its town.** It makes 2 a day; a town of 15 homes draws one every 2 days. The glut cap stops the firing (and the wood), but the potter family then idles at its kiln, told "the town has more pottery than it uses" (`has_no_use`), and is not freed.
- **Not measured:** the brief's arm D (12 starts, five environments) and its targets 10 to 12.
