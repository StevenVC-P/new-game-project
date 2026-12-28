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

**R5. A town speaks for itself.** Done when families ruled by someone they would clearly sooner be rid of ask for another by name, and those content don't; when hearing or refusing them changes how the town stands with the player; when the choice can be granted for good, each way with its own price; and when it saves and loads.

**R6. Towns stand together.** Done when the player hears of a town in danger wherever they are, and can send another town's fighters; when that makes it likelier to hold and costs the town that sent them; when both remember, and so does one left to its fate; and when it saves with fighters on the road.

Each ships off by default, and on with the whole world.

**R7. Governors.** Done when a player with many towns can hand the small choices of several to one family; when who they choose changes how those towns are run and what the realm gets; when a governor can grow too strong, with warning and a way to stop it; and when it saves.

## Built

Code written on `feature/realm`, 2026-12-26. "Built" here means written with its test; each step is done only when its line above is met.

**R0. Faster towns** (`feature/faster-towns`). A town of 56 families, alone on the machine: 402 ms a day before, 131 ms after, and the same day for day. The aim was 134 ms. **Done.**

**R1. A leader keeps a town** (`TownSteward`, `TownRule`). The player gives a town to a family of standing and asks one thing of it: do as you see fit, keep them fed, make it grow, hold it against all comers, or, once there is a second town, send home what you can. It rules by its own values, using only the player's own controls. A charge against its beliefs is followed by a loyal family and not by another, and its letter each season says which. An heir takes the post up. Dismissing a loved one costs trust.

The test (2026-12-26): the same 12 towns, forested and balanced land, five years, given to a leader after the first.

| The town | People at year 5 | Empty | Community's wealth a head | Families' own a head | Wealth in few hands (0 to 1) |
|---|---|---|---|---|---|
| Left alone | 476 | 2 | 89 | 102 | 0.45 |
| Kept by a family that holds with sharing | 729 | 2 | 149 | 26 | 0.52 |
| Kept by a family that holds with owning | 465 | 2 | 48 | 138 | 0.66 |
| Played on by the stand-in | 569 | 2 | 60 | 101 | 0.52 |

- **No worse than left alone: met.** The sharing leader's towns were 21 people better on average (95% range 13 to 29). The owning leader's were level (1 fewer, range 8 fewer to 8 more). Wealth figures leave out the empty towns.
- **Visibly different towns: met.** One fills the common store, the other its families' houses, and a few of those most. Neither touches how the store is shared out, which stays as the player left it.
- **What to watch:** sharing also grew the bigger town, 9 times in 12. If that holds on poorer land and over longer, sending a sharing leader is simply the right answer, and there is no choice in it. And a leader did better than the stand-in player here, who isn't a strong player.

**R2. A second town** (`DaughterTown`).
- **Who goes** is each family's choice: no house or workplace, hard months, a taste for risk, a friend or kin leading. A family with a good home stays. Ten families must stay behind, and four to six go.
- **They are the same families there:** name, values, skills, wounds, trust, kin, and their memories of each other. A master's way goes with whoever holds it, and the card says so when the old town would lose it.
- **Nothing is made from nowhere.** They take what they own, and the community gives the rest of what a founding needs. If it can't, they can't go.
- **The leader keeps the new town** and the old one starts by sharing the food, wood and tools it can spare.
- **Where:** on land under the same crown. Near the first town the whole country is known. Beyond it, move the map: the land the settlers look at opens as it does before a first founding (`SettlingLand`, 2026-12-28). Every ten tiles past the hundred nearest is a day on the road, and the common store feeds them on the way, so how far they can go is how much the town has put by. Before this a realm stopped at the fourteen or so towns its first country had room for.
- **From a grown town** most who go come out of its quarters: one family in fifty there is ready to. A family of the old town still leads them.

**R3. The realm** (`Realm`). Each founded town has a bond to the player, 0 to 100, moved monthly for reasons the page lists.

| Draws it closer | Pulls it away |
|---|---|
| Carts from your other towns | Dues, by how much of its food they take |
| People who trust you | People who don't, and families gone hungry |
| A keeper its people like | A keeper they dislike, or one who answers to no one |
| | Growing past 100 people |

The player sets each town's dues at none, light (a twentieth of what it eats) or heavy (an eighth). A loyal keeper pays in full and its people may go short. Another pays only what the town can spare. Below 35 the town says it is uneasy. Below 20 it refuses to pay. After six months of that it goes its own way, and is the player's no longer. The regional map lists every town with its people, food, keeper and mood.

**How many towns one leader can look to** (`Realm.stretch`, 2026-12-28). Eight in person, a governor and all its towns counting as one. Each town past that pulls every ungoverned town 0.15 a month from you, up to 2.4. Until this, nothing minded how many towns a realm had: once settlers could go to far land, a scripted realm of 6,600 people had 43 towns at year 25, all fond of a leader who never came. Governors are now what a growing realm needs, and not only a convenience. A town stays with the governor it has when another is named, and a governor with no towns left loses the post. Towns given to one governor are offered to no other that month, and a town under one can't be made another: a scripted leader who named every loyal keeper at once swung between thirty governors and none from one year to the next.

**What holds it together** (`RealmTies`, 2026-12-28). Dues, carts and keepers are settled town by town. This is the one thing settled for all of them. It can be from four towns on, and is asked of a realm of 50,000 people; it holds for five years. Nothing new was asked of the player after a great city's bread, and by then most of the realm's people have never seen its leader.

