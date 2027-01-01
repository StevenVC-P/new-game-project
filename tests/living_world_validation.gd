extends SceneTree

# What the third generation's plates leave in the land (FireMountains, OreCountry; docs/WORLD_MAP.md): black soil at the feet of its fire
# mountains, the same whichever chunk lays it; copper and tin in their own country, the same to the survey, the founded town and a
# neighbour; and an older world has none of it. World generation itself: tests/world_generator_validation.gd.

const SEED: int = 61

var failures: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	var world: WorldMapData = WorldMaker.build(SEED)
	var terrain: RegionalTerrain = RegionalTerrain.new(world)
	test_black_soil(world, terrain)
	test_ores(world, terrain)
	test_the_page_says_so(world)
	test_an_older_world_has_none()
	terrain.wait_for_tasks()
	if failures > 0:
		push_error("Living world validation failed: %d failure(s)" % failures)
		quit(1)
		return
	print("Living world validation passed")
	quit()

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error(what)

func test_black_soil(world: WorldMapData, terrain: RegionalTerrain) -> void:
	# Farmland on the open ground round some cones on warm, watered land, against ground well away from them.
	var near: Vector2i = Vector2i.ZERO
	var far: Vector2i = Vector2i.ZERO
	var seen: int = 0
	for fire: Dictionary in world.fires:
		if seen >= 6 or WorldFieldBuilder.temperature(world.latitude_at(fire["at"].y), 0.1) < 0.4:
			continue
		seen += 1
		for turn: int in range(8):
			for away: float in [20.0, 210.0]:
				var tile: Vector2i = terrain.wrap_tile(terrain.world_to_tile_index(Vector2(fire["at"]) + Vector2.from_angle(TAU * turn / 8.0) * (float(fire["reach"]) + away)))
				for step: int in range(4):
					var here: Dictionary = terrain.tile_at(tile + Vector2i(step, step))
					if here["type"] == "grass" or here["type"] == "hill":
						var add: Vector2i = Vector2i(1 if here["is_fertile"] else 0, 1)
						if away < 100.0:
							near += add
						else:
							far += add
	print("  good farmland near %s, far %s" % [near, far])
	_check(near.y > 20 and far.y > 20 and float(near.x) / near.y > 1.6 * float(far.x) / far.y, "the ground round a fire mountain is richer: %s against %s" % [near, far])
	# A tile on a chunk's edge is the same to both chunks that hold it.
	var fire: Dictionary = world.fires[0]
	var chunk: Vector2i = terrain.chunk_of_tile(terrain.world_to_tile_index(fire["at"]))
	var one: RegionalChunk = terrain.make_chunk(chunk)
	var two: RegionalChunk = terrain.make_chunk(chunk + Vector2i(1, 0))
	var edge: int = (chunk.x + 1) * RegionalTerrain.CHUNK_TILES
	for y: int in range(chunk.y * RegionalTerrain.CHUNK_TILES, (chunk.y + 1) * RegionalTerrain.CHUNK_TILES):
		for x: int in range(edge - 2, edge + 2):
			if one.has_tile(Vector2i(x, y)) and two.has_tile(Vector2i(x, y)):
				_check(one.tile_dictionary(Vector2i(x, y)) == two.tile_dictionary(Vector2i(x, y)), "chunks join at %d, %d" % [x, y])

func test_ores(world: WorldMapData, terrain: RegionalTerrain) -> void:
	var source: Dictionary = world.ores.filter(func(ore: Dictionary) -> bool: return ore["kind"] == OreCountry.COPPER and world.is_land_at(ore["at"]))[0]
	var site: Vector2i = terrain.wrap_tile(terrain.world_to_tile_index(source["at"]))
	var climate: Dictionary = terrain.climate_at(site)
	var middle: Vector2i = site * LocalCityMapGenerator.TOWN_TILES_PER_REGIONAL_TILE
	_check(OreCountry.is_rich(climate["ores"], OreCountry.COPPER, middle), "a site by a source is in copper's country")
	_check(bytes_to_var(var_to_bytes(climate)) == climate, "which is saved with it")
	# Two sites whose land overlaps read every spot of it alike.
	var beside: Dictionary = terrain.climate_at(terrain.wrap_tile(site + Vector2i(9, 4)))
	for y: int in range(-40, 80, 10):
		for x: int in range(-60, 100, 10):
			for kind: String in OreCountry.KINDS:
				_check(OreCountry.is_rich(climate["ores"], kind, middle + Vector2i(x, y)) == OreCountry.is_rich(beside["ores"], kind, middle + Vector2i(x, y)), "neighbours agree on %s at %d, %d" % [kind, x, y])
	# Hills all over: many more veins in its country than out of it, and other ores the same either way.
	var counts: Array[Dictionary] = []
	for ores: Array in [[[OreCountry.COPPER, middle.x, middle.y, 2000]], []]:
		var map: Array = range(160).map(func(_y: int) -> Array: return range(160).map(func(_x: int) -> Dictionary: return {"type": "ground", "is_hill": true, "resource": "none"}))
		MineralDeposits.lay(map, site, {"ores": ores})
		counts.append(MineralDeposits.count(map))
	print("  in copper's country %s; out of it %s" % counts)
	_check(int(counts[0].get("copper", 0)) > 3 * int(counts[1].get("copper", 0)), "copper lies where the plates left it: %s" % [counts])
	_check(counts[0].get("tin", 0) == counts[1].get("tin", 0), "and tin is no nearer for it")

func test_the_page_says_so(world: WorldMapData) -> void:
	var told: int = 0
	for fire: Dictionary in world.fires:
		var region: WorldMapData.Region = world.get_region(world.region_id_at(fire["at"]))
		if fire["alive"] and region != null and not world.is_frozen_region(region):
			var page: Dictionary = RegionFacts.describe(world, region)
			_check(str(page["good"][0]).begins_with("Black, rich soil"), "the soil is told of: %s" % [page["good"]])
			_check((page["bad"] as Array).any(func(line: String) -> bool: return line.ends_with("may wake.")), "and the danger: %s" % [page["bad"]])
			told += 1
	_check(told > 0, "somewhere")

func test_an_older_world_has_none() -> void:
	var world: WorldMapData = WorldMaker.build(SEED, WorldMaker.ATLAS)
	_check(world.fires.is_empty() and world.ores.is_empty() and world.generation == WorldMaker.ATLAS, "no cones, no ore country")
	var terrain: RegionalTerrain = RegionalTerrain.new(world)
	_check(not terrain.climate_at(terrain.world_to_tile_index(world.regions[20].centroid)).has("ores"), "and its towns' ores are as they were")
	_check(not RestlessGround.get_mountains(world).is_empty(), "its fire mountains are those it had")
	terrain.wait_for_tasks()
