class_name AtlasWorldGenerator
extends WorldGenerator

# The second generation of planets (WorldMaker). WorldGeography makes the land; this puts rivers, regions, crowns, towns,
# roads and names on it, with the first generation's own rules wherever those still serve, and geography deciding more of
# it: towns stand by harbours, fords, straits and passes, rivers branch, long features are named along their length.
#
# Everything here is part of the planets saved games are played on. Once released, change nothing that changes a planet:
# add a generation instead.

# Of the sheets tried (4:3, 10:7, 3:2, all at the first planets' width and terrain scale), 4:3 shows the whole world
# beside the atlas's side panel on a 16:9 screen, and is the only one whose terrain cells stay exactly square.
const WORLD_SIZE: Vector2 = Vector2(7200.0, 5400.0)
const TERRAIN_SIZE: Vector2i = Vector2i(1024, 768)
const POLITICAL_SIZE: Vector2i = Vector2i(512, 384)
const LATITUDES: Vector2 = Vector2(80.0, -68.0)
# Half the sheet's height in map degrees (WorldFieldBuilder.half_tall).
const HALF_TALL: float = 135.0

const CROWN_COLORS: Array[Color] = [
	Color(0.66, 0.14, 0.13), Color(0.15, 0.30, 0.58), Color(0.77, 0.55, 0.10), Color(0.12, 0.40, 0.24),
	Color(0.45, 0.18, 0.46), Color(0.80, 0.38, 0.10), Color(0.08, 0.42, 0.48), Color(0.42, 0.25, 0.14),
	Color(0.74, 0.28, 0.44), Color(0.36, 0.42, 0.13), Color(0.30, 0.34, 0.42), Color(0.55, 0.10, 0.28),
	Color(0.30, 0.50, 0.68), Color(0.58, 0.46, 0.28),
]

const LEAST_MOUTH: float = 26.0
const BRANCH_FLOW: float = 13.0
const MOST_TRUNKS: int = 46
const MOST_RIVERS: int = 150
const DELTA_FLOW: float = 210.0
const MOST_HAVENS: int = 28

var geography: WorldGeography
var landmarks: WorldLandmarks
var shelter: PackedFloat32Array
# Steps to the nearest land, for water cells.
var offshore: PackedInt32Array = PackedInt32Array()
# {cell: worth} where a town would be drawn to stand.
var drawn_to: Dictionary = {}
var mouths_at: PackedInt32Array = PackedInt32Array()
var straits: PackedInt32Array
var passes: PackedInt32Array
var deltas: PackedInt32Array = PackedInt32Array()

func generate(world_seed: int, generation: int = WorldMaker.CURRENT) -> WorldMapData:
	rng = RandomNumberGenerator.new()
	rng.seed = world_seed
	names = WorldNameGenerator.new(rng)
	pw = POLITICAL_SIZE.x
	ph = POLITICAL_SIZE.y
	cell_degrees = 360.0 / pw
	kingdom_count = Vector2i(8, 12)
	largest_kingdom = Vector2i(13, 20)
	other_kingdoms = Vector2i(4, 12)
	kingdom_colors = CROWN_COLORS
	most_regions = 220

	geography = WorldGeography.new()
	geography.is_living = generation >= WorldMaker.LIVING
	geography.cell_units = WORLD_SIZE.x / TERRAIN_SIZE.x
	geography.build(rng, TERRAIN_SIZE, LATITUDES)
	definition = {
		"world_seed": world_seed, "generation": generation,
		"world_size": WORLD_SIZE, "terrain_size": TERRAIN_SIZE, "political_size": POLITICAL_SIZE,
		"latitude_range": LATITUDES, "half_tall": HALF_TALL,
		"coastline_noise_seed": rng.randi_range(1, 999999),
		"fields": {"elevation": geography.elevation, "relief": geography.relief, "moisture": geography.moisture, "forest": geography.forest},
		"sea": geography.is_sea,
		"lakes": [], "rivers": [], "kingdoms": [], "regions": [], "settlements": [], "roads": [], "geo_labels": [],
	}
	builder = WorldFieldBuilder.new()
	builder.begin_world(definition)
	builder.build_political_fields()
	for step: Callable in [read_land, plan_rivers, read_landmarks, plan_regions, plan_kingdoms, plan_region_names, plan_settlements, plan_roads, plan_labels]:
		var started: int = Time.get_ticks_usec()
		step.call()
		timings[step.get_method()] = (Time.get_ticks_usec() - started) / 1000
	var before: int = Time.get_ticks_usec()
	var world: WorldMapData = builder.finish_world()
	timings["finish_world"] = (Time.get_ticks_usec() - before) / 1000
	add_lakes(world)
	add_fires(world)
	add_landmarks(world)
	world.faults = RestlessGround.gather(geography.edges, Vector2i(geography.cw, geography.ch), world.world_size)
	if geography.is_living:
		world.ores = OreCountry.find(world)
	return world

