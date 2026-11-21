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

## First results (2026-11-19, commits 10ee77b / 25a5d1c)

Divergence check, Shared compact, families leading, 5 environments × ordinary and stressed × 3 starts, 4 years: 30 towns per batch, the same sites and founders in each. No player acts beyond the wisdom. Labels WN-off, WN-on, WN-pride-off, WN-pride.

| Year 4 (sums) | No wisdom, effort off | No wisdom, effort on | Pride, effort off | Pride, effort on |
|---|---|---|---|---|
| People | 684 | 587 | 593 | 609 |
| Towns succeeded / failed | 12 / 12 | 10 / 13 | 11 / 17 | 11 / 16 |
| Hunger deaths | 43 | 46 | 41 | 44 |
| Families departed | 137 | 146 | 142 | 136 |
| Community's worth | 103k | 79k | 114k | 118k |
| Families' worth | 61k | 48k | 61k | 65k |
| Food days in store (median) | 46 | 30 | 20 | 33 |
| Families dedicated / eager / satisfied / lazy | n/a | 134 / 12 / 8 / 20 | n/a | 171 / 9 / 0 / 0 |

- **Without a cultural push, working to need costs towns.** About 14% fewer people and a quarter less in the community's stores, mostly in the towns doing well (fertile 1: 44 → 30, forested 2: 79 → 62). That's where families have enough and ease off. Towns slow; they don't collapse. Easing families are a minority (28 of 174 at year 4), but they're the comfortable producers the tax lives on.
- **Take Pride in Your Work closes the gap entirely.** With the wisdom held, effort on does as well as effort off (609 vs 593 people, stores 118k vs 114k), and no family is lazy. The lever works as the owner intended.
- **But the wisdom held from founding costs towns by itself**, effort or not (684 → 593 people; all six balanced towns fail). That's the existing wisdom's behaviour, not this change, and it needs a look before the wisdom is the player's main lever.
- Monthly swings between stages (the seesaw risk) aren't measured yet: the batches record only yearly snapshots.
- 30 towns is a small sample, and any change shifts every later decision, so single towns can't be read as cause and effect.

## Every wisdom (2026-11-20, commit 759421d)

Owner: "the other wisdoms should find a means to increase the production as well." Each wisdom now adds its appeal to the effort decision where it bears on the family (`HouseholdEffort.add_wisdom_appeals`):

- **Pride:** always.
- **Prepare:** until the family holds half again its need (`EFFORT_PREPARED_PLENTY`).
- **Endure:** while the town runs dangerously short of food or wood.
- **Respect:** while the family has less than the town's middle, or its own site waits.

Same 30 towns, each wisdom held from founding, effort off and on (labels `WN-<wisdom>-off/on`):

| Year 4 (sums) | People, off → on | Community's worth, off → on | Lazy families (on) | Hunger / cold deaths (on) |
|---|---|---|---|---|
| No wisdom | 684 → 587 (−14%) | 103k → 79k | 20 | 46 / 6 |
| Take Pride in Your Work | 593 → 609 (+3%) | 114k → 118k | 0 | 44 / 5 |
| Prepare for Hard Times | 635 → 663 (+4%) | 40k → 34k | 7 | 36 / 27 |
| We Endure Together | 800 → 733 (−8%) | 143k → 132k | 6 | 36 / 0 |
| Respect What Others Build | 713 → 680 (−5%) | 115k → 98k | 20 | 46 / 4 |

- **Pride and Prepare cancel the cost of working to need. Endure halves it, Respect cuts it by about a third.** Endure works only while the town is short, by design, so in fed towns families still ease off.
- **Respect misses the families that ease off.** It asks the poorer half to work, but the families easing off are the comfortable ones (20 lazy, as with no wisdom).
- **The wisdoms differ a lot on their own (effort off).** Endure 800 and Respect 713 beat no wisdom (684). Pride 593 and Prepare 635 fall short of it. Prepare also loses 24 people to cold against 5, and holds far less in the community's stores (40k). That's the existing wisdoms' behaviour, not working to need, and it's worth a look before the wisdoms are the player's main levers.

## Second reading (balance review, 2026-11-21)

- **Pride doesn't close the gap the player faces.** With no wisdom, working to need takes a town from 684 to 587 people. Holding Pride gives 609, which recovers 22 of the 97 (about +4%), not all of them. The "closes the gap entirely" above compares Pride with effort on against Pride with effort off (593), which already costs 91 people against no wisdom.
- **Pride works by turning working to need off.** Every family is dedicated or eager under it (171 / 9 / 0 / 0), so effort's stages never bite.
- **Endure is the strongest lever with effort on:** 733 people, the best of every effort-on row, with no cold deaths.
- **Prepare's gain costs lives:** with effort on it has 27 cold deaths against 6 with no wisdom. The text above gives the cold deaths only for effort off.
- **A thinner buffer:** with no wisdom, effort on cuts the median food days in store from 46 to 30. By the fragility principle that's a cost, and it isn't split by ordinary against stressed towns.
- **Every run had families leading.** The default game is the builder, where no wisdom lever exists, so it takes the full cost with nothing against it. Nothing combining the builder, effort and the tax stances has been run.
- The no-wisdom and Pride rows come from earlier commits than the other wisdoms (10ee77b and 25a5d1c against 759421d). Pride's appeal didn't change in between, but they weren't re-run at the final commit.
