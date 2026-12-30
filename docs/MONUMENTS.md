# Monuments, and Ages

Owner, 2026-12-30, on the stones that mark a town's kept places:

> Those are striking enough that they should be enveloped into the cultural value systems. There's something about them that I like for if the game world plays for a very long time. We may introduce something like ages.

System: `TownMonuments` (`scripts/domain/town_monuments.gd`). Drawings: `TownMonumentPainter`. Test: `tests/monuments_validation.gd`. Numbers: `MONUMENT_*` in `economy_balance.gd`, set by judgment. Off with `--no=monuments`.

## The idea

What happened is a fact. What it meant is decided by whoever writes the stone.

The game already names years by what weighed most in them (`YearNames`: "the year of the fire"). Families who lived through a heavy one ask for a stone, and the player chooses what it says. The same fire can say *"Say their names"*, *"Lay by, for it comes again"* or *"We were still here in spring"*. Each teaches the children something different.

## The four questions (`docs/LAND_WAYS.md`)

1. **Where do they come from?** From a year people name, soon after it, if at least two families feel for something that could be said of it. Where many love monuments or live with their dead, a lighter year will do. There are nine kinds of year (loss, a war won, a war lost, law and rule, a leaving, kin, a feud, work, a trade that died out), each with three readings.
2. **How do they meet people?** The words are one more thing the town lives by, beside its laws and its charter (`LivedBy`). Families who fare well beside a stone come to hold what it says; hungry ones turn against it. Those it speaks for trust the player more, and those it speaks against, less.
3. **How do they change what the world looks like?** They stand on the map, on ground nothing else is built on: a cairn, a carved post, a standing stone, a pillar in a market town, a figure in a city. Each carries the sign of what it says. A new one has flowers at its foot.
4. **What is left to later generations?** The words wear. While they can still be made out, the children ask to have them cut again, cut otherwise, or left. If the town has come to believe the opposite, they ask sooner, and may want it down. What a stone used to say stays on record. A stone no one can read goes on standing, leaning in the grass, and is wondered at: it teaches reverence for the old, whatever it once meant. Soldiers who take a town throw down what it raised to its wars and its laws, and leave its dead alone.

## Kept from spamming the map

- One a town can read, and one more for each 30 families, up to five. At most three more that no one can read; the oldest beyond that goes into somebody's wall.
- At least six tiles apart, near the heart, off the plough land where it can be.
- No more than one asking in five years, and no second stone to the same kind of year unless it was far the worse.
- The more stones there are, the less each teaches.

| | From | Costs the common store | Clear for | Unread after |
|---|---|---|---|---|
| Cairn | a camp | nothing | 30 years | 60 |
| Carved post | a camp | 12 wood | 15 | rots at 30 |
| Standing stone | a village | 12 stone | 40 | 80 |
| Pillar | a market town | 40 stone | 60 | 120 |
| Figure | a city | 150 stone, 10 tools | 90 | 180 |

## Decisions

- **The player chooses the words, not the monument.** Where it stands and how grand it is follow from the town.
- **No bonus.** A monument gives no comfort, trade or growth of its own. It changes what people believe, and beliefs already do things.
- **Great works are something else** (`GreatWorks`): a shrine or a wall does a job. A stone only says something.
- **Kept woods and shores keep their own stones** (`LandWays`). They mark a place, not a year.

## Seen in play by script

World 286, the culture road, from its 12th year to its 42nd, by the first version: 51 towns raised 110. On thirteen of them later families had the words cut otherwise, as in Garrickham, where a post to a feud said "Remember which houses these were" and, from year 30, "There is room at the table". The realm had 48,405 people with monuments and 49,141 without. One world shows only that nothing broke.

It also showed three faults, since mended: a trade's death was given the words for a trade's making, and feuds the words for weddings; nearly every village raised a post in its second year to something mild; and one town had three stones about feuds. Played again from the 12th year to the 28th with the mended rules: 30 towns raised 59, in words that fit their years. No town had more than four, and none had two in a row to the same kind of thing. The words are less varied than the rules allow: "Say their names" stood on 12 of the 59, and "There was a better way than ours" on nine of the ten to a trade that died.

Pictures: `docs/media/town/monuments_in_town.png`, `monuments_sheet.png`.

## Ages (proposed, not built)

Monuments are the first thing in the game that means more the longer a world runs, and they need something to belong to. An age would be a stretch of years people look back on under one name.

**Named from what happened, not climbed.** In most games an age is a rung: enough research, and everyone is in the next one. Here a town would enter one when what defined the last no longer holds: what it lived by, what most of its families believe, or who rules it. Nobody is told at the time. Some years later people begin to say *"in the time of the herds"* or *"under the crown"*, and the record is told in those chapters.

**What it would do:**
- An age ends living memory. Stones of an earlier age wear faster in people's minds than in the rain, and are the ones argued over.
- Families whose name was made in an earlier age are looked up to, or resented, for it.
- Buildings keep the look of the age they were raised in, so an old quarter shows that it is old.
- The world's own record gains ages from what touched many towns at once: a great war, a sickness, the fall of a crown.

**The owner's first thoughts (2026-12-30):** *"ages should probably be done by kingdom. and in that, the age of a region and the towns there of, are reflective from how that kingdom has advanced. player towns where they have no loyalty to a crown begin at the bottom."* This replaces the recommendation that each town has its own ages. Still being talked over; nothing is built.

**Designer's answer, not yet agreed:** two things were under one word. A kingdom's **age** says how far it has come. A town's **chapters** ("in the time of the herds"), as described above, say what it remembers, and stay the town's own.
- A kingdom earns its age from what its towns practise and whom they deal with, never from a research tree (`GAME_VISION.md`, Knowledge And Technology), and can lose it.
- The age reaches a town by road, trade and years under the crown, so a far border town lags behind the capital.
- A town of no crown starts at the bottom in what a crown gives (roads, law, coin, schools of a craft), not in what its families already know. It can climb by its own practice, trade and masters. Swearing to a crown is quicker and costs dues, soldiers and its own law. A nation the player founds has an age of its own.

**What waits:** the owner's word on how far a free town can climb alone. Then, for monuments: settlers taking their old town's words with them, the stones of other towns on the world map, and matched runs.
