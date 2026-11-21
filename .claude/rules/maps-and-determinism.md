---
paths:
  - "scripts/world/**"
  - "scripts/visuals/**"
  - "shaders/**"
---

# Maps and determinism

Design: `docs/WORLD_MAP.md`, `docs/REGIONAL_MAP.md`, `docs/TOWN_MAP.md`.

- **Generated worlds** use only the generator's `rng`, in a fixed order, with ties broken by index.
- **Regional tiles** are a pure function of global position, or chunks stop joining. The original `region_map_generator.gd` output must stay byte-identical (`tests/region_map_validation.gd` checks fingerprints).
- **Town maps** never use the game `rng`, and the founded town must equal the surveyed one. Changing that generator changes balance: re-run `tests/sim/map_luck_check.gd` and `town_map_probe`.
- Decoration never shows what the tile data doesn't hold (enforced by tests).
- Call `RegionalTerrain.wait_for_tasks()` before quitting a script that streamed chunks, or Godot hangs.
- Coordinates reach 72,000. Keep polygons local and shader noise coordinates small.
- Don't toggle `visible` on map layers. Use `RenderingServer.canvas_item_set_visible`, and re-apply it in `_ready`.
- Town maps change in play: watch `TownWoodland.land_version`, `TownLogistics.paths_version` and `layout_version`. A route-grid rebuild costs about 40 ms, so avoid layout changes in loops. Routes are half-tile cells (`cell_position`).
- Headless Godot can't run shaders. Check rendering with the windowed captures in `tests/visual/*_capture.gd`.
