extends SceneTree

# Generated worlds (WorldMaker): every seed must build cleanly and keep the design rules: open ocean, kingdoms with
# capitals inside their borders, unclaimed and contested frontier, routed roads, rivers that reach the sea, landmarks that
# are what they are called. The first generation of worlds must also stay exactly as it was, or saves on them won't load.
# Pass seeds after "--" to check others: --script res://tests/world_generator_validation.gd -- 7 8

const MainScript = preload("res://scripts/main.gd")
const DEFAULT_SEEDS: Array[int] = [1, 2, 3, 4]
# Worlds of the first generation as they were when the second came: {seed: [fingerprint, hash of the terrain]}.
const FIRST_WORLDS: Dictionary = {1: [3703056949, 2726234601], 61: [4076019986, 615882940], 290568: [4199030164, 4008149692]}
# And those of the second, when the third came.
const SECOND_WORLDS: Dictionary = {11: [499482301, 3918185091], 42: [2447072876, 3038426101], 61: [1952353225, 2750793855]}
# And of the third, with a hash of its faults, fire mountains and ores, which saves don't hold but play reads.
const THIRD_WORLDS: Dictionary = {11: [3139755165, 2608193080, 3558182938], 42: [441612397, 447586150, 3540946830], 61: [621559607, 585657677, 4046735677]}
# Polar land: share of all land beyond these latitudes.
const POLAR_LATITUDE_NORTH: float = 72.0
const POLAR_LATITUDE_SOUTH: float = -60.0
const MAX_POLAR_LAND_SHARE: float = 0.02
# A continent: a landmass of at least this share of the planet's political cells.
const CONTINENT_SHARE: float = 0.015

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	var seeds: Array[int] = []
	for arg: String in OS.get_cmdline_user_args():
		if arg.is_valid_int():
			seeds.append(int(arg))
	if seeds.is_empty():
		seeds = DEFAULT_SEEDS

	for world_seed: int in FIRST_WORLDS:
		test_a_generation_is_unchanged(world_seed, WorldMaker.FIRST, FIRST_WORLDS[world_seed])
	for world_seed: int in SECOND_WORLDS:
		test_a_generation_is_unchanged(world_seed, WorldMaker.ATLAS, SECOND_WORLDS[world_seed])
	for world_seed: int in THIRD_WORLDS:
		test_a_generation_is_unchanged(world_seed, WorldMaker.LIVING, THIRD_WORLDS[world_seed])
	for world_seed: int in seeds:
		var started_usec: int = Time.get_ticks_usec()
		var world: WorldMapData = WorldMaker.build(world_seed)
		var contested: int = 0
		var unclaimed: int = 0
		for region: WorldMapData.Region in world.regions:
			contested += 1 if region.is_contested() else 0
			unclaimed += 1 if region.is_unclaimed() else 0
		print("[GEN] seed %d built in %.0f ms: %d regions (%d unclaimed, %d contested), %d kingdoms, %d settlements, %d roads, %d rivers, %d lakes, land %.2f, continents %d, polar land %.3f" % [
			world_seed, (Time.get_ticks_usec() - started_usec) / 1000.0, world.regions.size(), unclaimed, contested,
			world.kingdoms.size(), world.settlements.size(), world.roads.size(), world.rivers.size(), world.lakes.size(),
			land_fraction(world), continent_count(world), polar_land_share(world)])
		check_world(world, world_seed, unclaimed, contested)
		_check(continent_count(world) >= 1, "the land should have a continent (seed %d)" % world_seed)
		check_geography(world, " (seed %d)" % world_seed)

	test_a_save_keeps_its_generation()
	test_same_seed_same_world(seeds[0])
	test_different_seeds_differ(seeds[0])
	await test_game_plays_on_a_generated_world(seeds[0])

	if failure_count > 0:
		push_error("World generator validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("World generator validation passed.")
	quit()

func check_world(world: WorldMapData, world_seed: int, unclaimed: int, contested: int) -> void:
	var tag: String = " (seed %d)" % world_seed
	for warning: String in world.build_warnings:
		print("[GEN] warning", tag, ": ", warning)
	_check(world.build_warnings.is_empty(), "a generated world should build without warnings" + tag)
	_check(world.world_seed == world_seed, "the world should remember its seed" + tag)

	var land: float = land_fraction(world)
	_check(land > 0.2 and land < 0.4, "the planet should be mostly ocean with substantial land" + tag)
	if world.generation == WorldMaker.FIRST:
		_check(continent_count(world) >= 3, "the land should form several continents" + tag)
		_check(polar_land_share(world) <= MAX_POLAR_LAND_SHARE, "little land should lie in the polar seas" + tag)

	_check(world.kingdoms.size() >= 3, "the world should start with several kingdoms" + tag)
	_check(world.regions.size() <= 254, "the political texture holds at most 254 regions" + tag)
	_check(world.rivers.size() >= 8, "the world should have river systems" + tag)
	_check(unclaimed >= 10, "the world should leave unclaimed frontier" + tag)
	_check(contested >= 2, "some regions should be contested" + tag)

	for kingdom: WorldMapData.Kingdom in world.kingdoms:
		var capital: WorldMapData.Settlement = world.get_settlement(kingdom.capital_settlement_id)
		_check(capital != null and capital.kingdom_id == kingdom.id, "a kingdom's capital should lie inside it: " + kingdom.name + tag)
		_check(world.get_kingdom_regions(kingdom.id).size() >= 2, "a kingdom should hold more than one region: " + kingdom.name + tag)

	var region_names: Dictionary = {}
	var map_seeds: Dictionary = {}
	for region: WorldMapData.Region in world.regions:
		_check(region.cell_count > 0, "every region should own land: " + region.name + tag)
		_check(not region_names.has(region.name), "region names should be unique: " + region.name + tag)
		_check(not map_seeds.has(region.regional_map_seed), "regional map seeds should be distinct: " + region.name + tag)
		region_names[region.name] = true
		map_seeds[region.regional_map_seed] = true

	var settlement_names: Dictionary = {}
	for settlement: WorldMapData.Settlement in world.settlements:
		_check(not settlement_names.has(settlement.name), "settlement names should be unique: " + settlement.name + tag)
		settlement_names[settlement.name] = true
		_check(world.is_land_at(settlement.position), "a settlement should stand on land: " + settlement.name + tag)
		var region: WorldMapData.Region = world.get_region(settlement.region_id)
		_check(region != null and settlement.kingdom_id == region.owner_kingdom_id, "settlement allegiance should follow its region: " + settlement.name + tag)

	var classes: Dictionary = {}
	for road: WorldMapData.Road in world.roads:
		classes[road.road_class] = true
	_check(classes.size() == 3, "local, regional, and major roads should all exist" + tag)

# What the second generation promises of its land.
func check_geography(world: WorldMapData, tag: String) -> void:
	var kinds: Dictionary = {}
	for landmark: WorldMapData.Landmark in world.landmarks:
		kinds[landmark.kind] = int(kinds.get(landmark.kind, 0)) + 1
		var by_the_sea: bool = is_near_sea(world, landmark.position)
		if landmark.kind == WorldLandmarks.HARBOUR or landmark.kind == WorldLandmarks.STRAIT or landmark.kind == WorldLandmarks.DELTA:
			_check(by_the_sea, "%s should be by the sea" % landmark.name + tag)
		elif landmark.kind == WorldLandmarks.PASS:
			_check(world.is_land_at(landmark.position), "%s should be on land" % landmark.name + tag)
	_check(int(kinds.get(WorldLandmarks.HARBOUR, 0)) >= 5, "the coast should have harbours" + tag)
	_check(int(kinds.get(WorldLandmarks.PEAK, 0)) >= 1, "the ranges should have a highest peak" + tag)
	var wet: int = 0
	for lake: WorldMapData.Lake in world.lakes:
		_check(not lake.cells.is_empty(), "a lake should know its water" + tag)
		wet += lake.cells.size()
	_check(world.lakes.is_empty() or wet > 0, "lakes should cover ground" + tag)
	for river: WorldMapData.River in world.rivers:
		_check(river.points.size() == river.widths.size(), "a river should have a width all along" + tag)
	check_fires(world, tag)
	var inland: int = 0
	var coastal: int = 0
	for region: WorldMapData.Region in world.regions:
		inland += 0 if region.has_coast else 1
		coastal += 1 if region.has_coast else 0
	print("[GEN]   landmarks %s, regions on the sea %d, inland %d, longest river %d" % [kinds, coastal, inland, world.rivers.reduce(func(most: int, river: WorldMapData.River) -> int: return maxi(most, river.points.size()), 0)])
	_check(inland >= 5 and coastal >= 20, "there should be both seaside and inland country" + tag)

# A fire mountain is a hill in the land, of a kind its plates would make, and stands out of the water.
func check_fires(world: WorldMapData, tag: String) -> void:
	var awake: int = 0
	for fire: Dictionary in world.fires:
		awake += 1 if fire["alive"] else 0
		_check(world.is_land_at(fire["at"]), "a fire mountain should stand on land: %s" % fire + tag)
		_check(world.terrain_at(fire["at"]).a > 0.5, "and be a mountain: %s" % fire + tag)
		_check(fire["alive"] == (fire["name"] != ""), "the living are named" + tag)
		_check(FireMountains.get_soil(world, fire["at"], world.fires) > 0.5, "on black ground" + tag)
	_check(awake >= 4 and world.fires.size() > awake, "some should be awake and some cold: %d of %d" % [awake, world.fires.size()] + tag)
	_check(RestlessGround.get_mountains(world).size() == awake, "only the living can wake" + tag)
	for kind: String in OreCountry.KINDS:
		_check(world.ores.any(func(ore: Dictionary) -> bool: return ore["kind"] == kind), "there should be %s somewhere" % kind + tag)
	print("[GEN]   fire mountains %d awake, %d cold" % [awake, world.fires.size() - awake])

func is_near_sea(world: WorldMapData, at: Vector2) -> bool:
	for ring: int in range(0, 6):
		for turn: int in range(16):
			if world.elevation_at(at + Vector2.from_angle(turn * TAU / 16.0) * ring * 8.0) < 0.0:
				return true
	return false

func test_a_generation_is_unchanged(world_seed: int, generation: int, was: Array) -> void:
	var world: WorldMapData = WorldMaker.build(world_seed, generation)
	_check(world.generation == generation, "a world should know its generation")
	_check(GameState.world_fingerprint(world) == was[0], "world %d of generation %d has changed: saves on it won't load" % [world_seed, generation])
	_check(hash(world.terrain_image.get_data()) == was[1], "the land of world %d of generation %d has changed under its towns" % [world_seed, generation])
	if was.size() > 2:
		_check(hash([world.faults, world.fires, world.ores]) == was[2], "the faults, fire mountains or ores of world %d of generation %d have moved" % [world_seed, generation])

func test_a_save_keeps_its_generation() -> void:
	_check(WorldMaker.generation_of({"world_seed": 1}) == WorldMaker.FIRST, "a save from before the second generation is on a world of the first")
	_check(WorldMaker.generation_of({"world_seed": 1, "world_generation": 2}) == 2, "a save should say which generation its world is")

func test_same_seed_same_world(world_seed: int) -> void:
	var first: WorldMapData = WorldMaker.build(world_seed)
	var second: WorldMapData = WorldMaker.build(world_seed)
	_check(first.terrain_image.get_data() == second.terrain_image.get_data(), "the same seed should give the same terrain")
	_check(first.region_grid == second.region_grid, "the same seed should give the same regions")
	var same_names: bool = first.settlements.size() == second.settlements.size()
	for i in range(mini(first.settlements.size(), second.settlements.size())):
		same_names = same_names and first.settlements[i].name == second.settlements[i].name
	_check(same_names, "the same seed should give the same settlements")

# The real game on a generated planet: it opens there, and a frontier region with a village
# opens on the regional map with that village in it and sites to found a town.
func test_game_plays_on_a_generated_world(world_seed: int) -> void:
	root.size = Vector2i(1600, 900)
	var main: Node2D = MainScript.new()
	main.world_seed = world_seed
	root.add_child(main)
	for _frame in range(3):
		await process_frame
	_check(main.world_map_data.world_seed == world_seed, "the game should play on the requested generated world")
	var frontier: WorldMapData.Region = null
	for region: WorldMapData.Region in main.world_map_data.regions:
		# One without a river: the map opens on a region's river, which may lie a long way from its village.
		if region.owner_kingdom_id == -1 and not region.has_river and not main.world_map_data.get_settlements_in_region(region.id).is_empty():
			frontier = region
			break
	_check(frontier != null, "a generated world should have a settled frontier region")
	if frontier != null:
		var status: Dictionary = main.world_map_view.get_region_entry_status(frontier)
		_check(bool(status["can_settle"]), "frontier on a generated world should be settleable: " + frontier.name)
		main.world_map_view.request_region_entry(frontier.id)
		main.wait_for_neighbourhood_job()
		_check(main.current_view == MainScript.VIEW_REGION, "entering a generated region should open the regional map")
		_check(not main.region_founding_sites.is_empty(), "a generated frontier region should offer founding sites: " + frontier.name)
		var village: String = main.world_map_data.get_settlements_in_region(frontier.id)[0].name
		_check(main.cities.any(func(city: City) -> bool: return city.name == village), "the region's village should be a town of the neighbourhood: " + village)
	main.queue_free()
	for _frame in range(3):
		await process_frame

func test_different_seeds_differ(world_seed: int) -> void:
	var first: WorldMapData = WorldMaker.build(world_seed)
	var other: WorldMapData = WorldMaker.build(world_seed + 1000)
	_check(first.region_grid != other.region_grid, "different seeds should give different worlds")

func land_fraction(world: WorldMapData) -> float:
	var land: int = 0
	for region_id: int in world.region_grid:
		if region_id >= 0:
			land += 1
	return float(land) / world.region_grid.size()

func polar_land_share(world: WorldMapData) -> float:
	var land: int = 0
	var polar: int = 0
	var size: Vector2i = world.political_size
	for y in range(size.y):
		var latitude: float = world.latitude_at((y + 0.5) / size.y * world.world_size.y)
		for x in range(size.x):
			if world.region_grid[y * size.x + x] >= 0:
				land += 1
				if latitude > POLAR_LATITUDE_NORTH or latitude < POLAR_LATITUDE_SOUTH:
					polar += 1
	return float(polar) / maxf(land, 1.0)

# Landmasses (8-connected, wrapping) of at least CONTINENT_SHARE of the planet.
func continent_count(world: WorldMapData) -> int:
	var size: Vector2i = world.political_size
	var seen: PackedByteArray = PackedByteArray()
	seen.resize(size.x * size.y)
	var count: int = 0
	for start in range(size.x * size.y):
		if seen[start] == 1 or world.region_grid[start] < 0:
			continue
		seen[start] = 1
		var queue: PackedInt32Array = PackedInt32Array([start])
		var head: int = 0
		while head < queue.size():
			var current: int = queue[head]
			head += 1
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var y: int = current / size.x + dy
					if y < 0 or y >= size.y:
						continue
					var n: int = y * size.x + posmod(current % size.x + dx, size.x)
					if seen[n] == 0 and world.region_grid[n] >= 0:
						seen[n] = 1
						queue.append(n)
		if queue.size() >= CONTINENT_SHARE * size.x * size.y:
			count += 1
	return count

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
