class_name QuarterPlan
extends RefCounted

# Where a town's quarters stand on the land around it (docs/CITY_QUARTERS.md, On the map). A
# quarter is kept as counts, so its streets and homes are worked out from those counts, the land
# and the town's seed: the same quarter always looks the same, and a home keeps its place as more
# are built. For drawing only: nothing in the simulation reads it.
#
# build() runs on a worker thread. It is given plain copies and never touches the City.
# Positions are in town tiles from the core map's corner, so they run negative north and west.

const CHUNK: Vector2i = Vector2i(64, 44)
# Homes stand within REACH tiles of a quarter's middle, and its fields a little past that.
const REACH: float = 27.0
const FIELD_REACH: float = 42.0
const SPACING: Vector2 = Vector2(48.0, 40.0)
const SETTLED_FROM: Vector2 = Vector2(22.0, 20.0)

const WATER: int = 1
const ROUGH: int = 2
const TREES: int = 4
const FERTILE: int = 8
const HILL: int = 16
const ROAD: int = 32
const SEA: int = 64
const LAKE: int = 128

const FREE: int = 0
const STREET: int = 1
const BUILT: int = 2
# Under the town walls: no home, but a lane may pass.
const WALL: int = 3

# Up to this many homes each has its own roof. Past it a roof stands for more and more of them.
const ROOFS_ONE_EACH: int = 60
const ROOFS_POWER: float = 0.45
# From this many roofs a quarter is a piece of a city: rows of houses wall to wall, a second row
# behind the first, trodden yards, and the loose rock carried off for its walls.
const DENSE_FROM: int = 150
const STEP: float = 0.5
# How far a quarter marked out on water looks for its shore, in rings 2.5 tiles apart.
const CENTER_RINGS: int = 18

# --- Pictures: cell numbers in the atlas (TownQuartersLayer bakes them in this order) ---
const HOUSE_VARIANTS: int = 4
const HOUSE_ROOFS: int = 4
const CELL_HOUSE: int = 0
const CELL_FARM: int = 16
const FARM_VARIANTS: int = 3
const CELL_SHOP: int = 19
const SHOPS: Array[String] = ["well", "storehouse", "fisher", "grazing_pen", "woodcutter", "toolmaker", "weaver", "stonecutter", "mason_yard"]
const SHOP_OF: Dictionary = {"water": "fisher", "herds": "grazing_pen", "woods": "woodcutter", "tools": "toolmaker", "cloth": "weaver", "stone": "stonecutter", "crafts": "mason_yard", "fields": "storehouse"}
const CELL_TREE: int = 28
const TREE_VARIANTS: int = 6
const CELL_BOULDER: int = 34
const BOULDER_VARIANTS: int = 2
# What only a city has (CityPainter).
const CELL_ROW: int = 36
const ROW_VARIANTS: int = 4
const CELL_GREAT_HOUSE: int = 44
const GREAT_HOUSES: int = 2
const CELL_GARDEN: int = 46
const GARDENS: int = 2
const CELL_STALLS: int = 48
const STALLS: int = 3
const CELL_MARK: int = 51
const MARKS: Array[String] = ["temple", "market_hall", "guildhall", "belfry", "inn"]
# What befell it (TownScars, ScarPainter): burnt shells, cleared plots, new timber, nailed shut, gone to weed, burial ground.
const CELL_SHELL: int = 56
const CELL_BARE: int = 58
const CELL_RAW: int = 59
const CELL_SHUT: int = 61
const CELL_FALLOW: int = 62
const CELL_GRAVES: int = 63
const CELL_COUNT: int = 64
const SPAN_SHELL: float = 1.9
const SPAN_GRAVES: float = 1.7
# Tiles each picture spans, its margin for roofs and shadows included.
const SPAN_HOUSE: float = 1.6
const SPAN_SHOP: float = 2.6
const SPAN_FARM: float = 3.6
const SPAN_TREE: float = 2.5
const SPAN_BOULDER: float = 1.6
const SPAN_ROW: float = 2.4
const SPAN_GREAT_HOUSE: float = 3.2
const SPAN_MARK: float = 5.0
# A tall picture stands low in its square: how far its plot lies under the middle, as a share of the span.
const LIFT_ROW: float = 0.20
const LIFT_GREAT_HOUSE: float = 0.10
const LIFT_MARK: float = 0.42
# The square of a crowded quarter, in half-tile cells from its middle, and how far out its streets begin.
const SQUARE_CELLS: int = 4
const SQUARE_EDGE: float = 3.3
# From this many roofs a quarter has each of the things it is known by, where its people give a reason for it (read).
const MARK_FROM: Dictionary = {"temple": 30, "inn": 45, "market_hall": 70, "guildhall": 90, "belfry": 150}
# The part of the town's families who must hold a belief of faith before they raise a temple in each quarter.
const TEMPLE_HOLDERS: float = 0.25
# Of a crowded quarter's homes, the part nearest the square that are town houses wall to wall, in the quarters beside
# the old town; each step outward it is less. The last part stands looser, with gardens behind.
const ROWS_AT_MOST: float = 0.72
const ROWS_LESS_OUTWARD: float = 0.14
const ROWS_LEAST: float = 0.25
const LOOSE_FROM: float = 0.86
# Work a crowded quarter does at its edge, and how near its middle that may come, in tiles.
const EDGE_WORK: Array[String] = ["grazing_pen", "woodcutter", "storehouse"]
const EDGE_WORK_FROM: float = 9.0

# --- Given ---
var town_seed: int = 0
var hash_origin: Vector2i = Vector2i.ZERO
var quarters: Array[Dictionary] = []
# Chunk -> {"flags": PackedByteArray, "resources": PackedByteArray}, one byte a tile. The core's own is (0, 0).
var land: Dictionary = {}
var chunks: Rect2i = Rect2i()
# The climate whose woods grow here (LocalMaterials.WOODS_OF).
var clime: int = 0

