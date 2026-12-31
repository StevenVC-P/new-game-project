# Production Lines Map: Wood, By-Products, and Cross-Material Chains

**Status:** the design (2026-12-22). Built since: [PRODUCTION_LINES_AS_BUILT.md](PRODUCTION_LINES_AS_BUILT.md) says what is in the game and wins where they differ.  
**Alignment:** Grounded in [GAME_VISION.md](GAME_VISION.md) (*Practice plus contact*, geography matters, growth brings new problems) and [CITIES_DIRECTION.md](CITIES_DIRECTION.md) (*real, breakable multi-stage production lines; families build and choose work; player steers culture, markets, land, and military*).

---

## 1. Design Principles

1. **Tool & maturity-based collection:** Raw extraction splits by the tools used and resource maturity, rather than yielding one flat abstraction.
2. **Automatic by-products:** Primary harvesting and processing (felling mature trees, sawing logs, burning fuel, hunting, flock culls, grain harvests) drop secondary materials that feed other lines instead of vanishing.
3. **Functional intermediates (no 1-to-1 pass-throughs):** Raw goods split into distinct processed materials only when each intermediate serves multiple downstream products with different physical roles.
4. **Cross-material feeding & substitution:** Different regions and cultures solve the same need through different material mixes (e.g., clay pottery jars vs. coopered casks vs. bentwood bark boxes; peg-joinery vs. iron nails; bronze vs. iron).
5. **Mixed complexity:** Everyday staples stay straightforward (1–2 steps) so early hamlets never deadlock; advanced infrastructure, transport, and high-tier goods require deep, breakable 3–4+ stage chains.
6. **Zero dead ends:** Every good (including existing dead ends like `masonry` and `paving_stones` noted in [RESOURCE_AND_PRODUCTION_AUDIT.md](archive/RESOURCE_AND_PRODUCTION_AUDIT.md)) has an active consumer, construction role, or trade value.
7. **Tier-0 hand fallback:** Following [building_tiers.gd](../scripts/domain/building_tiers.gd), basic lines start with tool-free hand work before families adopt proper workplaces.

---

## 2. The Wood Spine: Raw Collection & Breakdown

Currently in [town_woodland.gd](../scripts/domain/town_woodland.gd) and [economy_balance.gd](../scripts/domain/economy_balance.gd), wooded tiles track standing timber from `YOUNG_WOODS_TIMBER` (`15`) growing `+12/year` up to mature `TIMBER_PER_TILE` (`135`), but all output collapses into generic `wood`. This model splits raw `wood` into two distinct raw resources tied to forest maturity and tools:

| Raw Good | Source in Forest | Collector & Tool Gate | Direct Uses | Processed Into |
|---|---|---|---|---|
| **Logs** *(Heavy Timber)* | Mature wooded tiles (`timber` at maturity) | Tier-1 `woodcutter` with axes/saws (best speed & yield with `iron_tools`, C3c). Felling resets the tile (~10 years to regrow) and **also drops `Smallwood` tops + `Bark`**. | Rough tier-1 buildings (frontier fallback); emergency **one-way split → `Smallwood`** (`1 Log → N Smallwood`). | **Planks**, **Hewn Beams** (via combined Sawyer/Carpenter). |
| **Smallwood** *(Cordwood, Poles, Brush)* | Young/regrowing woods, coppice, deadfall, and felled `Logs` tops | Tier-0 `gatherer_camp`, household secondary gathering (no tools), or tier-1 `woodcutter` thinning/coppicing. Harvesting young tiles delays/resets maturation. | Firewood (`TownFuel`), kiln fuel (`brickworks`, `lime_kiln`, `tileworks`, `potter`), tier-0 huts, fences, wattle-and-daub. | **Charcoal**, **Staves & Shafts**, **Baskets/Withies**. |

**Strategic Land Effect (`protect_woods`):** Keeping (`protect_woods`) a stand of young trees is no longer only for hunters—sparing young woods lets them mature into future **Logs** while cutting young woods feeds immediate winter heat, charcoal, and smallwood crafts.

---

## 3. The Four Intermediate Wood Lines

