# Town Map

The town map is the smallest scale under the world atlas and the regional map: the player's town on its 64x44 tiles, where houses and workplaces are placed. Since 2026-10-26 it is the regional land around the site magnified four times, drawn in the regional map's miniature style under a pan and zoom camera, so zooming from the regional map into a town reads as the same world closer up.

## How To Run And Check It

- **In the game:** found a town on the regional map; the town view opens fitted to the window beside the sidebar. Wheel zooms toward the cursor (up to 6x), left or middle drag pans, arrow keys pan (letters and digits choose buildings here), Home refits. A click is a press and release without a drag.
- **Generator checks:** `tests/town_map_validation.gd` (headless): the same site always gives the same town; deep inside regional water or mountains the town has water or rock, woods are wooded apart from glades, open land is open apart from copses; every town keeps its floors; original (bounded) regional maps still get towns.
- **View checks:** `tests/town_map_view_validation.gd` (headless, plays the real flow): the town opens fitted beside a full-height sidebar; screen and tile coordinates agree at every zoom; a click plans the chosen building on the tile under the cursor and the town builds it there, the plot and clearing tools work (`docs/TOWN_BUILDING_MODEL.md`); a drag pans without placing; the wheel keeps the point under the cursor; sidebar clicks never reach the map; ground details stand only on open ground.
- **What town maps hold:** `tests/sim/town_map_probe.gd` prints the spread of farmland, trees, water, rock, deposits, roads, and buildable land over 160 real sites, and generation times. The site survey's thresholds come from it.
- **Screenshots:** `tests/visual/town_map_capture.gd` finds showcase sites (river, lakeshore, coast, woods, stone, arid, cold, plains) and renders each fitted and close up, a town grown by the stand-in player, every building type in both tiers, and the real game with a house selected, with `[PERF]` lines. Needs a window (command in `CLAUDE.md`).

## Scale And Generation

`scripts/world/local_city_map_generator.gd` makes the town map from the regional tiles around the site (owner decision 2026-10-26).

- **Four town tiles per regional tile.** The 64x44 town map covers the 16x11 regional tiles around the site, about its 7-tile catchment (the gold circle on the regional map). A 2x2 house is half a regional tile, close to how big the regional map draws houses.
- **Blended, warped, and noised.** Each town tile samples the regional fields (water, mountain, hill, forest, fertile, deposit, road) bilinearly between regional tile centers. The sample point moves by up to 0.45 regional tiles along a slow noise (domain warp), and a finer noise moves each threshold, so shores and wood edges curve instead of showing 4x4 blocks. Interiors never move: the warp stays under half a tile.
- **What the region holds, the town holds.** River, lake, and sea become water with a `water_kind`; mountains become rock; deposits become rock holding `resource` stone or iron; regional roads become `has_road` tiles, which block building; forest becomes woods; hill land is marked `is_hill` (slow to cross, and lit as rising ground). Play changes the town map too: felled and spreading woods, and worn paths (`docs/TOWN_BUILDING_MODEL.md`, Paths and Woodland).
- **What the region cannot say is decided at town scale.** Regional fertility only marks land near water, so the rest of the open land is arable in pockets ranked by a slow noise, with a share set by the site's temperature and moisture (6% on dry or frozen land up to 34% on wet temperate land, halved on hills). Hills get rock outcrops (22%), woods get glades (8%), open land gets copses (3%).
- **Floors.** The town's heart (radius 4) is cleared of trees and rock; every town keeps 180 buildable tiles, 18 fertile tiles, and 90 tree tiles, made up nearest the center first.
- **Deterministic per site.** Noise is sampled at global town coordinates, never from the game's random generator, so a site always gives the same town and the founded town is exactly the surveyed map.
- On the continuous map, `generate_from_terrain` reads a window cut around the site from `RegionalTerrain`, so a site near the neighbourhood's edge still gets the land beyond it. The site's climate comes from `RegionalTerrain.climate_at` and is stored on the site profile (`SettlementSiteProfile.climate`).