# --- Worked out ---
var origin: Vector2i = Vector2i.ZERO
var size: Vector2i = Vector2i.ZERO
var flags: PackedByteArray = PackedByteArray()
var resources: PackedByteArray = PackedByteArray()
var taken: PackedByteArray = PackedByteArray()
var taken_size: Vector2i = Vector2i.ZERO
var trodden: PackedByteArray = PackedByteArray()
# Streets and squares laid with stone, over the same points.
var paved: PackedByteArray = PackedByteArray()
# Where the wheels run on its roads (TownRoadTracks).
var tracks: PackedByteArray = PackedByteArray()
# Its roads, each from a quarter to the one it was opened beyond or to the core.
var ways: Array[PackedVector2Array] = []
# The roads to the great bridges, each from the bridge's end to where it gives out (GreatWorkSites).
var spurs: Array[PackedVector2Array] = []
# Where they come to the core map's edge.
var entries: PackedVector2Array = PackedVector2Array()
var roads: PackedByteArray = PackedByteArray()
var centers: PackedVector2Array = PackedVector2Array()
var edges: PackedFloat32Array = PackedFloat32Array()
var homes_placed: PackedInt32Array = PackedInt32Array()
# Pictures by the row they stand on, half a tile a row: cell, x, y, tiles across.
var rows: Array[PackedFloat32Array] = []
var sprite_count: int = 0
var walkers: PackedFloat32Array = PackedFloat32Array()
var masks: Dictionary = {}
# Where the great works stand (GreatWorkSites): sites, the line of the walls in half tiles, its gaps over water, gates.
var works: Array[Dictionary] = []
# Where a road goes over a river, bank to bank: {"at", "to"} in tiles. The people who opened the quarter laid timber over it.
var crossings: Array[Dictionary] = []
var wall: PackedVector2Array = PackedVector2Array()
var wall_open: PackedByteArray = PackedByteArray()
var gates: PackedVector2Array = PackedVector2Array()

# --- Reading the town (main thread) ------------------------------------------------------------------

static func count_roofs(homes: int) -> int:
	if homes <= ROOFS_ONE_EACH:
		return homes
	return int(ROOFS_ONE_EACH * pow(float(homes) / ROOFS_ONE_EACH, ROOFS_POWER))

# What the drawing needs to know of each quarter, small and rounded, so a birth redraws nothing.
static func read(city: City) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var on_side: Dictionary = {}
	var standing: Dictionary = {}
	var walled: Array = []
	var faithful: bool = YearNames.get_part_holding(city, YearNames.FAITH, {}) >= TEMPLE_HOLDERS
	for work: Dictionary in GreatWorks.get_list(city):
		if work["id"] == "walls":
			walled = work.get("round", [])
		else:
			(standing.get_or_add(int(work["quarter"]), []) as Array).append(work["id"])
	for quarter: Dictionary in TownQuarters.get_list(city):
		var side: String = quarter["side"]
		var slot: int = int(on_side.get(side, 0))
		on_side[side] = slot + 1
		var count: Dictionary = TownQuarters.count_quarter(quarter)
		var families: int = int(count["families"])
		var share: Dictionary = {}
		var rung: float = 0.0
		for livelihood: String in quarter["cohorts"]:
			var cohort: Dictionary = quarter["cohorts"][livelihood]
			share[livelihood] = float(TownQuarters.count_families(cohort)) / maxf(1.0, families)
			rung += float(cohort["rung"])
		var roofs: int = count_roofs(mini(families, int(quarter["homes"])))
		var shops: Array[String] = []
		for livelihood: String in TownQuarters.LIVELIHOODS:
			for _shop: int in clampi(roundi(float(share.get(livelihood, 0.0)) * roofs / 8.0), 0, 5):
				shops.append(SHOP_OF[livelihood])
		found.append({
			"id": int(quarter["id"]), "name": str(quarter["name"]), "center": get_slot(side, slot), "roofs": roofs, "shops": shops,
			"farms": clampi(ceili(float(share.get("fields", 0.0)) * roofs * 0.6), 0, 70),
			"standing": snappedf(rung / maxf(1.0, families), 0.25),
			"marks": choose_marks(roofs, share, faithful),
			"works": standing.get(int(quarter["id"]), []), "walled": walled.has(int(quarter["id"])), "scars": TownScars.get_look(city, int(quarter["id"])),
		})
	return found

# What it is known by, each for a reason in who lives there: a temple where enough of the town is devout, an inn where the
# roads bring people past, a market hall where many live by a craft or a trade, a guildhall where a good part do, and the
# bell of a quarter as large as a town.
static func choose_marks(roofs: int, share: Dictionary, faithful: bool) -> Array[String]:
	var makers: float = 0.0
	for livelihood: String in ["crafts", "cloth", "tools", "stone"]:
		makers += float(share.get(livelihood, 0.0))
	var has: Dictionary = {"temple": faithful, "inn": true, "market_hall": makers >= 0.15, "guildhall": makers >= 0.35, "belfry": true}
	var chosen: Array[String] = []
	for kind: String in MARKS:
		if bool(has[kind]) and roofs >= int(MARK_FROM[kind]):
			chosen.append(kind)
	return chosen

# The middle of the slot-th quarter opened on a side. The rings go outward and never overlap: the
# north and south sides take the corners.
static func get_slot(side: String, slot: int) -> Vector2:
	var ring: int = 0
	var left: int = slot
	var is_wide: bool = side == "n" or side == "s"
	while left >= (ring * 2 + (3 if is_wide else 1)):
		left -= ring * 2 + (3 if is_wide else 1)
		ring += 1
	var across: int = 0 if left == 0 else ((left + 1) / 2) * (-1 if left % 2 == 1 else 1)
	var middle: Vector2 = Vector2(CHUNK) * 0.5
	match side:
		"n":
			return Vector2(middle.x + across * SPACING.x, -SETTLED_FROM.y - ring * SPACING.y)
		"s":
			return Vector2(middle.x + across * SPACING.x, CHUNK.y + SETTLED_FROM.y + ring * SPACING.y)
		"w":
			return Vector2(-SETTLED_FROM.x - ring * SPACING.x, middle.y + across * SPACING.y)
	return Vector2(CHUNK.x + SETTLED_FROM.x + ring * SPACING.x, middle.y + across * SPACING.y)

