# Industries

Crafts that grow out of household needs. Design and measures: `docs/sprint/briefs/IND1_industries.md` (brief IND1). Each milestone sits behind a city meta. Every meta is off by default, so the default game is unchanged. Code: `scripts/domain/industries.gd` holds the switches; the rules live in the systems they touch.

## IND1a: cloth, and honest soft needs (built 2026-11-27)

Two metas, used together or apart:

- **`ind1_cloth`**: wool is spun and woven before anyone wears it.
  - **The trade.** A hand loom (`hand_loom`, tier 0: free, 2 days to set up, no tools) grows into a weaver's shed (`weaver`: 6 wood and 1 tool, with tool upkeep). The shed makes `WEAVER_CLOTHING_PER_DAY` clothing from `WEAVER_WOOL_PER_CLOTHING` wool each; the hand loom makes a third of that. Neither needs land. Families of the Loom are drawn to it, and families take it up as they take up any trade. It is offered only under the meta.
  - **No raw wool.** Raw wool meets no need (`EconomyBalance.WORKED_BEFORE_USE`, read in `City.get_need_good_amount`). It still counts as what the town lacks for clothing, so herding keeps its reasons.
  - **Side work.** Families spin and weave at home (`HouseholdEconomy`, activity `clothing`, at the hand-loom rate). It takes wool the family can reach, its own first. Its reasons: the home lacks clothing, the town is short, winter is good for it, and autumn's harvest needs the time. Under a compact the cloth is the family's own, and practice teaches weaving.
  - **Own cloth first.** A family that holds cloth of its own wears it, a new unit when the last one's 30 days run out (`HomeLadder.wear_own`). Its people drop out of the town's draw, and the town shares out only the community's cloth.
  - **The weaver's terms** in `FamilyInitiative.add_industry_terms`:
    - "there is no wool to weave" weighs up to −`INPUT_SHORT_WEIGHT`. It compares the wool in reach (own, community, market, and what working folds will make over 90 days) with what the town's workshops and this one would use;
    - "its own home lacks clothing" weighs +`OWN_DEMAND_WEIGHT`.
  - **Wool demand follows.** A worked weaver puts wool into `get_use`, so with no fold the town sees a wool shortage and herding is wanted.
- **`ind1_needs`**: clothing and household goods are counted honestly (`City.resolve_honest_soft_need`).
  - **The draw.** Each day the town draws people / 90 garments and homes / 30 goods. The fraction carries to the next day. A whole unit the store can't give is lost, not owed.
  - **Homes reached.** The share of homes reached is the share of the last 30 days' draw that was met. This trailing window is the keep, and the best-off homes come first.
  - **Example.** A town of 24 draws about 0.27 garments a day.

**Saved state:** `City.soft_need_carry`, `soft_need_window`, `soft_need_share`, `cloth_made`, `own_clothing_worn`, `Household.spun_cloth`, and the own-wear day in `Household.ladder_supplied`. These are all plain fields. The metas themselves are comparison switches: they are set on a town before play and are not saved.

**UI:** the ladder's clothing answer changes under `ind1_cloth` (`HomeLadder.get_answer`), and the treasury already shows clothing. The shed uses the carver's drawing, and the player's build menu does not list it.

**First smoke run (2026-11-27, one start per environment, 3 years, no player; logs in `test-logs/ind1a/`).** This is not a measure. With both metas on there were no invariant violations, and `--repeat` was identical.
- **Balanced site.** Clothing came only from side work: 49 garments, with 2 families spinning and no weavers. Against the same site with no metas, the town did much worse: 10 people against 20, 240 short days against 110, and 1 farm against 3.
- **Forested site.** No wool, so no cloth at all.
- **Next.** Check whether spinning takes time from food work in a hungry town before judging the chain. Its side-work terms have no survival term yet.

**Evaluate:** run the rules test `tests/ind1_cloth_validation.gd`. Then run `tests/sim/divergence_check.gd` with `--meta=ind1_needs` (arm B) and `--meta=ind1_needs,ind1_cloth` (arm C), against no meta (arm A), using the brief's runs and targets. With either meta on, the TOWN line adds:
- `clothing_made`, `clothing_by_source` and `wool_used`;
- `weavers`, `spinning_at_home` and `own_clothing_worn`;
- the trailing `clothed_share_window` and `furnished_share_window`;
- today's `clothed_share` and `furnished_share`, and `rungs`.
