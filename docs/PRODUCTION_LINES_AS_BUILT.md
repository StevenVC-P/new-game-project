# Production lines, as built

**Status:** built 2026-12-22 behind one switch; on in every founded town since 2026-12-26. First as 24 separate trades, then the same day as product families with specialised buildings (owner: "we need to have buildings cover more than one product, essentially product families", and "the building level should limit what it can make"). Numbers are first guesses and have not been measured.
**Direction:** [PRODUCTION_LINES_MAP.md](PRODUCTION_LINES_MAP.md) (wood) and [PRODUCTION_LINES_MATERIALS.md](PRODUCTION_LINES_MATERIALS.md) (everything else).
**Where it is on:** every town founded in the game (`WholeWorld`), with the iron line, cloth and pottery. A bare `City` has none; in the harness, `--meta=product_lines`.

## Fifteen workshops, 76 specialised buildings

Each building makes a family of goods, and its level limits which. The first upgrade gives a baseline workshop, which makes a little of everything. The next turns it into a specialised building (owner, 2026-12-22: "upgrades become specializations"). The list lives in `LineSpecialties`.

| Trade | 1. Hand work | 2. Baseline workshop | 3. Becomes one of |
|---|---|---|---|
| Farm | grain, flax | fruit | **Orchard** (fruit, cider); **Flax Farm** (flax); **Bee Garden** (honey); **Market Garden** (pickles); **Vineyard** (wine) |
| Pasture | wool, cheese | salted cheese (more of it) | **Dairy** (cheese, butter); **Shearing Barn** (wool, fine wool); **Felt Yard** (felt); **Ox Yard** (oxen); **Horse Yard** (horses) |
| Woods camp | wood, potash | logs, pitch, charcoal | **Logging Camp** (wood, logs); **Charcoal Yard** (charcoal); **Tar Works** (pitch, resin); **Ash House** (potash) |
| Fishery | fish, smoked food | salt, salted food | **Fish Smokehouse** (preserves); **Saltworks** (salt); **Salting House** (salted fish); **Fish Oil House** (lamp oil) |
| Hunter's lodge | game, smoked food |  | **Furrier's Lodge** (fur coats); **Game Smokehouse** (preserves); **Bowyer** (bows) |
| Quarry | stone | sand | **Block Quarry** (stone blocks); **Sand Pit** (sand); **Grindstone Yard** (grindstones) |
| Mine | iron ore, coal, copper | tin, salt | **Deep Iron Mine** (ore); **Colliery** (coal); **Copper Mine** (copper); **Tin Mine** (tin); **Salt Mine** (salt) |
| Carpenter | baskets | planks, beams, casks, furniture, ploughs | **Sawmill** (planks, beams); **Cooperage** (casks, buckets); **Cabinetmaker** (furniture, lacquerware); **Cart and Plough Yard** (carts, ploughs); **Boatyard** (boats); **Turner's Shop** (treenware); **Woodcarver** (carved goods); **Basketry** (baskets, mats) |
| Stone yard | cut stone | paving, millstones, mortar | **Mason's Lodge** (masonry, mortar); **Stonecutter's Yard** (cut stone, millstones); **Paviour's Yard** (paving stones); **Sculptor's Studio** (statues) |
| Kiln | pottery, bricks, lime | tiles, glazed ware | **Pottery** (pottery, glazed ware); **Brickyard** (bricks); **Tilery** (tiles); **Lime Kiln** (lime); **Glasshouse** (glass); **Fine Ware Kiln** (fine ware) |
| Furnace | iron, bronze |  | **Ironworks** (iron); **Steelworks** (steel); **Bronze Foundry** (bronze) |
| Smithy | tools | iron and bronze tools, metalware, weapons | **Toolsmith** (tools, iron tools, bronze tools); **Armourer** (weapons); **Coppersmith** (metalware); **Nailer** (nails); **Cutler** (cutlery); **Jeweller** (jewellery) |
| Cloth house | clothing, rope | linen | **Wool Weavers** (clothing, blankets); **Linen House** (linen, sailcloth); **Ropewalk** (rope, nets); **Dyeworks** (fine cloth); **Tailor** (tailored clothes); **Paper and Book House** (paper, books) |
| Tannery | leather, candles | tanned leather (more of it), soap | **Tanyard** (leather); **Cobbler** (shoes); **Saddler** (harness); **Chandler** (candles); **Soapworks** (soap) |
| Mill and bakehouse | flour | bread, ale | **Grain Mill** (flour); **Bakehouse** (bread, honey cakes); **Brewhouse** (ale); **Oil Press** (lamp oil) |

