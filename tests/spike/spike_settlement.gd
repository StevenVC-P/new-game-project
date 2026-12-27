class_name SpikeSettlement
extends RefCounted

# Map scale proving test 2: one settlement's authoritative state, which both views read. The land
# comes from position-pure sectors; development is a list of buildings and major roads; the
# land-use record per regional tile is derived from those, and is all the regional view may read.
#
# The growth here is load for the rendering test, not a design for how cities grow: real growth
# belongs to families (HomeSites) and groups. A real town can be read in with from_city().

const SECTOR: int = 256
const TILES_PER_REGIONAL: int = LocalCityMapGenerator.TOWN_TILES_PER_REGIONAL_TILE

const WATER: int = 1
const ROUGH: int = 2
const TREES: int = 4
const FERTILE: int = 8
const HILL: int = 16
const ROAD: int = 32
const SEA: int = 64
const LAKE: int = 128

const FREE: int = 0
const BUILT: int = 1
const STREET: int = 2
const FARM: int = 3

# Blocks: homes on every other tile, a street down one side and along the other (4.9 tiles a home).
const BLOCK: Vector2i = Vector2i(13, 9)
const DISTRICT: int = 117
const HOUSEHOLD_PEOPLE: int = 4
const FARM_PEOPLE: int = 8
const WORKPLACE_SHARE: float = 0.04
const WORKPLACE_KINDS: Array[String] = ["woodcutter", "stonecutter", "storehouse", "brickworks", "tileworks", "mason_yard"]
const ARTERIALS: int = 7

var site: Vector2i = Vector2i.ZERO
var people: int = 0
var size: Vector2i = Vector2i.ZERO
# Global town tile of (0, 0).
var origin: Vector2i = Vector2i.ZERO
var climate: Dictionary = {}
var flags: PackedByteArray = PackedByteArray()
var resources: PackedByteArray = PackedByteArray()
var occupied: PackedByteArray = PackedByteArray()
# x, y, width, height, kind index, variant.
var buildings: PackedInt32Array = PackedInt32Array()
var kinds: PackedStringArray = PackedStringArray()
# Major roads as tile-space polylines. Both views draw these same lines.
var arterials: Array[PackedVector2Array] = []
# Land-use record per regional tile, in regional_size rows from regional_origin.
var regional_origin: Vector2i = Vector2i.ZERO
var regional_size: Vector2i = Vector2i.ZERO
var record_built: PackedByteArray = PackedByteArray()
var record_street: PackedByteArray = PackedByteArray()
var record_farm: PackedByteArray = PackedByteArray()
var record_cleared: PackedByteArray = PackedByteArray()
# Land before development: woods felled are a fact the record must carry.
var flags_before: PackedByteArray = PackedByteArray()
var timings: Dictionary = {}

func index(x: int, y: int) -> int:
	return y * size.x + x

func has_flag(x: int, y: int, flag: int) -> bool:
	return flags[index(x, y)] & flag != 0

func center() -> Vector2i:
	return size / 2

func building_count() -> int:
	return buildings.size() / 6

# --- Land ----------------------------------------------------------------------------------------

