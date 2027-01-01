# From a family to the world

**Owner direction, 2026-12-29.** Families you know, in a world their lives change, where you can go and see what changed. It sits on top of `docs/CITIES_DIRECTION.md` (families build, the player decides on culture, markets and the military), which still holds. The order of work: `docs/MASTER_ROADMAP.md`, "The order now". The finish line: `docs/DEFINITION_OF_DONE.md`, line 6.

## In the owner's words

What other games leave out:
- **Civilization:** "I can plant cities and influence a global map against other world leaders, but I never get to really know those cities or the people in them, and the best way to play often is dictated by the [civilization] you chose".
- **Dwarf Fortress:** "I get to know the individual dwarves, but its hard to feel like im making an actual impact on the map, I can see it, but I can't always explore it."
- **Bannerlord:** "I can make an impact with markets, to at least some extent, but if I raize a town, my exploration of it later looks mostly the same, but with less people."
- **All of them:** "economies tend to feel [too] simple, shared on a single metric for value and none get to explore how the local level impacts the global stage. And the local level starts with families and the people who live there".

The other half is culture: "not all cultures are equal. Different beliefs lead to [different] kinds of people, leading to different kinds of lives. you can see it in various kinds of freedom reports".

## What it means

1. **The road runs both ways.** What a family makes can change another town, and what happens there comes back to families the player knows. Goods, people and beliefs travel the same road.
2. **Places keep what was done to them.** A town that was sacked, starved or made rich looks and lives differently when the player goes there, and for years.
3. **Ways of life aren't equal, and the game doesn't rank them.** Beliefs shape the rules, the rules shape how people live, and those lives shape what their children believe. Some ways lead to worse lives. The game shows the lives and their causes; the player judges.
4. **Worth isn't one number.** What a thing is worth depends on who is asking: their needs, and what they believe.
5. **It holds at a million.** A city of a million is the end game (owner, 2026-12-29), and it is still made of families: some known by name, the rest by how they live. `docs/MASTER_ROADMAP.md`, FW7.
6. **Several ways of playing do well.** No choice at the founding dictates the best way to play.

## Where the game stands

Read from the code on 2026-12-29, at c9c3d2f.

| | Has | Lacks |
|---|---|---|
| Knowing the people | Every family's reasons, beliefs and history in the player's towns | Most become a count once a town has quarters |
| Moving the world | Other towns eat, trade, sicken, fight and move by real causes (`WorldTowns.live_year`). Wars, marriages and newcomers cross to the player's towns | The player's trade is one of the causes since FW1 (`TradeWake`): goods sold there can end a maker's trade. |
| Places that change | A sack takes people, drives some out and sets back the town's trades; the story tells of it | Nothing found that shows the damage when the town is opened (`TakenTown`). Only a town on the land of the player's own nation can be opened at all |
| Worth | Families bargain from their own needs over their own horizon; rival coins stand on trust | Every price starts from one table of worth in grain (`VALUE_IN_GRAIN`), the same for every people |
| Lives | Beliefs in twelve areas, laws that grow from troubles, and living under them teaches (`LivedBy`) | Nothing says what life in a town is like. The tests call a view thriving if its town is alive, fed and larger than one left alone, which a harsh town can pass. Seven of ten views thrived on all ten sites |

## What life is like here

Every town, the player's or not, has a report in the spirit of the freedom reports, told through its families where it has families and through its record where it doesn't:
- Can they choose their work, own what they make, and leave?
- Can they speak against whoever leads, and be safe?
- Do their children live, and do better than they did?
- Who looks after them in a bad year?
- What happens to those who don't fit?

Rules for it:
- **No total score, and no people marked good or bad.** Real reports such as Freedom House's score rights and liberties, which are what a place allows, more than what its people believe. Here too the answers come from rules, goods and what happened, never from a value given to a people.
- **It can differ within one town.** A close-knit town may be the best home on the map for its own and a hard one for a stranger, so it is told by kind of family as well as for the whole.
- **Every answer names its cause:** a law, a shortage, a belief most hold, a year.
- **People act on it.** Families weigh it when they stay, leave or come, each by what it values.
- The peoples are invented and stay invented. None stands for a real one.

## The first piece

One good, one neighbouring town that lives differently, and one family the player knows:
1. The player's families sell what the neighbour's own people make, and part of that trade there comes undone.
2. The neighbour's rules decide who bears it. Where only those born there may take up another trade, an outsider can't.
3. That person leaves, and comes to the player's gate by name, knowing whose goods did it.
4. What they believe begins to count in the player's town.

The player has a choice at each end: sell or hold back, and let them in or not. Neither choice should be free.

It is played by the owner before it is widened.

### As built (FW1, 2026-12-29, `feature/road-both-ways`)