By-products need no family: bark from woodcutters, straw from farms, hides, furs and tallow from hunters and herders, milk from herders.

A kiln or furnace usually stands on its ore or clay. Where a town has no clay or ore, a kiln or furnace stands elsewhere and makes the rest of its family (`LINE_STANDS_FOR`).

## Raw resources on the map

Owner, 2026-12-23: "everything needs to be put on the map". When a town's lines come on, `MineralDeposits` lays tin, copper, iron, coal, brine, stone, clay and sand on its map, in tiles that held nothing (`LINE_DEPOSITS`).

- Where they lie follows from the place alone, so the founding survey can name them before a town is settled ("With the product lines on: coal, iron, sand"). A town without the lines keeps the map it had.
- Tin, copper, iron and stone lie in hills and rock; coal, clay, brine and sand in open country; sand also along the sea. Each has its own rich districts.
- They show as coloured stones on the ground (clay only in the lens), in the Stone & clay lens with what is left, and in the ground's hover text. Each runs out.
- A mine stands on coal, copper, tin or salt and digs what is under it. An iron mine stands on ore. Sand is carried from anywhere on the town's land. Saltworks by the sea need no deposit.
- Nobody digs a mineral until someone in town could work it.

Measured on 366 random valid sites in all 61 frontier regions, before and after ("before" for coal, copper, tin and salt was a hidden roll, not a deposit):

| | Stone | Limestone | Sand | Clay | Iron | Coal | Copper | Salt or sea | Tin | Copper and tin |
|---|---|---|---|---|---|---|---|---|---|---|
| Before | 40% | 35% | any quarry | 6% | 4% | 18% | 13% | 22% | 8% | 3% |
| Now | 52% | 42% | 27% | 26% | 23% | 21% | 20% | 16% brine, 7% sea | 15% | 7% |

A typical town has 5 of 12 raw resources, the richest 10, none all.

## Resources behind resources

Owner, 2026-12-23: a mine can't be built without lumber to hold it up. Raising hand work to a workshop, and a workshop to a specialised building, takes goods other trades make (`LineNeeds`). Hand work never does, so every lock opens from hand work up (tested). Farming, herding, fishing, hunting, woodcutting, carpentry and toolmaking need nothing for a workshop, and food buildings are never locked: locking market gardens shrank towns that had been healthy.

- A mine out of beams digs only as fast as a hand-dug pit, and beams wear out, so mining keeps using timber.
- A family that can't build yet says what it lacks, and other families are drawn to make it, but only while food is secure.
- "Or" means any one of the ways will do.

| Workshop | Needs, over its ordinary cost |
|---|---|
| Iron mine | 6 beams, 2 rope |
| Mine (coal, copper, tin, salt) | 6 beams, 2 rope |
| Quarry | 2 beams, 2 rope |
| Furnace on ore | 8 bricks or 8 stone blocks |
| Furnace away from ore | 8 bricks or 8 stone blocks |
| Kiln on clay | 6 bricks or 6 stone blocks |
| Kiln away from clay | 6 stone blocks or 6 bricks |
| Mill and bakehouse | 1 millstones or 4 cut stone or 6 stone blocks |
| Tannery | 2 casks |
| Cloth house | 4 planks |
| Stone yard | 2 beams |

