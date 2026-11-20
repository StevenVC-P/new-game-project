# Working to need

Owner, 2026-11-19: "families may only work as hard as they need. If they need nothing, they may not work much." Then: "the goal of the player should be to keep production high through some cultural means they encourage."

**Built** on `feature/tax-and-release` (10ee77b): `scripts/domain/household_effort.gd` (`HouseholdEffort`), numbers under *Working to need* in `economy_balance.gd`, test `tests/household_effort_validation.gd`, comparison meta `no_work_to_need`. Under a compact only. Stages scale all production (holding and side work; building and helping unchanged). Shown on the Overview ("How hard families work"), on each family's card, and as ratios on the Market day card (now also in builder towns).

**Open:** guiding wisdom works only where families lead (the social system is off in builder towns, owner 2026-11-16). So the default game has no cultural lever on effort yet.

## The idea

Each family works its holding with an **effort** from its own situation, recalculated monthly. A family short of what it needs works full days. One that already holds what it needs eases off, and its holding makes less. Effort scales output only, through the same per-family percentage that callings and values already use (`City.get_worker_output_percent`), so production formulas don't change.

What it does to the player's levers:
- **Tax:** a family keeping 40% of its work needs longer to meet its needs, so it works harder. A low tax lets families get comfortable and slack off.
- **Giving back:** generous release means families can count on the stores and work less. That's dependency. Holding back makes them provide for themselves.
- **Building:** new wants (the home ladder's next rung, goods to buy) give comfortable families a reason to work again. A town with nothing to want stagnates, which is the "felt unneeded" problem turned into something the player can fix.
- **Culture:** diligent, ambitious and acquisitive families work beyond their need. Others stop when they have enough. Proud families don't count the stores as theirs; hoarders count all of them.

## Owner answers (2026-11-19)

1. **"Enough" and the floor are the families' own, from their culture**, not a player lever. The player pushes on them only with soft levers (guiding wisdoms and the like).
2. **Yes**, the stores count, scaled by release and stance.
3. As 1: the floor is cultural.
4. **Main production only** (the family's holding).
5. **Named stages:** dedicated, eager, satisfied, lazy.
6. **Need includes what a family can trade for.** A family short of something it doesn't make works harder at what it does make, to trade the surplus to its neighbours. The player sees exchange as ratios ("2 food for 1 wood"); the constant worth stays underneath for comparison.

### Revised design (proposal, not built)

- **Enough, per family:** its own sense of a comfortable store, from its values. Thrifty and perfectionist families want more and keep working; lavish and expedient ones are satisfied sooner. "Prepare for Hard Times" raises it across the town, "Take Pride in Your Work" raises how hard families work once they have enough. No new values or wisdoms.
- **Need counts every good the family wants** (food, winter fuel, materials for its own sites, tools), whether it makes the good or must buy it. A shortfall in a good it doesn't make is converted, at the market's current price, into extra of what it does make. That's what pushes it to work.
- **Stages:** each month the family steps at most one stage toward its target. Dedicated is a full day; eager, satisfied and lazy are progressively less. Lazy is the lowest any family goes, and how low lazy is depends on culture.
- **Trade:** the monthly market (`TownMarket`) already barters surplus for wants at a price in food (the constant worth scaled by supply and demand). Nothing new is needed to trade. What's new is that families produce **in order to** trade. Prices aren't shown anywhere yet, so a new market card shows them as ratios between goods.
- **E13 Local Value:** V0 (observer) is on develop. Local values driving prices (V1) aren't built, and this doesn't need them. It runs on the existing prices.

## Decisions for the owner (as first proposed)

1. **What counts as "need".** Recommended: days of food and winter fuel the family can count on (larder and own share, plus its draw on the stores) against a comfortable target (about 90 days, more as winter nears), plus whatever its home lacks for the next rung of the ladder.
2. **Do the stores count?** Recommended: yes, scaled by the release and by stance (proud 0, ordinary half, hoarders all). This is what makes giving back create dependency.
3. **How little is "not much".** Recommended: effort never falls below 40% of a full day, easing in steps (100%, 80%, 60%, 40%), not all at once.
4. **Where effort applies.** Recommended: only the family's own holding. Building sites and helping neighbours are unchanged for now. Spare time could later go to the town's sites.
5. **How it shows.** The family panel gets "Works easy: it has what it needs" or "Works hard: short of food". The Overview counts families easing off.

## Risks

- Towns produce less. That's intended for comfortable towns, but the stores feeding the needy (and the tax) come from what comfortable families make, so the community's share shrinks when everyone is comfortable. A town can drift into "everyone fine, stores thin" until a bad winter. That fits the fragility principle, but the matched runs need to show it isn't simply a slow decline.
- A town where everyone eases off at once could seesaw: comfortable, then short, then working hard. Monthly steps and the 40% floor are there to damp that, and the runs should check for it.
