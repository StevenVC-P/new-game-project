# Industries

Crafts that grow out of household needs. Design and measures: `docs/sprint/briefs/IND1_industries.md` (brief IND1). Each milestone sits behind a city meta. Every meta is off by default, so the default game is unchanged. Code: `scripts/domain/industries.gd` holds the switches; the rules live in the systems they touch.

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