```text
FOREST
 ├── Young / Coppice / Tops / Deadfall ──(hand or wood tools)──► SMALLWOOD
 │     ├── Direct: Firewood (hearths), Kilns, Huts, Fences, Wattle-and-Daub
 │     ├── Collier's Hearth ──► CHARCOAL (+ Tar/Pitch) ──► Bloomery, Smithy, Glass
 │     ├── Cleaver / Basketry ──► STAVES, SHAFTS & WICKER ──► Handles, Casks, Wheels, Baskets, Arms
 │     └── Peel / Hearth Ash ──► BARK (Tannery → Leather), WOOD ASH (Potash → Soap/Glass/Lye)
 │
 └── Mature Trees ──(woodcutter + axe/saw, best with iron tools)──► LOGS (+ Smallwood tops + Bark)
       ├── Direct: Rough tier-1 buildings, or ONE-WAY SPLIT ──► SMALLWOOD
       └── Sawyer / Carpenter (combined workplace, separate goods & quality)
             ├── PLANKS (+ Slabs/Sawdust → Smallwood/Bedding)
             │     └── Warm/Tight Houses, Dry Granaries, Furniture, Boat Hulls, Cart Beds, Shields
             └── HEWN BEAMS (+ Wood Chips)
                   └── Stone/Brick Roof Trusses, Halls, Bridges, Docks, Mill Frames, Mine Shoring, Palisades
```

### Combined Workplace, Separate Quality (`Sawpit & Adze Yard` → `Carpenter's Yard / Sawmill`)
* **One family workplace** converts `Logs` into **Planks** and/or **Hewn Beams** (picking what to cut based on town demand/market price), keeping early village labor lean while producing **two distinct goods** with separate quality impacts:
  * **Hewn Beams** govern **structural strength, span, and durability** (required for stone/brick roofs, large commons, bridges, deep mine shoring, waterwheels/windmills).
  * **Planks** govern **weather-tightness, insulation, and finish** (warmer homes, dry granaries that cut spoilage, furniture, boat hulls, wagon beds).
* **Maturation & Efficiency:** Proficiency, `keepers_of_craft`, `iron_tools`, or powering the yard with a **waterwheel** raises output per log and finish quality. Sawing `Logs → Planks` yields **Slabs/Sawdust** (scrap fuel / animal bedding), relieving winter fuel pressure.

---

## 4. Wood Downstream Branches (A–D)

### Branch A: Construction, Homes & Civic Works
Families choose building traditions through [material_choice.gd](../scripts/domain/material_choice.gd) based on local geography, climate, and [culture_values.gd](../scripts/domain/culture_values.gd) rather than a linear unlock tree:

| Tradition (Global Roots) | Materials Required | Land & Climate Fit | Culture Pull | Gameplay Role |
|---|---|---|---|---|
| **Wattle-and-Daub → Half-Timber** *(Europe, Mesoamerica bahareque, Africa, South Asia)* | `Smallwood` + `Clay` (+ `Lime` plaster, later `Hewn Beams` + `Bricks`) | Clay-rich valleys where `Logs` are scarce | `expedient`, `simple_living`, `soil` | Log-free early cottages; matures into durable, fire-safe half-timbered houses. |
| **Notched Log Cabin** *(Nordic, Siberia, Alps, North America)* | `Logs` (+ moss/`Pitch` chinking; zero clay/stone/iron) | Cold, dense `Logs` forests | `forest`, `self_reliant`, `communal_labor` | Fast to raise and warm in bitter winters, but consumes mature `Logs` rapidly. |
| **Peg-Joinery Timber Frame** *(East Asian kigumi/dougong, Nordic stave halls)* | `Hewn Beams` + `Planks` + hardwood pegs (zero `iron` nails) | Mature forests where `iron` is absent or costly | `keepers_of_craft`, `perfectionist`, `monument_makers` | Trades higher craft labor for **zero metal**, long upkeep intervals, and prestige halls. |
| **Raised Stilt / Pile Homes** *(SE Asia, Oceania, Alpine lake-dwellers)* | `Hewn Beams` (tarred/charred piles) + `Planks` + `Wicker`/`Thatch` | Riverbanks, floodplains, wet coasts | `water`, `adaptable`, `curious` | Protects homes and granaries from spring flooding (`HIGH_WATER_CHANCE`) and damp spoilage. |
| **Bark-and-Sod Roofs** *(Scandinavia, Steppe)* | `Planks` + `Bark` (waterproof layer) + `Turf` | Cold, windy, clay-poor sites | `thrifty`, `cautious`, `hearth_proud` | Strong winter insulation (`TownFuel` relief) with zero clay tiles or iron. |
| **Wood Shingles vs. Clay Tiles** | `Planks`/`Smallwood` (+ `Pitch`) vs. `Bricks`/`Tiles` | Forested vs. Clay sites | `town_loving` (tiles resist urban fire) | Shingles extend timber roof life; dense cities favor clay tiles to limit fire spread. |

