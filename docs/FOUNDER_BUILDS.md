# The founder builds

Owner, 2026-12-31: "I think we actually might need to go back to traditional building as a core mechanic? We can let the families work from them, maybe there's an economic model here we could emulate?" and, to the proposal below, "lets try this, build, test with the various agent game play and see if we get different results, how active a player gets to be, and/or needs to be".

**The main way to start** (owner, 2027-01-01), in place of "You plan it" (stakes, `BUILD_THE_TOWN.md`). "The families plan it" stays as the hands-off choice. On `feature/know-the-families`, not in `develop` until the owner has played it. Built and measured as a trial 2026-12-31: four of five marks met, the terms missed (Results, below). Its two weak spots, that where you build hardly matters and that building too much costs nothing, are taken up in `FAMILIES_IN_PLAY.md`.

## In one line

You build the town's workplaces and houses from its store, families choose which to take on, and what they owe you for it pays for the next.

## The model

The *locator* of the medieval settling of eastern Europe: hired by a lord to lay out a town, bring settlers and give them terms, commonly some years free of dues and then a share. (From general knowledge, not yet sourced by the `historian`.)

## Rules (`FounderBuilds`)

1. **Build.** Pick a kind on the strip under the map, click the ground. A proper workplace goes up, paid from the community's store (4 to 10 wood, most a tool), built by families with free hands. It yields three times what a family scratches together by hand, and it is the town's.
2. **Nobody is assigned.** A family without work, or working by hand, takes a place if it wants that work on your terms. A place nobody wants stands empty, and that is your mistake to mend.
3. **Terms,** one setting for what is taken up from now on, the three on offer shown side by side. A family keeps the terms it came on for as long as it works there.
   - *First year free:* keeps all its food for a year, then the town's part. Wood and tools owe the town's part from the start, or there would be nothing to build with.
   - *The town's part:* 15 in 100 more than the compact asks. The usual.
   - *A heavy part:* 30 in 100 more. No longer offered (Results); the rule stays in the code for the stand-in and for games already on it.
   - *Theirs to buy:* the town's part until the family has the food to buy it. Then it is theirs.
4. **A family with no place to suit it asks you to build one.** *Build it*, *Let them make do* (their own hand work, their own ground, no part owed) or a place elsewhere. Unanswered, a family that must eat starts on its own in 12 days; for other work or a home it waits 30 (15 if it holds with governing itself), and lends a hand on your sites meanwhile.
5. **Families improve their own places from their own goods only.** The store is yours to build from.
6. **Houses.** A house you build goes to a family that would live there, or stands empty and draws newcomers, who come only where one does. A family without a home still asks where to build its own.
7. **Settlers come for a house and a workplace standing ready.** Each such pair, up to three, sets about three families a year on the road, in a town with a middling name; free years draw more, a heavy part fewer. A house alone only lets a newcomer in.
8. **What you order comes first.** Workshops leave it the wood and tools it waits for.
9. **Left alone, the town helps itself.** When nothing has been built for 40 days and nothing you ordered is waiting, families draw on the store for places of their own, as where they plan the town.
10. **Hands.** Families without work build first. Once everyone has work no one is free, and a site stands still and says so. *Pay for hands* then buys the spare hours of those at work, for 1 food a day each from the store; it comes only from the town's own food, never what families have laid by, and stops while everyone together has under 10 days of it.
11. Roads from the same strip.
12. **Nothing is ordered where no one can carry timber** from the store, such as across a river.

At Market Town single buildings are no longer placed one by one, as with stakes.

## What the smoke runs changed

On 12 used worlds (373 to 384), before rules 7 and 8, one year: a town nobody built for fell from about 34 people to 12, because a family living by hand never has the 4 wood and the tool a proper field costs. And a builder who planned ahead ended with hardly more than one who only answered families' asks (36 people against 34), because newcomers came at the same slow rate whatever stood ready.

