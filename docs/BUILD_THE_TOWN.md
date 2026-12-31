# Build the town: the founding years

**Owner, 2026-12-30:** "I want the opening to slow a bit, and give the player an opportunity to build the town unless they specifically want to be hands off. This should impact long term culture."

This changes the rule of 2026-12-12 that the player never places a building, for the founding years, and afterwards only where a village leaves it to the player. The words above are the owner's. Everything below is the design Claude made from them, acting as product owner for the night of 30 December at the owner's request, and is open to veto. **Not built yet.** The night's orders are in `docs/sprint/briefs/BUILD1_overnight.md`.

## In one line

You choose the ground and the families build on it; how the town was laid out, and who chose, becomes part of what its people believe.

## Why

- A day at 1x is two seconds. With nothing done, six measured camps became hamlets between day 54 and 87, and as early as day 27 when homes came first (`docs/FIRST_YEAR.md`). At 1x the whole founding is over in one to three minutes, and the player has placed nothing in it.
- The builder of 16 November put the player in place of the families. This doesn't: a family still chooses its work, does the building, and owns what it built.

## What the player does

1. **Stakes.** From the first morning, a short **Build** strip offers a home, a farm, a woodcutter's place, a tool mender's place, a storehouse, and a fisher's or hunter's place where the land has them. The rest come as the town grows. The player picks one and clicks the ground, and a staked outline stands there at once.
2. **A stake is an offer.** It costs nothing until a family builds on it. A home stake is taken by a family without a home. A workplace stake is taken by a family that would choose that work, and it weighs as one more reason for that work, no stronger than asking families for it does today. **Nobody is ever assigned.** Within a day the stake says who means to take it, or in plain words why no one will.
3. **What is held in common** (storehouse, well, watch post, hall) is staked on an exact spot, and is a commission from then on.
4. **A family ready to build asks where.** Its own favourite spot glows on the map with its reason ("near my brother's, and the water"). The player agrees with one click, stakes another spot, or lets it be. This is shown on the map, never as a card under Needs attention, and one family at a time. After **6 days** the family builds where it wanted, and that counts as its own choice.
5. **Moving a family off its spot is felt.** If the player's spot is much worse by the family's own reckoning, the family says so, takes it, and remembers it. A self-governing family minds most and a deferential one hardly at all. If its spot was as good, nobody minds.

## Hands off

- The founding window has one line, **Who lays out the town: you, or the families**, set to *you*. It isn't a second question on the first morning.
- *The families* is today's game: today's clock, no stakes, no asking.
- It can be changed at any time, from Planning. Hands off has no penalty and no bonus. It also makes a culture (below).

## Slower

- With the player laying out the town, a day at 1x lasts **5 seconds** while it is a founding camp, **3 seconds** until the first winter is over, then 2 seconds as before. That makes the camp about two to seven minutes at 1x, and the first year about 20 instead of 12. This sets aside the owner's two-second day of 2026-10-20 for the opening only. Other speeds keep their multiples.
- When the first family asks where to build, the clock drops to 1x, once. It never pauses by itself.
- Until every family has a home, or day 90 at the latest, only hunger, danger and building may ask the player anything. Other matters wait and are not lost.
- **Food, work and building times don't change.** The opening is slower for the player, not poorer for the families.

## How it becomes culture

The town records two facts about its founding buildings, up to the day it becomes a village. Neither is a choice on a menu.

| Fact | Read from | Teaches |
|---|---|---|
| **Who chose** | Sites the player staked, against sites families chose or the player agreed to | *The leader chose the ground:* deferential, lawful; against self-governing and free-spirited. *Each family chose its own:* self-governing, self-reliant; against deferential. *Agreed between them:* communal labour, egalitarian, more weakly |
| **What shape** | How near homes stand to each other and to a common heart, against how near each stands to its own work | *Homes round a heart:* close-knit, communal labour, town-loving; against solitary. *Each home by its own work:* private holdings, solitary, open country |

- **It works through `LivedBy`,** like laws and the charter: slowly, and only as well as the town lives. Good years under a way root it and hungry years turn people against it. Its strength is like one law's, not more.
- **It lasts.** It goes on teaching after the founders are dead. Couples who set up home later, when nobody is staking, look for ground the way the founding did: close in, or out by their work. So the shape outlives the player's hand, and can be seen on the map.
- **It can be undone,** by building differently for years or by the question below.
- **It's told.** The story of the town's founding and *How the town lives* say it in a sentence each: "Hollin laid out these streets, and people here still expect to be told where to build."
- **A hands-off town has one too,** made by its own families. No way is scored or called better.

**The question at Village: who says where we build now?** Asked once, by a family with a view on it, and only where the player has been laying out the town.
- **You still do.** Stakes go on. Families go on waiting for your word, up to 6 days each time, and families who believe in governing themselves trust you a little less every year.
- **The town's custom does.** Families choose, by the way the founding was laid out. Those who want to live otherwise mind it.
- **Each family for itself.** Families choose by their own beliefs. The founding's shape teaches at half strength from then on.

Left unanswered for 30 days, it becomes each for itself, and the card says so. At Market Town, placing single homes ends for everyone, and the player's hand is on quarters and great works as it is today.

## The six design questions

1. **What it deepens, what goes.** It gives `LivedBy`, home sites and commissions more to do. For these towns it replaces the guide's "See what can be opened" step and the named areas for the first commons. Preferred residential land is folded into stakes.
2. **What the player gives up.** A town in the shape they want, against families' trust and their habit of deciding for themselves. A close town suits people who share and is harder on farmers who walk to their fields.
3. **When it's met.** The first morning, as the thing to do once "food or homes first?" is answered, and that answer points to the first stake.
4. **What can't be known.** What the children will make of it. The cost to each family is always said beforehand.
5. **What it says is good.** Nothing, and that is meant. If a measure shows one way growing much larger than the others, that is a fault to report.
6. **What the owner looks for in play.** *Did you want to choose the next spot, or did you want it over with?* If the owner hands it to the families before the first winter, stakes are cut back to homes and common works.

## Rules it must keep

- A bare `City.new()` has none of it, and older saves and pinned towns play as before.
- Stakes, who chose each site, the asking and the clock's stage are saved. Decisions use seeded noise.
- Scripted players and older measures found their towns hands off unless told otherwise, so old numbers still compare.
- Hardship stays. No free goods, and no safety for stakes in a bad place, only a warning.