**Mature Civic & Industrial Works:**
* **Raised Planked Granaries:** Tight `Planks` + `Pitch` + stilt piers cut `TownFood` spoilage below open sheds.
* **Mine Shoring (`Hewn Beams`):** Surface pits require no beams; deep `mine` and `quarry` shafts consume `Hewn Beams` continuously to stay open.
* **Bridges & Docks:** Timber trestle bridges (`Hewn Beams` + `Planks` + `Rope`/`Iron`) connect districts (`C6`), upgrading later to stone-pier + timber-deck bridges.
* **Waterwheels & Windmills:** `Hewn Beams` + `Planks` + `Staves & Shafts` + `Cut Stone` millstones power faster sawmills, grain mills, and bloomery bellows/trip-hammers.

---

### Branch B: Containers, Preservation & Household Goods
Connects wood and cross-material goods directly to food spoilage (`TownFood`), water errands (`TownWater`), and `HomeLadder` tiers ([home_ladder.gd](../scripts/domain/home_ladder.gd)):

1. **Basketry, Bark & Bentwood *(Tier 0 / Metal-Free & Clay-Free)*:**
   * **Woven Wicker (`Smallwood` withies):** Baskets, hampers, fish traps (no tools; boosts foraging/harvest handling).
   * **Steamed Bentwood & Birch-Bark Boxes** *(NW Coast kerfed boxes, Subarctic birch-bark, East Asian magewappa)*: Thin `Planks` or `Bark` stitched with roots/withies + sealed with `Resin`/`Pitch`—dry/watertight storage on clay-poor maps without `pottery`.
2. **Cooperage *(Village → Town Maturation; `Splitting Block` → `Cooper & Turner`)*:**
   * **Slack Barrels:** `Staves & Shafts` + split-wood hoops (zero iron) for dry grain, flour, and bulk trade.
   * **Tight Casks & Buckets:** `Staves & Shafts` + **`Iron` hoops** + **`Pitch`/charred interior**:
     * **Food Preservation:** `Salt` + `Fish`/`Meat` + **Casks** cuts spoilage far below open-air rates (`0.006`/day) and travels as trade cargo.
     * **Water Carrying:** Wooden **Buckets & Yokes** raise water carried per trip above `WATER_CARRY_LITRES` (`30L`), cutting daily water-errand time.
     * **Fermentation:** Wooden vats & casks hold **Ale / Cider / Mead / Vinegar** (`festive` vs. `austere` culture; safe urban drink).
3. **Everyday Treen vs. Fine Joinery & Lacquerware *(Splitting `household_goods`)*:**
   * **Everyday Treen:** Turned bowls, spoons, trenchers (`Smallwood` / `Staves & Shafts` on a pole lathe). Satisfies `Settlers`/`Established` homes and `simple_living` / `austere` families.
   * **Joined Furniture (Tables, Chests, Beds):** `Planks` + `Iron` hinges/locks (or hardwood pegs) + optional `Wool`/`Linen` bedding. Supports `Prosperous` rung (`HomeLadder`) and `hearth_proud` families.
   * **Lacquered / Oiled / Inlaid Ware** *(East Asian lacquer, Islamic/Mediterranean marquetry, Nordic carved chests)*: `Planks`/turned wood + `Resin`/`Linseed Oil` (or `Cut Stone`/`Iron` inlay) → luxury exports and `lavish` / `keepers_of_craft` / `muse` goods.

---

### Branch C: Transport, Machinery & Mobility
Upgrades `TownLogistics` beyond foot hauling (`CARRY_LOAD = 5.0` units/trip) based on terrain and cultural traditions:

* **Land Carrying & Vehicles:**
  * **Pack Frames & Shoulder Yokes** *(East Asian poles, Alpine/Andean frames)*: `Staves & Shafts` + `Rope`/`Leather`. Zero metal; boosts carrying on rugged hills/forest trails (`HILL_EFFORT`, `WOODS_EFFORT`) where wheels fail.
  * **Sleds & Travois** *(Nordic/Siberian sleds, Plains travois)*: `Planks` + `Staves & Shafts` + `Leather`. Zero wheels/iron; excels in winter snow and soft trails (dogs or draft oxen).
  * **Wheelbarrows & Handcarts** *(Chinese single-wheel barrow for narrow paths; European 2-wheel handcart)*: `Planks` + `Staves & Shafts` (spokes/axle) + `Iron` pin/tire (or rawhide early). Raises `CARRY_LOAD` on paths and roads inside town.
  * **Spoked Wagons & Carts** *(Wheelwright / Wainwright)*: `Planks` + `Hewn Beams` + `Staves & Shafts` + `Iron` tires + `Pitch`/`Tallow` axle grease + **Draft Animals** (`S14`). Requires roads/open ground; powers district-to-district hauling (`C6`) and trade caravans.