Playing it by pictures then showed what no stand-in could: asks lapsed after 3 to 6 days, a few seconds of play, and on day 12 the families had built four of the town's nine places themselves. They now wait 12 to 30 days. And two toolmakers used every stick of wood while an ordered field waited ten weeks for four, with nothing said: what the player orders now comes before the workshops, and the strip says what waits.

Two blind players then played a first year each (one a keen builder, one doing as little as possible), before rule 10. Both named the same thing as the worst: houses unbuilt for months because every family had work, a red dot the only sign, and no way to help it. One lost a house to a single click on it, so calling one off now takes two. With paid hands the smoke runs overshot: a bold builder's town went from 22 people to 118 in two years, against 50 where the families plan. The pull on settlers was halved.

## Marks, written before any run

24 worlds not used before (464 to 487; first set at 431 to 454, but a run there was stopped, its results unread, when the blind plays changed the rules), year one, the same six founding families. The same town run by the families (as today), and built by a stand-in who acts weekly, monthly, once a season, only answers families' asks, or does nothing. Added after the smoke runs and before the fresh worlds: a *bold* builder, who also keeps up to three houses and fields standing ready for settlers, and the terms are compared among bold builders.

- **Building matters:** the weekly builder's towns end the year at least 15% larger than the silent builder's, or hold at least 15% more proper workplaces and no fewer people.
- **It isn't a trap:** the weekly builder's hungry days in 100 are no more than 15% above the families' own towns, and no more towns die.
- **You are needed, not chained:** the silent builder does worse than the weekly one on people or hunger, yet no more than 2 of 24 silent towns die. The monthly builder gets at least half of what the weekly one gains over silence.
- **Building ahead pays** (added with the bold builder): its towns end the year at least 10% larger than those of the one who only answers asks, with hungry days no more than 15% above the families' own towns.
- **Terms matter:** first year free, the usual part and a heavy part leave measurably different stores or families' larders, and none is best at everything.

The runs go on to a second year, which is reported but not judged.

Blind players then found a town each and play the first year by pictures alone. Asked of each: how often you acted, whether you were waiting with nothing to do, whether you were overwhelmed, and whether you felt needed.

## Results (2026-12-31)

24 fresh worlds, 464 to 487, judged at commit 22675d0, then all played again at 3ab40dc, after the save check's fixes. Every mark came out the same way both times; the tables are the second run, the code as it stands. A town starts with six families, about 20 people. Averages at the end of year one, with people at the end of year two beside them. "Acts" are things placed or answered in the year; "hungry" is hungry days in 100. No town died in any arm.

| Who builds | Acts | People | Hungry | Proper workplaces | Food in store | People, year two |
|---|---|---|---|---|---|---|
| The families plan it (as today) | 0 | 35.5 | 1.9 | 9.0 | 806 | 49.7 |
| Player builds, does nothing | 0 | 32.7 | 4.8 | 8.2 | 722 | 48.3 |
| Acts once a season | 10 | 38.4 | 0.8 | 10.2 | 1102 | 61.8 |
| Only answers families' asks | 24 | 40.5 | 1.0 | 11.1 | 1091 | 59.6 |
| Acts monthly | 22 | 43.2 | 0.9 | 11.7 | 1274 | 69.5 |
| Acts weekly | 30 | 49.7 | 0.5 | 13.9 | 1472 | 79.3 |
| Builds ahead for settlers (bold) | 38 | 57.8 | 0.5 | 16.1 | 1956 | 105.0 |

The bold builder on each of the terms:

| Terms | People | Food in store | Trust | People, year two |
|---|---|---|---|---|
| The town's part | 57.8 | 1956 | 1.63 | 105.0 |
| First year free | 54.2 | 361 | 1.76 | 112.8 |
| Theirs to buy | 56.2 | 1906 | 1.67 | 101.9 |
| A heavy part | 53.9 | 2021 | 1.45 | 89.6 |

**Against the marks (year one):**

