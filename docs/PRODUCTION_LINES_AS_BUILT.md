# Production lines, as built

**Status:** built 2026-12-22 behind one switch, off by default. First as 24 separate trades, then the same day as product families with specialised buildings (owner: "we need to have buildings cover more than one product, essentially product families", and "the building level should limit what it can make"). Numbers are first guesses and have not been measured.
**Direction:** [PRODUCTION_LINES_MAP.md](PRODUCTION_LINES_MAP.md) (wood) and [PRODUCTION_LINES_MATERIALS.md](PRODUCTION_LINES_MATERIALS.md) (everything else).
**Turn it on:** Esc, Town rules, "The product lines (trial, not yet balanced)". One way, for that town. It brings the iron line, cloth and pottery with it. In the harness: `--meta=product_lines`.

## Fifteen workshops, 69 specialised buildings

Each building makes a family of goods, and its level limits which. The first upgrade gives a baseline workshop, which makes a little of everything. The next turns it into a specialised building (owner, 2026-12-22: "upgrades become specializations"). The list lives in `LineSpecialties`.

| Trade | 1. Hand work | 2. Baseline workshop | 3. Becomes one of |
|---|---|---|---|
| Farm | grain, flax | fruit | **Orchard** (fruit, cider); **Flax Farm** (flax); **Bee Garden** (honey); **Market Garden** (pickles); **Vineyard** (wine) |
| Pasture | wool, cheese | salted cheese (more of it) | **Dairy** (cheese, butter); **Shearing Barn** (wool, fine wool); **Felt Yard** (felt); **Ox Yard** (oxen) |
| Woods camp | wood, potash | logs, pitch, charcoal | **Logging Camp** (wood, logs); **Charcoal Yard** (charcoal); **Tar Works** (pitch, resin); **Ash House** (potash) |
| Fishery | fish, smoked food | salt, salted food | **Fish Smokehouse** (preserves); **Saltworks** (salt); **Salting House** (salted fish); **Fish Oil House** (lamp oil) |
| Hunter's lodge | game, smoked food |  | **Furrier's Lodge** (fur coats); **Game Smokehouse** (preserves); **Bowyer** (bows) |
| Quarry | stone | sand | **Block Quarry** (stone blocks); **Sand Pit** (sand); **Grindstone Yard** (grindstones) |
| Mine | iron ore, coal, copper | tin | **Deep Iron Mine** (ore); **Colliery** (coal); **Copper Mine** (copper); **Tin Mine** (tin) |
| Carpenter | baskets | planks, beams, casks, furniture, ploughs | **Sawmill** (planks, beams); **Cooperage** (casks, buckets); **Cabinetmaker** (furniture, lacquerware); **Cart and Plough Yard** (carts, ploughs); **Boatyard** (boats); **Turner's Shop** (treenware); **Woodcarver** (carved goods); **Basketry** (baskets, mats) |
| Stone yard | cut stone | paving, millstones, mortar | **Mason's Lodge** (masonry, mortar); **Stonecutter's Yard** (cut stone, millstones); **Paviour's Yard** (paving stones); **Sculptor's Studio** (statues) |
| Kiln | pottery, bricks, lime | tiles, glazed ware | **Pottery** (pottery, glazed ware); **Brickyard** (bricks); **Tilery** (tiles); **Lime Kiln** (lime); **Glasshouse** (glass); **Fine Ware Kiln** (fine ware) |
| Furnace | iron, bronze |  | **Ironworks** (iron); **Steelworks** (steel); **Bronze Foundry** (bronze) |
| Smithy | tools | iron and bronze tools, metalware, weapons | **Toolsmith** (tools, iron tools, bronze tools); **Armourer** (weapons); **Coppersmith** (metalware); **Nailer** (nails); **Cutler** (cutlery); **Jeweller** (jewellery) |
| Cloth house | clothing, rope | linen | **Wool Weavers** (clothing, blankets); **Linen House** (linen, sailcloth); **Ropewalk** (rope, nets); **Dyeworks** (fine cloth); **Tailor** (tailored clothes); **Paper and Book House** (paper, books) |
| Tannery | leather, candles | tanned leather (more of it), soap | **Tanyard** (leather); **Cobbler** (shoes); **Saddler** (harness); **Chandler** (candles); **Soapworks** (soap) |
| Mill and bakehouse | flour | bread, ale | **Grain Mill** (flour); **Bakehouse** (bread, honey cakes); **Brewhouse** (ale); **Oil Press** (lamp oil) |

By-products need no family: bark from woodcutters, straw from farms, hides, furs and tallow from hunters and herders, milk from herders.

A mine, kiln or furnace usually stands on its ore or clay. Where a town has none, the same building stands elsewhere and makes the rest of its family (`LINE_STANDS_FOR`).

## How it behaves

- **The level is the limit.** Hand work is free. A workshop is the upgrade the game already had. Specialising costs 16 wood and 3 tools, and needs a town of six homes and a family that knows its trade.
- **Specialising gives something up.** A specialised building makes its own goods half as fast again as a workshop, and some goods come from nowhere else. It keeps only its trade's hand-work goods and what it works its own from: a cooperage still saws planks, but makes no furniture. It doesn't change again.
- **The family chooses what to become,** by what the town lacks, what it already makes well, its values, and how many others here do the same.
- **Tools matter.** A workshop out of tools works by hand, and makes only hand work's goods.
- **A building picks for itself.** Each day it makes the good the town is nearest to lacking that it can. Food, wood and tools come first: those trades turn to other goods only with half of what the town wants in store.
- **Enough is enough.** A workshop with plenty of its own good in store uses up no more wood or wool on it.
- **Families specialise.** A family gets up to 30% better at the goods it makes most and leans toward them. Its building's card says what it is known for.
- **Better inputs improve and never block.** Hides without bark still make leather, only less.
- **Goods do jobs.** Homes use household goods and clothing. Ploughs, boats, carts, rope, leather, beams, millstones and weapons make other trades more productive and wear out. Iron and bronze tools last several upkeeps. Casks and baskets keep food.
- **The land decides.** Copper, tin, coal and brine lie under some towns and not others. Traders bring the raw goods a town lacks and buy what it makes.
- **Older workplaces turn over.** When the lines come on, a town's stonecutters, brickworks, carvers and so on become the building that took their goods in.

## What the first runs showed

Smoke only: two towns on each of three sites, five years, nobody leading, lines on.

- All six towns were alive after five years, though two had shrunk to 6 and 10 people.
- **Towns came out different.** A balanced site of 98 people had 17 specialised buildings, among them a vineyard, a cobbler, a bowyer and a furrier. Fertile valley went for fish smoking and a pottery. Forested towns stayed small, with three to six.
- Farms and smithies specialise first, because every town has them.

There were no matched runs with the lines off, so this says nothing about balance.

## Not built

- Trade between towns that are really simulated. The visiting trader stands in for them.
- From the maps: new building styles, silk, cotton, peat, poultry and pigs, dyes as goods, water and wind power.
- Drawings of their own. Each specialised building has its own name and mix of existing drawing, roof and wall.
- Changing or undoing a specialty.
- A way for the player to steer what a building makes, beyond culture and councils.
- Balance.
