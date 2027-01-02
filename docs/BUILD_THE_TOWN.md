# Build the town: the founding years

**Owner, 2026-12-30:** "I want the opening to slow a bit, and give the player an opportunity to build the town unless they specifically want to be hands off. This should impact long term culture."

And later the same evening, of playing it (spelling tidied): "It felt weird not being able to place the buildings or deciding where homes went. I'm not sure if it was wrong or right for the game, but it was a bit strange. Which is why I think the player needs to make that choice when initially settling the town. It just needs to have impact on culture, preference towards central planning or independent planning. Either way, different kinds of feuds or conflicts arise the player has to make choices about."

This changes the rule of 2026-12-12 that the player never places a building, for the founding years. The words above are the owner's. Everything below is the design Claude made from them, acting as product owner for the night of 30 December at the owner's request, and is open to veto. **Reworked that night before any code, and corrected here to what was built.** The night's orders: `docs/sprint/briefs/BUILD1_overnight.md`.

## In one line

At the founding you decide who plans the town, you or its families. Each way raises a different people, and brings its own quarrels to your door.

## The choice at the founding

The founding window's last page asks **Who plans this town?** with two cards side by side, equal in size, neither chosen for the player. The town can't be founded until one is. Only a player's own first town asks; daughter towns are the families' to plan, as before.

| | **You plan it** | **The families plan it** |
|---|---|---|
| What you do | Mark where homes and work go. Families build there | Families choose their own ground. You open land and settle what comes of it |
| What people come to expect | A town is planned, and someone answers for the plan | A family's ground is its own business |
| The trouble it brings | Who got the poor ground, and who builds without leave | Two families on one spot, and no one who gives ground for the well |

Each card says all three in a line apiece, the trouble included. Nothing says which is better or which suits a beginner.

**It can be handed over once,** from Planning, as a public act. Those who held with the old way trust the player less, and those who wanted the new one more.

## Why

- A day at 1x is two seconds. With nothing done, six measured camps became hamlets between day 54 and 87, and as early as day 27 when homes came first (`docs/FIRST_YEAR.md`). At 1x the whole founding is over in one to three minutes, and the player has placed nothing in it.
- The builder of 16 November put the player in place of the families. This doesn't: a family still chooses its work, does the building, and owns what it built.

## If you plan it: one verb, the stake