| Specialised building | Needs |
|---|---|
| Deep Iron Mine | 12 beams, 4 rope, 2 iron tools or 12 beams, 4 rope, 2 bronze tools |
| Colliery | 12 beams, 4 rope, 2 iron tools or 12 beams, 4 rope, 2 bronze tools |
| Copper Mine | 12 beams, 4 rope, 2 iron tools or 12 beams, 4 rope, 2 bronze tools |
| Tin Mine | 12 beams, 4 rope, 2 iron tools or 12 beams, 4 rope, 2 bronze tools |
| Salt Mine | 12 beams, 4 rope, 2 iron tools or 12 beams, 4 rope, 2 bronze tools |
| Bee Garden | 4 baskets |
| Vineyard | 4 casks |
| Shearing Barn | 6 planks |
| Ox Yard | 2 beams |
| Horse Yard | 2 beams and 2 rope |
| Logging Camp | 2 rope |
| Tar Works | 4 bricks or 4 stone blocks |
| Ash House | 1 casks |
| Saltworks | 2 metalware or 6 bricks or 6 stone blocks |
| Salting House | 4 casks |
| Fish Oil House | 4 pottery or 2 casks |
| Furrier's Lodge | 2 leather |
| Block Quarry | 4 beams, 4 rope |
| Sand Pit | 4 baskets |
| Grindstone Yard | 2 beams |
| Sawmill | 2 iron or 2 bronze or 4 stone blocks or 4 rope |
| Cooperage | 2 iron or 2 rope |
| Cabinetmaker | 6 planks |
| Cart and Plough Yard | 4 beams |
| Boatyard | 4 beams, 2 rope |
| Turner's Shop | 1 rope |
| Mason's Lodge | 4 beams, 2 rope |
| Stonecutter's Yard | 4 beams, 2 rope |
| Paviour's Yard | 1 carts or 2 rope |
| Sculptor's Studio | 1 iron tools or 1 bronze tools or 6 tools |
| Pottery | 8 bricks or 8 stone blocks |
| Brickyard | 6 planks |
| Tilery | 8 bricks or 8 stone blocks |
| Lime Kiln | 8 stone blocks or 8 bricks |
| Glasshouse | 10 bricks or 10 stone blocks |
| Fine Ware Kiln | 10 bricks or 10 stone blocks |
| Ironworks | 2 leather, 8 bricks or 2 leather, 8 stone blocks |
| Steelworks | 2 leather, 12 bricks or 2 leather, 12 stone blocks |
| Bronze Foundry | 2 leather, 8 bricks or 2 leather, 8 stone blocks |
| Toolsmith | 1 leather |
| Armourer | 2 leather, 2 iron |
| Coppersmith | 2 copper |
| Nailer | 2 iron |
| Cutler | 1 grindstones or 2 cut stone |
| Jeweller | 2 copper or 2 bronze |
| Wool Weavers | 6 planks |
| Linen House | 6 planks |
| Ropewalk | 6 planks |
| Dyeworks | 4 casks |
| Tailor | 2 linen or 2 leather |
| Paper and Book House | 2 casks |
| Tanyard | 4 casks |
| Cobbler | 2 leather |
| Saddler | 4 leather |
| Chandler | 1 metalware or 2 pottery or 1 casks |
| Soapworks | 1 metalware or 2 casks |
| Grain Mill | 2 millstones or 8 cut stone or 12 stone blocks |
| Bakehouse | 8 bricks or 8 stone blocks |
| Brewhouse | 4 casks |
| Oil Press | 2 beams |

## What homes need

Owner, 2026-12-24: separate the needs. With the lines on, "household goods" is seven needs, and a thing for one does nothing for another (`HomeNeeds`):

| Need | Answered by |
|---|---|
| Table | treenware, pottery, glazed ware, metalware, cutlery, fine ware |
| Light | candles, lamp oil |
| Washing | buckets, soap |
| Comfort | mats, baskets, blankets, furniture, tiles |
| Treats | ale, cider, honey cakes, honey, wine |
| Beauty | carved goods, glass, lacquerware, statues, jewellery |
| Learning | books |