# Every chunk of land the drawing shows: the core and what the quarters reach, as one rectangle.
static func get_chunks(found: Array[Dictionary]) -> Rect2i:
	var area: Rect2 = Rect2(Vector2.ZERO, Vector2(CHUNK))
	for quarter: Dictionary in found:
		var around: float = clampf(sqrt(float(quarter["roofs"]) * 2.4) + 12.0, 16.0, FIELD_REACH)
		area = area.merge(Rect2(Vector2(quarter["center"]) - Vector2.ONE * around, Vector2.ONE * around * 2.0))
	var low: Vector2i = Vector2i((area.position / Vector2(CHUNK)).floor())
	var high: Vector2i = Vector2i((area.end / Vector2(CHUNK)).ceil())
	return Rect2i(low, high - low)

# Tile rows from LocalCityMapGenerator, packed into a chunk at column at_x.
static func pack(chunk: Dictionary, tiles: Array, at_x: int) -> void:
	if not chunk.has("flags"):
		var empty: PackedByteArray = PackedByteArray()
		empty.resize(CHUNK.x * CHUNK.y)
		chunk["flags"] = empty
		chunk["resources"] = empty.duplicate()
	var packed: PackedByteArray = chunk["flags"]
	var found: PackedByteArray = chunk["resources"]
	for y: int in tiles.size():
		var row: Array = tiles[y]
		for x: int in row.size():
			var tile: Dictionary = row[x]
			var value: int = 0
			if tile["type"] == "water":
				value |= WATER | (SEA if tile["water_kind"] == "sea" else LAKE if tile["water_kind"] == "lake" else 0)
			elif tile["type"] == "rough":
				value |= ROUGH
			value |= (TREES if tile["has_trees"] else 0) | (FERTILE if tile["is_fertile"] else 0) | (HILL if tile.get("is_hill", false) else 0) | (ROAD if tile.get("has_road", false) else 0)
			packed[y * CHUNK.x + at_x + x] = value
			found[y * CHUNK.x + at_x + x] = 1 if tile.get("resource", "none") == "stone" else 2 if tile.get("resource", "none") == "iron" else 0
	chunk["flags"] = packed
	chunk["resources"] = found

# --- Building it (worker thread) ------------------------------------------------------------------------

func build() -> void:
	gather_land()
	for quarter: Dictionary in quarters:
		centers.append(find_center(quarter["center"]))
	edges.resize(quarters.size())
	homes_placed.resize(quarters.size())
	# Every road before any home, or an early quarter would build across the way to a later one.
	for index: int in quarters.size():
		ways.append(lay_road(index))
	GreatWorkSites.place(self, ways)
	for index: int in quarters.size():
		settle(index, ways[index])
	for index: int in quarters.size():
		lay_graves(index)
	for index: int in quarters.size():
		plant_fields(index)
	stand_trees()
	make_masks()

func gather_land() -> void:
	origin = chunks.position * CHUNK
	size = chunks.size * CHUNK
	flags.resize(size.x * size.y)
	resources.resize(size.x * size.y)
	for chunk: Vector2i in land:
		if not chunks.has_point(chunk):
			continue
		var at: Vector2i = (chunk - chunks.position) * CHUNK
		var from: PackedByteArray = land[chunk]["flags"]
		var from_resources: PackedByteArray = land[chunk]["resources"]
		for y: int in CHUNK.y:
			var start: int = (at.y + y) * size.x + at.x
			for x: int in CHUNK.x:
				flags[start + x] = from[y * CHUNK.x + x]
				resources[start + x] = from_resources[y * CHUNK.x + x]
	taken_size = size * 2
	taken.resize(taken_size.x * taken_size.y)
	trodden.resize((size.x * 2 + 1) * (size.y * 2 + 1))
	paved.resize(trodden.size())
	roads.resize(size.x * size.y)
	rows.resize(size.y * 2 + 2)
	for index: int in rows.size():
		rows[index] = PackedFloat32Array()

func roll(a: int, b: int, c: int) -> float:
	return float(absi(hash([town_seed, a, b, c])) % 10000) / 10000.0

func flag_at(point: Vector2) -> int:
	var x: int = floori(point.x) - origin.x
	var y: int = floori(point.y) - origin.y
	return flags[y * size.x + x] if x >= 0 and y >= 0 and x < size.x and y < size.y else WATER

func is_on_land_shown(point: Vector2) -> bool:
	return Rect2(Vector2(origin), Vector2(size)).has_point(point)

func is_in_core(point: Vector2, margin: float = 0.6) -> bool:
	return point.x > -margin and point.y > -margin and point.x < CHUNK.x + margin and point.y < CHUNK.y + margin

func can_build(point: Vector2, clears_rock: bool = false) -> bool:
	return flag_at(point) & (WATER if clears_rock else WATER | ROUGH) == 0 and not is_in_core(point)

func is_dense(index: int) -> bool:
	return int(quarters[index]["roofs"]) >= DENSE_FROM

# Dry open ground near where the quarter was marked out: farther off the more of it is sea.
func find_center(wanted: Vector2) -> Vector2:
	var best: Vector2 = wanted
	var best_score: float = INF
	for ring: int in CENTER_RINGS:
		if ring > 5 and best_score < 60.0:
			break
		for turn: int in maxi(1, ring * 6):
			var point: Vector2 = wanted + Vector2.from_angle(TAU * turn / maxf(1.0, ring * 6.0)) * ring * 2.5
			var score: float = ring * 1.5
			for step: int in 9:
				var near: Vector2 = point + Vector2(step % 3 - 1, step / 3 - 1) * 4.0
				score += 0.0 if can_build(near) else 6.0 if step != 4 else 60.0
			if score < best_score:
				best = point
				best_score = score
	return best

# How far from its middle a quarter may spread, uneven on every side, and farther once it is crowded.
func get_reach(index: int, point: Vector2) -> float:
	var angle: float = (point - centers[index]).angle()
	var phase: float = roll(index, 8000, 0) * TAU
	return (REACH + (5.0 if is_dense(index) else 0.0)) * (0.92 + 0.13 * sin(angle * 2.0 + phase) + 0.09 * sin(angle * 5.0 + phase * 3.0))

func is_owned(point: Vector2, index: int) -> bool:
	var own: float = centers[index].distance_squared_to(point)
	for other: int in centers.size():
		if other != index and centers[other].distance_squared_to(point) < own:
			return false
	return true

func taken_at(point: Vector2) -> int:
	var x: int = floori((point.x - origin.x) * 2.0)
	var y: int = floori((point.y - origin.y) * 2.0)
	return taken[y * taken_size.x + x] if x >= 0 and y >= 0 and x < taken_size.x and y < taken_size.y else BUILT