## Architecture

```
main.gd (rules, sidebar, input routing) --set_city / interaction state--> TownMapView (CanvasLayer -1, camera on map_root)
                                                                              |- table (screen space)
City.local_map + City.buildings -------------------------------------------> |- TownBoardLayer
SettlementSiteProfile.climate --------------------------------------------> |- TownGroundLayer (shaders/town_terrain.gdshader)
                                                                              |- TownQuartersLayer (the land and quarters round the core; CITY_QUARTERS.md)
                                                                              |- TownFeatureLayer (+ shrub and flower canvases)
                                                                              |- TownStructureLayer
                                                                              |- TownLensLayer (TownLenses; legend in screen space)
                                                                              '- TownOverlayLayer (+ placement ghost)
```

- **`main.gd`** owns the town and its rules. `sync_town_map_view` hands the view the town and the interaction state each frame (hovered tile, building being placed and whether it fits, inspected building, home-work links, walker time). Mouse events over the map go to `TownMapView.handle_mouse_event`; a click comes back as `map_clicked` and runs the same selection and placement as before (`on_town_map_clicked`). The sidebar is docked full height on the right (`get_city_sidebar_rect`), and the map fills the rest (`get_town_map_screen_rect`).
- **`TownMapView`** draws what it is given. A new town map rebuilds everything; otherwise it compares a development signature each frame (building type, place, upkeep in steps of ten, staffed or not, families camped) and, when it changes, `TownStructureLayer.refresh` finds which buildings look different and draws only those again.
- **The town has its own trees and rocks, and shares the rest.** `TownNaturePainter` draws the town's trees, brush, reeds and blocks, standing up like its buildings, for the core map and the quarters' atlas alike. `LandscapePainter` (the regional map's trees and peaks, seen from above; here only grass tufts, flowers and tree colours) and `BuildingPainter` (gabled buildings) were moved out of the regional layers; the regional captures were pixel-identical before and after. Trees take the climate's tree style (`RegionMapStyle.tree_style_for`) at 1.7x their regional size, and the ground uses `natural_palette.gdshaderinc` like the other two maps.
- **`BuildingVisuals`** maps each building type to a drawing and materials (the intended hook for sprites); `TownBuildingPainter` draws them, each trade with a drawing of its own. `TownHandWorkPainter` draws the hand workplaces, and `TownTradePainter` the specialised buildings: a new specialty takes `"drawing": "shop"` in `LineSpecialties` and a line in `SHOPS`, its shape and the goods in its yard. `tests/trade_looks_validation.gd` fails when one is missing or looks like another of its trade. `TownSignPainter` draws what a town carves over its doors and the places its families asked to be left alone (`LandWays`, `docs/LAND_WAYS.md`). **`TownInk`** holds what they share: inked outlines, roofs with their thatch, shingles, tiles or slates, walls, chimneys, trees, and `raise`, a building standing on a ground plan. A drawing is laid out on a grid of 24 across its plot (`spot`, `plan`, `unit`), so it fits a plot of any size. Its state says the season, how well the family in a home lives (`rung`, from `HomeLadder`), whether it is lived in, worked and kept up.
- **`CityBuildingOverlay`** (the building card) is placed from the view's screen rectangle for the building and kept inside the map area.

## Layers

| Layer | Draws | Recorded again when |
| --- | --- | --- |
| Table, board | The town as a model on a table, with the cut soil edge | Screen area changes |
| Ground (shader) | Meadow and farmland in the site's climate colors, forest floor, rock, stone and ore in ledges, tracks with ruts, cut banks and beaches, water with depth, waves and surf, grass in pen strokes, autumn and snow | New town map; its tracks when roads or quarters change (camera moves change uniforms) |
| Features | Trees on tree tiles, broken blocks on rock and deposits, reeds along rivers and lakes; shrubs from zoom 2.0 and flowers from 3.2 on open ground | New town map; then by strips of eight rows, where trees are felled or spread, or when the season turns; shrubs and flowers when buildings change |
| Structures | Every building on its plot; a tent for each family in temporary shelter and a bedroll by a fire for each unsheltered family, at the town's heart | That building's own look changes (`get_look`), or the level of detail; four buildings a frame, those in view first |
| Lens (`TownLensLayer`) | Only while a lens is on: a light wash over the land and the lens's tiles tinted by kind and value; its legend and summary in a screen-space panel at the map area's lower left | The lens changes, the day changes, or the land or layout changes |
| Overlay | Placement footprint and ghost, hover, selection, home-work links, worker badges, house pennants, upkeep plates, walkers | Every frame |

Shrub and flower visibility is switched in the rendering server, never with `visible` (which re-records); the whole view is hidden the same way when another view is shown, and re-applies that state when it enters the tree.

## Lenses

Sprint GEO1a: the land's differences shown so they become decisions. Z cycles five lenses and back to the plain map; Esc also returns to it (`main.gd` holds `town_lens`, a view setting that is not saved, and passes it to `TownMapView.set_lens`). `TownLenses` (`scripts/ui/town_lenses.gd`) reads the town and returns the tiles (`get_tiles`: tile -> kind and a 0-1 value) and a one-line summary (`get_summary`); `TownLensLayer` only draws them. With no lens on the layer draws nothing, so the plain map is unchanged.

| Lens | Tiles | Summary | Decision it serves |
| --- | --- | --- | --- |
| Soil | Open farmland (`is_fertile`, nothing on it) and each field tile, light to dark by its soil (`fertility`, S12); fields below 60% as tired | Open fertile tiles; the fields' average soil and how many are tired | Where to till, which field to rest |
| Water | Water by `water_kind`, water in a fisher's reach, and open buildable land by its distance to water (straight distance, as the errand to the nearest bank goes) | Kinds of water, the fish stock as a share of what the water holds, homes more than 10 tiles from water | Where homes and fishers go |
| Woods | Wooded tiles by standing timber, kept woods, woods marked for clearing, and where each woodcutter fells now (nearest marked woods, else nearest trees it may fell, by straight distance) | Timber that may be felled and kept; how far out the woodcutters fell (full wood within 6) | Which woods to keep or clear |
| Stone & clay | Stone, limestone and clay deposits by `deposit_left` | What is left of each kind, in how many tiles | Where quarries, pits and kilns stand, how long they last |
| Pasture | Open pasture (hill pasture darker: it counts double), and the pasture in a fold's reach | Folds and their flocks against what their pasture carries (S14); without folds, the open pasture | Where folds go, whether a flock has room |

The lens reads only: it fills none of the simulation's caches (the woods lens judges felling by straight distance rather than `TownWoodland`'s cached route search), so a lens never changes how the town plays (`tests/town_lenses_validation.gd`). The 60% and 10-tile thresholds are reading thresholds of the lens, not economy rules, and live in `TownLenses`.