# How long each step took, in ms.
var timings: Dictionary = {}

# --- Coordinates: map degrees, the same length both ways ----------------------

func cell_to_degrees(cell: int) -> Vector2:
	return Vector2((cell % pw + 0.5) * cell_degrees, HALF_TALL - (cell / pw + 0.5) * cell_degrees)

func degrees_to_cell(deg: Vector2) -> int:
	return clampi(int(floor((HALF_TALL - deg.y) / cell_degrees)), 0, ph - 1) * pw + posmod(int(floor(deg.x / cell_degrees)), pw)

func degrees_to_grid(deg: Vector2) -> Vector2:
	return Vector2(deg.x / cell_degrees, (HALF_TALL - deg.y) / cell_degrees)

func latitude_of_cell(cell: int) -> float:
	return geography.latitude_of_row(cell / pw, ph)

# --- The land, as the first generation's planning reads it ---------------------

func read_land() -> void:
	var size: int = pw * ph
	land = builder.political_land
	is_ocean = geography.is_sea
	for i: int in range(size):
		if is_ocean[i] == 1:
			land[i] = 0
	var water: PackedByteArray = PackedByteArray()
	water.resize(size)
	for i: int in range(size):
		water[i] = 1 - land[i]
	coast_distance = grid_distance(water, 1)
	offshore = grid_distance(land, 1)
	var landmasses: Array = label_components(land, true, true)
	landmass = landmasses[0]
	landmass_sizes = landmasses[1]
	landmass_cultures = PackedInt32Array()
	for _landmass: int in range(landmass_sizes.size()):
		landmass_cultures.append(rng.randi_range(0, names.culture_count() - 1))
	road_component = label_components(land, false, false)[0]
	moisture = geography.wetness
	temperature = WorldFieldBuilder.make_field(pw, ph)
	for i: int in range(size):
		temperature[i] = WorldFieldBuilder.temperature(latitude_of_cell(i), maxf(builder.political_elevation[i], 0.0))

# --- Rivers ----------------------------------------------------------------------

func plan_rivers() -> void:
	var flow: PackedFloat32Array = geography.flow
	var mouths: Array[int] = []
	for i: int in range(pw * ph):
		if geography.outlet[i] >= 0 and land[i] == 1 and flow[i] >= LEAST_MOUTH:
			mouths.append(i)
	mouths.sort_custom(func(a: int, b: int) -> bool: return flow[a] > flow[b] or (flow[a] == flow[b] and a < b))
	river_cells = PackedByteArray()
	river_cells.resize(pw * ph)
	var trunks: int = 0
	for mouth: int in mouths:
		if trunks >= MOST_TRUNKS:
			break
		var course: PackedInt32Array = trace_upstream(mouth, geography.downstream, flow)
		if course.size() < 9 or mean_temperature(course) < FROZEN_TEMPERATURE:
			continue
		var major: bool = flow[mouth] >= MAJOR_RIVER_FLOW
		var path: PackedInt32Array = reversed(course)
		run_out_to_sea(path, geography.outlet[mouth])
		# Short streams go unnamed: a name on every one would crowd out the towns.
		var called: String = names.base_name(landmass_cultures[landmass[mouth]]) if course.size() >= 16 else ""
		run_river(called, major, path, "")
		mouths_at.append(mouth)
		trunks += 1
		if major:
			add_delta(course)
		add_branches(course, called, 0)