func is_free(point: Vector2, half_cells: int) -> bool:
	var x: int = floori((point.x - origin.x) * 2.0)
	var y: int = floori((point.y - origin.y) * 2.0)
	if x < half_cells or y < half_cells or x >= taken_size.x - half_cells or y >= taken_size.y - half_cells:
		return false
	for dy: int in range(-half_cells, half_cells + 1):
		for dx: int in range(-half_cells, half_cells + 1):
			if taken[(y + dy) * taken_size.x + x + dx] != FREE:
				return false
	return true

func take(point: Vector2, half_cells: int, what: int) -> void:
	var x: int = floori((point.x - origin.x) * 2.0)
	var y: int = floori((point.y - origin.y) * 2.0)
	for cy: int in range(maxi(0, y - half_cells), mini(taken_size.y, y + half_cells + 1)):
		for cx: int in range(maxi(0, x - half_cells), mini(taken_size.x, x + half_cells + 1)):
			taken[cy * taken_size.x + cx] = what

# A home's plot: two half-tile cells each way, so homes in a row can stand wall to wall.
func is_plot_free(point: Vector2) -> bool:
	for corner: Vector2 in [Vector2(-0.25, -0.25), Vector2(0.25, -0.25), Vector2(-0.25, 0.25), Vector2(0.25, 0.25)]:
		if taken_at(point + corner) != FREE:
			return false
	return true

func take_plot(point: Vector2) -> void:
	for corner: Vector2 in [Vector2(-0.25, -0.25), Vector2(0.25, -0.25), Vector2(-0.25, 0.25), Vector2(0.25, 0.25)]:
		take(point + corner, 0, BUILT)

func tread(point: Vector2, worn: int) -> void:
	var x: int = roundi((point.x - origin.x) * 2.0)
	var y: int = roundi((point.y - origin.y) * 2.0)
	if x >= 0 and y >= 0 and x <= size.x * 2 and y <= size.y * 2:
		var i: int = y * (size.x * 2 + 1) + x
		trodden[i] = maxi(trodden[i], worn)

func pave(point: Vector2) -> void:
	var x: int = roundi((point.x - origin.x) * 2.0)
	var y: int = roundi((point.y - origin.y) * 2.0)
	if x >= 0 and y >= 0 and x <= size.x * 2 and y <= size.y * 2:
		paved[y * (size.x * 2 + 1) + x] = 255

# `lift`: how far above its plot the middle of its picture stands.
func stand(cell: int, point: Vector2, across: float, lift: float = 0.0) -> void:
	var row: int = clampi(floori((point.y - origin.y) * 2.0), 0, rows.size() - 1)
	rows[row].append_array(PackedFloat32Array([cell, point.x, point.y - lift, across]))
	sprite_count += 1

# The widest water a road crosses on timber, in tiles. Over a wider one people go by boat.
const CROSSING_LONGEST: float = 14.0

# The way in, from the core or the quarter it was opened beyond.
func lay_road(index: int) -> PackedVector2Array:
	var from: Vector2 = centers[index]
	var target: Vector2 = from.clamp(Vector2(0.5, 0.5), Vector2(CHUNK) - Vector2(0.5, 0.5))
	var is_to_core: bool = true
	for other: int in index:
		if centers[other].distance_to(from) < target.distance_to(from):
			target = centers[other]
			is_to_core = false
	if is_to_core and not entries.has(target):
		entries.append(target)
	var line: PackedVector2Array = PackedVector2Array()
	var length: float = from.distance_to(target)
	var across: Vector2 = (target - from).normalized().orthogonal()
	var bend: float = (roll(index, 0, 1) - 0.5) * minf(10.0, length * 0.35)
	var steps: int = maxi(1, int(length / STEP))
	for step: int in steps + 1:
		var part: float = float(step) / steps
		var point: Vector2 = from.lerp(target, part) + across * bend * sin(part * PI)
		line.append(point)
		lay_way(point)
	find_crossings(line)
	return line

func lay_way(point: Vector2) -> void:
	take(point, 0, STREET)
	var x: int = floori(point.x) - origin.x
	var y: int = floori(point.y) - origin.y
	if x >= 0 and y >= 0 and x < size.x and y < size.y and not is_in_core(point, 0.0) and flag_at(point) & WATER == 0:
		roads[y * size.x + x] = 1

func find_crossings(line: PackedVector2Array) -> void:
	var bank: int = -1
	for step: int in line.size():
		if flag_at(line[step]) & WATER != 0:
			continue
		if bank >= 0 and step > bank + 1:
			var at: Vector2 = line[bank]
			var to: Vector2 = line[step]
			var is_shown: bool = is_on_land_shown(at) and is_on_land_shown(to) and not is_in_core(at, 0.0) and not is_in_core(to, 0.0)
			# Two roads that meet at the river share the bridge.
			if is_shown and at.distance_to(to) <= CROSSING_LONGEST and not crossings.any(func(other: Dictionary) -> bool: return minf(at.distance_to(other["at"]) + to.distance_to(other["to"]), at.distance_to(other["to"]) + to.distance_to(other["at"])) < 5.0):
				crossings.append({"at": at, "to": to})
		bank = step

# One street, walked until it meets another, the water, the rock or a neighbour's ground.
func walk(index: int, from: Vector2, heading: float, is_ring: bool, salt: int) -> PackedVector2Array:
	var line: PackedVector2Array = PackedVector2Array([from])
	var point: Vector2 = from
	var center: Vector2 = centers[index]
	var drift: float = 0.0
	var turn: float = 1.0 if (from - center).orthogonal().dot(Vector2.from_angle(heading)) > 0.0 else -1.0
	for step: int in 90:
		drift = clampf(drift + (roll(index, salt, step) - 0.5) * 0.22, -0.45, 0.45)
		var direction: Vector2 = Vector2.from_angle(heading + drift)
		if is_ring:
			direction = ((point - center).normalized().orthogonal() * turn).rotated(drift * 0.6)
		var next: Vector2 = point + direction * STEP
		if next.distance_to(center) > get_reach(index, next) or not can_build(next, is_dense(index)) or not is_owned(next, index) or taken_at(next) == BUILT:
			break
		# Two lanes side by side would leave no room for homes between them.
		if is_ring and step >= 5 and (taken_at(next + direction.orthogonal() * 1.75) == STREET or taken_at(next - direction.orthogonal() * 1.75) == STREET):
			break
		if step >= 3 and (taken_at(next + direction * STEP) == STREET or taken_at(next) == STREET):
			line.append(next)
			line.append(next + direction * STEP)
			break
		point = next
		line.append(point)
	for passed: Vector2 in line:
		take(passed, 0, STREET)
	return line