- **What is sold is counted by trade and worth:** timber, ironwork, stone, woodwork, cloth, hides, clay. It is measured against the far town's own market, so a village feels a camp's carts and a city hardly does. What a place goes short of undersells no one there, so *where* to sell is a choice. Food sent is eaten there.
- **A deal says beforehand** whom it takes custom from, and when it will end someone's trade.
- **The makers ask first,** once in some years: hold back for a year, which costs the family here that makes the goods, or let the carts go.
- **When one gives up, that people's ways decide.** Trades handed down: the family takes to the road. People who look after their own: the neighbours feed it. Otherwise it finds other work. The town is smaller and makes less for years, and the world map marks it with a line back to the player's town.
- **The one on the road comes to the gate** as a petitioner with its people's beliefs, its trade, and the name of the family whose goods ended it.

In three trading towns of six years (worlds 201, 242, 286, used before) every one had a plea by year 4. In two, a pair of woodcutters gave up and both came. That shows it happens in ordinary play, not that it is balanced: measures wait for FW8.

**Left for after the owner has played it:** buying from a place doesn't yet make its makers thrive, no one else's trade undercuts the player's families, and food sent is too little to change a town.

**Where it is in the code.** `TradeWake`. Other towns' years are worked out again from the world's seed and a record of what the player's towns did (`WorldWars.replay`, `TownFront`'s facts), and never saved, so trade enters as a fact. A save from before has none and keeps its past.

### As built (FW2, 2027-01-01, `feature/what-life-is-like`)

- **Five questions, answered family by family:** is their work their own, can they speak against who leads, what becomes of their children, who looks after them in a bad year, what is it like to be different. An answer adds up what the town's rules, goods and past did to that family, and names the one thing that weighs most. Nothing counts for or against a town because of what its people believe; only what follows from it does, such as whether most keep to their own.
- **The report** is one card on the Community page: what is hardest and for whom, what is best and for whom, and all five questions behind a button, families grouped by answer. There is no total on it.
- **Families act on it, each by what it cares for.** One that finds life hard here stands hardship worse, and after a year and a half of it goes, fed or not (one a year at most). It says what it left over. Those who care for what is good here come more often. What is told elsewhere goes into the town's name.
- **Other towns** are answered on the world map in two lines, one for their own people and one for a stranger, from the record of their years.
- **A harsh town can't pass as thriving:** `TownLife.is_harsh` holds where a third of the families find life hard, or one question is answered badly for the town as a whole. The town portrait and `tell_towns_apart.py` no longer count such a town as thriving.

**The check, marks written before it ran.** Worlds 536 to 543, none used before, eight years each on the road of culture, three ways: a player of the middle view who leads fairly, the same one ruling graspingly (all work into the common store, little let out, levies, every demand refused), and the grasping one with `town_life` off.
1. In at least 6 of the 8 worlds the fairly led town reads better than the grasping one on at least three of the five questions.
2. At least half of the grasping towns are harsh, and at most one of the fairly led.
3. People move by it: the grasping towns lose more families with `town_life` on than off, over all eight worlds.
4. It doesn't decide towns by itself: the grasping towns' people, all eight together, stay within a fifth of what they are with it off.

**What came of the first check** (worlds 536 to 543): three of the eight fairly led towns read as harsh, all of them towns that held everything in common and gave all of it out. The report counted what the town took and not what came back. Now what an open store gives back isn't counted as lost, and a shut one is. That change was made after seeing those worlds, so the check was run again on 562 to 569 with the same marks.

**What came of the second** (worlds 562 to 569, 24 games): two marks held and two were missed.

| Mark | Result |
|---|---|
| The fair town reads better on three questions of five, in six worlds of eight | Held: in all eight |
| At least half the grasping towns read harsh, and at most one fair one | **Half missed.** All eight grasping towns do, but so do two fair ones (562 and 564): fed and hopeful, and closed to anyone of other ways |
| Grasping towns lose more families with the rule on | Held: in all eight |
| And they still keep their people within a fifth of what they have without it | **Missed:** 195 people against 293 over the eight towns, a third fewer |

Nothing was changed after this. A closed town that reads as hard on outsiders is the report doing its work. The third is the price of ruling graspingly: families give a year and a half's warning by name and with their reason, and then go. Whether that is too dear is for play to say; `LIFE_LEAVES_MONTHS` and `LIFE_LEAVES_FROM` set it.

**What it costs a town led fairly.** The same eight worlds with the rule off: 2,543 people against 2,241, fewer with it in every world. Switching off one part at a time showed the cause was the town's name abroad, where I had guessed what "usual" is. Young towns read 0.10 in their first year and 0.15 in their second, against a guessed 0.2, so each was spoken ill of for being new. `LIFE_USUAL` is now the measured mean, 0.15. Checked again on worlds 570 to 577, eight years, fairly led, with the rule and without; the marks, set before the run: the eight towns' people with it are within a tenth of what they are without, and it has fewer in at most six of the eight. **Both held:** 2,331 people with it and 2,226 without, fewer in three of the eight, and the same hunger (1.6%). Two of the eight fair towns read harsh again. The grasping towns haven't been played again with the new number; they should lose a little less than the third above.