# The land in sectors, each generated alone: the same land as one big window, which is the claim
# proving test 1 makes, with a sector's dictionaries freed as soon as it is packed.
func generate_land(terrain: RegionalTerrain, town_site: Vector2i, map_size: Vector2i, cache_path: String) -> void:
	site = town_site
	size = map_size
	climate = terrain.climate_at(site)
	origin = site * TILES_PER_REGIONAL + Vector2i(TILES_PER_REGIONAL, TILES_PER_REGIONAL) / 2 - size / 2
	var started: int = Time.get_ticks_msec()
	if FileAccess.file_exists(cache_path):
		var file: FileAccess = FileAccess.open(cache_path, FileAccess.READ)
		flags = file.get_buffer(size.x * size.y)
		resources = file.get_buffer(size.x * size.y)
		print("[RENDER] land read from cache in %d ms" % (Time.get_ticks_msec() - started))
	else:
		flags.resize(size.x * size.y)
		resources.resize(size.x * size.y)
		var generator: LocalCityMapGenerator = LocalCityMapGenerator.new(SECTOR, SECTOR)
		for sy in range(0, size.y, SECTOR):
			for sx in range(0, size.x, SECTOR):
				# Sector center in regional tiles, chosen so tile (0,0) lands on the sector's corner.
				var sector_site: Vector2i = (origin + Vector2i(sx, sy) + Vector2i(SECTOR, SECTOR) / 2 - Vector2i(TILES_PER_REGIONAL, TILES_PER_REGIONAL) / 2) / TILES_PER_REGIONAL
				var tiles: Array = generator.generate_base_from_terrain(terrain, sector_site, climate)
				pack_tiles(tiles, Vector2i(sx, sy))
		var founding: Array = LocalCityMapGenerator.new(64, 44).generate_from_terrain(terrain, site, climate)
		pack_tiles(founding, center() - Vector2i(32, 22))
		timings["land_generate_ms"] = Time.get_ticks_msec() - started
		var file: FileAccess = FileAccess.open(cache_path, FileAccess.WRITE)
		file.store_buffer(flags)
		file.store_buffer(resources)
	occupied.resize(size.x * size.y)
	occupied.fill(FREE)

func pack_tiles(tiles: Array, at: Vector2i) -> void:
	for y in range(tiles.size()):
		var row: Array = tiles[y]
		var ty: int = at.y + y
		if ty < 0 or ty >= size.y:
			continue
		for x in range(row.size()):
			var tx: int = at.x + x
			if tx < 0 or tx >= size.x:
				continue
			var tile: Dictionary = row[x]
			var value: int = 0
			var is_water: bool = tile["type"] == "water"
			if is_water:
				value |= WATER
				var kind: String = tile["water_kind"]
				value |= SEA if kind == "sea" else (LAKE if kind == "lake" else 0)
			if tile["type"] == "rough":
				value |= ROUGH
			if tile["has_trees"]:
				value |= TREES
			if tile["is_fertile"]:
				value |= FERTILE
			if tile["is_hill"]:
				value |= HILL
			if tile["has_road"]:
				value |= ROAD
			var i: int = ty * size.x + tx
			flags[i] = value
			var resource: String = tile["resource"]
			resources[i] = 1 if resource == "stone" else (2 if resource == "iron" else 0)

# --- Placeholder growth ----------------------------------------------------------------------------

func grow(population: int) -> void:
	people = population
	flags_before = flags.duplicate()
	var started: int = Time.get_ticks_msec()
	var households: int = population / HOUSEHOLD_PEOPLE
	var radius: float = sqrt(households * 5.0 / PI)
	kinds = PackedStringArray(["house", "farm"])
	kinds.append_array(WORKPLACE_KINDS)
	lay_arterials(radius)
	var arterial_distance: PackedFloat32Array = coarse_arterial_distance()
	place_homes(households, radius, arterial_distance)
	place_farms(population / FARM_PEOPLE)
	build_record()
	timings["growth_ms"] = Time.get_ticks_msec() - started

func lay_arterials(radius: float) -> void:
	var noise: FastNoiseLite = LocalCityMapGenerator.make_noise(9101, 0.02)
	var reach: float = maxf(radius * 2.4, 90.0)
	for road in range(ARTERIALS):
		var heading: float = TAU * road / ARTERIALS + LandscapePainter.hash01(site.x, site.y, road) * 0.5
		var position: Vector2 = Vector2(center())
		var line: PackedVector2Array = PackedVector2Array([position])
		var walked: float = 0.0
		while walked < reach:
			heading += noise.get_noise_2d(position.x + road * 311.0, position.y) * 0.5
			var step: Vector2 = Vector2.from_angle(heading) * 4.0
			# Rivers are crossed only when no turn avoids them: bridges are the rare thing.
			for attempt in range(8):
				var turn: float = (attempt + 1) / 2 * 0.45 * (1.0 if attempt % 2 == 0 else -1.0)
				var ahead: Vector2 = position + step.rotated(turn)
				if is_inside_land(ahead) and not has_flag(int(ahead.x), int(ahead.y), WATER):
					step = step.rotated(turn)
					heading += turn
					break
			position += step
			walked += 4.0
			if not is_inside_land(position):
				break
			line.append(position)
		arterials.append(line)
		for i in range(line.size() - 1):
			stamp_road(line[i], line[i + 1])