# Whether a lane setting off this way would run along one already there.
func is_beside_lane(from: Vector2, heading: float) -> bool:
	var along: Vector2 = Vector2.from_angle(heading)
	for side: float in [-3.0, -2.5, -2.0, -1.5, 1.5, 2.0, 2.5, 3.0]:
		if taken_at(from + along * 2.0 + along.orthogonal() * side) == STREET:
			return true
	return false

func settle(index: int, way: PackedVector2Array) -> void:
	var quarter: Dictionary = quarters[index]
	var center: Vector2 = centers[index]
	var crowded: bool = is_dense(index)
	take(center, SQUARE_CELLS if crowded else 3, STREET)
	var streets: Array[PackedVector2Array] = [way]
	var spokes: Array[PackedVector2Array] = []
	var first: float = (way[mini(8, way.size() - 1)] - center).angle() if way.size() > 1 else 0.0
	var spoke_count: int = 5 + int(roll(index, 1, 0) * 2.99)
	for spoke: int in range(1, spoke_count):
		var angle: float = first + TAU * (spoke + (roll(index, 2, spoke) - 0.5) * 0.5) / spoke_count
		spokes.append(walk(index, center + Vector2.from_angle(angle) * (SQUARE_EDGE if crowded else 1.8), angle, false, 100 + spoke))
	streets.append_array(spokes)
	spokes.append(way)
	for ring: int in 6:
		for spoke: int in spokes.size():
			var line: PackedVector2Array = spokes[spoke]
			var at: int = int((3.6 + ring * 5.2 + roll(index, 3 + ring, spoke) * 2.6) / STEP)
			if at >= line.size() - 1:
				continue
			for turn: int in 2:
				var heading: float = (line[at + 1] - line[at]).angle() + (PI * 0.5 if turn == 0 else -PI * 0.5)
				if is_beside_lane(line[at], heading):
					continue
				var lane: PackedVector2Array = walk(index, line[at], heading, true, 200 + ring * 40 + spoke * 2 + turn)
				if lane.size() > 6:
					streets.append(lane)
	place_marks(index)
	place_shops(index, streets)
	place_homes(index, streets)
	# A street is worn only as far as people live, so the ground past the last home stays green.
	var edge: float = maxf(edges[index] + 1.2, 4.5)
	edges[index] = edge
	for line: PackedVector2Array in streets:
		for point: Vector2 in line:
			if point.distance_to(center) <= edge and not is_in_core(point, 0.0):
				tread(point, (255 if spokes.has(line) else 228) if int(quarter["roofs"]) > 0 else 150)
				# Stone under the wheels where the houses stand closest, the ways in farthest out.
				if crowded and point.distance_to(center) <= edge * (0.8 if spokes.has(line) else 0.5):
					pave(point)
	var across: int = SQUARE_CELLS * 2 + 1 if crowded else 5
	for step: int in across * across:
		var at: Vector2 = center + Vector2(step % across - across / 2, step / across - across / 2) * 0.5
		tread(at, 255)
		if crowded:
			pave(at)
	set_out_stalls(index)
	if int(quarter["roofs"]) >= 8:
		stand(CELL_SHOP + SHOPS.find("well"), center, SPAN_SHOP * 0.8)
	add_walkers(index, streets, edge)

# Building plots along both sides of the streets, nearest the middle first.
func get_plots(index: int, streets: Array[PackedVector2Array], every: float, setback: float, salt: int) -> Array[Vector3]:
	var plots: Array[Vector3] = []
	var center: Vector2 = centers[index]
	var stride: int = maxi(1, roundi(every / STEP))
	for street: int in streets.size():
		var line: PackedVector2Array = streets[street]
		for at: int in range(1, line.size() - 1, stride):
			var across: Vector2 = (line[at + 1] - line[at - 1]).normalized().orthogonal()
			for turn: int in 2:
				var point: Vector2 = line[at] + across * setback * (1.0 if turn == 0 else -1.0)
				plots.append(Vector3(point.distance_to(center) + roll(index, salt + street, at * 2 + turn) * 3.0, point.x, point.y))
	plots.sort()
	return plots

# The tall things, round the square, each on the first open ground a little farther out than the last.
func place_marks(index: int) -> void:
	var center: Vector2 = centers[index]
	var around: float = roll(index, 9300, 0) * TAU
	for order: int in (quarters[index].get("marks", []) as Array).size():
		var kind: String = quarters[index]["marks"][order]
		var half: int = 2 if kind == "belfry" else 3
		var spot: Vector2 = find_spot(index, half, (SQUARE_EDGE if is_dense(index) else 2.0) + half * 0.5, around + order * TAU * 0.38)
		if spot == Vector2.INF:
			continue
		take(spot, half, BUILT)
		for step: int in 16:
			tread(spot + Vector2(step % 4 - 1.5, step / 4 - 1.5) * 0.7, 160)
		stand(CELL_MARK + MARKS.find(kind), spot + Vector2(0.0, 0.7), SPAN_MARK, SPAN_MARK * LIFT_MARK)
		edges[index] = maxf(edges[index], spot.distance_to(center))
	if not is_dense(index):
		return
	# The rich live a street or two back from the noise.
	for house: int in clampi(int(float(quarters[index]["standing"]) * float(quarters[index]["roofs"]) / 90.0), 0, 4):
		var spot: Vector2 = find_spot(index, 2, 6.5 + house, around + 1.0 + house * 2.4)
		if spot != Vector2.INF:
			take(spot, 2, BUILT)
			stand(CELL_GREAT_HOUSE + (house + index) % GREAT_HOUSES, spot, SPAN_GREAT_HOUSE, SPAN_GREAT_HOUSE * LIFT_GREAT_HOUSE)