* **Water Craft:**
  * **Dugouts & Bark/Skin Boats:** Hollowed `Logs`, or `Staves & Shafts` + `Bark`/`Hides` + `Pitch`. Zero iron; extends `fisher` reach and river crossings early.
  * **Planked Boats, Barges & Sailing Craft:** `Planks` + `Hewn Beams` ribs + `Pitch` caulking + `Iron` nails (or pegs/rope) + `Cloth`/`Linen` sails + `Rope`. Boosts coastal/river catches, district ferries, and water `TownTrade` (`Of the Water`, `cosmopolitan`).
* **Workshop Capital & Power:**
  * **Workshop Gear** (`Planks` + `Staves & Shafts` + `Leather` + `Iron` pins): Spinning wheels, treadle looms, pole lathes, bellows—enabling tier-1/tier-2 workshop output.
  * **Waterwheels & Windmills:** Mechanical power multiplying sawmills, grain mills, and ironworks.

---

### Branch D: Forest Chemistry, By-Products & Field/Military Gear

1. **Tanning & Leathercraft:** `Bark` (from felling `Logs` / coppicing) + `Hides` (`hunter`, `herder`) + `Lime` + `Water` → **Leather** (`Tannery`). Feeds cold-weather boots/coats, smithy **bellows**, draft **harnesses**, water skins, **shields & armor**.
2. **Tar, Pitch & Lacquer:** Resinous `Smallwood`/stumps → **Tar Kiln** → **Pine Tar / Pitch** (boat caulking, barrel sealing, axle grease, timber/stilt weatherproofing, torches); sap/oils → **Resin/Lacquer** (fine woodenware & shields).
3. **Wood Ash → Potash, Soap, Glass & Soil:** Ash collected from winter hearths, `collier's hearth`, and kilns:
   * **Potash + `Tallow`/Animal Fat** → **Soap** (urban sanitation/health at city scale).
   * **Potash + `Sand` + `Lime`** → **Glass** (window panes cutting winter fuel loss; bottles/lanterns).
   * **Ash Lye** → cloth fulling/bleaching (`weaver`) and potash soil dressing (`S12`).
4. **Soot & Oak Galls → Ink & Dyes:** `Soot`/`Charcoal` + `Oak Galls` + `Iron` → **Ink** (civic records, by-laws, `lettered`/`word` institutions); `Bark`/heartwood + ash mordant → **Natural Dyes** for cloth.
5. **Agriculture & Military (`S14`, `C7`):**
   * **Ploughs & Harrows:** `Hewn Beams` + `Staves & Shafts` + `Iron` share (or fire-hardened wood) + draft animals.
   * **Military Arms (`C7`):** **Bows & Arrows** (seasoned `Staves`/composite horn-sinew + `Iron` heads + feathers + `Flax` string), **Spears/Polearms** (`Staves & Shafts` + `Iron` points), **Shields** (`Planks` + `Leather` + `Iron` boss), **Palisades, Gates & Watchtowers** (`Logs`/`Hewn Beams` + `Iron` spikes).

---

## 5. Non-Wood Raw Materials (Same Model Applied)

