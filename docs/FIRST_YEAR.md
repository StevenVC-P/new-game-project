# The first year

Why founding towns starved, and what was changed (2026-12-24; balance was the owner's to give: "its your decision if you want to focus on balance next").

## What was wrong

Six founding families eat about 270 food a month and bring 300. A family working by hand makes a third of what a proper workplace makes, too little to feed itself, so a town lives if three or four proper farms or fisher's huts stand by its second month. One that manages it has 700 to 1,200 food by autumn; one that misses it by weeks starves. Tracing each family month by month (`--open1-trace=`, "families" and "sites") showed what got in the way:

1. **The store refused the farms.** Families wanted them, but the standing reserve (10 wood, some tools) turned them down for 4 wood and 1 tool.
2. **The timber went to houses and brickworks first.** Four houses took 24 of the 45 wood in the first month; a hut costs nothing.
3. **Nobody saw the tools running out.** Fourteen tools last about five months. Families turned to toolmaking when the store was empty, and then the workshop had no wood: a brickworks had burned the community's.
4. **On cold land the hearths burn the farms' timber**, 75 to 120 wood in the first month.

## What changed

- **Essentials first** (`EssentialsFirst`, a sprint default; `no_essentials_first` turns it off). The food, wood and tool work a town lacks passes the standing reserve and has its materials kept back from everything else; families see the tools running out 240 days ahead; other workshops leave the toolmakers 30 days of wood while tools run down. What the player holds back still holds. Nothing is given to anyone.
- **What the wagons carry** (`FoundingLoad`, the founding window). One load on top of today's stores: some of each, grain, timber or tools (`EconomyBalance.FOUNDING_LOADS`). A town founded without the window (tests, pinned towns) carries nothing more.

## Results

People, towns alive (of 20), median hungry days in year one.

**The loads**, prepared founders, essentials first on, starts 0–3 on all five kinds of land, 2 years. These are the towns the loads were chosen on.

| Load | People | Alive | Hungry days | Families left |
|---|---|---|---|---|
| none | 594 | 18 | 44 | 26 |
| grain | 677 | 19 | 0 | 23 |
| timber | 665 | 19 | 32 | 14 |
| tools | 622 | 20 | 28 | 25 |
| some of each | 673 | 20 | 1 | 17 |

**Essentials first alone** (starts 4–7, not used in building it, 6 years): within noise. Unprepared 508 to 555 people (8 towns better, 3 worse, p 0.23), prepared 484 to 651 (6 and 4, p 0.75). It looked much better on the eight towns it was built on, which is why the measure used others.

**Both together against the game before** (starts 8–11, 20 towns never used in building it, 6 years, one run each, load "some of each"; better/worse counts towns, sign test):

| | Unprepared: before | after | Prepared: before | after |
|---|---|---|---|---|
| Hungry days, year 1 (median) | 81 | 66 (14 better, 3 worse, p 0.01) | 24 | 0 (13 better, 2 worse, p 0.01) |
| People, year 1 | 378 | 421 (9 and 4, p 0.27) | 398 | 462 (9 and 1, p 0.02) |
| Alive, year 1 | 16 | 18 | 16 | 18 |
| People, year 6 | 903 | 1,141 (10 and 6, p 0.45) | 1,441 | 1,345 (7 and 8, p 1.0) |
| Alive, year 6 | 15 | 15 | 15 | 16 |

- **The first year is better, clearly.** Preparing the founders still matters: 0 hungry days against 66 (p 0.04).
- **Nothing is shown after it.** By year 6 the differences are noise in both directions. On marginal land most towns now live through year one and are still gone by year 6; one fertile site starves in its first year whatever is chosen.

## Still open

- Years 3 to 8: marginal towns fade out and some grown towns collapse (the tools wall, `docs/TOOLS_LINE_BRIEF.md`).
- Fertile valley, start 11: every founding there starves in its first year. Not traced.
- The whole world (`WholeWorld`) has not been rerun with these changes.
- Measured with stand-in players only; nobody has played it.

## The first morning's choice (2026-12-30)

The guide was about to open with "Ask families to grow food". Measured first, that button did nothing in five towns of six, because families already go for food by themselves. So each thing a player can do that morning was tried: six worlds (290568, 11, 57, 23, 91, 140), the same founders in each, wagons with some of each, nothing else done for a year (`tests/sim/opening_load.gd`, `first=`).

| First morning | Hungry days, six towns together | People at day 360 | Becomes a hamlet, day |
|---|---|---|---|
| nothing | 394 | 139 | 54 to 87 |
| ask families for food | 345 | 142 | 54 to 87 |
| **food comes first** | **221** (4 towns better, 1 worse, 1 the same) | 171 | 42 to 78 |
| **homes come first** | 435 | 162 | **27 to 38**, sooner in all six |
| cooperation first | 380 | 151 | 40 to 79 |
| families give everything | 386 | 146 | 54 to 82 |
| families give a fifth | 427 | 152 | 47 to 87 |
| three families prepared as farmers | 308 | 133 | 33 to 84 |
| wagons of grain instead | 305 | 146 | 37 to 63 |

So the founder's first word asks what comes first, food or homes: the only choice of the day with a clear effect and a clear cost. Six towns with one set of founders each are enough to choose a question by, not to balance on. **Open:** whether asking for work should do more in a camp than it does.