# Open ground for something `half` cells each way, from `out` tiles off the middle, beginning on one side. INF: none.
func find_spot(index: int, half: int, out: float, first: float) -> Vector2:
	for ring: int in 16:
		for turn: int in 16:
			var point: Vector2 = centers[index] + Vector2.from_angle(first + TAU * turn / 16.0) * (out + ring * 0.75)
			if is_free(point, half) and is_owned(point, index) and [Vector2.ZERO, Vector2(-half, -half) * 0.5, Vector2(half, -half) * 0.5, Vector2(-half, half) * 0.5, Vector2(half, half) * 0.5].all(func(corner: Vector2) -> bool: return can_build(point + corner, is_dense(index))):
				return point
	return Vector2.INF

# Stalls on the square of a quarter with a market hall, more of them the more live there, clear of the well.
func set_out_stalls(index: int) -> void:
	if not (quarters[index].get("marks", []) as Array).has("market_hall"):
		return
	var crowded: bool = is_dense(index)
	for stall: int in clampi(int(quarters[index]["roofs"]) / 45, 1, 7 if crowded else 2):
		var at: Vector2 = centers[index] + Vector2.from_angle(TAU * (stall + roll(index, 9400, 0)) / 7.0) * (1.75 if crowded else 1.1)
		stand(CELL_STALLS + stall % STALLS, at, 1.25)

# How much of a crowded quarter is town houses: most beside the old town, where the ground is dearest.
func get_rows_part(index: int) -> float:
	var out: float = centers[index].distance_to(centers[index].clamp(Vector2.ZERO, Vector2(CHUNK)))
	return clampf(ROWS_AT_MOST - ROWS_LESS_OUTWARD * out / SPACING.y, ROWS_LEAST, ROWS_AT_MOST)

func place_shops(index: int, streets: Array[PackedVector2Array]) -> void:
	var shops: Array[String] = quarters[index]["shops"]
	var placed: int = 0
	var skip: int = 0
	var order: Array[String] = []
	for shop: int in shops.size():
		order.append(shops[(shop * 3) % shops.size()] if shops.size() % 3 != 0 else shops[shop])
	if is_dense(index):
		order.assign(order.filter(func(shop: String) -> bool: return not EDGE_WORK.has(shop)) + order.filter(func(shop: String) -> bool: return EDGE_WORK.has(shop)))
	for plot: Vector3 in get_plots(index, streets, 2.5, 1.7, 1000):
		if placed >= shops.size():
			return
		var point: Vector2 = Vector2(plot.y, plot.z)
		skip -= 1
		if skip > 0 or plot.x < (EDGE_WORK_FROM if is_dense(index) and EDGE_WORK.has(order[placed]) else 4.0) or not can_build(point, is_dense(index)) or not is_owned(point, index) or not is_free(point, 2):
			continue
		take(point, 2, BUILT)
		stand(CELL_SHOP + SHOPS.find(order[placed]), point, SPAN_SHOP)
		edges[index] = maxf(edges[index], point.distance_to(centers[index]))
		placed += 1
		skip = 3

func place_homes(index: int, streets: Array[PackedVector2Array]) -> void:
	var wanted: int = quarters[index]["roofs"]
	var standing: float = quarters[index]["standing"]
	var placed: int = 0
	var crowded: bool = is_dense(index)
	var plots: Array[Vector3] = get_plots(index, streets, 1.0 if crowded else 1.5, 1.0 if crowded else 1.1, 2000)
	if crowded:
		plots.append_array(get_plots(index, streets, 1.0, 2.1, 2500))
		plots.append_array(get_plots(index, streets, 1.0, 3.2, 2700))
		plots.sort()
	var rows_part: float = get_rows_part(index) if crowded else 0.0
	var yards: float = 0.0
	for plot: Vector3 in plots:
		if placed >= wanted:
			break
		var point: Vector2 = Vector2(plot.y, plot.z)
		var part: float = float(placed) / maxf(1.0, wanted)
		# Wall to wall in the middle, and room round each toward the fields.
		var close: bool = crowded and part < LOOSE_FROM
		if not can_build(point, crowded) or not is_owned(point, index) or not (is_plot_free(point) if close else is_free(point, 1)):
			continue
		if close:
			take_plot(point)
			if part < rows_part:
				yards = maxf(yards, point.distance_to(centers[index]))
		else:
			take(point, 1, BUILT)
		# Thatch and timber among settlers, tile and slate as its families do better.
		var chance: float = roll(index, 3000, placed)
		var roof: int = clampi(int(chance * 1.99 + standing * (0.35 + 0.65 * roll(index, 3001, placed))), 0, HOUSE_ROOFS - 1)
		var home: Vector2 = point + Vector2(roll(index, 3002, placed) - 0.5, roll(index, 3003, placed) - 0.5) * (0.12 if crowded else 0.3)
		var scar: String = get_scar(index, point, placed, part)
		if scar != "":
			stand_scar(scar, home, placed)
		elif part < rows_part:
			stand(CELL_ROW + (ROW_VARIANTS if roof >= 2 and chance > 0.35 else 0) + int(roll(index, 3004, placed) * (ROW_VARIANTS - 0.01)), home, SPAN_ROW, SPAN_ROW * LIFT_ROW)
		else:
			stand(CELL_HOUSE + roof * HOUSE_VARIANTS + int(roll(index, 3004, placed) * (HOUSE_VARIANTS - 0.01)), home, SPAN_HOUSE)
			plant_garden(index, point, placed)
		edges[index] = maxf(edges[index], point.distance_to(centers[index]))
		placed += 1
	homes_placed[index] = placed
	# Between town houses there is no grass left, only yards: bare as far as they stand, patchy toward the last of them.
	var reach: int = ceili(yards * 2.0)
	for step: int in (reach * 2 + 1) * (reach * 2 + 1) if reach > 0 else 0:
		var offset: Vector2 = Vector2(step % (reach * 2 + 1) - reach, step / (reach * 2 + 1) - reach) * 0.5
		var out: float = offset.length() / yards
		var point: Vector2 = centers[index] + offset
		if out < 1.0 and can_build(point, true) and is_owned(point, index):
			tread(point, int(lerpf(150.0, 60.0, smoothstep(0.55, 1.0, out)) + 40.0 * (roll(index, 3200, int(point.x / 2.0) * 977 + int(point.y / 2.0)) - 0.5)))