**Where it is in the code.** `TownLife`, a part of the whole world (`town_life`), so a town saved before keeps its rules. Its numbers are `LIFE_*` in `EconomyBalance`, set by judgment.

### As built (FW3, 2027-01-01, `feature/places-keep-their-scars`)

- **The player can look round a town they don't rule.** Pick it out on the world map and press "Look round". It stands on its own land with its own people in it, the same each time, and a sheet beside it says what is seen there and what is known of it. Time waits. Nothing is ordered there, and nothing in the game changes by it.
- **What befell it shows.** After a sack: a swath of black shells in the first years, then hearthstones in the grass and houses in new timber, and after some thirteen years nothing but the burial ground, which shows for thirty. After hungry years: doors nailed shut and fields gone to weed, for six. After fever: fewer doors, and the graves. A town that has grown by half has new houses at its edge for four years.
- **A town taken into the player's hands keeps its scars** and mends under them at the same pace.
- How much burns goes by how many died, and what burned lies together on one side.

**Where it is in the code.** `TownScars` reads the world's own log (`WorldTowns`) and works out the look; `QuarterPlan` and `ScarPainter` draw it; `TownVisit` is the screen, opened by `main.visit_town`, which builds the town with `TakenTown.raise`. Scars are for looks only.

**Left out:** the player's own town, when it is raided, shows the fire and not the years after it; and a neighbour the player's trade made rich shows it only once it has grown by half.
- **Looked at** (one world: two villages of 900 people and two towns of about 10,000): left in peace, sacked one, five and ten years ago, and hungry a year ago each look different, by the judgment of the one who built it. A reader who hasn't seen the game is still to try (the milestone's own test). Five and ten years look alike, bar which side of the town burnt.

### As built (FW4, 2027-01-01, `feature/places-keep-their-scars`)

- **The trade page says what the town sells:** last year's three best goods, each with its part of what was sold, the families that make it and why it is them. The reasons are ones the game already worked by: a way of the craft someone brought, a calling, a trade that suits their beliefs, or something the founders knew before they came.
- **Other towns come to know it.** A good that leads two years running, with at least three tenths of all that is sold, goes into the town's story with the name of the family best at it.

**Measured first** (2027-01-01, before anything was built): four sites, each settled by each of its world's three founding companies, seven years, the player answering by trade (worlds 302, 305, 308 and 310, used before). In 10 of the 12 pairs the same site ended with a different best-selling good, and two towns on one site had 45% of their sales in common. One Dissenters' town lived by tools where a broken guild's sold potash and timber. So nothing was added to push families apart: what was missing was the page saying why. It isn't shown how much of the difference is the founders' doing and how much is chance: one company settled twice, under two ways of planning, came out just as far apart.

**Where it is in the code.** `TownExports`, a part of the whole world (`town_exports`). It watches what leaves the town (`City.record_flow`) and changes nothing.

### As built (FW5, 2027-01-01, `feature/places-keep-their-scars`)

- **What a town pays depends on what its people believe.** A devout town pays up to half as much again for candles and honey, a peaceable one little for weapons, and mail is worth most to those who wall themselves in. This comes on top of what its land gives it and lacks.
- **The page gives the reason.** A town's card on the trade page says what its people are like, what they pay more for and what they give little for. An offer, and a trade the player proposes, say it of the good in hand, and the proposal names the known town where that good fetches the most food.
- **It follows the people.** Each year a town's wants are read again from who lives there, so newcomers change what it asks for, and a mixed town feels less of everything.

**How it is checked** (marks set before the first run, on worlds 556 to 561, five homes each, with the rule and without; `tests/people_wants_validation.gd -- --worlds=…`):

1. The dearest known town pays at least half as much again as the cheapest for the same load, for the middle good, and more than without the rule.
2. No one good is the best to sell in more than a third of towns.
3. Nine towns in ten give the player a reason to read.

**What came of it** (270 towns known from 30 homes): 2 and 3 hold, and half of 1. The commonest best-selling good leads in 9% of towns, where it led in 42% without the rule, and every town gives a reason to read. The dearest town pays 1.69 times the cheapest for the middle good, which is over the mark, but it did so without the rule too. So beliefs decide which town is the one to sell to, and the land still decides how much there is to gain. From one home a player trades with towns of three or four peoples.

**Where it is in the code.** `PeopleWants`, a part of the whole world (`people_wants`); its table says what each value asks for. Its numbers are `WANTS_*` in `EconomyBalance`, set by judgment.

## Risks

- **Old worlds must not change.** Anything a town's year reads that isn't in the seed or the facts breaks saved games. The save checker reads this before it merges.
- **Too small to notice, or too strong.** One camp's axes shouldn't ruin a city. The effect goes by the size of the trade against the size of the town, so early on it shows in villages nearby.
- **A lecture.** If the report tells the player what to think, it has failed. It says what happened to whom.
- **More to read.** The game already leans on its side panel. Each step has to show something on the map as well.
