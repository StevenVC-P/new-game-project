# Ages

Owner, 2026-12-30:

> Ages should probably be done by kingdom. And in that, the age of a region and the towns thereof are reflective from how that kingdom has advanced. Player towns where they have no loyalty to a crown begin at the bottom.

> Kingdoms should be able to advance in multiple directions, but how it comes about comes back to those leading families and the towns/cities they live in.

Systems: `WorldAges` (`scripts/world/world_ages.gd`) for the world, `TownAges` (`scripts/domain/town_ages.gd`) for the player's towns. Test: `tests/ages_validation.gd`. Numbers: `AGE_*` in `economy_balance.gd`, set by judgment. Off with `--no=ages`.

## The idea

**A kingdom doesn't research an age. Families bring it there, and it can be lost with them.**

Four ways to come on, each with three ages. A crown can be in several, and its age is named for the one it is furthest in.

| | First | Second | Third | In the player's town |
|---|---|---|---|---|
| Making | workshops | guilds | great works | craft families make more |
| Trading | fairs | merchants | far markets | traders come more often |
| Arms | watchtowers | castles | standing armies | fighters hold longer |
| Learning | written law | schools | scholars | everyone learns a trade faster |

Before any of them is the time of first hearths.

## How it comes about

1. **A house leads each town of the world,** and leans to one way by its people's beliefs, its land and what the town has lived through. A town at war turns to its fighters. The house counts for more than anything else the town does.
2. **The town comes on in that way** as far as its size allows, and slips back when the house dies out or falls. War and hunger can bring one down early. What was known for generations is slower to go.
3. **Knowledge goes by road.** A town learns from a neighbour that knows more, best under the same crown, and not from an enemy.
4. **A crown is what its towns know between them.** When that passes a mark it enters an age, and the house and town that did most for it are named: "Alderland has entered the age of castles, through the house of Sorrel in Fernbridge."

## The player's towns

- **What counts is what the families do.** Making: skill in crafts. Trading: goods sold and bought. Arms: families who can fight. Learning: a Speaker, a sworn charter, stones, ways of a craft, a master. One family carries each way and is named on the card. When it is gone, the next one carries it or it slips.
- **Free, the town begins at the bottom** and climbs by its own hands and by what its trade shows it. A family that is the best there is takes it past what its size allows, in that one thing.
- **Under a crown** it is drawn up toward what the crown knows, sooner near the capital. That is worth having, and is paid for in dues, soldiers and the crown's laws.
- **What it knows goes out again.** A town of the world that trades with it learns from it, others learn from that town, and their crown can enter an age that is told as the doing of the player's family.
- A nation the player founds has an age of its own.

Shown in Community ("How far the town has come"), on the world map for each crown and town, in the year's news, in the town's record, and in what a year is called.

## Decisions

- **No choosing.** There is no button for an age. The player's hand is on what brings it: what is commissioned, whom the town trades with, its charter, its masters, whether it swears to a crown.
- **Small effects.** A crown at the very top fights about a third harder and feeds about 5% more. A town's crafts gain at most 13%. Ages should say who a people are, and not decide every war.
- **Ages and chapters are two things.** A kingdom's age says how far it has come. What a town remembers ("in the time of the herds") is its own, and isn't built.
- **Older games keep their history.** Ages begin to move the world in the year a game first meets them.

## Seen in play by script

The world alone, three worlds over 300 years (`tests/sim/world_ages_watch.gd`), before the player's towns could teach:
- 7 to 13 turns of an age in each world, among six to eight crowns, and two ages lost. Every way led somewhere. In world 61 Alderland reached the age of castles in its 211th year, and Tamorne the age of merchants in its 123rd.
- People at the end, with ages and without: 946,552 and 928,061 (world 61), 1,025,756 and 1,007,219 (286). Land changed hands 103 times and 104 (61), and never in 286.
- 300 years take about 2.2 seconds to work out, against 1.2 without. A year is gone on from the last one, so this is met only on loading.

A player's towns, by the campaign script:
- **A trading realm under a crown** (world 61, 37 years; the last twelve at today's pace). At the end ten of its towns had come to a first age, none to a second, and their crown to none. They went different ways: Sedgestead first by its fighters, Tannerton by its learning, Hurstford by its trade and then its workshops. Towns of one realm do draw level with time: nine of the ten had come to the age of fairs. Picture: `docs/media/town/ages_card.png`.
- **A lone hamlet of about 100, of no crown** (world 50, 40 years). Its best craft family took it to seven tenths of the way to the age of workshops, and eight small towns learned from it. It had come less than halfway in trading, and hardly at all in arms or learning.

Three worlds and two games show that it works, not that the numbers are right.
