# A realm: many towns, and people to keep them

**Status:** started 2026-12-26. Design below; what is built is ticked at the end.
**From:** the owner, 2026-12-26: build toward a larger population, "where a player controls multiple regions and cities and needs to place in local leadership, doing more foreign leadership and thinking about trade on regional and global levels".

## The idea

In one town the player answers families. In a realm they can't: there are more towns than weeks. So the question changes from *what should this town do* to **whom do I trust to decide it, and what do I ask of them?**

A leader is a family, with a name, values and a history, not a setting. It runs the town by its own view of how people should live. Send a family that holds with sharing and the town will share, whether or not the player would have. So the towns of a realm grow apart, and holding them together is the game.

## What changes as the realm grows

| Towns | The player spends their time on |
|---|---|
| 1 | Families: petitions, the council, trades, masters |
| 2 to 4 | Whom to send, what each town is for, and what they send one another |
| 5 and more | Leaders: who is loyal, who is loved, who is both. Dues and defence. Regions |
| A nation | Other nations: treaties, war, the roads and what travels them |

Nothing is taken away. The player can always go and keep a town themselves. It costs them the weeks.

## Leaders

- **Who.** Any family of the realm with standing in its town. The card shows three to choose from, each with what it believes, who likes it, and what it would likely do.
- **How it rules.** Its values answer the five questions a player's world view answers (`docs/PLAYSTYLES.md`): who owns what's made, who decides, who belongs, what a good life is, how outsiders are treated. The stand-in players already run a town from those answers, using only the player's own controls, so a leader can do nothing a player can't.
- **The charge.** The player gives each leader one: *keep them fed*, *grow*, *send home what you can*, *hold the border*, or *as you see fit*. Where the charge goes against its beliefs, the leader follows it as far as its loyalty goes, and says so.
- **Word from the town.** Each season a short letter: what was decided, what the town lacks, how its people take to the leader. What a leader decides that the player might have wanted to decide is said plainly.
- **It is a life.** A leader grows old and dies, and its children may expect the post. A town may ask for its own. Removing a loved leader costs trust.

## Loyalty, and losing a town

A town's people weigh what the realm takes from them against what it gives: dues and fighters against carts in a hungry year, safety, and a leader who is one of them. A town that has long given more than it got, led by a family that agrees with it, may refuse its dues, then go its own way, as the player's first town may have left a crown.

## Trade, near and far

- **Between the realm's towns:** carts, as built (`SisterTowns`), with the leader dealing for its town. Towns live off their land, so what one lacks another has.
- **Between regions:** a good is dear where it is far from where it is made. A road, a safe one, is worth more than a workshop.
- **Between nations:** treaties open or close a road, set its duty, and end when one side does better without. A realm that lives on one neighbour's grain has a neighbour to please.

## The cost: towns must get cheaper first

Measured 2026-12-26, with other runs sharing the machine: a town costs about 2 to 3 ms a day for each family. Ten towns of fifty families would take over a second for each day of the game. At ordinary speed a day lasts one second, and three times and ten times that are offered.

1. **Find the waste.** Older notes measured a far cheaper town, before most of today's systems. Any change that only makes it faster must leave a town playing exactly the same, day for day.
2. **Then, if that isn't enough,** towns the player isn't in are lived a month at a time, by the same families and rules. That changes outcomes, so it needs its own proof.
3. **Families as groups** (`docs/MASTER_ROADMAP.md`, Phase 4) for cities of thousands. Not before the first two.

## Order of building, and when each is done

**R0. Faster towns.** Done when a town of fifty families costs a third of today's or less, on a machine running nothing else, and every town checked plays exactly as before.

**R1. A leader keeps a town.** Done when a town kept by a leader, untouched, does no worse than the same town with no one deciding; when leaders of opposed views leave visibly different towns; when each season's letter tells the truth about what was done; and when taking the town back, saving and loading all work.

**R2. A second town.** Families leave the first with what it gives them, and found another where the player chooses. Done when both live on for five years in play, supply each other, and can each be kept by a leader; when what the first town gave is missing from it; and when a realm of two saves and loads.

**R3. The realm's page, dues and loyalty.** Done when the player can see every town at a glance, and a town can be lost through neglect or greed, with warning.

**R4. Foreign affairs.** What other nations think of the player's, envoys, treaties, and trade between regions and nations. Done when:
- each crown's regard moves for reasons the page names, and the card's word on an envoy's chances is true;
- over twenty years, a nation that makes treaties and keeps them is marched on less than one that ignores its neighbours, and pays for it in coin, grain and fighters;
- a broken word costs something with every crown, for years;
- what a far town sells follows from the land it stands on, so distance is what makes a good dear;
- a saved game with an envoy on the road plays on the same.

It was to be designed after R3 is played. The owner asked for it to go on without waiting (2026-12-26), so its numbers are first guesses.