func is_inside_land(point: Vector2) -> bool:
	return point.x >= 2.0 and point.y >= 2.0 and point.x < size.x - 3.0 and point.y < size.y - 3.0

func stamp_road(from: Vector2, to: Vector2) -> void:
	for t in range(5):
		var point: Vector2i = Vector2i(from.lerp(to, t / 4.0))
		for dy in range(2):
			for dx in range(2):
				var i: int = index(point.x + dx, point.y + dy)
				if flags[i] & WATER == 0:
					flags[i] = (flags[i] | ROAD) & ~TREES & ~ROUGH
				occupied[i] = STREET

# Distance to an arterial on a grid of 8-tile cells.
func coarse_arterial_distance() -> PackedFloat32Array:
	var cells: Vector2i = size / 8 + Vector2i.ONE
	var distance: PackedFloat32Array = PackedFloat32Array()
	distance.resize(cells.x * cells.y)
	distance.fill(1.0e6)
	var open: Array[Vector2i] = []
	for line: PackedVector2Array in arterials:
		for point: Vector2 in line:
			var cell: Vector2i = Vector2i(point) / 8
			if distance[cell.y * cells.x + cell.x] > 0.0:
				distance[cell.y * cells.x + cell.x] = 0.0
				open.append(cell)
	var head: int = 0
	while head < open.size():
		var cell: Vector2i = open[head]
		head += 1
		var next: float = distance[cell.y * cells.x + cell.x] + 8.0
		for offset: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
			var other: Vector2i = cell + offset
			if other.x < 0 or other.y < 0 or other.x >= cells.x or other.y >= cells.y:
				continue
			if distance[other.y * cells.x + other.x] > next:
				distance[other.y * cells.x + other.x] = next
				open.append(other)
	return distance

# Block coordinates of a tile: districts alternate which way their blocks run.
func block_uv(x: int, y: int) -> Vector2i:
	var flipped: bool = (x / DISTRICT + y / DISTRICT) % 2 == 1
	return Vector2i(y, x) if flipped else Vector2i(x, y)

func block_key(x: int, y: int) -> int:
	var uv: Vector2i = block_uv(x, y)
	return ((uv.y / BLOCK.y) * 4096 + uv.x / BLOCK.x) * 2 + ((x / DISTRICT + y / DISTRICT) % 2)