# A river along these cells, as wide everywhere as the water that has gathered there.
func run_river(called: String, major: bool, path: PackedInt32Array, joins: String) -> void:
	add_river(called, major, path, Vector2(1.0, 1.0), joins)
	var river: Dictionary = definition["rivers"][-1]
	var points: Array[Vector2] = river["path"]
	var widths: PackedFloat32Array = PackedFloat32Array()
	for index: int in range(path.size()):
		var cell: int = path[mini(index, path.size() - 2)]
		widths.append(clampf(0.5 + sqrt(geography.flow[cell]) * 0.155, 0.6, 5.6))
	river["widths"] = widths
	# The grid's corners are rounded off; both ends stay where they are.
	var rounded: Array[Vector2] = points.duplicate()
	for index: int in range(1, points.size() - 1):
		rounded[index] = (points[index - 1] + points[index] * 2.0 + points[index + 1]) * 0.25
	river["path"] = rounded

# Every strong stream that joins it is a river of its own, with branches of its own.
func add_branches(course: PackedInt32Array, trunk: String, depth: int) -> void:
	for k: int in range(2, course.size() - 2):
		if definition["rivers"].size() >= MOST_RIVERS:
			return
		var junction: int = course[k]
		if land[junction] == 0:
			continue
		for offset: Vector2i in NEIGHBORS_8:
			var n: int = neighbor(junction, offset)
			if n < 0 or n == course[k + 1] or geography.downstream[n] != junction or geography.flow[n] < BRANCH_FLOW or land[n] == 0:
				continue
			var branch: PackedInt32Array = trace_upstream(n, geography.downstream, geography.flow)
			if branch.size() < 6 or mean_temperature(branch) < FROZEN_TEMPERATURE:
				continue
			var path: PackedInt32Array = reversed(branch)
			path.append(junction)
			var called: String = names.base_name(landmass_cultures[landmass[junction]]) if branch.size() >= 18 else ""
			run_river(called, geography.flow[n] >= MAJOR_RIVER_FLOW, path, trunk)
			# Also when the river it joins has no name: it ends there, not at the sea.
			definition["rivers"][-1]["joins"] = trunk
			if geography.flow[n] > 40.0:
				drawn_to[junction] = 0.9
			if depth < 3:
				add_branches(branch, called, depth + 1)

# A great river that comes to the sea over low ground splits before it gets there.
func add_delta(course: PackedInt32Array) -> void:
	var mouth: int = course[0]
	if geography.flow[mouth] < DELTA_FLOW or course.size() < 14 or builder.political_relief[mouth] > 0.12:
		return
	var apex: int = course[6]
	var ends: PackedInt32Array = PackedInt32Array()
	for reach: int in range(2, 6):
		for offset: Vector2i in NEIGHBORS_8:
			var end: int = neighbor(mouth, offset * reach)
			if end < 0 or land[end] == 0 or geography.outlet[end] < 0 or river_cells[end] == 1 or ends.size() >= 2:
				continue
			var arm: PackedInt32Array = straight_over_land(apex, end)
			if arm.is_empty() or (not ends.is_empty() and degree_distance(cell_to_degrees(ends[0]), cell_to_degrees(end)) < cell_degrees * 3.0):
				continue
			ends.append(end)
			run_out_to_sea(arm, geography.outlet[end])
			run_river("", false, arm, "")
			definition["rivers"][-1]["widths"] = PackedFloat32Array([1.1, 1.3, 1.6])
	if not ends.is_empty():
		deltas.append(mouth)

# On from the shore into open water, so that wherever the coast is drawn the river reaches it; the builder cuts off the rest.
func run_out_to_sea(path: PackedInt32Array, outlet: int) -> void:
	path.append(outlet)
	for _step: int in range(3):
		var next: int = path[-1]
		for offset: Vector2i in NEIGHBORS_8:
			var n: int = neighbor(path[-1], offset)
			if n >= 0 and is_ocean[n] == 1 and offshore[n] > offshore[next]:
				next = n
		if next == path[-1]:
			return
		path.append(next)

func straight_over_land(from: int, to: int) -> PackedInt32Array:
	var a: Vector2 = Vector2(from % pw, from / pw)
	var b: Vector2 = Vector2(to % pw, to / pw)
	var line: PackedInt32Array = PackedInt32Array()
	if absf(a.x - b.x) > pw * 0.5:
		return line
	var steps: int = int(maxf(absf(a.x - b.x), absf(a.y - b.y)))
	for step: int in range(steps + 1):
		var on: Vector2i = Vector2i(a.lerp(b, float(step) / maxi(steps, 1)).round())
		var cell: int = on.y * pw + on.x
		if land[cell] == 0:
			return PackedInt32Array()
		line.append(cell)
	return line if line.size() >= 4 else PackedInt32Array()