Each home meets each need for itself: from its own goods, then the community's, then bought from a family with one to spare, for no more than a fifth of its purse or spare food. Things last from 15 days (honey cakes) to years (furniture). A home still counts as having household goods with **any one** of them (`HOME_NEEDS_FOR_GOODS`), so prosperity asks what it did before; what each need should do for families and culture is the owner's to decide. The Overview page lists homes with each. Clothing is still one need.

## Military craft

Owner, 2026-12-24: armour, weapons, siege (`TownArms`).

| Made by | Goods |
|---|---|
| Weaponsmith (smith) | swords, spears |
| Armourer (smith) | helmets, mail, plate armour |
| Bowyer (hunter) | bows, arrows, crossbows |
| Shield Maker, Siege Yard (joiner) | shields; ballistas, catapults, battering rams |
| Quilter (weaver) | padded armour |
| Leather Armourer (tanner) | leather armour |
| Horse Yard (pasture) | horses, where wild horses run or from a pair kept (`HorseCountry`) |

Spears, swords, shields and arrows can be made at a baseline workshop. The watch and the called militia carry the best the town holds, one of each kind, and guard the better for it; bows need arrows, and a kept watch post can man a ballista. A fight spends arrows and breaks part of the rest. A town makes what its defenders lack where bands can reach it, and stock to sell while its nation is at war, when towns pay 40% more for arms. Catapults and rams are only for sale: no town besieges anyone yet.

## How it behaves

- **The level is the limit.** Hand work is free. A workshop is the upgrade the game already had. Specialising costs 16 wood and 3 tools, and needs a town of six homes and a family that knows its trade.
- **Each step can be seen on the map.** Hand work, workshop and each of the 76 specialised buildings have drawings of their own (`docs/media/town/trade_steps.png`; `docs/TOWN_MAP.md`).
- **Specialising gives something up.** A specialised building makes its own goods half as fast again as a workshop, and some goods come from nowhere else. It keeps only its trade's hand-work goods and what it works its own from: a cooperage still saws planks, but makes no furniture. It doesn't change again.
- **The family chooses what to become,** by what the town lacks, what it already makes well, its values, and how many others here do the same.
- **Tools matter.** A workshop out of tools works by hand, and makes only hand work's goods.
- **A building picks for itself.** Each day it makes the good the town is nearest to lacking that it can. Food, wood and tools come first: those trades turn to other goods only with half of what the town wants in store.
- **Enough is enough.** A workshop with plenty of its own good in store uses up no more wood or wool on it.
- **Families specialise.** A family gets up to 30% better at the goods it makes most and leans toward them. Its building's card says what it is known for.
- **Better inputs improve and never block.** Hides without bark still make leather, only less.
- **Goods do jobs.** Homes use household goods and clothing. Ploughs, boats, carts, rope, leather, beams, millstones and weapons make other trades more productive and wear out. Iron and bronze tools last several upkeeps. Casks and baskets keep food.
- **The land decides.** No town has every raw resource. Traders bring the raw goods a town lacks and buy what it makes.
- **Older workplaces turn over.** When the lines come on, a town's stonecutters, brickworks, carvers and so on become the building that took their goods in.

## What the first runs showed

Smoke only: two towns on each of three sites, five years, nobody leading, lines on.

- All six towns were alive after five years, though two had shrunk to 6 and 10 people.
- **Towns came out different.** A balanced site of 98 people had 17 specialised buildings, among them a vineyard, a cobbler, a bowyer and a furrier. Fertile valley went for fish smoking and a pottery. Forested towns stayed small, with three to six.
- Farms and smithies specialise first, because every town has them.

There were no matched runs with the lines off, so this says nothing about balance.

### With deposits and locks (2026-12-23)

