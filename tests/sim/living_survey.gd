extends SceneTree

# What the third generation's plates give and threaten (FireMountains, OreCountry; docs/WORLD_MAP.md), against the second's, without playing:
# the farmland round fire mountains and away from them, how many sites have copper, tin or both, and how near the places offered a first
# town stand to a living one. Five minutes a world; two with --ores, which looks at the third generation's ores alone.
# -- [--worlds=61,62] [--ores]

func _init() -> void:
	var worlds: PackedStringArray = ["61", "62"]
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--worlds="):
			worlds = argument.get_slice("=", 1).split(",", false)
	var sums: Dictionary = {}
	for world_seed: String in worlds:
		for generation: int in ([WorldMaker.LIVING] if OS.get_cmdline_user_args().has("--ores") else [WorldMaker.ATLAS, WorldMaker.LIVING]):
			var world: WorldMapData = WorldMaker.build(int(world_seed), generation)
			var terrain: RegionalTerrain = RegionalTerrain.new(world)
			var found: Dictionary = survey_ores(world, terrain)
			print("[ORES] world %s, generation %d: of %d sites, copper %d, tin %d, both %d, iron %d" % [world_seed, generation, found["sites"], found["copper"], found["tin"], found["both"], found["iron"]])
			for key: String in found:
				var total: Array = sums.get_or_add(key, [0, 0])
				total[generation - WorldMaker.ATLAS] += found[key]
			if generation == WorldMaker.LIVING and not OS.get_cmdline_user_args().has("--ores"):
				survey_soil(world_seed, world, terrain)
				survey_first(world_seed, world)
			terrain.wait_for_tasks()
	print("[ORES] in all, second generation then third: %s" % sums)
	quit()

func survey_ores(world: WorldMapData, terrain: RegionalTerrain) -> Dictionary:
	var found: Dictionary = {"sites": 0, "copper": 0, "tin": 0, "both": 0, "iron": 0}
	for region: WorldMapData.Region in world.regions:
		if world.is_frozen_region(region) or region.cell_count == 0:
			continue
		var site: Vector2i = terrain.world_to_tile_index(terrain.region_focus(region))
		var climate: Dictionary = terrain.climate_at(site)
		var map: Array = LocalCityMapGenerator.new(80, 60).generate_from_terrain(terrain, site, climate)
		MineralDeposits.lay(map, site, climate)
		var counts: Dictionary = MineralDeposits.count(map)
		found["sites"] += 1
		for kind: String in ["copper", "tin", "iron"]:
			found[kind] += 1 if counts.has(kind) else 0
		found["both"] += 1 if counts.has("copper") and counts.has("tin") else 0
	return found

# The share of open ground that is good farmland: at the cones' feet, and a good way off.
func survey_soil(world_seed: String, world: WorldMapData, terrain: RegionalTerrain) -> void:
	var near: Vector2i = Vector2i.ZERO
	var far: Vector2i = Vector2i.ZERO
	for fire: Dictionary in world.fires:
		for turn: int in range(12):
			for reach: float in [15.0, 35.0, 200.0, 220.0]:
				var tile: Vector2i = terrain.wrap_tile(terrain.world_to_tile_index(Vector2(fire["at"]) + Vector2.from_angle(TAU * turn / 12.0) * (float(fire["reach"]) + reach)))
				if not terrain.is_tile_on_planet(tile):
					continue
				var here: Dictionary = terrain.tile_at(tile)
				if here["type"] != "grass" and here["type"] != "hill":
					continue
				var add: Vector2i = Vector2i(1 if here["is_fertile"] else 0, 1)
				if reach < 100.0:
					near += add
				else:
					far += add
	print("[SOIL] world %s: good farmland at the feet of %d cones %d of %d open tiles (%d%%), far from them %d of %d (%d%%)" % [world_seed, world.fires.size(), near.x, near.y, 100 * near.x / maxi(1, near.y), far.x, far.y, 100 * far.x / maxi(1, far.y)])

func survey_first(world_seed: String, world: WorldMapData) -> void:
	var on_soil: int = 0
	var struck: Dictionary = {3: 0, 10: 0, 30: 0, 60: 0}
	var offered: Array[Dictionary] = FirstCountry.suggest(world)
	for place: Dictionary in offered:
		var region: WorldMapData.Region = world.get_region(int(place["region"]))
		on_soil += 1 if FireMountains.get_soil(world, region.centroid, world.fires) > 0.2 else 0
		var coast: float = TroubledCountry.read(world, region.centroid, {}, Vector2i.ZERO)["coast"]
		var first: int = RestlessGround.get_shocks(world, region.centroid, coast, 1, 60).reduce(func(least: int, shock: Dictionary) -> int: return mini(least, int(shock["year"])) if shock["kind"] != RestlessGround.TREMOR else least, 61)
		for years: int in struck:
			struck[years] += 1 if first <= years else 0
	var regions_on_soil: int = world.regions.reduce(func(sum: int, region: WorldMapData.Region) -> int: return sum + (1 if FireMountains.get_soil(world, region.centroid, world.fires) > 0.2 else 0), 0)
	print("[FIRST] world %s: %d of %d regions centred on black soil; of %d offered a first town, %d; struck within so many years: %s" % [world_seed, regions_on_soil, world.regions.size(), offered.size(), on_soil, struck])
