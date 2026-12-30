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
3. **How do they change what the world looks like?** Woods, fish and game thin or recover by how they are used. Kept places stand on the map with posts, cloth and a stone; opened ones keep a fallen post and the stone. A town carves what it lives by over its doors and on its hall: fish, sheaves, rams, trees, picks, hammers, shuttles, pots, or its own country's beast (elk or bear in the cold; stag, boar or bear between; boar or heron in the warm). The custom spreads from the families who do that work to the whole town over ten years, and changes only after eight years, when the town's living has changed.
4. **What does it leave to others and to later generations?** Community shows what still stands against the founding, and how homes founded by the town's children see the land. A taker goes when its stock falls under 35%, and leaves the town with what is left.

## Seen in play by script

World 286, one town, twelve years, the culture road: all four ways live side by side from year four, and most settled families drift to keeping the land once the woods thin. The realm had 1,289 people with this and 1,104 without; neither starved. One world shows only that nothing broke. In eight years of a second run, the ruler agreed to two kept woods and both stood. The land and its fish were not tried this way on a fishing site. Pictures: `docs/media/town/kept_woods.png`, `signs_and_kept_places.png`.

## Decisions

- Ways come from existing beliefs, not a new choice at founding. A new belief would be one more label; this makes the ones a family holds do something.
- The player answers families. They never set a town's attitude directly.
- A kept shore costs every fisher 5% and speeds the fish's breeding by 15%, so it can pay back over years.
- Off in older comparisons with `--no=land_ways`. An older save starts its record on the day it is first lived on, and says so.

## What waits (LW2)

- **The city's far-off care.** A city keeps its own regions' woods and buys timber from elsewhere, so a neighbour's woods fall (joins `TradeWake`).
- **Companies.** One offers to buy felling or fishing rights: one kind means it to last, another takes and moves on.
- **Other towns.** Signs and views in the world's other towns, so a traveller sees them.
- **Fish and game as goods of their own.** Salted fish is only "food" today, so a fishing town's money is in salt, furs and lamp oil.
- **Quarter families** count toward the town's signs, but do not hold ways yet.
