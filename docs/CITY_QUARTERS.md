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

## What limits a city

- **Ground.** Fields spread outward as more families farm a side. What they grow is eaten by the haul home: most by cart, least by water. A town without a river or harbour stops growing far sooner than one with.
- **Work.** Families leave poor livelihoods for better paid ones, a few each month, and their callings lean on the choice.
- **Homes.** Families without one bear no children and build when they have the wood.

## Checks

- `tests/town_quarters_validation.gd`: folding conserves; the same seed plays the same; nobody and nothing appears or vanishes in a month but by a named cause.
- `tests/sim/quarter_snap.gd`: a town lived on for three years against the same families folded into a quarter, beside the same town with its luck dealt again.

## Next

Great works, by-laws, water, fire and fever at size, and drawing the quarters round the town (M4). Far towns kept as the same record (M5).
