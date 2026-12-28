# Definition of done for 1.0

Set 2026-12-26, before any run. The owner gave Claude complete control of building the game and chose the finish line: the full vision, for a public release, not counting on the owner's own play. A changed mark is recorded here with the reason.

| # | Done means | How it is checked | State |
|---|---|---|---|
| 1 | **One game.** Every new town has the whole world on. No "trial" labels. Rejected experiments are removed, not switched off | No trial text or dead switch left; gate green | Started |
| 2 | **A stranger can start.** In-game guidance alone gets a new player through the first year | A fresh agent with only screenshots, mouse and keyboard founds a town and reaches year 2 in 4 of 5 tries | |
| 3 | **Leading matters.** Off land the game calls deadly, a sensible player's town is alive at year 10 at least 8 times in 10; left alone it is clearly weaker; careless play is worse still | 60 sites not used in tuning, same sites for each player | |
| 4 | **Beliefs matter.** At least 7 of the 10 world views thrive on some land, and none is best on every land. A view that fails does so for a reason the game showed its player. On the same land, two views end at least twice as far apart as luck alone would put them | The ten scripted views by land, against the same towns with luck dealt again | |
| 5 | **Steady play.** Usually 2 to 6 decisions a season, never a year with none, no flood at any size | Decision logs at 50, 500, 5,000 and 100,000 people | |
| 6 | **The whole climb.** Hamlet to a realm of a million, one city of at least 500,000, within 60 to 80 hours of play; conquest, trade and culture each get there their own way; weak play doesn't | Full scripted campaigns, three per road, different worlds (`tests/sim/campaign.gd`) | |
| 7 | **Families survive scale.** Grouping changes no outcome beyond luck, loses no mix of values, and can still lose its only smith | The same families lived in full and as a quarter (`CITY_QUARTERS.md`), against luck re-dealt | |
| 8 | **The world lives.** Other towns grow, trade, fail and change hands by the same causes, and a town taken has real people in it | Hundred-year worlds with no player; a taken town keeps its people and goods exactly | |
| 9 | **It runs smoothly.** 60 frames a second at 1x; at 10x no hitch over 50 ms and time keeps up, at every size; loads in under 20 seconds | The exported build on this PC, then on lowered settings | |
| 10 | **It looks and sounds finished.** People, carts, seasons, building work; ambience, effects, music; readable from 1280x720 to 4K | Screenshots of every screen at three sizes | |
| 11 | **Safe to ship.** Windows build, settings (volume, text size, keys, colour-blind palette), saves that keep working, crash logs, credits and licences | Clean-folder install; saves from every milestone load; ten full campaigns with no script errors; a save plays on identically at every stage | |
| 12 | **Ready to publish.** Store text, screenshots, icon, requirements, content disclosure | A `release/` folder to upload from | |
| 13 | **No two games alike.** Changing only the founding company, only the land or only the player's beliefs each makes a recognisably different town, and what the player chooses moves a town at least as far as the land does | Year-10 towns on unused sites. A script given only a town's record names the view that led it at least 5 times in 10 (guessing gets 1). The histories of ten games share no more than a third of their main events | |

When all thirteen hold it is a **release candidate**. None of them proves it is fun: scripts and agents don't get bored. A handful of strangers should play it before anyone is charged.

**Not in 1.0:** multiplayer, Mac, Linux, mobile, other languages, modding, voice, 3D towns.

**What stays** (owner, 2026-12-26): culture and economy shape each other, and families are at the root. Everything else may change if it makes a better game, the owner's earlier rules included; each change is recorded below with its reason, and the owner is told. Calls the master roadmap reserved for the owner by phase are Claude's now, recorded in the design docs.

Kept as right: families choose their work and build their own homes and workshops; land is never made fair; hardship is real and prosperity isn't resilience; no victory screen; the player never sets a wage.

**Rules changed.** Each takes effect when its milestone ships it, and only if it earns its place in the tests. Until then the old rule holds.