# --- What the land offers ------------------------------------------------------------

func read_landmarks() -> void:
	landmarks = WorldLandmarks.new()
	landmarks.width = pw
	landmarks.height = ph
	landmarks.land = land
	landmarks.is_ocean = is_ocean
	landmarks.relief = builder.political_relief
	landmarks.elevation = builder.political_elevation
	landmarks.offshore = offshore
	shelter = WorldFieldBuilder.make_field(pw, ph)
	for i: int in range(pw * ph):
		if land[i] == 1 and coast_distance[i] == 1 and is_coastal(i):
			shelter[i] = landmarks.get_shelter(i)
	straits = landmarks.find_straits(9)
	passes = landmarks.find_passes(16)
	for mouth: int in mouths_at:
		drawn_to[mouth] = 1.1
	for cell: int in passes:
		drawn_to[cell] = 2.4
	# People have always farmed the feet of fire mountains.
	for fire: Dictionary in geography.fires:
		var middle: Vector2 = Vector2(fire["cell"]) * 0.5
		var foot: float = float(fire["reach"]) * 0.5
		for turn: int in range(24):
			var at: Vector2 = middle + Vector2.from_angle(TAU * turn / 24.0) * (foot + 2.0)
			var cell: int = clampi(int(at.y), 0, ph - 1) * pw + posmod(int(at.x), pw)
			if land[cell] == 1:
				drawn_to[cell] = maxf(float(drawn_to.get(cell, 0.0)), 0.9)
	for cell: int in straits:
		for by: Vector2i in NEIGHBORS_8:
			for step: int in range(1, 5):
				var shore: int = neighbor(cell, by * step)
				if shore >= 0 and land[shore] == 1:
					drawn_to[shore] = 1.6
					break

# A region's town looks round for the best ground near its middle: a haven, a ford, a river's mouth, the foot of a pass.
func ground_score(cell: int) -> float:
	return 1.5 * river_cells[cell] + (0.5 if coast_distance[cell] == 1 and is_coastal(cell) else 0.0) + 1.0 * shelter[cell] + float(drawn_to.get(cell, 0.0)) - 4.0 * builder.political_relief[cell]

# --- Names on the land ------------------------------------------------------------------

func plan_labels() -> void:
	var labels: Array = definition["geo_labels"]
	var middles: PackedInt32Array = PackedInt32Array()
	middles.resize(landmass_sizes.size())
	middles.fill(-1)
	for i: int in range(pw * ph):
		var id: int = landmass[i]
		if id >= 0 and (middles[id] < 0 or coast_distance[i] > coast_distance[middles[id]]):
			middles[id] = i
	for id: int in range(landmass_sizes.size()):
		var size: int = landmass_sizes[id]
		if size >= 2600:
			labels.append({"text": names.base_name(landmass_cultures[id]), "kind": WorldMapData.LABEL_CONTINENT, "at": cell_to_degrees(middles[id]), "extent": size})
		elif size >= 45:
			var called: String = names.base_name(landmass_cultures[id])
			labels.append({"text": names.unique("Isle of " + called) if size < 260 and rng.randf() < 0.4 else called, "kind": WorldMapData.LABEL_ISLAND, "at": cell_to_degrees(middles[id]), "extent": size})
	plan_ocean_labels(labels, landmarks.offshore)
	plan_sea_labels(labels, landmarks.offshore)

	var relief: PackedFloat32Array = builder.political_relief
	for group: PackedInt32Array in geography.groups_of(func(i: int) -> bool: return land[i] == 1 and relief[i] > 0.36):
		if group.size() < 26:
			continue
		var spine: Array[Vector2] = find_spine(group)
		labels.append({"text": names.range_name(culture_at(group[0])), "kind": WorldMapData.LABEL_LANDFORM, "at": wrap_degrees(spine[spine.size() / 2]), "path": spine, "extent": group.size()})
	name_country(labels, func(i: int) -> bool: return land[i] == 1 and moisture[i] < 0.20 and temperature[i] > 0.5, 170, WorldMapData.LABEL_DESERT, ["Erg", "Desert", "Waste", "Sands"])
	var woods: PackedFloat32Array = WorldGeography.shrink(geography.forest, TERRAIN_SIZE.x, TERRAIN_SIZE.y, pw, ph)
	name_country(labels, func(i: int) -> bool: return land[i] == 1 and woods[i] > 0.52 and relief[i] < 0.3, 190, WorldMapData.LABEL_FOREST, ["Forest", "Weald", "Wood"])