- **Building matters: met.** Weekly against silent: 52% more people, in 24 worlds of 24.
- **Building ahead pays: met.** Bold against answers only: 43% more people, 24 of 24, and less hunger.
- **It isn't a trap: met.** Fewer hungry days than the families' own towns; none died.
- **You are needed, not chained: met.** Silent towns are smaller and hungrier than weekly ones, none dies, and the monthly builder gets 62% of what the weekly one gains over silence.
- **Terms matter: missed.** First year free is a real choice: a fifth of the food in store and perhaps slightly fewer people at first (3.6 fewer, give or take 3.6), then more of them in year two (20 worlds of 24; 8 more, give or take 9). But the heavy part left no more in the store than the usual one (64 more food, give or take 202; in year two less), with 4 fewer people and lower trust. It was worse at everything, so it is no longer offered. *Theirs to buy* made no difference to size, food or trust; families bought about one place in the first year and between five and six by the second. It stays, for what it says about the town, but it isn't yet a choice about the town's fortunes.

**What these don't show, or show against it:**

- **It is easy.** In the second year hardly any town goes hungry, and a bold builder's nearly doubles its people with a large store of food untouched. Nothing punishes building too much: an empty house or workplace costs only its timber. That is at odds with "hardship stays meaningful" and has to be answered before this is the default.
- The stand-ins never put a building in a bad place, change their mind or misread a card. They say what acting is worth, not whether it is fun.
- All ran on one kind of start (six families, the culture road).
- The second run is on worlds already seen, so it confirms the fixes changed little; it isn't fresh evidence.

## Blind plays (2026-12-31)

Four players who saw only pictures, a first year each (the third stopped in its seventh month). The first two played before a town could pay for hands.

| Player | People | What it said |
|---|---|---|
| Keen builder | 30 | Needed in spring, and at bandits and frost; between them only approving cards. Worst: homes unbuilt for months and nothing to do about it. Would play on |
| Does as little as possible | 23 | Food near nothing much of the year, no newcomers. Worst: sites still all year with nothing said. Maybe one year more |
| Cares for the families | 33 | A stalled site and *Pay for hands*: "very good". Pay ran on unnoticed. Wanted to build for one family in particular. Would play on |
| Ambitious builder | 31 | Little to build from summer on; where things stand "nearly irrelevant". Worst: a field across the river no one could reach. Would play one more year, for the people |

All four ended well short of the weekly stand-in's 50 people. Why isn't known: a house and a workplace kept ready for settlers is what makes the stand-ins' towns grow, and the game may not say so plainly enough.

**Mended after them:** paying for hands; a second click to call a building off; a kind picked twice stays in hand; a click that can't build says why; unreachable ground refused; what the pay has cost, that it goes on until stopped, and how many days of food are left; the terms side by side.

**Still open:** food, wood and tool numbers that differ from page to page; the soil lens is green where nothing can be built; the opening evening offers to "send someone" and then can't.

## The save check (2026-12-31)

An independent read found one fault that made a loaded game differ: a woodcutter's site being weighed was judged by the trees of the site weighed before it (`TownWoodland.nearest_trees`). Also fixed: a family moving to a place still being built lost it at the month's turn; hired hands could be paid out of other families' food, and now only the town's own pays; a departed family's terms could pass to whoever got its number; a town just handed over counted as left alone; and one click could sometimes still call a site off. Meant as it is: a town its families plan, taken into the player's hands, is now built and no longer staked, in old saves too.

## What it says about the design

- **How active a player can be:** some 40 acts in the first year. The blind players found most of theirs came in spring.
- **How active a player needs to be:** not at all to survive. Ten acts a year already bring hungry days from about 5 in 100 to under 1, and each step up from there makes a larger town.
- **The gap: where you build hardly matters,** and after the first spring there is little to weigh. The next step would be layout (what stands beside what, how far people walk, what the ground is worth) together with a cost for overbuilding. Not authorized.