func get_scar(index: int, point: Vector2, number: int, out: float) -> String:
	var look: Dictionary = quarters[index].get("scars", {})
	if look.is_empty():
		return ""
	var way: float = absf(angle_difference((point - centers[index]).angle(), float(look[TownScars.FROM]) * TAU)) / PI
	return TownScars.get_state(look, way + (roll(index, 3300, number) - 0.5) * 0.16, roll(index, 3301, number), out)

func stand_scar(scar: String, point: Vector2, number: int) -> void:
	match scar:
		TownScars.SHELL: stand(CELL_SHELL + number % 2, point, SPAN_SHELL)
		TownScars.BARE: stand(CELL_BARE, point, SPAN_HOUSE)
		TownScars.RAW: stand(CELL_RAW + (1 if number % 4 == 0 else 0), point, SPAN_HOUSE)
		TownScars.SHUT: stand(CELL_SHUT, point, SPAN_HOUSE)

# The burial ground, past the last homes and away from where the trouble came.
func lay_graves(index: int) -> void:
	var look: Dictionary = quarters[index].get("scars", {})
	var first: float = float(look.get(TownScars.FROM, 0.0)) * TAU + PI
	var left: int = int(look.get(TownScars.GRAVES, 0))
	for step: int in 90:
		if left <= 0:
			return
		var point: Vector2 = centers[index] + Vector2.from_angle(first + (step % 15 - 7) * 0.13) * (edges[index] + 0.8 + (step / 15) * 1.7)
		if can_build(point) and is_owned(point, index) and is_free(point, 1):
			take(point, 1, BUILT)
			stand(CELL_GRAVES, point, SPAN_GRAVES)
			left -= 1

# Behind a house with room to spare, away from the middle.
func plant_garden(index: int, house: Vector2, number: int) -> void:
	if roll(index, 3100, number) > 0.6:
		return
	var point: Vector2 = house + (house - centers[index]).normalized() * 1.05
	if can_build(point) and is_owned(point, index) and is_plot_free(point):
		take_plot(point)
		stand(CELL_GARDEN + int(roll(index, 3101, number) * (GARDENS - 0.01)), point, 1.1)

# The fields its farming families work, just past the last homes, on the best ground there.
func plant_fields(index: int) -> void:
	var wanted: int = quarters[index]["farms"]
	if wanted <= 0:
		return
	var center: Vector2 = centers[index]
	var plots: Array[Vector3] = []
	var reach: int = int(FIELD_REACH / 3.0)
	for fy: int in range(-reach, reach + 1):
		for fx: int in range(-reach, reach + 1):
			var point: Vector2 = center.floor() + Vector2(fx * 3.05 + (fy % 3) * 0.6, fy * 3.05)
			var distance: float = point.distance_to(center)
			if distance < edges[index] * 0.75 + 2.0 or distance > FIELD_REACH or not can_build(point) or is_in_core(point, 2.0):
				continue
			var ground: int = flag_at(point)
			plots.append(Vector3(distance + roll(index, 4000 + fy, fx) * 4.0 - (6.0 if ground & FERTILE != 0 else 0.0) + (5.0 if ground & TREES != 0 else 0.0), point.x, point.y))
	plots.sort()
	var placed: int = 0
	for plot: Vector3 in plots:
		if placed >= wanted:
			return
		var point: Vector2 = Vector2(plot.y, plot.z)
		var is_dry: bool = [Vector2(-1.3, -1.3), Vector2(1.3, -1.3), Vector2(-1.3, 1.3), Vector2(1.3, 1.3)].all(func(corner: Vector2) -> bool: return can_build(point + corner))
		if is_dry and is_owned(point, index) and is_free(point, 2):
			take(point, 2, BUILT)
			var fallow: bool = roll(index, 5001, placed) < float((quarters[index].get("scars", {}) as Dictionary).get(TownScars.FALLOW, 0.0))
			stand(CELL_FALLOW if fallow else CELL_FARM + int(roll(index, 5000, placed) * (FARM_VARIANTS - 0.01)), point, SPAN_FARM)
			placed += 1

# People about in the lanes: where each starts, the way they walk, their phase and pace.
func add_walkers(index: int, streets: Array[PackedVector2Array], edge: float) -> void:
	var wanted: int = mini(40, int(quarters[index]["roofs"]) / 3)
	for walker: int in wanted:
		var line: PackedVector2Array = streets[int(roll(index, 6000, walker) * (streets.size() - 0.01))]
		var at: int = int(roll(index, 6001, walker) * (line.size() - 1))
		var to: int = mini(line.size() - 1, at + 10)
		if to - at < 4 or line[at].distance_to(centers[index]) > edge or line[to].distance_to(centers[index]) > edge or is_in_core(line[at]) or is_in_core(line[to]):
			continue
		var way: Vector2 = line[to] - line[at]
		walkers.append_array(PackedFloat32Array([line[at].x, line[at].y, way.x, way.y, roll(index, 6002, walker), 1.0 + int(roll(index, 6003, walker) * 2.99)]))

# --- The land between ------------------------------------------------------------------------------------

func stand_trees() -> void:
	for y: int in size.y:
		for x: int in size.x:
			var i: int = y * size.x + x
			var value: int = flags[i]
			if value & (TREES | ROUGH) == 0 or value & WATER != 0:
				continue
			var point: Vector2 = Vector2(origin.x + x + 0.5, origin.y + y + 0.5)
			if is_in_core(point, 0.0):
				continue
			var hx: int = hash_origin.x + origin.x + x
			var hy: int = hash_origin.y + origin.y + y
			if value & ROUGH != 0:
				if is_taken_near(point):
					flags[i] = value & ~ROUGH
				elif TownNaturePainter.blocks_at(Vector2i(hx, hy)) > 0:
					stand(CELL_BOULDER + int(LandscapePainter.hash01(hx, hy, 91) * (BOULDER_VARIANTS - 0.01)), Vector2(origin.x + x + 0.2 + LandscapePainter.hash01(hx, hy, 61) * 0.6, origin.y + y + 0.25 + LandscapePainter.hash01(hx, hy, 71) * 0.55), SPAN_BOULDER * lerpf(0.7, 1.2, LandscapePainter.hash01(hx, hy, 81)))
				continue
			if is_felled(point, i):
				flags[i] = value & ~TREES
				continue
			var is_soft: bool = not LocalMaterials.is_hard_at(Vector2i(hx, hy), clime)
			var count: int = 1 + (1 if LandscapePainter.hash01(hx, hy, 1) > 0.4 else 0) + (1 if is_soft else 0)
			for k: int in count:
				var at: Vector2 = Vector2(origin.x + x + 0.2 + LandscapePainter.hash01(hx, hy, 10 + k) * 0.6, origin.y + y + 0.2 + LandscapePainter.hash01(hx, hy, 20 + k) * 0.6)
				# The atlas holds three broad crowns, then three slim ones.
				var variant: int = int(LandscapePainter.hash01(hx, hy, 50 + k) * 2.99) + (3 if is_soft != (LandscapePainter.hash01(hx, hy, 30 + k) < 0.08) else 0)
				stand(CELL_TREE + variant, at, SPAN_TREE * lerpf(0.75, 1.1, LandscapePainter.hash01(hx, hy, 40 + k)))

