# City quarters

How a town becomes a city (M3, 2026-12-26). This replaces the weighted household records of `GROUPED_FAMILIES_BRIEF.md`.

## Why not grouped records

- **Room runs out before speed does.** The town's own map stops taking homes long before a thousand families, so counting several families as one never makes a city.
- **It would touch about 169 loops** over households, each a chance to change how a small town plays.

## What a quarter is

The town the player knows by name (the core) stays exactly as it is, family by family. Beyond it the town opens **quarters**, one side at a time. Each is on real ground: north, east, south and west differ in fields, woods, grazing, stone and water, read from the region round the town.

A quarter holds its families by **livelihood** (fields, water, herds, woods, tools, cloth, stone, crafts). Each livelihood is a **cohort**: families by stage of life with their children, their goods, purse, skill, trust, hardship, and how many hold each value.

- **Folding a household in conserves** its people, goods and values exactly. Unfolding takes a real family's worth back out.
- **Luck stays.** Births, weddings, deaths, departures and moves are drawn from the town's seed for the number of families at stake, so a cohort of two smiths can lose both.
- **They live by the core's rates:** the same stages of life, birth chances, food, fuel, upkeep and yields (`tests/sim/vital_rates.gd` measures these).

## Who goes there

Couples and newcomers the core has no home for. Until a side is opened they wait, as before. The player decides **which side opens and when**. Families decide the rest.

Once there are quarters, the first ground holds 48 families in comfort. Past that a few a month move out: first those with no workplace, then the newest of a trade the old town has plenty of. Office-holders and the keepers of a craft's ways stay. So the families the player knows by name stay few enough to know.

## Families of note

Owner's suggestion, 2026-12-26: powerful or wealthy families should still show in a city. `QuarterHouses`:

- **Kin.** A family that leaves the old town keeps its line. Each quarter counts its homes of the lines the town knows, and they thrive and die out with the quarter, so a founder's name can come to be hundreds of homes. They count toward a great family (`GreatFamilies`).
- **Voices.** A quarter of 60 families or more brings one of its own forward: one grown rich where a trade keeps its homes well, or one its neighbours trust where none does. It takes a house in the old town and is lived in full, as every named family is. The rich hold eight times what their neighbours do, **taken from what those neighbours hold**, and buy a house if none is empty.
- **What it means for the player.** A quarter's feeling follows its voice's, a twentieth of the way each month. Petition, family and quarter cards say whom a family speaks for. So answering one family can turn a thousand.
- **No protection.** One that comes down in the world speaks for nobody, and may have to leave the old town.

**Who lives here** (`TownDemographics.get_card`, top of the Families page) counts everyone by work, age, home and belief from founding day, in the same words at eight families and at a hundred thousand people. Past a hundred families it gives shares.

## What limits a city

- **Ground.** Fields spread outward as more families farm a side. What they grow is eaten by the haul home: most by cart, least by water. A town without a river or harbour stops growing far sooner than one with.
- **Work.** Families leave poor livelihoods for better paid ones, a few each month, and their callings lean on the choice.
- **Homes.** Families without one bear no children and build when they have the wood.
- **Newcomers.** Only so many people leave the world's towns in a year (`WorldTowns.count_on_the_roads`), and the player's towns share them. A greater town is heard of farther off. A village can double by newcomers; a city grows by its own children. Before this (2026-12-28) every town drew 8% of its own size a year, whatever its size, from nowhere.

## On the map

A quarter is counts, so where its homes stand is worked out for drawing only (`QuarterPlan`), from the counts, the planet's own land beside the core map, and the town's seed. A home keeps its place as more are built. It reads the counts once a day and changes the picture only when a roof is added.

- **A roof stands for one family up to 60 homes**, and for more and more past that (about 18 families a roof in a quarter of 12,000). The card has the true count.
- Lanes follow the land round a green and a well; workshops stand by what the quarter lives by; fields go on the best ground past the last home; woods are felled as it grows. From 150 roofs it is drawn as a city: rows wall to wall, yards trodden bare.
- The land is made a few milliseconds a frame and the layout on a worker thread (2.5 s for thirty quarters), so opening a city never holds up a frame. Thirty quarters are 55,000 pictures and 6 ms on the graphics card.
- `TownQuartersLayer` draws it and widens the camera's land (`TownMapView.board`). The core map keeps its own tiles, clicks and cards; a click on a quarter opens the community page.

## Checks

- `tests/quarter_plan_validation.gd`: no two quarters or homes share ground, nothing stands on the core or in the river, homes keep their places. Pictures: `tests/visual/quarters_capture.gd`.

- `tests/quarter_houses_validation.gd`: a voice rises with nobody and nothing made up, its quarter follows it, and it can fall.
- `tests/town_quarters_validation.gd`: folding conserves; the same seed plays the same; nobody and nothing appears or vanishes in a month but by a named cause.
- `tests/sim/quarter_snap.gd`: a town lived on for three years against the same families folded into a quarter, beside the same town with its luck dealt again.

## Next

Far towns kept as the same record (M5). Fire, fever, laws and great works: `LAWS.md`.
