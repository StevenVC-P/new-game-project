extends RefCounted

# The fixed "ore towns" group (docs/TOOLS_LINE_BRIEF.md, Measures; docs/CITIES_DIRECTION.md, Next, step 2).
# Harness only: nothing in play reads it. The group is the list in tests/sim/ore_sites.json, found by
# tests/sim/ore_site_sweep.gd (its provenance is in tests/sim/ore_sites_run.txt). Each entry names a
# frontier region by id, the founding tile inside that region's 160x100 neighbourhood window, and the
# town's seed, so a town is rebuilt exactly. The helpers here build a site the way
# TownBuildingCheck.collect_sites does, for any region and tile.

const MainScript = preload("res://scripts/main.gd")
const LIST_PATH: String = "res://tests/sim/ore_sites.json"

# The world, terrain and frontier regions (in collect_sites' order), and a map generator.
static func open() -> Dictionary:
	var world: WorldMapData = FixedWorldDefinition.build()
	var terrain: RegionalTerrain = RegionalTerrain.new(world)
	var frontier: Array[WorldMapData.Region] = []
	for region: WorldMapData.Region in world.regions:
		if region.owner_kingdom_id == -1:
			frontier.append(region)
	frontier.sort_custom(func(a: WorldMapData.Region, b: WorldMapData.Region) -> bool: return a.climate + a.name < b.climate + b.name)
	return {"world": world, "terrain": terrain, "frontier": frontier, "generator": LocalCityMapGenerator.new(MainScript.CITY_MAP_WIDTH, MainScript.CITY_MAP_HEIGHT)}

# A region's neighbourhood window: its origin (regional tiles) and tiles.
static func window_of(context: Dictionary, region: WorldMapData.Region) -> Dictionary:
	var terrain: RegionalTerrain = context["terrain"]
	var size: Vector2i = MainScript.NEIGHBOURHOOD_SIZE
	var focus: Vector2i = terrain.world_to_tile_index(terrain.region_focus(region))
	var origin: Vector2i = Vector2i(terrain.wrap_tile_x(focus.x - size.x / 2), clampi(focus.y - size.y / 2, 0, terrain.size_tiles.y - size.y))
	return {"origin": origin, "tiles": terrain.extract_window(origin, size)}

# One site: the same dictionary collect_sites makes.
static func make_site(context: Dictionary, region: WorldMapData.Region, window: Dictionary, site: Vector2i, seed_value: int) -> Dictionary:
	var terrain: RegionalTerrain = context["terrain"]
	var tiles: Array = window["tiles"]
	var origin: Vector2i = window["origin"]
	var global_site: Vector2i = Vector2i(terrain.wrap_tile_x(origin.x + site.x), origin.y + site.y)
	var profile: SettlementSiteProfile = SettlementSiteProfile.analyze(Vector2(site), tiles, MainScript.CITY_RESOURCE_RANGE)
	profile.climate = terrain.climate_at(global_site)
	var generator: LocalCityMapGenerator = context["generator"]
	return {"label": region.name, "site": site, "map": generator.generate_from_terrain(terrain, global_site, profile.climate), "profile": profile, "seed": seed_value, "region_id": region.id, "global": global_site}

# The list's sites, in the list's order.
static func load_list() -> Array:
	var file: FileAccess = FileAccess.open(LIST_PATH, FileAccess.READ)
	if file == null:
		push_error("missing " + LIST_PATH)
		return []
	return (JSON.parse_string(file.get_as_text()) as Dictionary)["sites"]

static func build_group() -> Array:
	var entries: Array = load_list()
	var context: Dictionary = open()
	var by_id: Dictionary = {}
	for region: WorldMapData.Region in context["frontier"]:
		by_id[region.id] = region
	var windows: Dictionary = {}
	var sites: Array = []
	for entry: Dictionary in entries:
		var region_id: int = int(entry["region"])
		var region: WorldMapData.Region = by_id[region_id]
		if not windows.has(region_id):
			windows[region_id] = window_of(context, region)
		var site: Dictionary = make_site(context, region, windows[region_id], Vector2i(int(entry["x"]), int(entry["y"])), int(entry["seed"]))
		sites.append(site)
	(context["terrain"] as RegionalTerrain).wait_for_tasks()
	return sites
