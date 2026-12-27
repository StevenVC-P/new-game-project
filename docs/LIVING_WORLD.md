# The living world

Other towns live by the same causes as the player's. Code: `scripts/world/world_towns.gd`, `world_peoples.gd` and `world_crowns.gd`, and `scripts/domain/crown_marriage.gd`. Tests: `tests/world_towns_validation.gd` and `tests/crown_marriage_validation.gd`. On in every new game (`WholeWorld`, off with the meta `no_living_world`); a game begun before it keeps its still towns.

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

**What the player sees.** Families who ask to join have left a real town, for a reason that happened there, and hold its people's beliefs. More come after hard years nearby. News travels only as far as the town's own reach. The world map says whose people live in a place and what befell it.

## Decisions

- **Worked out, never saved.** `WorldWars.replay` lives the towns along with the wars, from the world's seed and what the player's towns did. The same game always has the same past, and a save grows by nothing. Everything here must therefore be a pure function of those two; a decision that reads anything else breaks old games.
- **A record, not families.** A far town is a handful of numbers. Living every family of a hundred towns can't be afforded, and the player would never see it.
- **The founding numbers are kept apart** (`get_founding_people`), because the map shows today's.

## How it behaves

Three worlds of about a hundred towns, three centuries each, with no player (2026-12-27): 59 to 71 places were given up and 51 to 66 settled again, and 8 or 9 of the ten greatest cities were still among the ten. A century takes under 0.2 seconds.

With rulers and new towns, the same three worlds had 7 to 27 weddings, 1 to 7 inheritances and 16 to 25 new towns in three centuries. All but one of those towns were still lived in, and no crown was wiped out.

## Not built yet

- The player's own far towns and these towns sharing one record, so either can become fully lived and go back.
- Taking and losing cities one at a time. Land still changes hands a whole region at once.
