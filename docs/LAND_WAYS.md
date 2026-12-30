# How Families See the Land

Owner, 2026-12-30:

> If I went to a lake town, I would expect to see images of fish everywhere; if I go up north camping, there's images of animals associated with that region. Some cultures deeply connect their religious beliefs to the land, others see themselves as caretakers. Cities might have a deep care of nature, but of the regions they control, not necessarily their own land, where they had to grow a large city. And there's business tycoons who are driven by profit, sometimes with sustainability in mind, sometimes it's take and move on. A world is made up of all kinds, and we explore where do they come from, how do they interact, and how do they change what the world looks like. And further, how does that impact others and future generations.

The four questions are the test for this and any later culture feature. System: `LandWays` (`scripts/domain/land_ways.gd`). Drawings: `TownSignPainter`. Test: `tests/land_ways_validation.gd`. Numbers: `LAND_*` in `economy_balance.gd`, set by judgment and not yet measured in matched runs.

## The four ways

| Way | Brings home | Costs the land | Cuts woods to grow again |
|---|---|---|---|
| Holds the land holy | 12% less | 20% less for each unit | Always |
| Keeps it for those to come | 5% less | 15% less | Always |
| Uses it, and means it to last | The full day | 5% less | Once the woods are thin |
| Takes what it gives and moves on | 15% more | 30% more | Only under the town's rule, and it breaks that more readily |

Most families have no strong view, and take and waste as before. No way is scored.

## The four questions

1. **Where do they come from?** From beliefs a family already holds, and from its life. The same good year teaches different families different things: the grasping and the restless that there is more to be had, the thrifty that it is worth making last, the rest care, or reverence where there is a faith. Hunger teaches taking. Seeing the land thin teaches the settled to keep it. A steady lesson takes years. Children start from what their parents had come to, and their own beliefs can turn them.
2. **How do they interact?** Two families who hold it holy or would keep it can ask for a wood or a stretch of shore to be left alone. The card says what it costs and who is against. Later, when wood or fish run short, those who work there ask for it back. The player answers each. Clearing a kept wood by hand counts as opening it without asking.
3. **How do they change what the world looks like?** Woods, fish and game thin or recover by how they are used. A kept place has one way in, two carved posts hung with cloth, and beside it a carved stone if it is holy or a small board if it is kept for the children; round the rest only a painted stake here and there. Opened ones keep a fallen post and the stone. A town has at most four such places (one, and one more for each 25 homes), their middles at least 12 tiles apart, so they stay landmarks (owner, 2026-12-30: marks should fit in and not be spammed). A town carves what it lives by over its doors and on its hall: fish, sheaves, rams, trees, picks, hammers, shuttles, pots, or its own country's beast (elk or bear in the cold; stag, boar or bear between; boar or heron in the warm). The custom spreads from the families who do that work to the whole town over ten years, and changes only after eight years, when the town's living has changed.
4. **What does it leave to others and to later generations?** Community shows what still stands against the founding, and how homes founded by the town's children see the land. A taker goes when its stock falls under 35%, and leaves the town with what is left.

## Seen in play by script

World 286, one town, twelve years, the culture road: all four ways live side by side from year four, and most settled families drift to keeping the land once the woods thin. The realm had 1,289 people with this and 1,104 without; neither starved. One world shows only that nothing broke. In eight years of a second run, the ruler agreed to two kept woods and both stood. The land and its fish were not tried this way on a fishing site. Pictures: `docs/media/town/kept_woods.png`, `signs_and_kept_places.png`.

## Decisions

- Ways come from existing beliefs, not a new choice at founding. A new belief would be one more label; this makes the ones a family holds do something.
- The player answers families. They never set a town's attitude directly.
- A kept shore costs every fisher 5% and speeds the fish's breeding by 15%, so it can pay back over years.
- Off in older comparisons with `--no=land_ways`. An older save starts its record on the day it is first lived on, and says so.

## The land beyond the town (LW2)

Systems: `LandCompanies` (`scripts/domain/land_companies.gd`) and `FarLand` (`scripts/world/far_land.gd`). Test: `tests/land_companies_validation.gd`. Numbers: `COMPANY_*`, `VENTURE_*` and `FAR_*`. Off with `--no=land_companies`.

- **Companies at the gate.** From the second year, one comes now and then to buy the right to the town's woods or fish. One kind pays once, takes about half the timber in two years and goes, leaving stumps on the map. The other pays each year for ten and cuts so that it grows again. Kept places are never sold. Families who hold the land holy or keep it trust the ruler less for selling; takers like it.
- **A no goes somewhere.** Turned away, the company goes to the nearest place that would have it. Peoples who hold their land holy let no one in.
- **The town's own do it too.** A family of means that takes, or uses to last, asks to buy rights at another town. Timber or food comes home each month, a third of it to the town. The player gives leave, holds it to leaving enough, or refuses.
- **The world's towns have woods and fish of their own**, and a people's beliefs make its way with them. A city spares its own and draws on every place its roads reach. With no player in it, up to one wooded place in four is bare after 120 years.
- **It comes back.** A place stripped by someone's felling loses people and feeds fewer. Families from it come to the player's gate knowing whose carts took it, and a stripped town the player takes in is found with its woods gone.
- **It shows.** On the world map every town has its sign, felled country is bare ground and stumps, and a place the player's own stripped carries a struck-out tree or fish.

The world's towns are worked out again from facts, not saved. The only new fact is what the player's side felled or sent elsewhere (`front["land_felled"]`), so a world where none of this happened is as it was.

## Fish and game as goods (LW3)

System: `KeptCatch`. Test: `tests/kept_catch_validation.gd`. Numbers: `KEPT_*`. Off with `--no=kept_catch`.

Once the town has 45 days of food, fishers and hunters dry or smoke the day's catch as they land it. Dried fish is worth 2.5 times its weight in grain and smoked meat 3 times, more where the land lacks it (steppe, mountains, plains, cities) and less by the sea. Buyers come for a wagonload. It never spoils, and a town down to ten days of food opens its casks. Racks of it stand by the huts.

The first version dried what was left in the store the next day, and made almost nothing: fresh food is eaten first.

## A fishing town, played by script

World 286, a river bank where fish can feed 46 people and fields 112, seven years, a merchant's rule: 207 people, 470 dried fish sold in the last year (127 before buyers came for it by the wagonload), 1,600 coin from trade that year, no one dead of want. The town carved a fish over its doors in year 4. In an earlier ten-year game a hard eighth winter emptied the casks, 295 fish eaten. The water was still 98% whole. It is one world, and it had some farmland: a town with none has not been tried.

Pictures in `docs/media/town/`: `felled_by_a_company.png`, `felled_country.png`, `fishing_town.png`.

## What waits

- **Quarter families** count toward the town's signs, but do not hold ways yet.
- **Matched runs** of all three parts, over many worlds.
- **A town with no fields at all**, living on what it sells.