| Rule before | Now | Why | When |
|---|---|---|---|
| Founders' beliefs are fully random (2026-10-20) | They come from a people with a shared past, with some who differ | The biggest cause of games starting alike: twelve categories drawn at random make every company the same mixture | M1, in the game on `feature/v1` since 2026-12-26 (`FoundingCompany`); whether it earns its place is still to be measured |
| The player never sets a price | Prices still come from supply and demand; a town may pass a law on one, such as bread, and sellers can hold back, sell elsewhere or barter around it | Capping the price of bread is one of the oldest quarrels between belief and economy, and players should be able to test their view of it | M4, in the game on `feature/v1` since 2026-12-26 (`TownLaws`); not yet shown to earn its place |
| The player never places a building | The player may choose where the few great works stand (hall, market square, shrine, walls); everything a family owns, it places | Each town gets a shape its player chose, without a builder game | M4, in the game on `feature/v1` since 2026-12-26 (`GreatWorks`: seven works, and the player picks the quarter); not yet shown to earn its place |
| No credit or debt | A hungry family may borrow food from a neighbour, on terms the lender's beliefs set; an unpaid lender may claim a workshop, and the player judges | The owner wanted the poor to have work or debt (2026-12-25). It puts belief and economy in one quarrel, between two named families | M4, in the game on `feature/v1` |
| A workplace with no tools stops | It makes do by hand at 0.6 of its pace | Towns died from it: a farm without tools fell to a third of its food within a month, so one late smith ended a town the player had led well | M1, in the game on `feature/v1`; stays only if its measure passes (`M1_BALANCE.md`, 7) |
| Eight families in one town can found a nation | 150 people can, in all the player's towns together | Two thirds of sensible rulers had a kingdom before their third year, which is neither gradual nor plausible, and that one battle decided the game | 2026-12-27 (`M1_BALANCE.md`, 13) |
| The builder mode's code stays, behind a flag (2026-12-12) | The flag and its switches are removed; the design stays archived and the code is in the history | 1.0 holds no dead switches (line 1) | 2026-12-27 |

## No two games alike

What made games alike on 2026-12-26: founders all one mixture; no weather or bad harvests in the town's own code; the land moved a town further than the player did (`sprint/results/FL2_measure.md`: 16 people apart between players on a site, 19 to 33 between sites); test players with no temperament.

| Source | What it is | When |
|---|---|---|
| Who you lead | One of three companies the world offers, each with a homeland, a reason for leaving, shared beliefs, and a few families who don't fit. No bonuses: it works through what they believe, know and carry | M1 |
| What happens | Weather by region and year, with signs a careful player can read; it moves prices, neighbours and migration too | M1 |
| What you're after | The founders' charter: two or three aims families hold you to, which later generations may rewrite | M2 |
| What only this town has | Its customs, crafts, feuds and names shape later choices; by-laws come from its own history | M4 |
| Who else is there | Neighbouring peoples with their own beliefs; nations whose aims differ by game | M5 |
| How it ends | A telling of the realm: what the charter became, who made it, what it cost | M6 |

**Tests of play.** Scripted players get a temperament (cautious, bold, careless), a change of course midway, a choice of site, and three roads (trade, conquest, culture). Each balance change runs the two or three views it touches and one it shouldn't, by land. Each milestone from M1 runs all ten views on the same three kinds of land, and the same towns with luck dealt again. M6 plays whole campaigns. Difference is measured in kind (trades, who owns what, beliefs, troubles met, looks, the order of events), and counts only beyond luck, which alone moves a town about 30 people at year 8. A way of playing may fail if its player could see why; one that wins everywhere is a fault too.

## Small and early, then deeper

Owner's suggestion, 2026-12-26 (not an order): bring every system in early and small, and let it deepen as the player's world grows. So each system still to come names its founding-day form, or says why it has none.

| System | With eight families | In a city |
|---|---|---|
| Who lives here | One card counting the named families by work, age, home and belief | The same card, counting the quarters too |
| Families of note | A founder's line and its homes | Lines with homes across the quarters; voices who speak for thousands |
| Inheritance (M4) | A couple takes its share of the home's goods | Fortunes divided or kept whole, by what the family believes |
| Debt (M4) | One family owes another for food | Quarters in debt, lenders, laws on lending |
| Neighbours (M5) | Founders have kin and a debt back home | Peoples, crowns and rivals |
| Office (M6) | Someone speaks for the camp | Governors and ruling houses |
| Coin and a mint | Not at first: families barter until trade brings coin | The realm's own coin, and trust in it |

## Milestones

Each ends with a full gate and a playable Windows build.