func place_homes(households: int, radius: float, arterial_distance: PackedFloat32Array) -> void:
	var noise: FastNoiseLite = LocalCityMapGenerator.make_noise(9102, 0.012)
	var cells: Vector2i = size / 8 + Vector2i.ONE
	var scores: PackedFloat32Array = PackedFloat32Array()
	scores.resize(size.x * size.y)
	scores.fill(-100.0)
	var candidates: PackedFloat32Array = PackedFloat32Array()
	var mid: Vector2 = Vector2(center())
	for y in range(2, size.y - 2):
		for x in range(2, size.x - 2):
			var uv: Vector2i = block_uv(x, y)
			var slot: Vector2i = Vector2i(uv.x % BLOCK.x, uv.y % BLOCK.y)
			if slot.x % 2 != 0 or slot.y % 2 != 0 or slot.x > 10 or slot.y > 6:
				continue
			var value: int = flags[index(x, y)]
			if value & (WATER | ROUGH) != 0 or occupied[index(x, y)] != FREE:
				continue
			var distance: float = Vector2(x, y).distance_to(mid)
			var road_distance: float = arterial_distance[(y / 8) * cells.x + x / 8]
			var score: float = exp(-pow(distance / radius, 1.6)) + 0.45 * exp(-road_distance / (radius * 0.12 + 8.0))
			score += noise.get_noise_2d(x, y) * 0.35
			score -= LandscapePainter.hash01(x, y, 7) * 0.25
			if value & HILL != 0:
				score -= 0.2
			if value & TREES != 0:
				score -= 0.08
			scores[index(x, y)] = score
			candidates.append(score)
	candidates.sort()
	var above: float = candidates[maxi(candidates.size() - households, 0)]
	var built_blocks: Dictionary = {}
	var homes: int = 0
	for y in range(size.y):
		for x in range(size.x):
			if scores[index(x, y)] < above:
				continue
			var variant: int = int(LandscapePainter.hash01(x, y, 8) * 0.9999 * 12.0)
			var workplace: bool = LandscapePainter.hash01(x, y, 9) < WORKPLACE_SHARE and x + 1 < size.x and y + 1 < size.y
			if workplace:
				var kind: int = 2 + int(LandscapePainter.hash01(x, y, 10) * 0.9999 * WORKPLACE_KINDS.size())
				add_building(x, y, 2, 2, kind, variant % 3)
			else:
				add_building(x, y, 1, 1, 0, variant)
				homes += 1
			built_blocks[block_key(x, y)] = true
	for y in range(size.y):
		for x in range(size.x):
			var uv: Vector2i = block_uv(x, y)
			if uv.x % BLOCK.x != BLOCK.x - 1 and uv.y % BLOCK.y != BLOCK.y - 1:
				continue
			var i: int = index(x, y)
			if occupied[i] == FREE and flags[i] & WATER == 0 and built_blocks.has(block_key(x, y)):
				occupied[i] = STREET
				flags[i] = flags[i] & ~TREES & ~ROUGH
	timings["homes"] = homes

func add_building(x: int, y: int, width: int, height: int, kind: int, variant: int) -> void:
	buildings.append_array(PackedInt32Array([x, y, width, height, kind, variant]))
	for fy in range(height):
		for fx in range(width):
			var i: int = index(x + fx, y + fy)
			occupied[i] = BUILT
			flags[i] = flags[i] & ~TREES

func place_farms(farms: int) -> void:
	var mid: Vector2 = Vector2(center())
	var distances: PackedFloat32Array = PackedFloat32Array()
	var slots: Array[Vector2i] = []
	for y in range(0, size.y - 3, 3):
		for x in range(0, size.x - 3, 3):
			var fertile: int = 0
			var clear: bool = true
			for fy in range(3):
				for fx in range(3):
					var i: int = index(x + fx, y + fy)
					if occupied[i] != FREE or flags[i] & (WATER | ROUGH | TREES | ROAD) != 0:
						clear = false
					elif flags[i] & FERTILE != 0:
						fertile += 1
			if clear and fertile >= 5:
				slots.append(Vector2i(x, y))
				distances.append(Vector2(x, y).distance_to(mid))
	var sorted: PackedFloat32Array = distances.duplicate()
	sorted.sort()
	var limit: float = sorted[mini(farms, sorted.size()) - 1] if not sorted.is_empty() else 0.0
	var placed: int = 0
	for s in range(slots.size()):
		if distances[s] <= limit and placed < farms:
			var slot: Vector2i = slots[s]
			add_building(slot.x, slot.y, 3, 3, 1, int(LandscapePainter.hash01(slot.x, slot.y, 11) * 0.9999 * 3.0))
			for fy in range(3):
				for fx in range(3):
					occupied[index(slot.x + fx, slot.y + fy)] = FARM
			placed += 1
	timings["farms"] = placed
	timings["farm_reach_tiles"] = limit

# --- A real town -------------------------------------------------------------------------------