func is_taken_near(point: Vector2) -> bool:
	return not is_plot_free(point)

# People fell what stands in their way, and most of what stands near.
func is_felled(point: Vector2, i: int) -> bool:
	if is_taken_near(point):
		return true
	# The core's woodcutters don't stop at the edge of its map.
	var beside: Vector2 = point.clamp(Vector2(0.5, 0.5), Vector2(CHUNK) - Vector2(0.5, 0.5))
	var away: float = point.distance_to(beside)
	if away < 6.0 and flag_at(beside) & (TREES | WATER | ROUGH) == 0 and roll(7001, i, 0) < 1.0 - away * 0.16:
		return true
	for index: int in centers.size():
		var past: float = point.distance_to(centers[index]) - edges[index]
		if past < 7.0 and roll(7000, i, 0) < (0.92 if past < 1.0 else 0.6 - past * 0.07):
			return true
	return false

# The ground shader's textures (TownGroundLayer.rebuild makes the same ones from the core's tiles).
func make_masks() -> void:
	var count: int = size.x * size.y
	var a: PackedByteArray = PackedByteArray()
	var b: PackedByteArray = PackedByteArray()
	var c: PackedByteArray = PackedByteArray()
	a.resize(count * 4)
	b.resize(count * 4)
	c.resize(count * 4)
	var is_water: PackedByteArray = PackedByteArray()
	is_water.resize(count)
	var height: PackedFloat32Array = PackedFloat32Array()
	height.resize(count)
	for i: int in count:
		var value: int = flags[i]
		var water: bool = value & WATER != 0
		is_water[i] = 1 if water else 0
		a[i * 4] = 255 if value & ROUGH != 0 and resources[i] == 0 else 0
		a[i * 4 + 1] = 255 if water else 0
		a[i * 4 + 2] = 255 if value & FERTILE != 0 else 0
		a[i * 4 + 3] = 255 if value & TREES != 0 else 0
		b[i * 4] = 255 if resources[i] == 1 else 0
		b[i * 4 + 1] = 255 if resources[i] == 2 else 0
		b[i * 4 + 2] = 255 if value & ROAD != 0 or roads[i] != 0 else 0
		b[i * 4 + 3] = 255 if value & SEA != 0 else 0
		c[i * 4] = 255 if value & LAKE != 0 else 0
		height[i] = 0.0 if water else (0.85 if value & ROUGH != 0 else (0.55 if value & HILL != 0 else 0.3))
	var depth: PackedFloat32Array = RegionTerrainLayer.distance_to_land(is_water, size)
	height = RegionTerrainLayer.blur3(RegionTerrainLayer.blur3(height, size), size)
	for i: int in count:
		c[i * 4 + 1] = int(clampf(depth[i] / TownGroundLayer.DEPTH_TILES, 0.0, 1.0) * 255.0)
		c[i * 4 + 2] = int(clampf(height[i], 0.0, 1.0) * 255.0)
		c[i * 4 + 3] = 255 if flags[i] & ROUGH != 0 else 0
	var path: PackedByteArray = PackedByteArray()
	path.resize(trodden.size() * 4)
	for i: int in trodden.size():
		if trodden[i] > 0:
			path[i * 4] = trodden[i]
			path[i * 4 + 1] = paved[i]
			path[i * 4 + 3] = 255
	var is_road: PackedByteArray = PackedByteArray()
	is_road.resize(count)
	# The region's roads as far as their tiles tell, and the quarters' own along the line they were laid on.
	for i: int in count:
		is_road[i] = TownRoadTracks.WATER if is_water[i] != 0 else (TownRoadTracks.ROAD if flags[i] & ROAD != 0 else 0)
	var laid: Array[PackedVector2Array] = []
	for way: PackedVector2Array in ways:
		var line: PackedVector2Array = PackedVector2Array()
		for point: Vector2 in way:
			line.append(point - Vector2(origin))
		# On over the core map's edge, where its ground gives way to this one.
		if entries.has(way[-1]):
			line.append(line[-1] + (way[-1].clamp(Vector2(3.0, 3.0), Vector2(CHUNK) - Vector2(3.0, 3.0)) - way[-1]))
		line.reverse()
		laid.append(line)
	for spur: PackedVector2Array in spurs:
		laid.append(Transform2D(0.0, -Vector2(origin)) * spur)
	tracks = TownRoadTracks.bake(is_road, size, laid)
	masks = {"masks_a": a, "masks_b": b, "masks_c": c, "path_mask": path}

# The picture list as a MultiMesh buffer, farther rows first, so nearer roofs overlap farther ones.
func make_buffer(cells_a_side: int, unit: float) -> PackedFloat32Array:
	var buffer: PackedFloat32Array = PackedFloat32Array()
	buffer.resize(sprite_count * 12)
	var n: int = 0
	for row: PackedFloat32Array in rows:
		for at: int in range(0, row.size(), 4):
			var cell: int = int(row[at])
			buffer[n] = row[at + 3] * unit
			buffer[n + 3] = row[at + 1] * unit
			buffer[n + 5] = row[at + 3] * unit
			buffer[n + 7] = row[at + 2] * unit
			buffer[n + 8] = float(cell % cells_a_side) / cells_a_side
			buffer[n + 9] = float(cell / cells_a_side) / cells_a_side
			n += 12
	return buffer