1. **A stake is a mark on the ground for a home or a kind of work.** Pick one from the short **Build** strip under the map, click the ground, and an outline stands there. It costs nothing until a family builds on it, and it can be pulled up. **Before you click, the strip says what the ground is worth:** which families would live there gladly and what the others have against it ("Nesta Harrow: far from water; Emrys Hale: too close to the town's heart"), or how good the land is for the work and whether it is far from the stores.
2. **A family takes a stake; nobody is assigned.** A family that needs a home takes the home stake it likes best. A family that would take up that work anyway, or nearly, builds on the work stake. The stake says who means to take it, or in plain words why no one will.
3. **A family ready to build, with no stake to suit it, asks where.** The spot it would choose glows on the map with its reason. One click says *Here is fine*; a stake anywhere else is the other answer. Said nothing to for **6 days, counted from the day it was ready** (4 for a family that holds with governing itself, and 2 for a field, a net or a fold, which can't wait and are held against no one), it builds where it wanted. Several can be waiting; the strip speaks for one at a time. This is never a card, and never pauses the game.
4. **Poor ground is felt.** A family weighs the stake it took against the spot it would have chosen. If yours is much worse it says so and remembers. If it was as good, nobody minds. A family whose spot you gave to another minds that too, so agreeing to everything isn't free of trouble.
5. **What is held in common** (storehouse, well, watch post, hall) is staked the same way, once commissions are open. One commissioned from a card asks where, in the same words as a family, and goes to the lit spot after 6 days. Until the first blind play these were sited behind the planner's back.
6. **Work a family has asked about counts as taken** for the next family that chooses. Without this, every family of a new camp answered the same want on the first morning, and planned towns starved (found by the measure, below).
7. **Homes begin no faster than where families plan:** two a week, whoever chose the ground. A family that changes its work later uses a stake if one suits, but doesn't stop to ask.

## If the families plan it

Families choose their ground as they do today, on today's clock, with no stakes and no asking. What is new is that their choices get in each other's way and are brought to the player, and that people grow used to it.

## Slower

- Where the player plans, a day at 1x lasts **5 seconds** while it is a founding camp, **3 seconds** until the first winter is over, then 2 seconds as before. This sets aside the owner's two-second day of 2026-10-20 for the opening only. Other speeds keep their multiples.
- When the first family asks where to build, the clock drops to 1x, once. It never pauses by itself.
- **Food, work and building times don't change.** The opening is slower for the player, not poorer for the families.

## How it becomes culture: one number, the town's way

**The town's way** runs from *independent* to *planned*. The founding choice sets it part of the way toward one end. What is done then moves it:

| Moves it toward planned | Moves it toward independent |
|---|---|
| A family builds on ground the player staked | A family builds where it chose |
| A quarrel settled by the town's word | A quarrel left to the families, or settled for the one who acted alone |

A spot the player agreed to moves it neither way: it was the family's choice and the town's word both. One site moves it little (0.015 of a scale from −1 to 1) and a quarrel settled more (0.1), so what is decided weighs more than how much is built.

- **It teaches from the first day through `LivedBy`,** like a law: slowly, only as well as the town lives, and no stronger than one law. *Planned* teaches deferential, lawful and communal labour, against self-governing and free-spirited. *Independent* teaches self-governing, self-reliant and free-spirited, against deferential. These are beliefs families already have.
- **The founding's shape teaches too,** read once, when the camp becomes a village: *homes round a heart* (close-knit, town-loving) or *each home by its own work* (private holdings, open country). Couples who set up home later look for ground the way the founding did.
- **It lasts** after the founders are dead, and it's told: a sentence each in the founding's story and in *How the town lives*. No way is scored or called better.

## The quarrels each way brings

They come from what really happened on the map, never from dice alone. The card names the ground and both families, and the ground is marked red on the map, the neighbour's outlined beside it. The first comes no sooner than day 10. One is open at a time, with 60 days' rest between, at most two a year. Each answer says its price, and silence for 10 days counts as an answer. A payment the store can't meet is a debt, collected as food comes in.

**Where you plan**

| Quarrel | Arises when | The answers |
|---|---|---|
| **The poorer ground** | A family took a stake clearly worse than it would have chosen, while a neighbour got what it wanted | *Make it good* from the common store. *Let it start again* where it likes, the work so far lost; once its walls stand, *promise it the next choice* instead. *The plan stands*: it resents you, and its neighbour |
| **Built without leave** | A family that believes in governing itself won't take the ground it is offered, or tires of waiting, and builds where it likes | *Let it stand*: others stop waiting too, and those who kept to the plan mind. *Have it taken down*: half its materials are lost, and it won't forget. *Let it stay, and pay the store.* It is raised only while the walls are going up, because a finished house can't come down |

**Where the families plan**

| Quarrel | Arises when | The answers |
|---|---|---|
| **One spot, two families** | Both want the same ground (`GroundQuarrels.contest_home`). Two who would part as friends still settle it unseen: the card comes only when it could go wrong | *First come.* *Greater need.* *Leave it to them*, which may end well between friends and in a feud between others |
| **No one gives ground** | The town has asked for a well or storehouse, and the good spot lies hard by someone's home or field | *Take the best spot* and pay for it, or take it unpaid and be trusted less. *Ask for a giver*: slower and a worse spot, and the giver is honoured. *Do without for now* |

**Answers add up** through the town's way. A quarrel left badly settled is a cause between those two families from then on, so it can come back a generation later through `GreatQuarrels` as a feud over that piece of ground.

## At Village: who says where we build now?

The founding choice comes back once, when the town is a village. One family that holds with the town's way and one that doesn't each say why. *You do*: stakes go on, or begin. *Each family for itself*: families choose, by their own beliefs and the founding's shape. Left unanswered for 30 days the town goes on as it was, and the card says so. At Market Town, placing single homes ends for everyone, as today.

## What was cut in the rework, and why

| Cut or merged | Why (the question it failed) |
|---|---|
| Asking where, as a system of its own, became part of the stake | Two ways to say "build here" is one rule too many (Depth vs. Complexity) |
| *The plan was wrong* merged into *The poorer ground* | Both say "the ground you gave us is bad"; the player would answer them alike |
| *Across the way* | Its cause, a longer walk round, can't be seen on the map, so the player couldn't have foreseen it (Strategic Uncertainty) |
| "Who really chose", a second hidden record, became the town's way | One number that everything moves can be shown and understood; two can't |
| Planned people blaming the player more | A hidden rule that gives no decision |
| Matters held back until every family has a home | The simpler start (`GrowingMenus`) already holds most of them back. Back in if playing shows the need |
| The third answer at Village, *the town's custom* | It differed from "each for itself" only in a number |
| Changing the way any time after two years | Once is enough to escape a mistake; more makes the choice cheap (Choice and Conflict) |

## The six design questions

1. **What it deepens, what goes.** It gives `LivedBy`, home sites and commissions more to do. For these towns it replaces the guide's "See what can be opened" step, the named areas for the first commons, and preferred residential land.
2. **What the player gives up.** A town in the shape they want and people who follow, against families who act for themselves. A close town suits people who share and is harder on farmers who walk to their fields.
3. **When it's met.** In the founding window, as its one weighty choice. Where the player plans, the first stake is the thing to do once "food or homes first?" is answered.
4. **What can't be known.** What the children will make of it. Which quarrels come depends on the land and the families. The cost of each answer is always said beforehand.
5. **What it says is good.** Nothing, and that is meant. If a measure shows one way growing much larger than the other, that is a fault to report.
6. **What the owner looks for in play.** Found one town each way. *Did planning it yourself take the strangeness away? Did the two towns bring you different troubles?* If the owner hands the planning over before the first winter, stakes are cut back to homes and common works. If the quarrels feel alike, they are cut to the best one on each side.

## What the owner's first play changed (2027-01-01)

Three months of a town they planned themselves. The paths "were cool", but "im not sure I understand the pathing all the time, and they looked a bit stilted"; the area for homes "felt placed arbitrary"; and "I didn't really understand what I needed, how much, or if I had the resources to build it". Their save, on day 90, held six stakes nobody was free to take, and nothing on screen said so.

- **The strip shows what the town lacks** (`BuildAdvice`), by signs before words: the owner, on hearing that the first version explained itself in three lines, said "less is more, we should look where we can reduce text and use other means for highlighing important information". Under each button a bar shows how far that need is met, red while it is lacking; a red number says how many more would meet it; and only the one most needed is outlined. With a kind in hand, its cost stands beside what the store has free, with how many families have no work. The reasons come when the pointer rests on a button. The figures are the side panel's own.
- **No block of land for homes** (`WhoPlans.found`, `HomeSites.is_open_ground`). Every new town was given one, for families who plan for themselves. Where the player plans, it only limited, unseen, where families could *ask* to build. Now they look over open ground within 10 tiles of the stockpile. Land the player marks still counts, and a town handed to its families is given a block then. New games only: an older save keeps its block, and *Clear* on the Planning page takes it up.
- **Worn paths are curves** (`TownFootWays`, `docs/TOWN_MAP.md`), and pointing at one names the family that walks it most and lights its ways on the map (`WhoWalks`).
- **The side panel stops repeating itself** in the first year: food, homes and winter wood are gauges whose words open on a click, a hamlet's road to a village is one bar, and what stood in two or three places stands in one.

**Smoke, not a matched measure** (one year, change against the commit before it, worlds 578–595). Where the player answers what families ask (6 worlds): 33.7 people against 32.0, hungry home-days 0.39% against 1.04%. Where the player stays silent (18 worlds): 34.5 people against 35.7, hungry home-days 0.31% against 0.09%; the difference is one world, 583, and the twelve worlds run to check it came out even (0.14% and 0.13%). No town fell. The stand-in can't read the strip or the paths, so whether they help is for play to tell.

## Rules it must keep

- A bare `City.new()` has none of it, and older saves and pinned towns play as before.
- The founding choice, stakes, who chose each site, the asking, the quarrels and the clock's stage are saved. Decisions use seeded noise.
- Scripted players and older measures found towns where the families plan, with the new quarrels off, unless told otherwise. So old numbers still compare.
- Hardship stays. No free goods, and no safety for stakes in a bad place, only a warning.

## The marks, written before the first run

From the night's orders, with how each is read. They aren't moved afterwards.

| Question | Arms | Mark |
|---|---|---|
| Does silence cost too much? | `silence_counts` on and off; a silent player, one who answers "Not now", a sensible one | On, the silent player's towns hold no more trust than the honest one's. The sensible one's people are within 10% on and off. No more than 1 town in 12 is lost to it |
| Can the opening hurt? | Families plan; the player plans sensibly; the player plans and never answers | Hungry family-days in year one no more than 10% above where families plan, and no more towns dead |
| Do the two ways bring different trouble? | The same towns, each way, to year 6 | Most towns meet at least one quarrel of their own way; none meets more than three in a year; the ten world views don't all take the same answer to any one quarrel |
| Does the founding reach the culture? | The same founders and land: planned close, planned each by its work, planned by the families; to year 8 | Homes that think a town should be planned are clearly more common where it was planned (at least 10 in 100 more), and the commonest beliefs differ between arms by more than the same town does with its luck dealt again |

## What the measure said (night of 30 December)

Scripted players, no person among them. Worlds 211 to 213 were used for tuning; none of those below were. Everything passed, so everything is on.

| Question | Towns | Result |
|---|---|---|
| Does silence cost too much? | 36 an arm, 4 years | **Passes.** Silent towns held 0.24 trust, honest ones 0.33; people 2,948 and 2,985. None was lost to silence. On 12 other towns the switch changed nothing at all for a sensible or an honest player. |
| Can the opening hurt? | 48 an arm, year one | **Passes.** Hungry days in 100: families plan 3.6, a sensible planner 2.5, one who never answers 2.3. No town died. |
| Do the two ways bring different trouble? | 6 an arm, 6 years | **Passes.** Families' towns 6 of 6 met a quarrel of their own way, planned close 6 of 6, planned by work 5 of 6; never more than two a year. The ten world views split on every quarrel. |
| Does the founding reach the culture? | 6 an arm, 8 years | **Passes on how people think a town should be made, weakly on the rest.** See below. |

**The first two were missed at first.** On 12 towns the silent ones held slightly more trust than the honest (0.50 to 0.39), and on 24 the silent planner's year one was 15% hungrier. Before that, two real faults in planned towns had been mended: every family chose the same trade, and food work waited too long for a word. The two deciding tests above were written into the night's orders before they ran, on fresh worlds, with the marks unchanged.

**Culture.** Homes in 100 that hold it at year 8, a mean of six towns. "Luck" is the families' towns with their luck dealt again.

| | Families plan | Luck | Planned close | Planned by work |
|---|---|---|---|---|
| Think a town should be planned | 10 | 12 | 39 | 23 |
| Self-governing | 72 | 59 | 25 | 35 |
| Deferential | 1 | 5 | 26 | 6 |
| Lawful | 13 | 13 | 26 | 29 |
| Self-reliant | 18 | 32 | 9 | 21 |
| Communal labour | 83 | 81 | 83 | 81 |

Taken over all beliefs, families' towns and towns planned close differ by 11.1 where luck alone makes 9.2, and more than luck in each of the six. But which eight beliefs are commonest changes no more than luck changes it. So the founding decides how people stand toward being led, and little else yet.

**Not shown by any of this:** that it is fun, or that a person plays as the scripts do. Two towns of these runs nearly died out for want of tools, one under each way of planning; it is an older weakness.
