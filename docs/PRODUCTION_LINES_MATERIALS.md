# Production Lines: Every Other Material

**Status:** the design (2026-12-22). Much of it is built since: [PRODUCTION_LINES_AS_BUILT.md](PRODUCTION_LINES_AS_BUILT.md) wins where they differ, and "Now", "Off" and "New" below are as of that day.
**Companion to** [PRODUCTION_LINES_MAP.md](PRODUCTION_LINES_MAP.md), which does this for wood. This gives stone, clay, metal, crops, animals, fibres, and salt and fish the same treatment, and expands that map's section 5.
**History:** the traditions named here are from general knowledge. The `historian` agent checks them before any numbers are set.

## 1. The rules every line follows

Owner direction, 2026-12-22: no town is expected to run every line, whatever its size. What one town makes one way, another town meets with other products.

1. **A need asks for a job, not a product.** "Keep food through winter" is met by pots, casks, smoke, salt or a dry cellar. Section 9 lists the jobs.
2. **Every line starts by hand.** The rough version needs no tools and no other line.
3. **Later stages improve and never block.** A missing advanced input makes a product slower, plainer or shorter-lived. It never stops a basic one.
4. **By-products come free with the main job.** They need no extra family.
5. **Two or three inputs at most.** Lasting things (ovens, millstones, bellows, looms) are part of building the workshop, not used up daily.
6. **Something comes back.** Each line's end should help a basic trade, so industries strengthen each other.

In the tables, **Now** is in normal play, **Off** is built and switched off, and **New** is not built.

---

## 2. Stone and lime

**The split:** loose stone picked by hand against blocks cut from the deposit.

