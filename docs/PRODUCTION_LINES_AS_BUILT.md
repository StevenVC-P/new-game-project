# Production lines, as built

**Status:** built 2026-12-22 behind one switch, off by default. First as 24 separate trades, then the same day as product families (owner: "we need to have buildings cover more than one product, essentially product families", and "the building level should limit what it can make"). Numbers are first guesses and have not been measured.
**Direction:** [PRODUCTION_LINES_MAP.md](PRODUCTION_LINES_MAP.md) (wood) and [PRODUCTION_LINES_MATERIALS.md](PRODUCTION_LINES_MATERIALS.md) (everything else).
**Turn it on:** Esc, Town rules, "The product lines (trial, not yet balanced)". One way, for that town. It brings the iron line, cloth and pottery with it. In the harness: `--meta=product_lines`.

## Fifteen buildings, three levels

Each building makes a family of goods, and its level limits which. Every level keeps the goods below it.

| Building | 1. Hand work | 2. Workshop | 3. Large works |
|---|---|---|---|
| Farm | grain, flax | fruit | |
| Pasture | wool, cheese | salted cheese (more of it) | |
| Woods camp | wood, potash | logs, pitch, charcoal | |
| Fishery | fish, smoked food | salt, salted food | |
| Hunter's lodge | game, smoked food | | |
| Quarry | stone | | |
| Mine | iron ore, coal, copper | tin | |
| Carpenter | baskets | planks, beams, casks, furniture, ploughs | carts, boats, carvings |
| Stone yard | cut stone | paving, millstones, mortar | masonry, statues |
| Kiln | pottery, bricks, lime | tiles, glazed ware | glass |
| Furnace | iron, bronze | | steel |
| Smithy | tools | iron and bronze tools, metalware, weapons | the same from steel, twice as many |
| Cloth house | clothing, rope | linen | fine cloth |
| Tannery | leather, candles | tanned leather (more of it), soap | |
| Mill and bakehouse | flour | bread, ale | |

By-products need no family: bark from woodcutters, straw from farms, hides, furs and tallow from hunters and herders, milk from herders.

A mine, kiln or furnace usually stands on its ore or clay. Where a town has none, the same building stands elsewhere and makes the rest of its family (`LINE_STANDS_FOR`).

## How it behaves

- **The level is the limit.** Hand work is free. A workshop is the upgrade the game already had. Large works cost 16 wood and 3 tools, and need a town of ten homes and a family that knows its trade. A family builds them when the town lacks something only they can make.
- **Tools matter.** A workshop out of tools works by hand, and makes only hand work's goods.
- **A building picks for itself.** Each day it makes the good the town is nearest to lacking that it can. Food, wood and tools come first: those trades turn to other goods only with half of what the town wants in store.
- **Enough is enough.** A workshop with plenty of its own good in store uses up no more wood or wool on it.
- **Families specialise.** A family gets up to 30% better at the goods it makes most and leans toward them. Its building's card says what it is known for.
- **Better inputs improve and never block.** Hides without bark still make leather, only less.
- **Goods do jobs.** Homes use household goods and clothing. Ploughs, boats, carts, rope, leather, beams, millstones and weapons make other trades more productive and wear out. Iron and bronze tools last several upkeeps. Casks and baskets keep food.
- **The land decides.** Copper, tin, coal and brine lie under some towns and not others. Traders bring the raw goods a town lacks and buy what it makes.
- **Older workplaces turn over.** When the lines come on, a town's stonecutters, brickworks, carvers and so on become the building that took their goods in.

## What the first runs showed

Smoke only: one town per site, three years, nobody leading.

- **Fertile valley:** 62 people after three years, with a carpenter in large works making carts, boats and carvings. The same site died out with the lines off.
- **Forested:** survived smaller than with the lines off (20 people against 27) and went shorter of food. Every family was still in food, wood or tools.
- **Rocky highland:** failed, as with the lines off.

One town each proves nothing about balance. The fruit pace was raised to match grain after these runs, because a farm turning to fruit lost food.

## Not built

- Trade between towns that are really simulated. The visiting trader stands in for them.
- From the maps: new building styles, lacquer, ink, paper, silk, cotton, felt, separate kinds of animals, oil, honey, peat, water power.
- Drawings of their own, and a different look for large works.
- A way for the player to steer what a building makes, beyond culture and councils.
- Balance.
