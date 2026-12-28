# The living world

Other towns live by the same causes as the player's. Code: `scripts/world/world_towns.gd`, `world_peoples.gd` and `world_crowns.gd`, `scripts/domain/crown_marriage.gd` and `scripts/domain/taken_town.gd`. Tests: `tests/world_towns_validation.gd`, `crown_marriage_validation.gd`, `taken_town_validation.gd` and `take_town_in_game_validation.gd`; screenshots `tests/visual/taken_town_capture.gd`. On in every new game (`WholeWorld`, off with the meta `no_living_world`); a game begun before it keeps its still towns.

## What happens

**Peoples.** A world has a handful of peoples, each with a homeland of several regions and four or so things it is known for. The land leans them (mountain people know the deep earth, plains people the soil). Crowns' borders are drawn over them, so one crown may rule three peoples.

**Each town, each year:**
1. Its land bears what the year's weather allows. Good and bad spells last for years, so a region can decline.
2. What it lacks comes by road, or by sea between ports, from towns with more, as far as its trades can pay.
3. War and fever take some. War cuts the roads.
4. If it is still short, some die and more leave. If it ate well, it grows. Cities draw people from the country.
5. A village that has shrunk too far is given up. After some years empty, people from a neighbour may settle it again.

People carry their beliefs with them, so a town's mix changes with who comes.

**New towns.** A crown that settles empty land founds a town on it, with families from its greatest city. It gets tracks to the nearest towns, and a few have grown past 10,000 people.

**Crowns.** Each has a ruler from a named house, who holds to one aim for the whole reign: win back lost land, take what a marriage promised, bring its own people under one crown, hold the richest towns or the harbours, beat its weakest neighbour, settle empty land, or keep the peace. The aim comes from what is true of the crown and what its people believe. It decides whom the crown marches on and what it takes. When a war year comes to a ruler who wants peace, nobody marches.

**Marriages.** Neighbouring houses marry, and stand together while both rulers live. The heirs have a claim. When a line dies out, whoever has a claim on it takes land on its border.

**The player's families in it.** Once a town has its own nation, an envoy can offer a marriage. The ruling house weighs the family by its beliefs, the homes that bear its name, and whether it keeps the town. If they agree, a grown child leaves for good. There is peace while that ruler lives. Afterwards the family's blood at that court counts for the nation, and it may inherit land if the house dies out.

**Taking a town.** A town on the land of the player's own nation can be taken under their hand. The biggest one not yet spoken of is offered once a year on the first page, and the rest wait on the nation's card. It opens on its own ground with every person the record counted: most in quarters, by trade, belief and age, and up to 24 families in the old town. It holds the beliefs its people had, has a charter already, and is kept by one of its own. If war won it, it hasn't forgiven that. From then on the world's record only counts its people. The player can let it go again, and one that breaks away won't be had back for 15 years. Either way it returns to the record with its people and the fields that fed them.

**What the player sees.** Families who ask to join have left a real town, for a reason that happened there, and hold its people's beliefs. More come after hard years nearby. News travels only as far as the town's own reach. The world map says whose people live in a place and what befell it.

## Decisions

- **Worked out, never saved.** `WorldWars.replay` lives the towns along with the wars, from the world's seed and what the player's towns did. The same game always has the same past, and a save grows by nothing. Everything here must therefore be a pure function of those two; a decision that reads anything else breaks old games.
- **A record, not families.** A far town is a handful of numbers. Living every family of a hundred towns can't be afforded, and the player would never see it.
- **What a town did outlives its leaving.** A town that stops being the player's hands its part of the facts to the seat (`TownFront.hand_over`), with the years it was theirs. Without that, the past would be worked out again as if it had never been. For the same reason a town protects its region only in the years it stood there (`WorldWars.get_guard`).
- **The founding numbers are kept apart** (`get_founding_people`), because the map shows today's.

## How it behaves

Three worlds of about a hundred towns, three centuries each, with no player (2026-12-27): 59 to 71 places were given up and 51 to 66 settled again, and 8 or 9 of the ten greatest cities were still among the ten. A century takes under 0.2 seconds.

With rulers and new towns, the same three worlds had 7 to 27 weddings, 1 to 7 inheritances and 16 to 25 new towns in three centuries. All but one of those towns were still lived in, and no crown was wiped out.

## Where it stops, on purpose

- In a war, land changes hands a whole region at a time, with the towns on it. A front of single towns would need the player to run many small sieges, and the choice that matters (which land is worth its price) is already the region's.
- A town the player holds is always lived in full. It becomes a record only when it is let go, and taking it back is a new offer.

## The hundred-year check (line 8)

`tests/sim/world_century.gd`: 24 worlds never looked at (301 to 324), a hundred years each with no player. **Marks, set before the first run:**
1. *Grow and fail:* in at least 20 of 24 worlds, a tenth of the towns have grown by a quarter and a tenth have shrunk by one.
2. *For a reason:* towns are given up in at least 20 of 24, and at least nine in ten of those had hunger, fever or war in the fifteen years before.
3. *Change hands:* land changes crowns at least three times in at least 20 of 24, never without an entry in the world's record.
4. *Trade:* in at least 20 of 24, a tenth of towns or more eat by trade in a year (over a tenth of their food comes from elsewhere).
5. *Steady:* every world ends with between half and three times the people it began with.

A town the player takes keeping its people and goods exactly is a rules test (`tests/taken_town_validation.gd`).

**First run, worlds 301 to 324 (2026-12-27): three marks of five.** Towns were given up in all 24 worlds, 292 of 294 with hunger, fever or war behind them; land changed hands 30 to 86 times in each, always on the record; and every world ended with 0.9 to 1.4 times its people. Missed: a tenth of the towns had shrunk in only 6 worlds of 24, and about 4% of towns ate by trade, not 10%.

**Changed since:** a place with good roads or a harbour may now live on land a quarter poorer or richer than its people need, and the young go to the greater towns faster. Judged again on worlds 331 to 354 with the same marks, a tenth had shrunk in 16 of 24. Then farm towns were made to owe a fifth of the harvest away before they grow on it, and on worlds 355 to 378 it was 22 of 24. **Four marks of five hold:** towns given up in 24 of 24 (236 of 248 with a hardship behind them), land changing hands on the record in 24, a steady people in 24.

**Trade is still small, and eight attempts didn't move it.** The first five: poorer and richer land, a stronger pull to the city, trades that conjure less food, cities that keep drawing until they are short, farm towns that owe grain. The last three changed the model and not a number (2026-12-27, worlds 301 to 312, not kept): farms with a fixed number of holdings, whose younger children go to the city; grain sold on along three roads; and trades that pay for bread and grow none. Between 3.7% and 5% of towns ate by trade.

**Why:** a world has some twenty to thirty cities, which hold most of its people, and sixty villages of about a thousand each. All the villages' spare grain is a fraction of what the cities eat, so a city must live mostly off its own countryside, and few can be a tenth short for long. The mark asks for a world with fewer, hungrier cities and more country than this one is laid out with. So this mark stays missed. What the player meets of trade (their own towns, wagons, prices) doesn't rest on it.