| Raw good | Where | Gathered by | Direct uses | Becomes |
|---|---|---|---|---|
| **Fieldstone** (New; today's stone pit gives blocks) | Fields, hillsides, outcrop edges | By hand; clearing a field also gives some | Dry walls, footings, hearths, cobbles | Lime, if it is limestone |
| **Stone blocks** (Now) | Heart of a stone deposit | Quarry with tools; iron tools cut faster | Rough stone buildings | Cut stone, paving |
| **Limestone** (Now, as a place) | Some outcrops | Quarry or pit | Building stone | Lime |

**Free with the work:** cutting blocks leaves **rubble** (road beds, wall fill, more lime).

```text
STONE
 ├── Fieldstone / rubble ──► Dry walls, terraces, road beds, cobbles
 ├── Limestone + small wood ──► LIME
 │     ├── Mortar ──► Dressed stone
 │     ├── Plaster and whitewash ──► Dry, clean walls for clay and timber homes
 │     └── Tanning, glass, sweetening sour fields
 └── Blocks ──► CUT STONE
       ├── Millstones and grindstones ──► Flour; sharper, longer-lasting tools
       ├── Dressed stone (+ mortar) ──► Homes, halls, walls, bridges
       ├── Paving ──► Streets
       └── Carving ──► Statues, monuments
```

| Tradition | Materials | Land | Culture pull | Role |
|---|---|---|---|---|
| **Dry stone** | Fieldstone only | Treeless hills | `self_reliant`, `simple_living` | No fuel, no mortar; slow to raise |
| **Terraced hillsides** | Fieldstone + labour | Steep, warm slopes | `communal_labor`, `soil` | Makes farmland where there was none |
| **Mortared masonry** | Cut stone + mortar | Limestone with woods near | `perfectionist`, `keepers_of_craft` | Lasting, warm homes |
| **Great works** | Dressed stone + carving | Rich quarries | `monument_makers`, `proud`, `devout` | Pride, and a reason to be known |

**Land choice:** burning lime eats wood. A limestone town short of trees must choose between warmth and mortar, or buy one of them.
**Gives back:** terraces and lime to farms, grindstones to every tool user, paving to hauling.
**Ends a dead end:** paving stones, which nothing uses today.

---

## 3. Clay, sand and glass

**The split:** raw earth used unfired against fired clay. Firing costs wood, so dry or treeless places build without it.

| Raw good | Where | Gathered by | Direct uses | Becomes |
|---|---|---|---|---|
| **Common clay** (Now, underfoot) | By rivers and lakes | By hand | Daub, mud brick, floors, ovens | Bricks, tiles, rough pots |
| **Fine clay** (New) | The heart of good clay beds | Potter's digging | None | Glazed ware, crucibles |
| **Sand** (New) | Riverbanks and coasts | By hand | Mortar, floors | Glass |

**Free with the work:** broken pots and bricks become **grog**, which strengthens new clay and hardens floors.

```text
CLAY AND SAND
 ├── Unfired ──► Daub, mud brick, rammed earth ──► Homes with almost no wood
 ├── Fired (+ small wood)
 │     ├── Rough pots ──► Cooking, jars that keep food
 │     ├── Bricks ──► Homes, ovens, kilns, chimneys
 │     ├── Tiles and pipes ──► Fire-safe roofs, drained fields and streets
 │     └── Fine ware (+ ash glaze) ──► Sealed jars, tableware, export
 └── Sand + potash + lime ──► GLASS ──► Windows, bottles, lamps
```

| Tradition | Materials | Land | Culture pull | Role |
|---|---|---|---|---|
| **Mud brick and rammed earth** | Clay + straw, sun-dried | Warm and dry | `thrifty`, `communal_labor` | No fuel; suffers in rain and floods |
| **Fired brick** | Clay + small wood | Clay valleys with woods | `town_loving`, `steady` | Lasting and fire-safe |
| **Ash-glazed ware** | Fine clay + wood ash | Clay with forest | `keepers_of_craft`, `muse` | Sealed storage and a famous export |
| **Glassmaking** | Sand + potash + lime | Coast or river near woods | `curious`, `lavish` | City luxury that also saves winter fuel |

**Land choice:** pots and bricks dig the same beds, and clay by the river is also good farmland.
**Gives back:** jars to food, drains to wet fields, better ovens and kilns to every trade that uses fire.

---

## 4. Metals and coal

**The split:** easy surface ore against deep ore, and soft metals against iron.

| Raw good | Where | Gathered by | Direct uses | Becomes |
|---|---|---|---|---|
| **Bog and surface ore** (New as bog ore; pits on ore are Off) | Marshes, outcrop edges | By hand; small amounts | Red ochre pigment | Iron, slowly |
| **Deep ore** (Off) | Heart of an iron deposit | Mine; beams make it safer and deeper | None | Iron |
| **Copper and tin** (New) | Different hills, rarely together | Pit, then mine | Copper ornaments | Bronze |
| **Coal** (New) | Its own seams | Pit, then mine | Hearths, lime and brick kilns | Forge fuel |

**Free with the work:** smelting leaves **slag** (road beds). Mines bring up **stone rubble**.

```text
METAL
 ├── Ore + charcoal ──► BAR IRON
 │     ├── Nails, hinges, hoops, tires ──► Buildings, casks, carts
 │     ├── Iron tools ──► Every trade: last longer, work faster
 │     ├── Ploughshares, sickles, shears ──► Food and wool
 │     └── Long firing with charcoal ──► STEEL ──► Fine edges, springs, arms
 ├── Copper + tin ──► BRONZE ──► Tools without iron, bells, fittings
 └── Coal ──► Heat for kilns, forges and homes where woods are gone
```

| Tradition | Materials | Land | Culture pull | Role |
|---|---|---|---|---|
| **Wood, stone and bone tools** | No metal | Anywhere | `old_ways`, `simple_living` | The floor: always works, wears out fast |
| **Bog-iron smelting** | Surface ore + charcoal | Wet woodland | `self_reliant`, `deep_earth` | Small, local iron for a forest town |
| **Bronze casting** | Copper + tin | Rarely one town alone | `cosmopolitan`, `road` | Lives on trade between two places |
| **Mountain ironworks** | Deep ore + charcoal or coal | Ore hills with woods | `forge_bench`, `industrious` | Feeds a whole region |
| **Master smiths** | Bought bar iron | Any town with skill | `perfectionist`, `teachers` | No ore needed; sells skill, not metal |

**Land choice:** iron eats forests through charcoal. Coal saves the woods but adds another mine to keep.
**Differs from the wood map:** leather bellows and mine beams **improve** iron and are never required. Tool shortage is the main known cause of town collapse, so iron can't wait on two more lines.
**Gives back:** the most of any line. Every trade works better with iron.

---

## 5. Crops and food

**The split:** food eaten as picked against crops that keep and can be worked.

| Raw good | Where | Gathered by | Direct uses | Becomes |
|---|---|---|---|---|
| **Vegetables and pulses** (Now) | Gardens near homes | By hand | Eaten fresh; pulses rest the soil | Pickles |
| **Grain** (Now) | Fields | Farm with tools | Porridge, seed, feed | Flour, malt |
| **Fruit, nuts, honey** (New) | Orchards, hedges, wood edges | By hand; trees take years | Eaten fresh | Dried fruit, cider, wax |
| **Oil crops** (New) | Olives in warm dry land; flax and rape in cool | Farm | Feed | Oil |

**Free with the work:** harvest gives **straw** (thatch, daub, mud brick, bedding). Milling gives **bran** (feed). Brewing gives **spent grain** (feed) and **yeast** (better bread).

```text
CROPS
 ├── Garden food ──► Eaten fresh, pickled (+ salt or vinegar)
 ├── Grain
 │     ├── Porridge ──► No workshop at all
 │     ├── Hand quern, then mill (+ millstones) ──► FLOUR ──► Bread, ship's biscuit
 │     └── Malt ──► Ale ──► Festivals, safe drink in crowded towns
 ├── Orchards ──► Dried fruit, cider, vinegar; honey and wax
 └── Oil crops ──► Cooking, lamps, soap, wood finish
```

| Tradition | Crops | Land | Culture pull | Role |
|---|---|---|---|---|
| **Bread and ale** | Wheat, barley, rye | Cool to mild plains | `soil`, `festive` | Needs a mill and ovens; feeds towns well |
| **Paddy rice** | Rice in flooded fields | Warm, wet lowland | `communal_labor`, `lawful` | Very high yield, shared water, heavy labour |
| **Maize, beans and squash** | Grown together, maize soaked in lime | Warm hills | `sharing`, `old_ways` | Rests its own soil; uses lime |
| **Olive, vine and grain** | Mixed slopes | Warm and dry | `cosmopolitan`, `lavish` | Oil and wine to sell, grain to buy |
| **Oats, roots and dairy** | Hardy crops + herds | Cold or poor soil | `thrifty`, `rooted` | Little surplus, very steady |

**Land choice:** fields tire when cropped without rest (Now). Pulses, manure, lime, fallow and river silt are different ways to answer that.
**Gives back:** a food surplus is what frees families for every other line. This tree sets how specialised a town can be.

---

## 6. Animals and game

**The split:** what an animal gives alive, year after year, against what it gives once.

| Source | Alive | Once |
|---|---|---|
| **Sheep and goats** (sheep Now) | Wool, milk, manure | Meat, hides, tallow, horn |
| **Cattle and oxen** (New) | Milk, pulling, manure | Meat, large hides, tallow, horn |
| **Pigs** (New) | Clear scraps and acorns | Meat, lard, bristles |
| **Poultry** (New) | Eggs, feathers | Meat |
| **Horses, mules, camels** (New) | Pulling, carrying, riding | Hides |
| **Wild game** (Now, as food) | None | Meat, furs, hides, sinew, antler |

**Free with the work:** hides, tallow, bone and horn come with every cull or hunt. Manure already restores nearby fields (Now).

```text
ANIMALS
 ├── Milk ──► Butter; CHEESE (+ salt) ──► Food that keeps and travels
 ├── Hides (+ bark or fat or smoke) ──► LEATHER ──► Boots, harness, bellows, shields
 ├── Furs ──► Winter clothing with no loom; luxury trade
 ├── Tallow ──► Candles, axle grease, soap (+ potash)
 ├── Bone, horn, sinew ──► Needles, combs, glue, bows
 └── Pulling power ──► Ploughs, carts, mills
```

| Tradition | Materials | Land | Culture pull | Role |
|---|---|---|---|---|
| **Moving herds** | Sheep, goats, horses | Dry grassland | `open_country`, `wanderlust` | Felt, leather and cheese; little farming |
| **Mixed farm** | Oxen, pigs, poultry | Fertile plains | `soil`, `steady` | Animals feed fields and fields feed animals |
| **High pasture dairy** | Cattle, goats | Mountains | `self_reliant`, `rooted` | Turns grass into cheese to sell |
| **Woodland hunting** | Game, furs, pigs on acorns | Deep forest | `forest`, `free_spirited` | Furs and leather; depends on keeping the woods |

**Land choice:** oxen plough more land but eat from it. Felling woods for logs costs furs, game and acorns.
**Bark isn't the only way to tan:** smoke or fat makes softer leather, so treeless herders still have it.
**Gives back:** pulling power and manure to farms, harness to transport, bellows to forges.

---

## 7. Fibres and cloth

**The split:** short everyday fibres against long fine ones. The simplest clothing needs no loom.

| Raw good | Where | Gathered by | Direct uses | Becomes |
|---|---|---|---|---|
| **Coarse wool** (Now) | Any flock | Shearing | Worn raw (Now), stuffing | Felt, blankets |
| **Fine wool** (New) | Well-kept flocks on good pasture | Shearing with iron shears | None | Fine cloth |
| **Flax and hemp** (New) | Moist fields near water | Farm, then soaking | None | Linen, rope, sails |
| **Cotton** (New) | Warm, watered land | Farm; much picking | Stuffing | Light cloth |
| **Silk** (New) | Mulberry groves | Patient household work | None | Luxury cloth |

**Free with the work:** flax gives **linseed oil**, wool gives **grease** for leather and skin, and worn cloth gives **rags** for paper.

```text
FIBRES
 ├── Wool ──(no loom)──► FELT ──► Tents, boots, hats
 ├── Any fibre ──► YARN
 │     ├── Hand loom, then weaver's shed ──► CLOTH ──► Clothing, bedding, sacks
 │     ├── Finishing (+ ash lye, dyes, water power) ──► Fine and dyed cloth
 │     └── Heavy weave ──► Sails, tents, wagon covers
 ├── Hemp and flax ──► ROPE and nets ──► Boats, fishing, cranes, mines
 └── Rags ──► Paper ──► Records, books
```

| Tradition | Materials | Land | Culture pull | Role |
|---|---|---|---|---|
| **Hides and furs** | Hunting or herds | Cold or wooded | `forest`, `simple_living` | Warm at once; limited by animals |
| **Felt** | Wool, water, labour | Grassland | `wanderlust`, `communal_labor` | Warm cloth and homes without a loom |
| **Woollen towns** | Wool, water, dyes | Hills with streams | `loom`, `industrious` | A city's work for many families |
| **Linen and rope** | Flax, hemp | Wet lowland and coast | `water`, `steady` | Clothes the summer, rigs the boats |
| **Cotton and silk** | Warm-land crops | Warm, watered | `lavish`, `cosmopolitan` | Light, precious and easy to carry far |

**Land choice:** fibre fields take food land, and soaking flax fouls drinking water.
**Gives back:** nets to fishers, rope and sails to transport, sacks to grain, warmth that saves wood.

---

## 8. Salt, fish and water

**The split:** eaten today against kept for winter. Salt links the two, but there are ways without it.

| Raw good | Where | Gathered by | Direct uses | Becomes |
|---|---|---|---|---|
| **Fresh fish** (Now) | Rivers, lakes, coast | Weir, then fisher's hut and boats | Eaten fresh | Dried, smoked, salted fish |
| **Shellfish and seaweed** (New) | Shores | By hand | Food; seaweed feeds fields | Lime from shells |
| **Sea salt** (New) | Coasts | Sun pans in warm land, boiling in cool | Seasoning, preserving | Trade |
| **Rock salt and brine** (New) | Rare inland places | Mine or well | Same | Trade |
| **Reeds and peat** (New) | Marsh | By hand | Thatch, mats; fuel | Baskets |

**Free with the work:** fish give **oil** (lamps, leather), **bones and scraps** (field dressing) and **glue**.

```text
WATER
 ├── Fish ──► Dried in cold wind; smoked (+ small wood); salted (+ salt); fermented sauce
 ├── Salt ──► Fish, meat, cheese, pickles, hides ──► Inland trade
 ├── Shells ──► Lime where there is no limestone
 ├── Marsh ──► Thatch, mats, baskets, peat for the hearth
 └── Moving water ──► Mills, water power, boats
```

| Tradition | Materials | Land | Culture pull | Role |
|---|---|---|---|---|
| **Wind-dried fish** | Fish + cold air | Cold coast | `thrifty`, `daring` | Keeps for long with no salt and no fuel |
| **Smokehouses** | Fish or meat + small wood | Wooded rivers | `forest`, `steady` | Uses poor wood; shorter keeping |
| **Salt and cask** | Fish + salt + casks | Coast that trades | `coin_minded`, `water` | The great export; joins three lines |
| **Marsh living** | Reeds, peat, eels, fowl | Wetlands | `adaptable`, `self_governing` | Heat and homes with no trees |

**Land choice:** fish run out when overfished (Now). Boiling salt eats wood; sun pans need warm, dry coast.
**Gives back:** preserved food to every town, field dressing to farms, power to mills.

---

## 9. One job, many answers

This table is how the owner's rule works in play. Every kind of land has an answer to each basic job, and no land has the best answer to all of them.

| Job | Forest | Clay valley | Hills and ore | Grassland | Coast and marsh |
|---|---|---|---|---|---|
| **Shelter** | Logs, timber frame | Daub, brick | Dry or mortared stone | Felt tents, turf | Stilt homes, reeds |
| **Heat** | Firewood | Small wood, straw | Coal, little wood | Dried dung | Peat, driftwood |
| **Keep food** | Smoke, casks, bark boxes | Jars | Cold cellars | Cheese, dried meat | Salt, wind-drying |
| **Clothing** | Furs, leather | Linen | Wool | Felt, leather | Linen, wool |
| **Tools** | Bog iron, wood | Bought iron | Own iron | Bone, bought iron | Bought iron, shell |
| **Moving goods** | Sleds, rafts | Carts, barges | Pack frames, mules | Horses, wagons | Boats |
| **Household goods** | Turned and carved wood | Pots | Stone and metalware | Leather, rugs | Baskets, mats |
| **Sells** | Planks, casks, pitch, furs | Grain, pots, tiles | Iron, cut stone, millstones | Wool, cheese, horses | Salt, fish, rope |
| **Wants** | Grain, iron, salt | Iron, timber, salt | Grain, cloth | Grain, iron, timber | Timber, iron, grain |

Dried dung, driftwood, cellars and turf are answers added here that neither map covers as a line.

## 10. What makes this work in the game

- **Needs by job.** Household goods already accept several products, and homes can already be timber, stone, brick or dressed stone. Food keeping, heat, tools and moving goods would need the same.
- **Families choose the line** from land, skill and values, as they choose work today. The player steers through culture, what the town opens and commissions, and trade.
- **One family, several products.** A herder's year gives wool, hides, tallow and manure. Two or three by-products each is what lets few families support many goods.
- **Trade that reflects places.** Today's trader draws from a short fixed list. Section 9's "Sells" and "Wants" rows need traders whose goods come from where they come from. Without this, a town that specialises has no way to get the rest.
- **Fair, not equal.** Some lands will be harder (owner, D8). The test is that each basic job can be met, not that every town does equally well.

## 11. Suggested first proof

Three towns, each with one short line of its own, plus trade that carries what they make:

| Town | Line to add | Already built |
|---|---|---|
| **Forest** | Logs and small wood → planks → casks | Woods that mature and regrow |
| **Clay valley** | Jars, and grain → flour → bread | Pottery (Off), grain, soil |
| **Hills** | Ore + charcoal → iron → iron tools | Iron line (Off), up to iron; iron tools are New |

It succeeds if all three towns meet their basic jobs in different ways, and each wants something another makes.

## 12. Decisions for the owner

1. **Do the rules in section 1 hold for every line,** above all "later stages improve and never block"? *Recommended: yes.*
2. **How far do world traditions go?** (a) Any town can take up any tradition its land and values suit; (b) founding families bring their own. *Recommended: (a) first, because it needs no new founding choices.*
3. **Livestock:** each animal as its own herd, or one herd whose make-up leans by land? *Recommended: one herd that leans, with oxen or horses as the first separate step because they pull.*
4. **The first proof:** the three towns in section 11? *Recommended: yes.*