Smoke only, five years, nobody leading, one run a town. On eight towns (three fertile valley, five balanced) people in year five came to 299, against 354 without the deposits and locks; four did as well or better, two did worse, and two died out either way. The first versions did far worse (146), which is why food is unlocked and nobody digs what no one can work.

**No town in these runs opened a mine.** They were small, and few had both the minerals and a trade to use them. Mining is covered by the rules test only.

### Separate needs and arms (2026-12-24)

Six five-year towns on nation land, lines on, played by a simple stand-in: 288 people with the change and 246 before it, but one town that collapsed only before accounts for more than the whole gap (225 and 237 without it). Fewer homes were prosperous (21 against 29). Homes had comfort and treats almost everywhere, light and washing in a few towns, learning in hardly any, and nobody's table was set. None of these towns had a road, so no band came: arms in a fight are covered only by the test.

## Ways of life

Built 2026-12-24 (`WayOfLife`), from the owner's "figure out later what we can do with those to make culture more dynamic". On with the product lines.

| Need | What it does |
|---|---|
| Light | Families learn their trades faster, by lamplight |
| Washing | Fewer fevers, which come to towns of twelve families and more |
| Comfort | More children |
| Table | Neighbours are fed at it and become friends |
| Treats | Grudges are dropped over them, and most homes having some makes a harvest feast |
| Beauty | Standing in the town |
| Learning | Children take more of the family's trades with them |

- **Wants:** a family's values say which two needs matter most. It spends more on them, is content with them and unhappy to lose them. The austere and plain-living take no part in some.
- **Becoming:** after a year of living with a need it can become the family's way, and slowly teaches one of its values. A year with a full larder and an empty shelf makes plain living a way too.
- **A name:** when a third of homes share a way for three years, the town is known for it ("Ashford the Lamplit"). Families who live so set out for it, and its things fetch a fifth more elsewhere.
- **The player** chooses what the town honours, once a year (Community page). It makes more of that, and some families are glad and some are not. Honouring plain living makes less for homes.

## Not built

- Trade between towns that are really simulated. The visiting trader stands in for them.
- From the maps: new building styles, silk, cotton, peat, poultry and pigs, dyes as goods, water and wind power.
- Drawings of their own. Each specialised building has its own name and mix of existing drawing, roof and wall.
- Changing or undoing a specialty.
- A way for the player to steer what a building makes, beyond culture and councils.
- Balance.

## Halls and what they're for

`TownHalls`, `HALLS` and `HALL_*` in `economy_balance.gd`; test `town_halls_validation.gd`. The town's institutions (`CULTURE_AND_VALUES_MODEL.md`, player nudges): a meeting hall the player gives over to one purpose, and what the goods of the lines are for beyond the home.

| Hall | What it does | Monthly, for each six families |
|---|---|---|
| School | Children take more of their family's trades with them | 2 candles or lamp oil |
| Shrine | Families at odds make their peace | 2 candles or lamp oil |
| Bathhouse | Fewer fevers | 2 soap |
| Guildhall | Everyone learns a trade faster | 2 candles or lamp oil |
| Alehouse | Families who hardly know each other become friends | 6 ale or cider, or 3 wine |
| Drill hall | Drill teaches more, and skill lasts longer | 1 leather or rope |

- **It costs.** Once a purpose is chosen the town sets out to make the furnishings, and the hall opens when the community has given them all. Upkeep comes from its store every month too, and one grown hand of the keeper's family does no other work. A hall given over keeps no by-laws. One of each kind, and one hall for every five families. Without its goods or a keeper it shuts and does nothing until it has them again.
- **It shapes who the town becomes.** Families slowly take up its values, unless they hold against them; children founding homes and newcomers lean to them.
- **It grows old.** After 4 and 10 open years it does more and leans harder. It carries its first keeper's family name for good. Closing one with years behind it hurts those who held with it.
- **Its day.** Once a year the player may feed the town three days' food for it: gladness, and a season's teaching at once.