| Pillar | Status in Repo | Raw Split & Automatic By-Products | Intermediates & Cross-Feeds | Complexity |
|---|---|---|---|---|
| **Stone & Limestone** | `TownDeposits` (`STONE`, `LIMESTONE_SHARE = 0.45`); `masonry` & `paving_stones` are currently dead ends | **Fieldstone/Rubble** (tier-0 `stone_pit`, no iron) vs. **Quarried Blocks** (tier-1 `quarry` with iron tools + `Hewn Beams` shoring) | **Lime** (`+ Smallwood`) → Mortar, Whitewash/Plaster, **Tanning**, **Glass**. **Cut Stone** → Millstones, Statues, **Masonry** (Stone Homes, City Walls `C7`, Stone Bridges). **Paving Stones** → Paved Roads. | Medium → Complex |
| **Clay & Sand** | Clay in `TownDeposits` (`400`/tile); Sand new (riverbanks/coasts) | **Clay** (simple digging) + **Sand** (bank gathering) | **Clay** + `Smallwood`/`Straw` → **Daub** (Wattle-and-Daub); Clay + `Smallwood` → **Bricks, Tiles, Pottery**. **Sand** + `Lime` + `Potash` + `Charcoal`/`Coal` → **Glass**. | Simple (Clay) → Complex (Glass) |
| **Metals & Coal** | `Iron` in `TownDeposits` (`c3_iron`/`c3_iron_line`); Copper/Tin/Coal in roadmap backlog | **Copper & Tin** (simpler pit smelting) vs. **Iron Ore** (`ore_pit` → deep `mine` using `Hewn Beams` + `Pitch` torches); **Coal** (mineral fuel) | **Bronze** (iron-free early tools/fittings/bells). **Bar Iron** (`Ore + Charcoal/Coal + Leather bellows`) → `Iron Tools`, hoops, nails, tires, ploughshares, weapons. | Medium (Bronze) → Complex (Iron) |
| **Animals & Game** | `Herder` (`wool`, `meat`, `manure` in code) & `Hunter` (`game` in code) | Primary `Meat`, `Milk`, `Wool`, `Draft Power` + automatic **Hides/Furs, Tallow, Bone/Horn/Sinew, Feathers, Manure** | **Hides + `Bark` + `Lime`** → Leather. **Furs** → cold clothing. **Tallow + `Potash`** → Soap; + `Flax` → Candles. **Bone/Sinew** → Joinery glue, bowstrings. **Feathers** → Arrows, bedding. | Simple primary → Rich by-products |
| **Crops, Fibers & Wetlands** | `Farm` (`food` in code); `Flax/Hemp` & `Orchards` in backlog | `Vegetables/Pulses`; `Grain` (**+ `Straw`** by-product); `Flax/Hemp` (requires `Water` retting); `Orchards` (**+ `Beeswax`**); `Reeds/Sod` | **Grain** + `Millstones`/`Hewn Beams` → Flour/Bread/Ale (in **Casks**). **Straw/Reeds/Sod** → Thatch, turf roofs, daub, reed boats. **Flax/Hemp** → Linen, Sails, **Rope**, **Linseed Oil**. | Simple (Veg) → Medium (Fibers/Milling) |
| **Salt** | Roadmap backlog | **Sea-Salt Pans** (sun or boiled with `Smallwood`) or inland **Brine Springs / Rock Salt** | **Salt + Fish/Meat + `Casks`** → Long-keeping Salted Provisions (cuts spoilage, fuels trade & `C7` army rations); **Salt + Hides** → hide curing. | Simple extraction, high multiplier |

---

## 6. Overall Complexity Spectrum

| Tier | Chains Included | Purpose in Play |
|---|---|---|
| **Simple (1–2 steps)** | `Smallwood → Firewood`; `Salt`; `Clay → Bricks/Pottery`; `Baskets`; `Fieldstone → Cobbles`; `Vegetables/Fish/Game` | Keeps founding hamlets readable and resilient; players always have direct levers. |
| **Medium (2–3 steps)** | `Wool/Flax → Cloth/Linen/Rope`; `Hides + Bark + Lime → Leather`; `Grain → Mill → Bread/Ale`; `Staves + Iron → Casks`; `Copper + Tin → Bronze` | Drives family specialization, market pricing, and regional trade dependencies. |
| **Complex (3–4+ steps)** | `Logs → Sawmill (Planks/Beams) + Iron + Cloth + Pitch → Wagons/Boats/Buildings`; `Ore + Beams + Charcoal/Coal + Leather → Iron → Tools/Arms`; `Sand + Lime + Potash → Glass` | Gives towns and cities (`C6`) multi-stage lines whose bottlenecks matter and reward planning. |

---

## 7. Open Design Steps Before Implementation

1. **Stage by settlement size:** Decide which chains are active in **Hamlet**, **Village**, **Town**, and **City (`C6`)** so early towns aren't flooded with workplaces before population supports them.
2. **Wood species (`S17`) mapping:** Decide whether hardwood/softwood/coppice is tracked per tile or region biome, and how it gates `Logs` vs. `Staves & Shafts` vs. `Pitch`.
3. **`HomeLadder` split:** Confirm whether `Settlers`/`Established` accept everyday treen/baskets while `Prosperous` requires joined furniture / fine ware.
4. **Migration path:** Following [AGENTS.md](../AGENTS.md), any new wood split (`Logs`/`Smallwood`), intermediates, or cross-material lines should ship behind comparison metas (default off) and pass matched-seed divergence checks before becoming defaults.