# An ocean's name is long: two are written apart, or one well below the other, and none across the sheet's edges.
func plan_ocean_labels(labels: Array, water_distance: PackedInt32Array) -> void:
	var candidates: Array = []
	for y: int in range(16, ph - 16, 2):
		for x: int in range(0, pw, 2):
			var i: int = y * pw + x
			if is_ocean[i] == 1 and water_distance[i] >= 14:
				candidates.append([-water_distance[i], i])
	candidates.sort()
	var placed: Array[Vector2] = []
	for candidate: Array in candidates:
		var at: Vector2 = cell_to_degrees(candidate[1])
		at.x = clampf(at.x, 78.0, 282.0)
		if placed.size() >= 3 or is_ocean[degrees_to_cell(at)] == 0:
			continue
		if placed.any(func(other: Vector2) -> bool: return absf(other.y - at.y) < 64.0 and absf(wrapped_dx(other.x, at.x)) < 150.0):
			continue
		placed.append(at)
		labels.append({"text": names.unique("The " + names.base_name(rng.randi_range(0, names.culture_count() - 1)) + " Ocean"), "kind": WorldMapData.LABEL_OCEAN, "at": at})

# Names each large stretch of one kind of country, written where it is widest.
func name_country(labels: Array, belongs: Callable, least: int, kind: String, words: Array) -> void:
	var outside: PackedByteArray = PackedByteArray()
	outside.resize(pw * ph)
	outside.fill(1)
	var groups: Array[PackedInt32Array] = geography.groups_of(belongs)
	for group: PackedInt32Array in groups:
		for cell: int in group:
			outside[cell] = 0
	var depth: PackedInt32Array = grid_distance(outside, 1)
	for group: PackedInt32Array in groups:
		if group.size() < least:
			continue
		var deepest: int = group[0]
		for cell: int in group:
			if depth[cell] > depth[deepest]:
				deepest = cell
		if depth[deepest] >= 4:
			labels.append({"text": names.unique("The " + names.base_name(culture_at(deepest)) + " " + random_item(words)), "kind": kind, "at": cell_to_degrees(deepest), "extent": group.size()})

func culture_at(cell: int) -> int:
	return region_culture[region_owner[cell]] if region_owner[cell] >= 0 else landmass_cultures[maxi(landmass[cell], 0)]

# The line through a range from end to end: the longest way through its cells, evened out.
func find_spine(group: PackedInt32Array) -> Array[Vector2]:
	var inside: Dictionary = {}
	for cell: int in group:
		inside[cell] = true
	var from: Dictionary = {}
	var far: int = walk_out(group[0], inside, from)
	far = walk_out(far, inside, from)
	var line: Array[Vector2] = []
	var cell: int = far
	while cell >= 0:
		var point: Vector2 = cell_to_degrees(cell)
		if not line.is_empty():
			point.x = line[-1].x + wrapped_dx(line[-1].x, point.x)
		line.append(point)
		cell = from[cell]
	for _pass: int in range(6):
		var before: Array[Vector2] = line.duplicate()
		for index: int in range(1, line.size() - 1):
			line[index] = (before[index - 1] + before[index] + before[index + 1]) / 3.0
	return line

# The cell farthest from `start` within a group; `from` becomes the way back.
func walk_out(start: int, inside: Dictionary, from: Dictionary) -> int:
	from.clear()
	from[start] = -1
	var queue: PackedInt32Array = PackedInt32Array([start])
	var head: int = 0
	while head < queue.size():
		var current: int = queue[head]
		head += 1
		for offset: Vector2i in NEIGHBORS_8:
			var n: int = neighbor(current, offset)
			if n >= 0 and inside.has(n) and not from.has(n):
				from[n] = current
				queue.append(n)
	return queue[-1]

