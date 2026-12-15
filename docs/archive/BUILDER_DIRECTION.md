# Builder Direction

> **Retired and archived (owner, 2026-12-12).** Families build everything; the player decides on culture, markets and the military (`docs/CITIES_DIRECTION.md`). The builder mode stays in code, dormant, behind `-- --builder` for development and tests. The home ladder (B1) still runs in every town with a map.

Owner, 2026-11-16, after playtest run 1 (an easy town left alone for three years stayed stable and small; "I just felt unneeded"): "we should go back to a city builder or something closer to it from where we are". Of the options offered, the owner chose the combination of a settlement builder with a family texture and a needs-driven builder, to playtest. Proposed and approved the same day, with the owner's answers below; milestone B1 is built on `feature/builder-direction`.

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

## Decisions (owner, 2026-11-16)

1. **Default rules:** the builder (classic) by default, families leading as a choice? *Recommended: yes.*
2. **The ladder:** the three rungs and the goods above? *Recommended: yes, using only goods the game already makes; new goods (cloth, pottery, a market) come in a later milestone.*
3. **What standing gives:** output and contentment as above, or also something new (taxes, a currency, prestige)? *Recommended: output and contentment only for B1.*
4. **Home upgrades:** does a rung change the building (hut → house → a new finer house built in brick and tile), or only its standing? *Recommended: standing only in B1; finer houses in B2.*
5. **The leadership work** (orders, priorities, guiding wisdom, the Direct page): kept under the builder, hidden, or retired? *Recommended: keep "keep a family at its work" and player assignment; hide priorities and guiding wisdom under the builder; keep `feature/leadership-responses` unmerged until this settles.*
6. **The vision documents:** rewrite `GAME_VISION.md` and `household_simulation_philosophy.md` for the builder now, or after the B1 playtest? *Recommended: after, once the owner has played it.*

The owner's answers:
1. Yes.
2. Yes.
3. "Better work and contentment only, for now; eventually building upgrades will be connected, including maintaining higher tiers."
4. "Not yet, home is really tied to culture, so we may need extra thought here." What a home needs should come to differ by a family's values; that is open design work, not B1.
5. "This part just feels really messy on the UI, or at least I felt uncertain." Built as: a town the player builds has no Community page (priorities, asks, stores rule, wisdom, regard). Those stay for towns where families lead. Since `TAX_AND_RELEASE.md` (2026-11-19), a builder town with a compact, which every town founded through the window has, shows the page again with only the tax and giving back. `feature/leadership-responses` stays unmerged.
6. "Rewrite them now, then after I play we can adjust again." Done the same day.

## Tonight, before anything was built

Play run 2 on the same start under the classic rules: Play this start again, found the town, then at once (still paused) Esc > Town rules and switch families leading off. (Town rules opens only once a town is founded.) It is the builder without the ladder, and tells us whether placing things yourself already feels better.

## What B1 built

- **The builder is the default.** New towns found with families leading off (`main.gd`); `-- --families-lead` founds them the old way, and Esc > Town rules still switches either way.
- **`HomeLadder`** (`scripts/domain/home_ladder.gd`, numbers under Home ladder in `economy_balance.gd`). Each day (City.tick, after the soft needs) records what each home had: housed (not a tent or hut), fed, warm, a proper workplace kept at 75% upkeep or better, clothing, household goods. The town's wool and carved goods reach whole homes at a time, best off first. A month counts a need when the home had it on 90% of its days. Clothing and household goods last: a home supplied keeps them 30 days. Three such months of the next rung's needs lift a home (+2 contentment); three months short of one of its own drop it (−1 contentment). Each rung: +10% work, +1 hardship endured, +2 to the monthly arrival chance (12 at most). Two months into slipping, a home endures 1 less.
- **Household goods wear out slowly under the ladder:** one item a home every 30 days, as clothing is counted, instead of one a home every day (which no town could meet). Towns where families lead keep the old count.
- **The player sees it:** the Overview's "How families live" (homes on each rung, then what homes lack, slipping homes first, with the building that answers it and a button to plan it); a line on each family's card; gold pips on each home on the map (amber while slipping). A town the player builds shows three sidebar pages: Overview, Families, Planning.
- **Not built:** the settlement stage does not yet follow the homes' rungs (it still counts households, a family formed here, a stable season and the first winter). Homes don't change their building with their rung (decision 4).

## Validation

`tests/home_ladder_validation.gd` (headless). `tests/sim/home_ladder_check.gd` compares a stand-in builder that answers the homes' needs (`answer_needs` in `stand_in_player.gd`) with one that builds only homes, food, wood and tools, and with the ladder switched off, on 20 frontier sites over three years.

### Results (2026-11-16, 20 sites, three years)

| Builder | Towns ok | People avg / median | Homes: settlers, established, prosperous |
| --- | --- | --- | --- |
| Basic (homes, food, wood, tools) | 18/20 | 75 / 84 | 163, 248, 0 |
| Answers needs | 16/20 | 66 / 81 | 112, 72, 184 |
| Answers needs, ladder off (first run) | 18/20 | 66 / 73 | all settlers |

What this shows:
- **The ladder works and can be climbed.** A builder who answers needs gets most homes to prosperous; a basic one stops at established.
- **The ladder adds people on its own:** the basic builder with it averages 75, against 66 with it off (that run used the first, worse needs-answering stand-in with the ladder off, so it compares roughly).
- **Answering needs doesn't grow the town.** Where both survive, the two builders end the same size (Dust Basin 85 and 87 both times). Newcomers come from a regional pool of 5 families that refills by one every four months (`HouseholdMigration`), about 14 arrivals in three years however attractive the town is, so every well-run town ends near the same size. Living better shows in the homes, not yet in the town's size.
- **Answering needs costs fragile towns.** Labor and wood spent on folds, carvers and extra toolmakers cost two more towns (Taigard twice, Horn of Sabre once, against Western Shore and Horn of Sabre for both).
- **Carvers can wreck the tool supply.** A carver uses a tool for every item (two a day, against a toolmaker's one), and nothing holds tools back for upkeep, as wood is held back for the hearths. The first needs-answering stand-in emptied the tool store and starved its towns. The Overview's answer for household goods now warns of it.

### Second reading (balance review, 2026-11-21)

- **"The ladder adds people on its own" has no proper control.** The 75 against 66 compares the basic builder with the ladder against the needs-answering builder without it. The missing run is the basic builder with the ladder off. Until it exists, the ladder's own effect on people is unmeasured.
- **Good play loses here.** Answering needs ends with fewer towns ok (16/20 against 18/20) and fewer people (66 against 75) than basic play. That's the opposite of what the builder direction wants, as the results above already say.
- **Owner call 1 may not open a gap.** Widening the newcomer pool per established-or-better home also rewards the basic builder, which already holds 248 established homes against 72 for the needs-answering one.
- No deaths or departures are reported, and the runs' commits and arguments aren't recorded.

### For the owner

1. **Should living well grow the town?** Recommended: let homes above settlers widen the newcomer pool (a faster refill, or a larger pool, per established or prosperous home), so leading well shows in the town's size as well as its homes.
2. **A tool reserve for workshops,** as the hearths have for wood: carvers and sculptors would use only tools beyond what upkeep needs. A balance change for every town.