# A town the simulation actually grew, read into the same state.
static func from_city(city: City, global_site: Vector2i, terrain: RegionalTerrain) -> SpikeSettlement:
	var state: SpikeSettlement = SpikeSettlement.new()
	state.site = global_site
	state.people = city.get_population() if city.has_method("get_population") else 0
	state.size = Vector2i((city.local_map[0] as Array).size(), city.local_map.size())
	state.climate = terrain.climate_at(global_site)
	state.origin = global_site * TILES_PER_REGIONAL + Vector2i(TILES_PER_REGIONAL, TILES_PER_REGIONAL) / 2 - state.size / 2
	state.flags.resize(state.size.x * state.size.y)
	state.resources.resize(state.size.x * state.size.y)
	state.occupied.resize(state.size.x * state.size.y)
	state.occupied.fill(FREE)
	state.pack_tiles(city.local_map, Vector2i.ZERO)
	var kind_index: Dictionary = {}
	var placement: BuildingPlacement = BuildingPlacement.new()
	for building: Building in city.buildings:
		if not kind_index.has(building.type):
			kind_index[building.type] = state.kinds.size()
			state.kinds.append(building.type)
		var variant: int = int(LandscapePainter.hash01(building.tile.x, building.tile.y, 8) * 0.9999 * 3.0)
		state.add_building(building.tile.x, building.tile.y, building.size.x, building.size.y, kind_index[building.type], variant)
		if BuildingTiers.get_base_type(building.type) == "farm":
			for fy in range(building.size.y):
				for fx in range(building.size.x):
					state.occupied[state.index(building.tile.x + fx, building.tile.y + fy)] = FARM
	for y in range(state.size.y):
		for x in range(state.size.x):
			if city.logistics.get_tile_path_level(Vector2i(x, y)) != TownLogistics.PATH_NONE and state.occupied[state.index(x, y)] == FREE:
				state.occupied[state.index(x, y)] = STREET
	state.build_record()
	return state

# --- The land-use record ---------------------------------------------------------------------------

func build_record() -> void:
	var low: Vector2i = Vector2i(floori(float(origin.x) / TILES_PER_REGIONAL), floori(float(origin.y) / TILES_PER_REGIONAL))
	regional_origin = low
	regional_size = Vector2i(ceili(float(origin.x + size.x) / TILES_PER_REGIONAL), ceili(float(origin.y + size.y) / TILES_PER_REGIONAL)) - low
	record_built.resize(regional_size.x * regional_size.y)
	record_built.fill(0)
	record_farm.resize(regional_size.x * regional_size.y)
	record_farm.fill(0)
	record_street.resize(regional_size.x * regional_size.y)
	record_street.fill(0)
	record_cleared.resize(regional_size.x * regional_size.y)
	record_cleared.fill(0)
	for y in range(size.y):
		var ry: int = floori(float(origin.y + y) / TILES_PER_REGIONAL) - low.y
		for x in range(size.x):
			var kind: int = occupied[index(x, y)]
			var i: int = ry * regional_size.x + floori(float(origin.x + x) / TILES_PER_REGIONAL) - low.x
			if not flags_before.is_empty() and flags_before[index(x, y)] & TREES != 0 and flags[index(x, y)] & TREES == 0:
				record_cleared[i] += 1
			if kind == FARM:
				record_farm[i] += 1
			elif kind == BUILT:
				record_built[i] += 1
			elif kind == STREET:
				record_street[i] += 1
	timings["record_tiles_touched"] = count_touched()

func count_touched() -> int:
	var touched: int = 0
	for i in range(record_built.size()):
		if record_built[i] > 0 or record_farm[i] > 0 or record_street[i] > 0:
			touched += 1
	return touched

# What a save would hold beyond the seed: buildings, roads and the record. The land is rebuilt from
# position, except its changes, which the buildings and streets already imply here.
func saved_bytes() -> int:
	var road_points: int = 0
	for line: PackedVector2Array in arterials:
		road_points += line.size()
	var street_tiles: int = 0
	for value: int in occupied:
		street_tiles += 1 if value == STREET else 0
	return building_count() * 8 + road_points * 8 + street_tiles * 4 + count_touched() * 12