- **M0. One game, and the risky questions answered.** Whole world for every town; title and save folder; first build; the campaign player; two checks before relying on scale: the grouping "snap" test (`GROUPED_FAMILIES_BRIEF.md`, Risks) and the million-person city drawn in the real town view.
- **M1. A town worth leading.** Founding companies, weather and the wider test players come first, since balance measured without them would have to be redone. Balance the full game by cause (food, wood, tools); towns live off their land and trade for the rest; workshop owners and merchants' advances; stores put by for settlers; resentful families work worse, then grow restless.
- **M2. The first hour.** Guided first year through families' petitions; the side panel rebuilt; town history and charts; people and work seen on the map; first sounds.
- **M3. Beyond the first ground.** Changed 2026-12-26, before any of it was built: the town's own map runs out of homes long before a thousand families, so counting alike families as one would never make a city. The town opens **quarters** instead, a side at a time, whose families are kept by livelihood (`CITY_QUARTERS.md`). The core stays family by family. Also a day's work spread across frames.
- **M4. Towns become cities.** Districts beside the core map; streets, walls, wells, markets; water, fire, disease, crowding, feeding a city; offices held by named families.
- **M5. A living world.** One compact record for every town not being visited, that becomes a lived town and back exactly; migration and supply; far foundings, marriages, rivals with aims, taking and losing cities.
- **M6. The long climb.** Campaigns by three roads, paced to 60 to 80 hours; faster clocks; each age asks something new; the player's mint, governors, lineages to the founders.
- **M7. Finish and release.** Art, sound, settings, save compatibility, long runs, blind plays, store material.

## Seen and not yet fixed