| Way | What it does | What it costs |
|---|---|---|
| Your word | nothing: each town goes by what it has had of you | |
| Kin: each keeper's house marries into yours | towns that look to forebears and elders hold closer | a governor who is kin is followed more; when one town turns on you, all the others hear of it |
| Offices, held by people from elsewhere | dues in full whoever keeps the town; governors are watched | clerks eat three tenths of the dues; towns that rule themselves resent it |
| A meeting of the towns | towns that hold with equals and self-rule are closer | dues are three tenths lighter; every three years it asks for one thing |

The meeting asks for whatever pulls most towns away that month: dues (two years without them), hunger (bread for the hungriest, from the seat's own store) or a keeper its people dislike (another). Granted, every town is closer. Refused, or not answered in a season, every town holds it against you. Whichever way is chosen, how far it moves a town depends on what that town's people believe, so a way that holds one realm loosens another. The sizes of these effects are guesses until measured.

*The check, its marks set before running (2026-12-28):* the realm of world 201 at year 50 (167,000 people, 14 towns), lived ten years more in each of the four ways (`campaign.gd --from --tie=<way>`). The ways should leave the towns' bonds at least 5 apart on average between the best and the worst, and no way should be best at once in people, in bonds and in towns kept. One realm can show that a way does nothing or costs nothing; it can't show which is best. Both marks were met:

| Year 60 | People | Towns | Average bond to you | Bond of the least loyal town | Most cards in a season |
|---|---|---|---|---|---|
| Your word | 311,000 | 37 | 79 | 46 | 14 |
| Kin | 318,000 | 35 | 86 | 60 | 9 |
| Offices | 303,000 | 41 | 80 | 20 | 13 |
| A meeting | 309,000 | 32 | 91 | 68 | 12 |

The meeting is best for bonds and worst for towns, offices the other way round, and kin has the most people by a margin luck could give. No town left the realm in any of them, so what a loose bond costs hasn't been seen here.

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

**R5. A town speaks for itself** (`KeeperClaims`). After a leader's first year, families who would clearly sooner have another ask for it at a council, when they outnumber those who would not by a third of the town. The player gives it the town, or keeps the one they sent and is remembered for it. Silence is a refusal. Of a founded town the player may also give the choice away:

| Who names the leader | Gains | Costs |
|---|---|---|
| The player | Whoever they trust | Families may ask for another |
| The town, each year | It draws closer every month | Its leader owes the player less, and may not do as asked |
| One house, for good | Loyal: it pays its dues and does as asked | Each year the house thinks the town more its own |

Taking either back breaks a word to the town.

In the same 12 towns over four years of a leader (first town only, so no grants), families asked in 4 of the sharing leader's towns and 2 of the owning leader's, 5 times and 4. Refusing them changed no town's size to speak of; hearing them added 11 and 33 people over all 12, which is within chance. What a refusal costs is trust, and in a founded town its bond.

**R6. Towns stand together** (`RealmGuard`). When a band or an army is on the road to one of the player's towns, any other near enough can send up to three fighters, from families that can spare someone. They take their town's best arms, eat its food on the way, and are missed at work until they are home. Whoever falls is lost to the family that sent them. The town they came to is closer to the player for it. One beaten while help stayed home remembers that. A town in danger itself, or kept by someone who takes no orders, sends no one.

**R7. Governors** (`Governors`, 2026-12-27). A family that already keeps a town, once there are others near it, can be set over up to six towns around.
- **What it takes off the player.** It sets each town's dues by what the player asks (*take what each can bear*, *take all you can*, *keep them content*) and names a keeper wherever a town has none, without stopping the clock. One that isn't loyal goes its own way: grasping families take all they can, kindly ones ease off.
- **What it costs.** It keeps a tenth of the dues, a quarter when it goes its own way, more once its house holds the land; that goes to its family's store. The keepers it names are those who think as it does.
- **Its following** (0 to 100) is how far its towns look to it before the player: years in the post, keepers who owe it theirs, towns tired of the player, being liked at home, homes of its name.
- **Ambition.** A loyal governor never asks for more. One that isn't, with a following of 45, asks for its house to hold the land for good. Refused, or later once it does, it may give five months' warning and leave, taking every town whose bond to the player is below its following. It stays if it comes to trust the player, or if its towns' bond passes its following: ease their dues, send them carts. Taking its towns back ends it at once, and costs their bond.
- Numbers under Governors in `economy_balance.gd`; kept in `City.realm`. Test: `tests/governors_validation.gd`.

**Reaching a second town is rare in the runs** (2026-12-26, a commune on four sites, seven years). One of four towns founded another, just after its third year. One never grew to the 14 families it takes. One stood ready but for wood in 47 months. One shrank to 10 people by year 3, was too small in some months and had no one who would lead in the rest, and died. The stand-in never asks for wood with settlers in mind, as a player could, so this shows a hurdle, not yet a fault. The pair saw no raid in nearly four years, so fighters going to another town have been seen only in the test and in a staged raid in the real game.

**Seeing the realm** (2026-12-28).
- **The list** (`scripts/ui/realm_list.gd`), in the regional map's panel: towns that need the player first, each with why, then the ones in the player's own hands, then each governor's. The old one stopped at ten towns.
- **The regional map** draws a town by its people: 60 houses at 800 people, 360 at 43,000, never more than 700. From 5,000 people it has an old wall inside the new, a church to each parish, and has felled the woods it stands on. The wall follows the houses.
- **The world map** shows the player's towns (`WorldRealmLayer`), from the towns themselves; they never enter the world's own data. Where symbols would touch, the seat or the largest stands for the rest ("Holtham and 4 more").
- Tests: `tests/realm_list_validation.gd`, `tests/realm_maps_validation.gd`.

**Not built:** marriages or hostages between ruling families.
