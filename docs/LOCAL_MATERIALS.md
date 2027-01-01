# Local Materials

Built 2027-01-01 from the owner's note: "the looks shouldn't just come from climate, but from the materials used, this is where we should consider how flexible we can be on materials to build housing, and doing different tree and stone variety. some of which can simply be colored differences, but also hard woods vs soft woods and something similar with stones."

On in every town (`LocalMaterials`, switch `local_materials`, off with the meta `no_local_materials`). Pictures: [every material](media/town/building_materials.png), [the six climates](media/town/building_village_climates.png), [the trees](media/town/trees_by_climate.png).

## The idea

A town is built of what its land gives, and looks like it. The land decides what is there; what families fell, quarry and choose decides what stands. Wood and stone stay **one good each** in the stores and the market: the kind belongs to what is built.

## Woods

Each climate has one hardwood and one softwood, growing in stands on the map, so a player can see which they are about to fell.

| Climate | Hardwood | Softwood | Hard, of all |
|---|---|---|---|
| Temperate | oak | pine | 70% |
| Cold | birch | spruce | 25% |
| Warm | chestnut | cypress | 55% |
| Steppe | elm | poplar | 45% |
| Desert | acacia | palm | 60% |
| Tropical | teak | palm | 70% |

The store remembers what was felled as a share (`City.hardwood_share`), and each building takes its wood out of its own kind. A family with both to hand chooses by its values and how pressed it is. With only one in store, it builds of that.

## Stone

The country's rock follows its plates: basalt where the fires brought copper, granite where old mountains left tin, and elsewhere granite, slate, sandstone or limestone over wide country (more sandstone in dry lands). Limestone deposits give limestone in any of them. The rock also colours the outcrops on the town map. A town keeps the rock it was founded on in its climate (`rock`); an older save works one out from its place.

## Earth

Walls of earth need a third of the wood and nothing else, and are the most work of all. Families build of it where the land is short of trees (under 40 standing timber for each home), instead of settling for a hut. The player can choose it on the Planning page anywhere.

## What each is like

Against plain timber or stone as they were before, for everything with walls (not wells or fields). The numbers are judgment, in `EconomyBalance` under Local materials.

| | Work to raise | Between repairs | Firewood in a home | Broken by a quake |
|---|---|---|---|---|
| Hardwood frame | +15% | 20% longer | as before | 25% less |
| Softwood logs | 10% less | 10% shorter | 8% less | as before |
| Hard stone (granite, basalt, slate) | +15% | 20% longer | as stone | 40% more; 25% dressed |
| Soft stone (sandstone, limestone) | 10% less | 10% shorter | as stone | the same as hard |
| Brick | as before | as before | as stone | 50% more |
| Earth | +70% | as timber; 25% shorter where it rains | 15% less | 80% more |

After a quake, families think twice about anything but timber while it is the last thing that struck the town.

## What the player sees

- The founding survey says what grows there and what the rock is.
- Planning names the share of hardwood in store and the stone, and offers Earth.
- A building's card says what it is built of and what that is good for.
- On the map: frames of hardwood with plaster between, log walls of softwood, canes of palm, and stone, brick and earth in their own colours. Roofs follow the climate and the wall: turf in the cold, tile in the warm, flat in the desert, woven palm in the tropics.

## Measured

48 matched towns with nobody leading them, six years, the same seeds with it on and off (2027-01-01, commit `ac1bd56`; the run's size was fixed first and the numbers were not changed after). Five kinds of land, and the eight sites of the pool with the fewest woods.

| | Off | On |
|---|---|---|
| Towns doing well at year 6 | 24 of 48 | 24 of 48 |
| People, the middle town | 17 | 21.5 |
| Deaths, all towns | 175 | 205 |
| Days short of food, the middle town | 235 | 205.5 |
| Broken economy rules | 0 | 0 |

Ten towns were larger by five people or more, seven smaller (from 42 fewer to 83 more; sign test p = 0.63): **no effect that can be told from luck.**

By land the towns doing well went from 8 to 6 (balanced), 5 to 7 (fertile valley), 2 to 4 (forested), 2 to 1 (marginal), 2 to 1 (fewest woods), and stayed at 5 (rocky highland). With eight towns each, none of these says anything by itself.

- **Earth did not rescue bare land.** On the sites with the fewest woods, 6 of 8 towns were gone without it and 6 of 8 with it. They had half a house of earth each. Food and tools end those towns, not walls.
- **Nobody led these towns,** so they say nothing about a player who picks a stand to fell or a material to build in.
- In 16 foundings played for a year by the stand-in player, 16 families left from hardship with it on and 20 with it off.
- Measured before wells were left out of it: until then a well took up to 15% more work or 10% less by the wood of its frame. Nothing else in the rules has changed since.
- No quake was looked for in them: the quake numbers are untested judgment.

## Not built

- Hardwood as better firewood. Every stand burns alike.
- Trade in kinds: a town of pine can't buy oak, or sell its granite as granite. It fits FW4 (a town's exports from its land and its people's gifts).
- Mixed walls: a stone ground floor under a timber one.

## Where it lives

`scripts/domain/local_materials.gd` (the rules), `scripts/visuals/town_map/building_look.gd` (colours and roofs), `TownNaturePainter.KINDS` (the trees). Test: `tests/local_materials_validation.gd`. Look at `tests/visual/materials_capture.gd` after any change to the drawing. A new wood or stone needs a line in `WOODS_OF` or `ROCKS`, a colour in `BuildingLook`, and a tree in `KINDS`; the test fails without them.