- *Line 1, parts no town ever gets:* wells and the walk to water (`TownWater`), warnings before tools run out (`ToolOutlook`) and hearths warmed in part. Each is written and tested but off in every founded town. Each goes in after a measure, or goes out. The same for `pol1f_cohesion` (families of the town's ways help more and quarrel less), to be judged with the ten-view measure.
- *M1, speed:* the worst day of a town's second year still took 137 ms when a ten-times day has to fit in 200 ms with everything else (was 1,351 ms in year 1; the search for new work sites, fixed 2026-12-26).
- *Line 10, sound:* the tunes, the countryside and five of the ten effects were made again with local music and sound models on 2026-12-27, but nobody has listened to them. Tests show they load, loop and don't clip, and a listening model finds they fit their descriptions better than the old ones; none of that shows they are pleasant. In the spring tune one ten-second passage, at 42 s, may have a voice in it.
- *M4, the city drawing:* looking at one street of a million-person city takes 26 ms a frame, and opening the city takes 18.6 s.
- *Line 8, trade between other towns:* too small. A town that can't feed itself shrinks to its land instead of living off its neighbours. It needs a model of who farms and who doesn't, not another number.

## Evidence

Newest first; one entry a finished check.

- **2026-12-27, careful against careless on ordinary land, 24 unused worlds (line 3): met at eight years, then missed after the game changed.** Worlds 275 to 298 at 2ab34bc, after a realm's towns began to share the people on the roads: 302 people against 225 and 104 left alone, but careful bigger in only 13 of 24 (the mark: 16). Tiny towns were founding kingdoms in their first two years, and that battle decided the rest; it now takes 150 people. **Open until measured again.** The earlier pass: Worlds 251 to 274 at 8c381e3: 734 people against 485 in the middle world and 112 left alone; careful bigger in 22 of 24, every first town alive. Careless play is not worse than no leader at all, which the line's wording can be read to ask. Ten years on 60 sites is the final check. `docs/M1_BALANCE.md`, section 13.
- **2026-12-27, a hundred years with no player (line 8): four marks of five.** Worlds 355 to 378, never looked at. Towns grow, shrink, are given up for a reason and settled again, and land changes hands on the record. Missed: about 4% of towns eat by trade in a year where the mark is a tenth. `docs/LIVING_WORLD.md`, "The hundred-year check".
- **2026-12-27, careful against careless a fourth time, on 24 unused worlds (line 3): not met, and the cause found.** Worlds 209 to 232 at eab77aa: 292 people against 290 in the middle world, careful bigger in 12 of 24. No world died, and careful towns went hungry half as often. Newcomers came at the same rate to every town, whoever led it, so good leading had nowhere to show. They now come by what is said of the town. `docs/M1_BALANCE.md`, sections 12 and 13.
- **2026-12-27, saves checked by an independent reader (line 11): nothing that loses a save.** At 958a89c, code read, not run. One new fault: a redraw in the middle of a day could change that day's catch. Two old ones: a full disk could put a cut-short save in place of the last good one, and the first question after loading didn't stop the clock. All three are fixed, and a season's save and a great city with its say, bread, stalls and soldiers settled are now tested to play on as the unsaved ones do. Left as it is: in a save from before today, a town sworn to keep its woods is forgiven what it had already felled, because the old count can't be converted.
- **2026-12-27, whose market it is (line 6, line 4): built, and no way is free.** A town of a thousand is now asked who may sell in it (`TownStalls`, `docs/LAWS.md`); between the first quarters and a city of ten thousand nothing new was asked before. `city_growth.gd --stalls=`, three deals each on river land, thousands of people at year 40: its own people only 103, all comers 128, for a tenth 100, one great fair 107. Three deals can't tell the last three apart. What differs is who is pleased, fever, and what is in the chest.
- **2026-12-27, careful against careless again, on 24 unused worlds (line 3): not met.** Worlds 161 to 184 at 470fd9f: 288 people against 275 in the middle world, 5% ahead where the mark is 25%. No world died. The cause is in the game: stores filled whoever led, and a lost war cost next to nothing. `docs/M1_BALANCE.md`, sections 11 and 12.
- **2026-12-27, the second blind play (line 2): reached year 2, two of two.** A fresh agent, at de832cc, with 12 families, 38 people and no deaths after about 130 commands. It knew its job from the start. Its complaints were buttons that slid sideways, a tilling tool that seemed to do nothing, marks on the map nobody explained and figures that disagreed. Its larger one: the town did fine whatever it did.
- **2026-12-27, the first blind play (line 2): reached year 2, one of one.** A fresh agent, at 9a69b31, with 9 families, 30 people and no deaths after about 100 commands. It found the game readable but often couldn't tell what a press had done, swore an aim by accident, and read two dates that were wrong. Those are fixed in de832cc. The mark is four of five.
- **2026-12-27, the regional map's level lines (line 10): gone.** The noise that paints the ground rounded each row of its grid differently on either side. The same pictures before and after differ almost only along single rows, where the lines were.
- **2026-12-27, low trust in a conqueror's coin (line 6): the scripted player's doing.** All 175 town-years with trust under 0.4 had light coin about. War alone takes a tenth. The scripted conqueror struck light coin from its first day and never stopped; it now reads the mint's card.
- **2026-12-27, a day of a grown realm (line 9): half the work.** World 201 at year 18, under the profiler: 2,206 ms a day before, 1,158 after (08f3b07). Not timed again in the Windows build yet.
- **2026-12-27, careful against careless on unused worlds (line 3): not met.** Worlds 85 to 96, trade road, eight years, at dacd71f: 346 people against 304 in the middle world, where the mark was a quarter more. Left alone, 102. No world died. `docs/M1_BALANCE.md`, section 11.
- **2026-12-27, cards a season (line 5): met in small realms.** The same runs: 3 cards in the middle season for every kind of play, and no season without one. Larger realms and cities not measured yet.
- **2026-12-27, cities in real play (line 6): they had stopped growing, now they grow.** World 201, culture road. Before, the capital's first quarter held 22 people five years after it opened: its families couldn't buy from the old town or be paid in food, and newcomers were drawn by the quarter's own size. With both fixed (d41a622) the same realm, played on from its year 15, has 2,862 people in 14 towns at year 20, and quarters in 13 of them. Earlier city measures began with 40 families in a quarter and hid it.
- **2026-12-27, led, careless and alone on unused worlds (line 3): not met.** Worlds 73 to 84, eight years, at 0e71e3f. The careful player's town lives in 12 of 12 and is bigger than the one left alone in 8 of 12 (136 people against 107 in the middle world). The careless player's is as big as the careful one's (140). `docs/M1_BALANCE.md`, section 9.
- **2026-12-26, the build at ten times speed (line 9): not met yet.** The Windows build at 866811f, a town of 7 families in its first year: the middle frame takes 16.7 ms (2.6 s before), 23 of 1,126 take over 50 ms and the worst 149 ms. Loading takes 4.7 s. A day takes 4.6 ms in the middle and 103 ms at worst, so the hitches are single heavy days; M3 spreads them across frames.
- **2026-12-26, the full gate for M0 (line 1).** 144 of 144 tests at e1184e3, with the whole world on in every new town and the market branch merged.
- **2026-12-26, a grown town at every speed (line 9): closer.** `tests/benchmarks/smooth_bench.gd`, a window on this PC with a town of 56 families. At 1x: 60 frames a second, no frame over 50 ms (before, every day held one for up to 460 ms). At 10x: the middle frame takes 26 ms, 75 of 1,405 are over 50 ms and the worst 125 ms, and the clock lives 195 of 200 days. The day, the panel and the map are now done in steps over the frames. Not met yet at 10x, and not yet measured in the exported build or at city size.
- **2026-12-26, a city of a million in the town's own view (line 9).** `tests/spike/city_in_town_view.gd`: 375,000 buildings grown in 8.4 s. The middle frame takes 2.7 to 3.4 ms looking at the town, a district or the whole city, and 26 ms at street zoom (the town alone, 11 ms). It opens in 18.6 s and uses 1,480 MB of video memory. The town's drawing can carry cities; street zoom and opening are work for M4.
- **2026-12-26, the first Windows build (line 11).** 102 MB. Its own check (`--self-check`) founded a town, played 360 days unled, saved, loaded in 4.9 s and played on identically. The world was made in 3.4 s. At ten times speed a frame took about 2.6 s, because the side panel worked out what needs attention over and over; fixed the same day in the project, not yet measured in a build.
- **2026-12-26, the first scripted campaign (line 6).** `tests/sim/campaign.gd`, world 1, trade road, two years: 9 families, 28 people, no hunger. The speed fix changed no outcome in a rerun.
- **2026-12-26, grouping, the count (line 7).** `tests/sim/group_snap.gd` on four saved towns at years 6 and 8. Matched by trade, circumstances and the two strongest beliefs, 54 families make 52 records, 42 make 42, 35 make 35 and 32 make 30. By circumstances alone, 5 to 13; by trade alone, 8 to 10. So beliefs can't be part of what a group is matched on.
- **2026-12-26, grouping, in play (line 7): encouraging, not proof.** The same script, 16 matched pairs on those towns, a year on: a town whose alike families were made identical, against the same town with only its luck dealt again. Grouped towns ended 3.7 people from the original on average, luck 11.1; hungry family-days 135 against 504; homes, births, trades, food and tools all closer than luck too. But by trade and circumstances only 10 to 15% of the families in towns this small have a double, so little was tested; and the differences lean one way (every measure of people and families is lower or level when grouped), which chance alone wouldn't do. M3 goes ahead, and repeats this at 300 families or more, where most would be grouped, with the lean as its first question.
- **2026-12-26, what limits a city, with fire and fever, laws and great works (line 6), the quarters alone.** `tests/sim/city_growth.gd`, one deal each. With a river and neither laws nor works: 111,000 at year 60, 136,000 at year 100. With the laws people most want: 314,000 at year 60, 241,000 at year 100. With works too: 759,000 at year 50, 543,000 at year 100. Without a river, with both: 97,000 at most. So a city of 500,000 needs a river, laws and works, and takes about 50 years. One deal is not proof; line 6 is judged in full campaigns.
- **2026-12-26, how large a city can grow (line 6), the quarters alone.** `tests/sim/city_growth.gd`, one deal each, from 40 families, tuned to towns lived out in full. With a river: about 6,000 people at year 20, 171,000 at year 40, 938,000 at year 60, and 1.56 million from year 80 in 31 quarters. Without water: 118,000 at year 40, then famine, and 58,000 to 115,000 after. Faster than I want; fever and crowding (M4) aren't in it, nor are raids, fire or the core. The worst day cost 72 ms on a busy machine.
- **2026-12-26, a quarter against the same town lived in full (line 7): close, not met.** `tests/sim/quarter_snap.gd`, four saved towns three years on, 3 deals lived and 20 folded. People: 235 lived and 187 folded; 305 and 305; 112 and 132; 238 and 191. Folded towns spread wider (105 to 216 on the first) and go hungry less where the lived one starves (12% against 36%). The numbers were tuned on these four towns, so the line needs others.