Each ships off by default, and on with the whole world.

## Built

Code written on `feature/realm`, 2026-12-26. "Built" here means written with its test; each step is done only when its line above is met.

**R0. Faster towns** (`feature/faster-towns`). A town of 56 families, alone on the machine: 402 ms a day before, 183 ms after the first round of work, and the same day for day. The second round isn't timed yet. The aim is 134 ms.

**R1. A leader keeps a town** (`TownSteward`, `TownRule`). The player gives a town to a family of standing and asks one thing of it: do as you see fit, keep them fed, make it grow, hold it against all comers, or, once there is a second town, send home what you can. It rules by its own values, using only the player's own controls. A charge against its beliefs is followed by a loyal family and not by another, and its letter each season says which. An heir takes the post up. Dismissing a loved one costs trust.

**R2. A second town** (`DaughterTown`).
- **Who goes** is each family's choice: no house or workplace, hard months, a taste for risk, a friend or kin leading. A family with a good home stays. Ten families must stay behind, and four to six go.
- **They are the same families there:** name, values, skills, wounds, trust, kin, and their memories of each other. A master's way goes with whoever holds it, and the card says so when the old town would lose it.
- **Nothing is made from nowhere.** They take what they own, and the community gives the rest of what a founding needs. If it can't, they can't go.
- **The leader keeps the new town** and the old one starts by sharing the food, wood and tools it can spare.
- **Where:** within the neighbourhood of the first town, on land under the same crown. Farther regions and other crowns wait for R4.

**R3. The realm** (`Realm`). Each founded town has a bond to the player, 0 to 100, moved monthly for reasons the page lists.

| Draws it closer | Pulls it away |
|---|---|
| Carts from your other towns | Dues, by how much of its food they take |
| People who trust you | People who don't, and families gone hungry |
| A keeper its people like | A keeper they dislike, or one who answers to no one |
| | Growing past 100 people |

The player sets each town's dues at none, light (a twentieth of what it eats) or heavy (an eighth). A loyal keeper pays in full and its people may go short. Another pays only what the town can spare. Below 35 the town says it is uneasy. Below 20 it refuses to pay. After six months of that it goes its own way, and is the player's no longer. The regional map lists every town with its people, food, keeper and mood.

**R4. Foreign affairs** (`ForeignAffairs`, `TradeLands`), once a town has founded its own nation:
- **Every crown it borders or trades with holds it in some regard,** 0 to 100. A trading nation minds your duty, a hard-money one your coin, a grasping one your weakness, a guarded one your conduct in war. The card lists what is for and against you.
- **An envoy is a family.** It is away for the journey and its stay, and who it is matters: conquerors get nowhere with a guarded crown. Before they leave, the card says whether the crown will agree, won't, or may go either way.
- **Three treaties, five years each.** *Trade* halves the duty both ways, opens goods their crown keeps to itself, and opens its capital, a great market however far, to your carts. Your chest takes less at the border. *Peace* keeps either from marching on the other. An *alliance* brings half their strength to your defence and men to a besieged town, and they call on your fighters when they are at war.
- **They ask things of you:** grain in a bad year, fighters for a common war, coin from the weak, a lower duty. Silence is a refusal. Refusing an ally breaks the alliance.
- **A broken word** costs 40 with that crown, 10 with every other, and is held against you for ten years. Families who care for honour mind too.
- **A crown that hates you** (under 18) ends its treaties, and its next war is with you. You are told a year ahead. It comes even if you are busy with another war. Every land you add makes every crown a little warier.
- **Goods follow the land.** Mountain towns sell ore and stone and want grain, the steppe sells horses and wants timber, the coast sells salt, great cities sell what crafts make and want food.

Twenty years of a nation among its neighbours, from four founding lands, by a scripted player (`tests/sim/foreign_play.gd`, 2026-12-26; the nation's own town isn't lived, so this says nothing of whether it could pay):

| The nation | Marched on | Armies at the gates | Lands gained | Regard at the end | Paid |
|---|---|---|---|---|---|
| Suits its laws to its neighbours, makes treaties and keeps them | 3 | 0 | 2 | 87 | 7,301 coin, 16,650 food |
| Does nothing and refuses what is asked | 29 | 5 | 4 | 30 | nothing |
| Makes treaties, then breaks them to go to war | 16 | 1 | 16 | 39 | 14,080 coin, 17,205 food |
| Goes to war every year it can | 22 | 2 | 16 | 13 | nothing |

The first try was changed after it showed a treaty hardly helped (21 marches against 27) and war went unanswered: a crown that hates you now comes even while you fight another, and land you gain makes crowns warier.

**Not built:** a town asking for a leader of its own, fighters sent from one town to another, founding a town far off or under another crown, and marriages or hostages between ruling families.
