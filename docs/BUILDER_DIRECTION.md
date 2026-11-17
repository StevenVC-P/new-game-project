# Builder Direction (proposal)

Owner, 2026-11-16, after playtest run 1 (an easy town left alone for three years stayed stable and small; "I just felt unneeded"): "we should go back to a city builder or something closer to it from where we are". Of the options offered, the owner chose the combination of a settlement builder with a family texture and a needs-driven builder, to playtest. **Proposal only: nothing is built until the owner approves it.**

## The direction in one line

You build the town; families live in it, say what they need, and the town grows when you meet those needs. The family simulation stays, as the town's character rather than its engine.

## What exists already

- **Classic rules** (Esc > Town rules, or `-- --classic`): the player places every workplace and families are assigned to them (`TownInfluence.enabled` false). Families still want a home, a fenced field and calling work (`FamilyAmbitions`).
- **Growth is gated on what the player builds.** A newcomer arrives only into an empty house, while food would still cover everyone (`HouseholdMigration.get_arrival_blocker`); content families raise the chance.
- **Goods for a needs ladder:** food, firewood for winter (`TownFuel`), wool and carved goods (already mapped to the clothing and household-goods needs, `GoodsNeedBucketHelper`), bricks and tiles.
- **Kept whole:** the construction pipeline (the player plans, families build), the town map, the economy numbers, saves, replay start.

What is missing is the reason to act: families' wants are only three, none points at something to build, and meeting them does little you can see.

## First playable milestone (B1)

The smallest coherent change that lets the owner feel the loop on the replay start.

1. **The builder is the default.** New towns play under the classic rules; families leading stays a Town rules choice. Founding trades stay.
2. **A needs ladder for homes.** Each home has a standing set by what its family has had for the last season:
   - *Settlers:* housed and fed.
   - *Established:* also warm through winter (firewood) and with tools.
   - *Prosperous:* also clothed (wool) and with household goods (carved goods).

   Each rung asks for something new to be built and kept supplied. A home's standing shows on the map and on its card.
3. **Families say what they need.** One list on the Overview page: each unmet need, how many families have it, and what answers it ("4 homes want firewood: build a woodcutter or keep wood above winter needs"). It replaces today's three-ambition notices.
4. **Meeting needs pays, visibly.** Higher standing makes a family more productive and more content (it stays through hard times and draws newcomers). The town's growth and its settlement stage follow the standing of its homes, not only its head count.
5. **Falling short costs, slowly.** A home that loses a need drops a rung after a season; a family well below its standing for long enough leaves (today's departure, fed by need instead of only hunger).

**Validation:** on the playtest's replay start, a scripted builder that answers needs against one that only builds houses and farms: the gap in people, standing and goods after three years. Then the owner plays it.

## Decisions for the owner

1. **Default rules:** the builder (classic) by default, families leading as a choice? *Recommended: yes.*
2. **The ladder:** the three rungs and the goods above? *Recommended: yes, using only goods the game already makes; new goods (cloth, pottery, a market) come in a later milestone.*
3. **What standing gives:** output and contentment as above, or also something new (taxes, a currency, prestige)? *Recommended: output and contentment only for B1.*
4. **Home upgrades:** does a rung change the building (hut → house → a new finer house built in brick and tile), or only its standing? *Recommended: standing only in B1; finer houses in B2.*
5. **The leadership work** (orders, priorities, guiding wisdom, the Direct page): kept under the builder, hidden, or retired? *Recommended: keep "keep a family at its work" and player assignment; hide priorities and guiding wisdom under the builder; keep `feature/leadership-responses` unmerged until this settles.*
6. **The vision documents:** rewrite `GAME_VISION.md` and `household_simulation_philosophy.md` for the builder now, or after the B1 playtest? *Recommended: after, once the owner has played it.*

## Tonight, before anything is built

Play run 2 on the same start under the classic rules: Play this start again, found the town, then at once (still paused) Esc > Town rules and switch families leading off. (Town rules opens only once a town is founded.) It is the builder without the ladder, and tells us whether placing things yourself already feels better.