func add_lakes(world: WorldMapData) -> void:
	for found: Dictionary in geography.lakes:
		var lake: WorldMapData.Lake = WorldMapData.Lake.new()
		var cells: PackedInt32Array = found["cells"]
		var first: Vector2 = world.political_cell_center(Vector2i(cells[0] % pw, cells[0] / pw))
		var area: Rect2 = Rect2(first, Vector2.ZERO)
		for cell: int in cells:
			var center: Vector2 = world.political_cell_center(Vector2i(cell % pw, cell / pw))
			center.x = first.x + world.wrapped_delta_x(first.x, center.x)
			area = area.expand(center)
			lake.cells[cell] = true
			for offset: Vector2i in NEIGHBORS_8:
				var shore: int = neighbor(cell, offset)
				if shore >= 0:
					lake.cells[shore] = true
		lake.center = world.wrap_position(area.get_center())
		lake.radius = area.size * 0.5 + Vector2.ONE * world.world_size.x / pw
		var by: int = cells[0]
		for cell: int in lake.cells:
			if land[cell] == 1:
				by = cell
				break
		lake.name = names.unique("Lake " + names.base_name(culture_at(by)))
		world.lakes.append(lake)
		if cells.size() >= 9:
			var label: WorldMapData.GeoLabel = WorldMapData.GeoLabel.new()
			label.text = lake.name
			label.kind = WorldMapData.LABEL_LAKE
			label.position = lake.center
			label.extent = cells.size()
			world.geo_labels.append(label)

# The geography's cones, as the world knows them. The living are named and marked; the dead are only hills with good soil.
func add_fires(world: WorldMapData) -> void:
	for index: int in range(geography.fires.size()):
		var found: Dictionary = geography.fires[index]
		var at: Vector2 = Vector2(found["cell"]) * geography.cell_units
		var fire: Dictionary = {"id": index, "at": at, "reach": float(found["reach"]) * geography.cell_units, "alive": found["alive"], "why": found["why"], "name": ""}
		var cell: Vector2i = world.political_cell_at(at)
		if fire["alive"]:
			add_landmark(world, WorldLandmarks.FIRE, cell.y * pw + cell.x, "Mount %s")
			world.landmarks[-1].position = at
			fire["name"] = world.landmarks[-1].name
		world.fires.append(fire)

func add_landmarks(world: WorldMapData) -> void:
	for cell: int in passes:
		add_landmark(world, WorldLandmarks.PASS, cell, "%s Pass")
	for cell: int in straits:
		add_landmark(world, WorldLandmarks.STRAIT, cell, "Strait of %s")
	# A fire mountain is no ordinary peak.
	var peaks: Array = Array(landmarks.find_peaks(6 if world.fires.is_empty() else 14))
	if not world.fires.is_empty():
		peaks = peaks.filter(func(cell: int) -> bool: return FireMountains.get_near(world, world.political_cell_center(Vector2i(cell % pw, cell / pw)), 0.0).is_empty()).slice(0, 6)
	for cell: int in peaks:
		add_landmark(world, WorldLandmarks.PEAK, cell, "Mount %s")
	for cell: int in deltas:
		add_landmark(world, WorldLandmarks.DELTA, cell, "%s Delta")
	# The great havens: the best sheltered water, a river's mouth before others, well apart along the coast.
	var havens: Array = []
	for i: int in range(pw * ph):
		if shelter[i] >= 1.0 and region_owner[i] >= 0 and not is_frozen(i):
			havens.append([builder.political_relief[i] * 2.0 - minf(geography.flow[i], 60.0) / 60.0, i])
	for cell: int in landmarks.spread_out(havens, 22.0, MOST_HAVENS):
		add_landmark(world, WorldLandmarks.HARBOUR, cell, "%s Haven")

func add_landmark(world: WorldMapData, kind: String, cell: int, pattern: String) -> void:
	var landmark: WorldMapData.Landmark = WorldMapData.Landmark.new()
	landmark.kind = kind
	landmark.position = world.political_cell_center(Vector2i(cell % pw, cell / pw))
	landmark.region_id = world.region_grid[cell]
	landmark.name = names.unique(pattern % names.base_name(culture_at(cell)))
	world.landmarks.append(landmark)