## Key Decisions

- **The town is the region magnified (owner, 2026-10-26).** Town maps continue the regional landscape, replacing the abstract board shaped by direction hints, where lakes and coasts became a river edge.
- **Pan and zoom, fitted on open (owner, 2026-10-26).** Like the regional map; arrow keys pan because letters and digits choose buildings.
- **Same information, restyled (owner, 2026-10-26).** Worker dots became badges in the family's color (a red badge when vacant), preference stripes became pennants on houses, walkers became figures, and maintenance bars became slim plates. Plates show only when upkeep is below full or switched off, so "no plate" means fully maintained (a judgment call; easy to reverse in `TownOverlayLayer.draw_workplace_marks`). An idle workplace looks unused (fields lie fallow), and missing upkeep greys roofs.
- **Ink and colour (2026-12-29, owner's request for better buildings).** Buildings were flat roofs seen from straight above and told apart by colour. They now stand up, seen from the south like the houses on the world atlas, with the same ink line. What a home looks like says how its family lives: a cabin, a longer house with a chimney and beds, a tall house with a cross wing and a painted door. Fields, orchards and gardens go through the seasons. Family flags, plot stakes and walkers became smaller so the homes can be seen, and a walker at the end of the way is indoors. A workplace shows which of its three steps it has reached: hand work is a lean-to, a pit or a rack in the open, a workshop is a building, and a specialised building is larger and has its own goods in the yard (`trade_steps.png`). A workshop out of tools, which works by hand, still looks like a workshop. Before and after: `docs/media/town/`, made with `tests/visual/town_looks_capture.gd`.
- **The layout fills the window (owner, 2026-10-26).** The sidebar runs full height; when a selection fills it, the building key list shrinks to one line.
- **The land has height, ink and seasons (2026-12-30, the owner: the land "does a really good job visually telling me what it is, but compared to your icons for the town it's looking flat").** The ground shader follows the buildings' rules: seen from the south, light from the northwest. What stands higher shows a dark face to the south, a shadow to the east and a line of ink. So rock rises in ledges, and water lies under a cut bank with lines along its shore. Meadow is laid in washes with grass in pen strokes, which fade out from far off. Good soil has a fringe and then the deep green. Where the climate has seasons, leaves turn in autumn; in winter they fall and snow lies, more of it the colder the site and less on good soil, so the land can still be read. A warm or dry country stays as it is (`TownNaturePainter.season_of`). Pictures: `docs/media/town/land_before_after.jpg`, `land_seasons_and_climates.jpg`, made with `tests/visual/landscape_capture.gd`.
- **People stand up, and do what they are doing (2026-12-31, the owner: look over "how people are drawn", "as well roads and other visuals that havent been touched up recently").** Walkers were round tokens seen from above beside buildings seen from the south. `TownFolkPainter` draws men, women, children and the old as standing figures that step, face the way they walk, and carry the tool or load of their errand: a hoe, an axe, pails, a sack, firewood, a cart of stone. The family's colour is in the cloth. In winter they wear fleeces and the children stay in. They keep to one side of the way, a family walks in file, and for a sixth of their round they are seen at work if the work is on open ground. Nobody is drawn on a roof or a treetop. Only the drawing changed: routes and trips are the simulation's (`TownLogistics`). **The owner picked their looks from six designs** (`docs/media/town/people_designs.png`): number 6, the stout settlers, drawn a little smaller than in that picture (`SIZE` 0.50, not 0.56). Large heads, hands and tools and deeper dyes let them be read from farther off. The people of the outer quarters are the same figures, drawn in `quarter_walker.gdshader`; change the two together. The flat drawing is smoothed at its edges (MSAA 4x, set in `app.gd`), about 0.15 ms of GPU time a frame on the owner's card.
- **Roads are tracks, not slabs (2026-12-31).** The region stamps its roads four tiles deep, so they lay on the town as flat tan blocks. The ground rule is the same (no building, quick to walk), but `TownRoadTracks` now finds the line through that ground, joins its pieces, and the shader draws two ruts, a grass crown, a trampled verge and a broken ink edge along it, fading where it gives out. Trodden paths are sunk a little, with ragged edges and stones. A quarter's road carries on into the town to the first worn path, lanes join up, and the hard seam round the first town's ground is gone.
- **Great works in the town's ink (2026-12-31).** Bridge, quay, shrine, granary, college, conduit and walls were flat beige shapes. `GreatWorkPainter` now builds them from the same walls, slates and ink as the houses, and a half-built one shows its scaffold or the next arch's timber frame. A bridge has a road to it from the quarter's green, and no home stands under the conduit (`GreatWorkSites`), so homes in a quarter with either may stand a little differently than before. Pictures: `docs/media/town/people_before_after.png`, `great_works_before_after.png`.
- **Decoration never shows what the town map does not hold.** Trees only on tree tiles, boulders only on rock, details never under buildings, tents only for families without a house.
- **A quarry stands on stone (sprint S1b, `TownDeposits`).** It must take in stone-deposit tiles and may stand on them (rough ground nothing else is built on); its cut follows the stone's grade and the tiles underfoot, and each tile holds a finite amount, kept on the tile as `deposit_left`. A tile cut out becomes plain rock (`resource` back to `none`), so decoration follows. Ore is still drawn only.
- **Small noise offsets in the shader.** Each town shifts its ground texture by under 100 tiles. Larger offsets lost float precision in the finest noise octaves and drew one-pixel lines across the ground.
- **Marks fit the ground they stand on** (owner, 2026-12-30). Every post, stone, pile, rack or board on the map has a cause the player can find, a limit on how many a town can have, a shadow and a side in shade like the buildings, and a size that suits what stands beside it. Shared pieces (`TownBuildingPainter.log_pile`, `TownTradePainter.put`) are drawn once and used everywhere.

## Performance

Measured at 1600x900 on an RTX 3070 Ti (`tests/visual/town_map_capture.gd`):

- Rendering: about 0.2 ms CPU per frame; GPU 2.4 ms fitted in the game, about 6.4 ms close up on a grown town (the regional map runs 5-6 ms).
- The new drawings (2026-12-29) take four to six times longer to record, so only buildings that changed are drawn again. A lived town of 56 families at 10x, two runs each: middle frame 22 ms against 20 before, frames over 50 ms 67 against 71 to 74. Changing the level of detail: 18 ms at worst, 20 before. Opening a large town draws all of it at once: about 130 ms, 60 before (`tests/benchmarks/smooth_bench.gd`).
- The land redrawn (2026-12-30): drawing it costs about what it did (GPU 4 to 8 ms, against 4 to 6, on the same sites and towns, with another game open). Recording every tree of a thickly wooded map takes 280 ms, 160 before, so the woods are recorded in strips: felling a tree costs one strip, 57 ms at worst.
- People and roads (2026-12-31): a village of 39 families and about 80 people out of doors, the whole of it in view: walkers cost 2.5 ms a frame, 1.4 before; close in 0.5 ms, 1.1 before, since nobody off screen is drawn (`tests/visual/people_capture.gd`, one run of each). Each look is kept as a mesh the first time it is seen, which costs up to a millisecond a frame for a few seconds.
- Generation: about 37 ms per town map (worst 56 ms), on the main thread when a site is picked. Most of it is noise sampling and the ranking sorts.

## Gameplay Effect

Town maps changed, so balance was re-measured (2026-10-26):

- The map-luck probe got 42/42 towns off the ground on the continuous map (unchanged) and 46/48 on the original maps (47/48 before; both failed towns had room for 12 farms and 12 camps, and the new generator no longer consumes the game's random numbers, so founders differ). The worst continuous site has room for 9 farms (12 before).
- Farmland grew: fertile tiles per town are 118-1196 (median 364) on the continuous map, against 79-671 (median 160) before. Tree tiles stay above the old floor (at least 90).
- Water appears only where regional water lies within the town's 16x11 regional tiles: most sites have none, where before every site within 5 regional tiles of a river got a riverbank. No rule uses water yet.

## Remaining Work And Limitations

- **The regional map still draws the player's town by rule.** With the town map at a real scale, its buildings could now be placed on the regional map where they stand in town.
- **The player's spur road is not on the town map** (it is made after founding); world roads crossing the town's land are.
- **Roofs carry no snow**, and the regional and world maps show no seasons.
- Construction (sites, plots, the stockpile, storehouses, roads, routes) is drawn by `TownConstructionPainter` and the overlay; the design is in `docs/TOWN_BUILDING_MODEL.md`.
- **Generation runs on the main thread** at site pick (about 40 ms).
- **Bounded (original) regional maps carry no climate**, so their towns use temperate colors.
- **Integrated GPUs are untested.**
