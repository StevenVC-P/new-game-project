# Production lines, as built

**Status:** built 2026-12-22 on the owner's word ("right now I just want the product lines built into the code"), behind one switch, off by default. Numbers are first guesses and have not been measured; tuning comes later, with how families produce work.
**Direction:** [PRODUCTION_LINES_MAP.md](PRODUCTION_LINES_MAP.md) (wood) and [PRODUCTION_LINES_MATERIALS.md](PRODUCTION_LINES_MATERIALS.md) (everything else).
**Turn it on:** Esc, Town rules, "The product lines (trial, not yet balanced)". One way, for that town. It brings the iron line, cloth and pottery with it. In the harness: `--meta=product_lines`.

## What is in

24 trades, each starting as free hand work and growing into a workshop. Recipes, rates and thresholds: `EconomyBalance`, Product lines. Logic: `ProductLines`.

| Line | Trades | Goods |
|---|---|---|
| Wood | sawyer, joiner, wainwright, tar kiln | planks, beams, baskets, casks, furniture, carts, boats, ploughs, pitch, potash |
| Stone and lime | stoneworks, limeworks | cut stone, millstones, paving stones, masonry, lime, mortar |
| Glass | glassworks | glass, glazed ware |
| Metal | smithy, copper, tin and coal mines, bronze foundry | iron tools, steel, weapons, metalware, bronze, bronze tools |
| Grain and fruit | mill, bakery, brewery, orchard | flour, bread, ale, fruit |
| Animals | tannery, chandlery, dairy | leather, candles, soap, cheese |
| Salt and fish | saltworks, smokehouse | salt, preserves |
| Fibre | flax field, linen works, dyeworks | flax, linen, rope, fine cloth |

By-products need no family: logs and bark from woodcutters, straw from farms, hides, furs and tallow from hunters and herders, milk from herders, offcuts from sawyers, potash from colliers.

## How it behaves

- **Later stages improve and never block.** A missing better input means the plain way: hides without bark still make leather, only less.
- **A workshop picks for itself.** Each day it makes the good the town is shortest of, out of what it can.
- **Goods do jobs.** Homes use household goods and clothing. Ploughs, boats, carts, rope, leather, beams, millstones and weapons make other trades more productive and wear out. Iron and bronze tools last several upkeeps. Casks and baskets keep food.
- **The land decides.** Flax needs fertile ground and lime needs limestone. Copper, tin, coal and brine lie under some towns and not others, fixed by the town's place. Traders bring the raw goods a town's land lacks and buy what it makes.
- **Food comes first.** Families take a line up only when food is secure, the town is large enough, the inputs are at hand and the good is wanted; at most four families in ten work in the lines. A workshop with nothing to work for 60 days lets its family go.

## What the first runs showed

Smoke only: one town per site, three years, nobody leading, lines on against off.

- **A six-family town never takes a line up.** On the forested site all six families already had work, so nobody was free, though four trades were open to them. Fertile valley and rocky highland failed with the lines on and off.
- A 20-family test town took up eight trades in 240 days and made twelve goods.
- A day costs about the same with the lines on at 60 families, and 1 to 2 ms more at six.

## Not built

- Trade between towns that are really simulated. The visiting trader stands in for them, so "what works for one town is met by another's products" is only half there.
- From the maps: new building styles, lacquer, ink, paper, silk, cotton, felt, separate kinds of animals, oil, honey, peat, water power.
- Drawings of their own: the new workshops borrow existing ones.
- Balance: whether each line is worth a family, and how fast towns climb.
