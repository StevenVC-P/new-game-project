# City quarters

How a town becomes a city (M3, 2026-12-26). This replaces the weighted household records of `docs/archive/GROUPED_FAMILIES_BRIEF.md`.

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

## Houses of influence

Owner, 2026-12-29: "some named families in larger towns/cities, that influence culture, military, economy. But those families can rise and fall in influence." `HouseInfluence`, test `house_influence_validation.gd`. From 24 families, the lines a town already knows (great families, and those who speak for a quarter) each stand somewhere in three spheres:

| Sphere | A house counts for | The house that leads |
|---|---|---|
| **Beliefs** | how many neighbours think well of it, a quarter that looks to it, the Speaker's place | teaches what most of its homes hold, as a law does, while homes do well; in hungry years people turn from it (`LivedBy`) |
| **Trade** | what it holds of all that families own, a quarter it speaks for, a right to a trade | draws families looking for work to its trade, and everyone at that trade learns it faster, in the quarters too |
| **Arms** | skill at arms, watch posts kept, fights won and lost with its people in the line | steadies the town's line when its people stand in it, and quickens the drill |

- **Rise and fall.** Each measure is a share of what the town's named families have, so one house rises as another falls. Standing goes an eighth of the way each month to what a house has, so a lost year shows and a lucky month doesn't. The page says which way each has gone in a year, and what did it. A change of lead is told in the town's story.
- **No help for the house itself.** Leading moves other people. Those it draws into its trade share its market, and a fight lost with it in front counts for more than one won.
- **What the player moves.** Naming a Speaker lifts that family's house in beliefs, giving a right lifts one in trade, and who keeps the watch and is drilled decides who counts in arms. In a town without quarters no house usually leads in beliefs until there is a Speaker.
- **Every number** is in `EconomyBalance` (`HOUSE_…`). The effects are the part `house_influence` of `WholeWorld`: `--no=house_influence` in `campaign.gd` plays without them.
- **The measure, its marks set before any run (2026-12-29):** worlds 275 to 280 (used), the trade and conquest roads, ten years, with and without: 24 games. The effects may stay on if (1) the middle pair has no worse than 10% fewer people, (2) no more towns die with them than without, (3) no more than half a point more family-days are hungry in the middle pair, and (4) some lead changes hands in at least half the games that have houses. Otherwise they ship off, and the page's reading of the houses stays.
- **First result (fe9cd0f): three marks of four.** People in the middle pair the same (+0.0%; 4 pairs fewer, 3 more, from -6% to +15%), no town dead in either, hunger the same (worst pair +0.2 points). A lead changed hands in 5 of 11 games with houses, one short of the mark. Most of these towns had only just passed 24 families at year ten, so the houses had a year or two.
- **Second measure, set before it was run:** the same four marks at twenty years, on worlds 281 to 284 (used), both roads, with and without: 16 games. No number of the rule was changed between the two.
- **Second result (a977998): all four marks, so the effects stay on.** People in the middle pair +3.1% (4 pairs more, 3 fewer, from -22% to +24%; how much of that spread is luck wasn't measured), no town dead in either, hunger the same in the middle pair (worst pair +0.7 points of family-days, the same pair that lost 22%). A lead changed hands in 7 of 7 games with houses, each sphere's being won 1 to 6 times. Eight pairs can't rule out a cost of a few in a hundred.

## Who lives here

![The page in a city of 2,842 families, its two halves side by side](media/families/city_2842_families.jpg)

The same page in a town of 50: `media/families/town_50_families.jpg`. The city was built up from an old save for the picture; it wasn't played.

A small town's Families page has one card (`TownDemographics.get_card`). From 13 families, or once there is a quarter, the page is by groups, not a list: who needs the player, the houses of influence, everyone in tables, the old town's families folded by their work, and each quarter. The tables (`TownDemographics.get_tables`) count the named families and the quarters together:

- **Born or raised here,** and where each home came from: raised here, with the founders, or from a town in the world by its name (`TownOrigins`). A cohort keeps `origins` ({place: homes}) and deals them out as its families split, marry, die out and arrive. Counting takes no lot from the town's own dice, so a town plays as it would uncounted. In older saves, homes in quarters from before are said to be from "before anyone counted".
- **Work and skill,** by trade, with how well a family at it usually knows it. A cohort knows only its families' skill together.
- **Ages** of people, and families by where they are in life.
- **How they live:** settlers, established or prosperous, and who went hungry or cold.
- **Beliefs,** and what families make of the player. A cohort has one mood, so all its families are counted by it.
- **Who would fight:** those called to the shield, who hold with arms or would rather have peace, and how many are drilled, keep the watch or are wounded. The militia and the watch still come only from the old town.

## What limits a city

- **Ground.** Fields spread outward as more families farm a side. What they grow is eaten by the haul home: most by cart, least by water. A town without a river or harbour stops growing far sooner than one with.
- **Work.** Families leave poor livelihoods for better paid ones, a few each month, and their callings lean on the choice.
- **Homes.** Families without one bear no children and build when they have the wood.
- **Newcomers.** Only so many people leave the world's towns in a year (`WorldTowns.count_on_the_roads`), and the player's towns share them. A greater town is heard of farther off. A village can double by newcomers; a city grows by its own children. Before this (2026-12-28) every town drew 8% of its own size a year, whatever its size, from nowhere.

## On the map

A quarter is counts, so where its homes stand is worked out for drawing only (`QuarterPlan`), from the counts, the planet's own land beside the core map, and the town's seed. A home keeps its place as more are built. It reads the counts once a day and changes the picture only when a roof is added.

- **A roof stands for one family up to 60 homes**, and for more and more past that (about 18 families a roof in a quarter of 12,000). The card has the true count.
- Lanes follow the land round a green and a well; workshops stand by what the quarter lives by; fields go on the best ground past the last home; woods are felled as it grows. From 150 roofs it is drawn as a city.
- **A city's middle** (2027-01-01, `CityPainter`; before it, a great quarter was a village with more huts): a paved square with stalls, paved streets leading off it, town houses of two and three floors with bare yards between, a few great houses behind for the rich, then ordinary homes, then gardens. Quarters beside the old town have the most town houses. Folds and woodyards keep to the edge.
- **What it is known by from afar,** each for a reason in who lives there (`QuarterPlan.choose_marks`): a temple where a quarter of the town holds a belief of faith, an inn, a market hall where enough live by a craft, a guildhall where a third do, and a belfry from 150 roofs. They are pictures: they do nothing in the simulation, and the great works stay the player's.
- The land is made a few milliseconds a frame and the layout on a worker thread (2.5 s for thirty quarters), so opening a city never holds up a frame. Thirty quarters are 52,000 pictures and 7 ms on the graphics card.
- `TownQuartersLayer` draws it and widens the camera's land (`TownMapView.board`). The core map keeps its own tiles, clicks and cards; a click on a quarter opens the community page.

## Checks

- `tests/quarter_plan_validation.gd`: no two quarters or homes share ground, nothing stands on the core or in the river, homes keep their places. Pictures: `tests/visual/quarters_capture.gd`.

- `tests/quarter_houses_validation.gd`: a voice rises with nobody and nothing made up, its quarter follows it, and it can fall.
- `tests/town_quarters_validation.gd`: folding conserves; the same seed plays the same; nobody and nothing appears or vanishes in a month but by a named cause.
- `tests/sim/quarter_snap.gd`: a town lived on for three years against the same families folded into a quarter, beside the same town with its luck dealt again.

## Next

Far towns kept as the same record (M5). Fire, fever, laws and great works: `LAWS.md`.
