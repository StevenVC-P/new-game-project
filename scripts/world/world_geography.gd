class_name WorldGeography
extends RefCounted

# The land of a generated world, made the way land is made, in broad strokes: plates drift, and where they meet they raise
# ranges and island arcs or open rifts and inner seas; the sea stands at a level that drowns the low ground; winds carry
# rain in from the sea and lose it on the ranges; water runs down, fills hollows into lakes and cuts valleys. Nothing here
# knows of kingdoms or towns (AtlasWorldGenerator puts those on it) or of how it is drawn.
#
# Everything comes from one seeded generator, in a fixed order. No pow() or exp(): they round differently on other threads.
#
# Three grids: the plates are worked out on a coarse one (COARSE terrain cells to a side), the coast and the ground on the
# terrain's own, the water and the winds on the political one (two terrain cells to a side). x wraps round the planet.

const COARSE: int = 4
const NEIGHBORS_8: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)
]
const SEA_BINS: int = 2048
# Hollows at least this many political cells wide hold a lake; the largest a lake may be (beyond it, dry basin floor).
const LAKE_CELLS: Vector2i = Vector2i(7, 420)
const LAKE_DEPTH: float = 0.006
# A river this strong keeps a valley open through high ground.
const VALLEY_FLOW: float = 30.0
# Enclosed water below this many terrain cells is only a dip in the noise: it is filled in.
const POND_CELLS: int = 9

class Plate:
	var at: Vector2
	var drift: Vector2
	var size: float
	var height: float
	var is_land: bool

var rng: RandomNumberGenerator
var tw: int
var th: int
var pw: int
var ph: int
var cw: int
var ch: int
var latitudes: Vector2
var noise_base: int

# What kind of world this one is; see choose_character.
var character: Dictionary = {}
var plates: Array[Plate] = []
# A living world (WorldMaker.LIVING): what follows is part of no older one. `cell_units`: a terrain cell's width in the world's units.
var is_living: bool = false
var cell_units: float = 7.03125
var fires: Array[Dictionary] = []
# Every coarse cell a plate's edge runs through: [x, y, plate, other, closing, sliding, whether each is land]. What still moves there
# is RestlessGround's; nothing here reads it.
var edges: Array = []
# Where the lands gather.
var cradles: Array[Vector2] = []

# Terrain grid.
var elevation: PackedFloat32Array
var relief: PackedFloat32Array
var moisture: PackedFloat32Array
var forest: PackedFloat32Array
# Coarse grid.
var plate_height: PackedFloat32Array
var uplift: PackedFloat32Array
# Political grid.
var ground: PackedFloat32Array
var is_sea: PackedByteArray
var wetness: PackedFloat32Array
var downstream: PackedInt32Array
var outlet: PackedInt32Array
var flow: PackedFloat32Array
var drain_order: PackedInt32Array
# [{"cells": PackedInt32Array}], largest first.
var lakes: Array[Dictionary] = []

var heap: WorldFieldBuilder = WorldFieldBuilder.new()

func build(random: RandomNumberGenerator, terrain_size: Vector2i, latitude_range: Vector2) -> void:
	rng = random
	tw = terrain_size.x
	th = terrain_size.y
	pw = tw / 2
	ph = th / 2
	cw = tw / COARSE
	ch = th / COARSE
	latitudes = latitude_range
	noise_base = rng.randi_range(1, 900000)
	choose_character()
	draw_noises()
	for step: Callable in [place_plates, raise_plates, shape_land, raise_fires, drain, fill_lakes, blow_winds, gather_water, cut_valleys, grow_forests]:
		var started: int = Time.get_ticks_usec()
		step.call()
		timings[step.get_method()] = (Time.get_ticks_usec() - started) / 1000

# How long each step took, in ms (tests/visual/geography_sheet.gd prints it).
var timings: Dictionary = {}

# The noises are drawn side by side on the workers, and always there, so they come out the same every time.
const NOISES: Dictionary = {
	# name: [frequency, octaves, grid]
	"bend_x": [0.012, 3, COARSE], "bend_y": [0.012, 3, COARSE], "broad": [0.014, 4, COARSE], "gaps": [0.045, 3, COARSE], "gusts": [0.02, 3, COARSE],
	"coast": [0.014, 7, 1], "fray": [0.055, 4, 1], "rugged": [0.006, 2, 1], "crags": [0.035, 5, 1],
	"ragged": [0.09, 3, 1], "sway": [0.008, 3, 1], "patches": [0.03, 4, 1], "stands": [0.022, 5, 1], "old_woods": [0.010, 3, 1],
}
var noises: Dictionary = {}

func draw_noises() -> void:
	var names: Array = NOISES.keys()
	var drawn: Array = []
	drawn.resize(names.size())
	var task: int = WorkerThreadPool.add_group_task(func(index: int) -> void:
		var how: Array = NOISES[names[index]]
		drawn[index] = noise(index + 1, how[0], how[1], tw / int(how[2]), th / int(how[2])), names.size(), -1, true, "World noises")
	WorkerThreadPool.wait_for_group_task_completion(task)
	for index: int in range(names.size()):
		noises[names[index]] = drawn[index]

func latitude_of_row(y: float, height: int) -> float:
	return latitudes.x - (y + 0.5) / height * (latitudes.x - latitudes.y)

# --- What kind of world ------------------------------------------------------

# Worlds differ in kind before they differ in detail: how much land, on how many plates, gathered or scattered, and how
# broken. Each number is drawn for itself, so there are no fixed types, only likely neighbourhoods.
func choose_character() -> void:
	var gathered: float = rng.randf()
	character = {
		"plates": rng.randi_range(11, 22),
		# How far land plates huddle round a few cradles (1) or lie anywhere (0).
		"gathered": gathered,
		"cradles": rng.randi_range(1, 3) if gathered > 0.55 else rng.randi_range(2, 5),
		"land_plates": rng.randf_range(0.34, 0.56),
		"land": rng.randf_range(0.29, 0.40),
		# How much the slow noise outweighs the plates: low gives bold continents, high gives scattered islands.
		"broken": rng.randf_range(0.42, 0.82),
		"frayed": rng.randf_range(0.7, 1.35),
		"mountains": rng.randf_range(0.75, 1.2),
		"wet": rng.randf_range(-0.05, 0.05),
		# How deep an ocean lies between the lands of one cradle and the next: none in a third of worlds.
		"parted": maxf(0.0, rng.randf_range(-0.55, 1.1)),
	}

# --- Plates ------------------------------------------------------------------

func wrapped(dx: float, width: float) -> float:
	if dx > width * 0.5:
		return dx - width
	if dx < -width * 0.5:
		return dx + width
	return dx

func place_plates() -> void:
	var count: int = character["plates"]
	for index: int in range(count):
		var plate: Plate = Plate.new()
		# Each stands in the emptiest of a few places tried.
		var most: float = -1.0
		for _try: int in range(5):
			var at: Vector2 = Vector2(rng.randf() * cw, rng.randf_range(-0.02, 1.02) * ch)
			var nearest: float = INF
			for other: Plate in plates:
				nearest = minf(nearest, Vector2(wrapped(at.x - other.at.x, cw), at.y - other.at.y).length())
			if nearest > most:
				most = nearest
				plate.at = at
		plate.drift = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.35, 1.0)
		plate.size = rng.randf_range(0.0, 0.20) * sqrt(float(cw * ch) / count)
		plates.append(plate)

	for _cradle: int in range(int(character["cradles"])):
		var chosen: Vector2 = Vector2.ZERO
		var most: float = -1.0
		for _try: int in range(4):
			var at: Vector2 = Vector2(rng.randf() * cw, rng.randf_range(0.18, 0.82) * ch)
			var nearest: float = INF
			for other: Vector2 in cradles:
				nearest = minf(nearest, Vector2(wrapped(at.x - other.x, cw), at.y - other.y).length())
			if nearest > most:
				most = nearest
				chosen = at
		cradles.append(chosen)
	var claims: Array = []
	for index: int in range(count):
		var near: float = INF
		for cradle: Vector2 in cradles:
			near = minf(near, Vector2(wrapped(plates[index].at.x - cradle.x, cw), plates[index].at.y - cradle.y).length() / cw)
		# Land by the sheet's upper or lower edge would be cut off by it.
		var by_edge: float = smoothstep(0.17, 0.0, minf(plates[index].at.y, ch - plates[index].at.y) / ch) * 0.35
		claims.append([lerpf(rng.randf() * 0.5, near, float(character["gathered"])) + by_edge, index])
	claims.sort()
	var land_count: int = maxi(3, roundi(count * float(character["land_plates"])))
	for place: int in range(count):
		var plate: Plate = plates[claims[place][1]]
		plate.is_land = place < land_count
		plate.height = rng.randf_range(0.26, 0.60) if plate.is_land else rng.randf_range(-0.66, -0.34)

# A smooth hump of the given half-width round `middle`.
static func hump(x: float, middle: float, half: float) -> float:
	var away: float = (x - middle) / half
	if away <= -1.0 or away >= 1.0:
		return 0.0
	var level: float = 1.0 - away * away
	return level * level

func raise_plates() -> void:
	plate_height = PackedFloat32Array()
	plate_height.resize(cw * ch)
	uplift = plate_height.duplicate()
	var bend_x: PackedFloat32Array = noises["bend_x"]
	var bend_y: PackedFloat32Array = noises["bend_y"]
	var broad: PackedFloat32Array = noises["broad"]
	var gaps: PackedFloat32Array = noises["gaps"]
	var broken: float = character["broken"]
	var height: float = character["mountains"]
	var count: int = plates.size()
	var xs: PackedFloat32Array = PackedFloat32Array()
	var ys: PackedFloat32Array = PackedFloat32Array()
	var sizes: PackedFloat32Array = PackedFloat32Array()
	for plate: Plate in plates:
		xs.append(plate.at.x)
		ys.append(plate.at.y)
		sizes.append(plate.size)
	var away: PackedFloat32Array = sizes.duplicate()
	var half_width: float = cw * 0.5
	var parted: float = float(character["parted"]) if cradles.size() > 1 else 0.0
	for y: int in range(ch):
		for x: int in range(cw):
			var i: int = y * cw + x
			var px: float = x + (bend_x[i] - 0.5) * 64.0
			var py: float = y + (bend_y[i] - 0.5) * 64.0
			var first: int = -1
			var second: int = -1
			var d1: float = INF
			var d2: float = INF
			for k: int in range(count):
				var dx: float = absf(px - xs[k])
				if dx > half_width:
					dx = absf(cw - dx)
				var dy: float = py - ys[k]
				var d: float = sqrt(dx * dx + dy * dy) - sizes[k]
				away[k] = d
				if d < d1:
					d2 = d1
					second = first
					d1 = d
					first = k
				elif d < d2:
					d2 = d
					second = k
			var here: Plate = plates[first]
			var there: Plate = plates[second]
			var in_from_edge: float = d2 - d1
			# The lie of the land passes gradually from plate to plate, so a coast falls where the noise puts it, not on the edge.
			var lie: float = 0.0
			var weight: float = 0.0
			for k: int in range(count):
				var near: float = 1.0 - (away[k] - d1) / 24.0
				if near > 0.0:
					near *= near
					lie += plates[k].height * near
					weight += near
			lie /= weight
			var across: Vector2 = Vector2(wrapped(there.at.x - here.at.x, cw), there.at.y - here.at.y).normalized()
			var closing: float = (here.drift - there.drift).dot(across)
			if in_from_edge < 1.0:
				edges.append([x, y, first, second, closing, absf((here.drift - there.drift).cross(across)), here.is_land, there.is_land])
			var gap: float = gaps[i]
			var raised: float = 0.0
			if closing > 0.0:
				if here.is_land and there.is_land:
					# Two continents grind together: the broadest, highest country there is.
					raised = closing * 0.95 * hump(in_from_edge, 0.0, 12.0)
				elif here.is_land:
					# Sea floor goes under: a long range a little way in from the coast.
					raised = closing * 0.85 * hump(in_from_edge, 8.0, 8.5)
				elif there.is_land:
					lie -= closing * 0.16 * hump(in_from_edge, 3.0, 5.0)
				elif first < second:
					# One sea floor under another: an arc of islands on the one side.
					var arc: float = closing * hump(in_from_edge, 5.5, 6.0) * smoothstep(0.44, 0.60, gap)
					lie += arc * 0.95
					raised = arc * 0.45
			elif here.is_land and there.is_land:
				# Drawing apart: a rift, which the sea may enter.
				lie += closing * 0.62 * hump(in_from_edge, 0.0, 9.0) * smoothstep(0.35, 0.6, gap + 0.12)
			# Sliding past each other: a long straight valley, and broken ridges beside it.
			if is_living and here.is_land and there.is_land:
				var sliding: float = absf((here.drift - there.drift).cross(across))
				if sliding > absf(closing) * 1.6:
					lie -= sliding * 0.10 * hump(in_from_edge, 0.0, 2.6)
					raised = maxf(raised * smoothstep(0.0, 1.8, in_from_edge), sliding * 0.46 * hump(in_from_edge, 3.6, 2.8) * smoothstep(0.30, 0.55, gap))
			# Old worn ranges stand far from any edge.
			if here.is_land:
				raised = maxf(raised, 0.42 * smoothstep(0.63, 0.78, broad[i]) * smoothstep(0.40, 0.62, gap))
			if parted > 0.0:
				var c1: float = INF
				var c2: float = INF
				for cradle: Vector2 in cradles:
					var dx: float = absf(px - cradle.x)
					if dx > half_width:
						dx = absf(cw - dx)
					var d: float = sqrt(dx * dx + (py - cradle.y) * (py - cradle.y))
					if d < c1:
						c2 = c1
						c1 = d
					elif d < c2:
						c2 = d
				lie -= parted * hump(c2 - c1, 0.0, 34.0)
			plate_height[i] = lie + (broad[i] - 0.5) * 1.9 * broken
			# Uneven along its length, so a range has gaps and shoulders in it.
			uplift[i] = raised * height * clampf((gap - 0.18) * 2.2, 0.0, 1.25)

# --- Land and sea --------------------------------------------------------------

func shape_land() -> void:
	var count: int = tw * th
	var lie: PackedFloat32Array = enlarge(plate_height, cw, ch, tw, th)
	var raised: PackedFloat32Array = enlarge(uplift, cw, ch, tw, th)
	var coast: PackedFloat32Array = noises["coast"]
	var fray: PackedFloat32Array = noises["fray"]
	var rugged: PackedFloat32Array = noises["rugged"]
	var crags: PackedFloat32Array = noises["crags"]
	var frayed: float = character["frayed"]
	var least: float = INF
	var most: float = -INF
	for y: int in range(th):
		# Land thins out toward the edges of the sheet, on no straight line.
		var edge: float = minf(y + 0.5, th - y - 0.5) / th
		var cold: float = smoothstep(42.0, 62.0, absf(latitude_of_row(y, th)))
		for x: int in range(tw):
			var i: int = y * tw + x
			# Some coasts are worn smooth and some are torn; glaciers tore the cold, steep ones worst.
			var tear: float = 0.25 + smoothstep(0.42, 0.62, rugged[i]) * 0.9 + cold * raised[i] * 2.2
			var level: float = lie[i] + (coast[i] - 0.5) * 0.95 * frayed + (fray[i] - 0.5) * 0.42 * tear * frayed + raised[i] * 0.34
			level -= 1.5 * smoothstep(0.13, 0.0, edge - (coast[i] - 0.5) * 0.30)
			lie[i] = level
			least = minf(least, level)
			most = maxf(most, level)

	# The sea stands where it leaves this world its share of land.
	var bins: PackedInt32Array = PackedInt32Array()
	bins.resize(SEA_BINS)
	var to_bin: float = (SEA_BINS - 1) / maxf(most - least, 0.0001)
	for i: int in range(count):
		bins[int((lie[i] - least) * to_bin)] += 1
	var above: int = int(count * float(character["land"]))
	var bin: int = SEA_BINS - 1
	while bin > 0 and above > bins[bin]:
		above -= bins[bin]
		bin -= 1
	var sea: float = least + bin / to_bin

	drown_ponds(lie, sea)
	put_seam_at_sea(lie, raised, sea)

	elevation = PackedFloat32Array()
	elevation.resize(count)
	relief = elevation.duplicate()
	for i: int in range(count):
		var level: float = lie[i] - sea
		if level <= 0.0:
			# A shelf along the coast, then the slope, then the deep; its floor rolls.
			elevation[i] = maxf(-1.0, -minf(-level * 0.30, 0.05) - 0.70 * smoothstep(0.06, 0.85, -level) - (1.0 - rugged[i]) * 0.16 * smoothstep(0.1, 0.5, -level))
			continue
		# A crisp shore that soon levels off: the plains inland are low, and roll.
		var plain: float = minf(level * 0.55, 0.04) + 0.075 * smoothstep(0.0, 0.5, level) + (crags[i] - 0.32) * 0.08 * smoothstep(0.02, 0.2, level)
		var inland: float = smoothstep(0.0, 0.10, level)
		var peak: float = raised[i] * inland
		var ridge: float = 1.0 - absf(crags[i] * 2.0 - 1.0)
		var up: float = peak * (0.50 + 0.62 * ridge)
		# Foothills: broken country well out from the high ground.
		elevation[i] = clampf(maxf(plain, 0.004) + up * 0.78 + 0.10 * smoothstep(0.03, 0.3, peak), 0.004, 1.0)
		relief[i] = clampf(smoothstep(0.05, 0.72, peak) * (0.62 + 0.75 * ridge) + 0.22 * smoothstep(0.60, 0.74, crags[i]) * inland * smoothstep(0.42, 0.6, rugged[i]), 0.0, 1.0)

# Enclosed scraps of water too small to be anything are made land, and specks of land too small to stand on are drowned.
func drown_ponds(lie: PackedFloat32Array, sea: float) -> void:
	var seen: PackedByteArray = PackedByteArray()
	seen.resize(tw * th)
	var queue: PackedInt32Array = PackedInt32Array()
	queue.resize(tw * th)
	for start: int in range(tw * th):
		if seen[start] == 1:
			continue
		seen[start] = 1
		var is_land: bool = lie[start] > sea
		queue[0] = start
		var tail: int = 1
		var head: int = 0
		while head < tail:
			var current: int = queue[head]
			head += 1
			var x: int = current % tw
			var row: int = current - x
			for n: int in [row + (x + 1 if x < tw - 1 else 0), row + (x - 1 if x > 0 else tw - 1), current + tw, current - tw]:
				if n >= 0 and n < tw * th and seen[n] == 0 and (lie[n] > sea) == is_land:
					seen[n] = 1
					queue[tail] = n
					tail += 1
		# Most enclosed water becomes land again; what is kept is a lake, or an inner sea if it is large.
		var is_scrap: bool = tail < 5 if is_land else tail < POND_CELLS or (tail < WorldGenerator.MIN_OCEAN_CELLS * 4 and rng.randf() > 0.07 + 0.35 * minf(tail / 500.0, 1.0))
		if is_scrap:
			for k: int in range(tail):
				lie[queue[k]] = sea - 0.012 if is_land else sea + 0.012

# Roads and labels don't cross the date line, so it lies where there is least land: the whole sheet is turned to put it there.
func put_seam_at_sea(lie: PackedFloat32Array, raised: PackedFloat32Array, sea: float) -> void:
	var land_in: PackedInt32Array = PackedInt32Array()
	land_in.resize(tw)
	for i: int in range(tw * th):
		if lie[i] > sea:
			land_in[i % tw] += 1
	var best: int = 0
	var least: int = 1 << 30
	for x: int in range(tw):
		var sum: int = 0
		for k: int in range(-14, 15):
			sum += land_in[posmod(x + k, tw)]
		if sum < least:
			least = sum
			best = x
	for field: PackedFloat32Array in [lie, raised]:
		for y: int in range(th):
			var row: PackedFloat32Array = field.slice(y * tw, (y + 1) * tw)
			for x: int in range(tw):
				field[y * tw + x] = row[(x + best) % tw]
	# The edges were found before the turning, and lie under the ranges they raised.
	for edge: Array in edges:
		edge[0] = fposmod(float(edge[0]) - float(best) / COARSE, float(cw))
	for plate: Plate in plates:
		plate.at.x = fposmod(plate.at.x - float(best) / COARSE, float(cw))

# After the sea has found its level and before any water runs.
func raise_fires() -> void:
	if is_living:
		fires = FireMountains.choose(self)
		FireMountains.raise(self)

# --- Running water -------------------------------------------------------------

# Priority flood from the sea: every cell of land drains to the neighbour it was reached from, so water always finds the
# sea, over the lip of any hollow in its way. What stands below that lip is a hollow (fill_lakes).
func drain() -> void:
	var size: int = pw * ph
	ground = shrink(elevation, tw, th, pw, ph)
	find_sea()
	downstream = PackedInt32Array()
	downstream.resize(size)
	downstream.fill(-1)
	outlet = downstream.duplicate()
	drain_order = PackedInt32Array()
	var level: PackedFloat32Array = PackedFloat32Array()
	level.resize(size)
	var visited: PackedByteArray = is_sea.duplicate()
	heap.heap_reset()
	for i: int in range(size):
		if is_sea[i] == 1:
			continue
		for offset: Vector2i in NEIGHBORS_8:
			var n: int = beside(i, offset)
			if n >= 0 and is_sea[n] == 1:
				outlet[i] = n
				visited[i] = 1
				level[i] = ground[i]
				heap.heap_push(level[i], i)
				break
	while heap.heap_size > 0:
		var current: int = heap.heap_pop()
		drain_order.append(current)
		var x: int = current % pw
		var y: int = current / pw
		for offset: Vector2i in NEIGHBORS_8:
			var ny: int = y + offset.y
			if ny < 0 or ny >= ph:
				continue
			var n: int = ny * pw + posmod(x + offset.x, pw)
			if visited[n] == 1:
				continue
			visited[n] = 1
			downstream[n] = current
			# Jitter on the flats keeps filled hollows from draining in ruled lines.
			level[n] = maxf(ground[n], level[current] + 0.00001 * (0.5 + rng.randf()))
			heap.heap_push(level[n], n)
	find_hollows(level)

# Open sea, and any inner sea of some size: water that is not a lake.
func find_sea() -> void:
	var size: int = pw * ph
	is_sea = PackedByteArray()
	is_sea.resize(size)
	for group: PackedInt32Array in groups_of(func(i: int) -> bool: return ground[i] <= 0.0):
		if group.size() >= WorldGenerator.MIN_OCEAN_CELLS:
			for cell: int in group:
				is_sea[cell] = 1
		else:
			lakes.append({"cells": group, "drowned": true})

func find_hollows(level: PackedFloat32Array) -> void:
	for group: PackedInt32Array in groups_of(func(i: int) -> bool: return is_sea[i] == 0 and level[i] - ground[i] > LAKE_DEPTH):
		if group.size() < LAKE_CELLS.x:
			continue
		# Deepest first, no more than a lake's worth: a great shallow basin holds a lake in its middle, not a sea.
		var by_depth: Array = []
		var height: float = 0.0
		for cell: int in group:
			by_depth.append([ground[cell] - level[cell], cell])
			height += level[cell] / group.size()
		by_depth.sort()
		var cells: PackedInt32Array = PackedInt32Array()
		for k: int in range(mini(by_depth.size(), LAKE_CELLS.y)):
			cells.append(by_depth[k][1])
		lakes.append({"cells": cells, "height": height})

func groups_of(belongs: Callable) -> Array[PackedInt32Array]:
	var size: int = pw * ph
	var state: PackedByteArray = PackedByteArray()
	state.resize(size)
	for i: int in range(size):
		state[i] = 1 if belongs.call(i) else 0
	var found: Array[PackedInt32Array] = []
	for start: int in range(size):
		if state[start] != 1:
			continue
		state[start] = 0
		var group: PackedInt32Array = PackedInt32Array([start])
		var head: int = 0
		while head < group.size():
			var current: int = group[head]
			head += 1
			for offset: Vector2i in NEIGHBORS_8:
				var n: int = beside(current, offset)
				if n >= 0 and state[n] == 1:
					state[n] = 0
					group.append(n)
		found.append(group)
	return found

func beside(cell: int, offset: Vector2i) -> int:
	var y: int = cell / pw + offset.y
	if y < 0 or y >= ph:
		return -1
	return y * pw + posmod(cell % pw + offset.x, pw)

# Hollows in ground that isn't high hold lakes, of the hollow's own shape. The regional map takes water as ground at or
# below sea level, so the lake's bed is let down there and its shores sloped to it.
func fill_lakes() -> void:
	var kept: Array[Dictionary] = []
	var depth: PackedFloat32Array = PackedFloat32Array()
	depth.resize(pw * ph)
	for lake: Dictionary in lakes:
		var cells: PackedInt32Array = lake["cells"]
		# Large hollows keep their water more often than small ones, and few of either do: most have been silted up or cut open.
		if not lake.has("drowned") and (float(lake["height"]) > 0.36 or rng.randf() > 0.045 + 0.30 * minf(cells.size() / 90.0, 1.0)):
			continue
		if lake.has("drowned") and cells.size() < 3:
			continue
		kept.append(lake)
		for cell: int in cells:
			depth[cell] = 1.0
	kept.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["cells"].size() > b["cells"].size() or (a["cells"].size() == b["cells"].size() and a["cells"][0] < b["cells"][0]))
	lakes = kept
	# The cells' corners are rounded off, but no further than leaves a small lake its water.
	var rounded: PackedFloat32Array = soften(depth)
	for i: int in range(pw * ph):
		rounded[i] = maxf(rounded[i], 0.55 * depth[i])
	var shore: PackedFloat32Array = enlarge(soften(rounded), pw, ph, tw, th)
	var reach: PackedFloat32Array = enlarge(enlarge(depth, pw, ph, pw / 4, ph / 4), pw / 4, ph / 4, tw, th)
	var ragged: PackedFloat32Array = noises["ragged"]
	for i: int in range(tw * th):
		if reach[i] < 0.02 or elevation[i] <= 0.0:
			continue
		# The land lowers toward the water over a few cells, then the shore itself, a little ragged.
		var wet: float = shore[i] + (ragged[i] - 0.5) * 0.7 * smoothstep(0.02, 0.4, shore[i])
		elevation[i] = lerpf(elevation[i], minf(elevation[i], 0.03), smoothstep(0.02, 0.42, reach[i] + shore[i] * 0.6))
		# One slope from the bank down through the waterline: a step here would draw the shore along the grid.
		if wet > 0.16:
			elevation[i] = minf(elevation[i], maxf((0.40 - wet) * 0.13, -0.07))
		if wet > 0.40:
			relief[i] = 0.0
		else:
			relief[i] *= 1.0 - 0.8 * smoothstep(0.05, 0.4, shore[i])

# Each cell evened out with those round it.
func soften(field: PackedFloat32Array) -> PackedFloat32Array:
	var out: PackedFloat32Array = field.duplicate()
	for y: int in range(1, ph - 1):
		for x: int in range(pw):
			var left: int = (x + pw - 1) % pw
			var right: int = (x + 1) % pw
			var sum: float = 0.0
			for row: int in [y - 1, y, y, y + 1]:
				sum += field[row * pw + left] + field[row * pw + x] * 2.0 + field[row * pw + right]
			out[y * pw + x] = sum / 16.0
	return out

# --- Winds and rain --------------------------------------------------------------

# Air crosses each row from the side its winds come from: it drinks over the sea, sheds a little rain over land and much
# where the ground climbs, and has less left behind a range. Trades blow from the east, the middle latitudes' winds from the
# west. Two rounds of the planet, so where the row begins doesn't show.
func blow_winds() -> void:
	var land: PackedFloat32Array = shrink(elevation, tw, th, cw, ch)
	var rain: PackedFloat32Array = PackedFloat32Array()
	rain.resize(cw * ch)
	var gusts: PackedFloat32Array = noises["gusts"]
	for y: int in range(ch):
		var latitude: float = absf(latitude_of_row(y, ch))
		for wind: int in [1, -1]:
			# How far this row's weather comes with this wind; both share the calms round 30 degrees.
			var westerly: float = smoothstep(24.0, 37.0, latitude) * (1.0 - smoothstep(60.0, 70.0, latitude) * 0.6)
			var share: float = westerly if wind == 1 else 1.0 - westerly
			if share < 0.02:
				continue
			var air: float = 0.6
			var before: float = 0.0
			var x: int = 0 if wind == 1 else cw - 1
			for step: int in range(cw * 2):
				var i: int = y * cw + x
				var height: float = maxf(land[i], 0.0)
				var shed: float = 0.0
				if land[i] <= 0.0:
					air += (1.0 - air) * 0.13
				else:
					shed = air * minf(0.030 + maxf(height - before, 0.0) * 1.5 + height * 0.05, 0.6)
					air -= shed
					# Forests and marshes give some of it back.
					air += (0.42 - air) * 0.018
				if step >= cw:
					rain[i] += share * (air * 0.72 + minf(shed * 3.2, 0.34))
				before = height
				x = posmod(x + wind, cw)
	# Weather is not ruled in rows.
	rain = enlarge(enlarge(rain, cw, ch, cw / 8, ch / 8), cw / 8, ch / 8, cw, ch)
	var bend_x: PackedFloat32Array = noises["bend_x"]
	var bend_y: PackedFloat32Array = noises["bend_y"]
	var blown: PackedFloat32Array = rain.duplicate()
	for y: int in range(ch):
		for x: int in range(cw):
			var i: int = y * cw + x
			rain[i] = blown[clampi(y + int((bend_y[i] - 0.5) * 46.0), 0, ch - 1) * cw + posmod(x + int((bend_x[i] - 0.5) * 30.0), cw)] + (gusts[i] - 0.5) * 0.12
	var rain_here: PackedFloat32Array = enlarge(rain, cw, ch, tw, th)
	var sway: PackedFloat32Array = noises["sway"]
	var patches: PackedFloat32Array = noises["patches"]
	moisture = PackedFloat32Array()
	moisture.resize(tw * th)
	var bands: PackedFloat32Array = PackedFloat32Array()
	for step: int in range(901):
		bands.append(heap.latitude_moisture(step * 0.1))
	var wet: float = character["wet"]
	for y: int in range(th):
		var latitude: float = latitude_of_row(y, th)
		for x: int in range(tw):
			var i: int = y * tw + x
			# The belts of wet and dry air wander by some ten degrees either way.
			var belt: float = bands[clampi(int(absf(latitude + (sway[i] - 0.5) * 44.0) * 10.0), 0, 900)]
			moisture[i] = clampf(belt * 0.50 + (rain_here[i] - 0.36) * 1.12 + 0.225 + (patches[i] - 0.5) * 0.20 + wet, 0.0, 1.0)

func gather_water() -> void:
	var size: int = pw * ph
	wetness = shrink(moisture, tw, th, pw, ph)
	ground = shrink(elevation, tw, th, pw, ph)
	flow = PackedFloat32Array()
	flow.resize(size)
	for y: int in range(ph):
		var latitude: float = latitude_of_row(y, ph)
		for x: int in range(pw):
			var i: int = y * pw + x
			if is_sea[i] == 1:
				continue
			var falls: float = clampf(wetness[i], 0.05, 1.0)
			var frozen: bool = WorldFieldBuilder.temperature(latitude, maxf(ground[i], 0.0)) < WorldGenerator.FROZEN_TEMPERATURE
			# High ground gathers more than its share: snow and cloud.
			flow[i] = falls * falls * (0.2 if frozen else 1.0) * (1.0 + minf(maxf(ground[i], 0.0), 0.6))
	for k: int in range(drain_order.size() - 1, -1, -1):
		var cell: int = drain_order[k]
		if downstream[cell] >= 0:
			flow[downstream[cell]] += flow[cell]

# Strong rivers have worn their way through: ranges stand open where one runs, and it has flat, wet land on either bank.
func cut_valleys() -> void:
	var worn: PackedFloat32Array = PackedFloat32Array()
	worn.resize(pw * ph)
	for cell: int in drain_order:
		if flow[cell] >= VALLEY_FLOW and ground[cell] > 0.0:
			worn[cell] = 0.55 + 0.45 * minf(flow[cell] / 260.0, 1.0)
	var near: PackedFloat32Array = enlarge(worn, pw, ph, tw, th)
	var broad: PackedFloat32Array = enlarge(enlarge(worn, pw, ph, pw / 2, ph / 2), pw / 2, ph / 2, tw, th)
	for i: int in range(tw * th):
		var valley: float = clampf(near[i] * 0.75 + broad[i] * 0.55, 0.0, 1.0)
		if valley < 0.02 or elevation[i] <= 0.0:
			continue
		elevation[i] = maxf(elevation[i] * (1.0 - 0.42 * valley), 0.006)
		relief[i] *= 1.0 - 0.85 * valley
		moisture[i] = minf(moisture[i] + 0.13 * broad[i], 1.0)

# Trees by warmth and rain, in woods with edges and clearings, not a green belt round the world.
func grow_forests() -> void:
	var stands: PackedFloat32Array = noises["stands"]
	var old_woods: PackedFloat32Array = noises["old_woods"]
	forest = PackedFloat32Array()
	forest.resize(tw * th)
	for y: int in range(th):
		var latitude: float = latitude_of_row(y, th)
		var sea_warmth: float = WorldFieldBuilder.temperature(latitude, 0.0)
		for x: int in range(tw):
			var i: int = y * tw + x
			var height: float = elevation[i]
			if height <= 0.0:
				continue
			# WorldFieldBuilder.temperature, with the row's part of it worked out once.
			var warmth: float = maxf(sea_warmth - height * 0.4, 0.0)
			var damp: float = moisture[i]
			var trees: float = smoothstep(0.42, 0.84, damp) + 0.42 * smoothstep(0.52, 0.68, old_woods[i]) * smoothstep(0.32, 0.5, damp)
			trees *= smoothstep(0.17, 0.32, warmth) * (1.0 - smoothstep(0.40, 0.64, height))
			forest[i] = clampf(trees + (stands[i] - 0.5) * 1.05 * smoothstep(0.25, 0.42, damp) * smoothstep(0.17, 0.3, warmth), 0.0, 1.0)

# --- Grids ---------------------------------------------------------------------------

# Noise from 0 to 1 that joins itself round the planet, east to west only. FastNoiseLite.get_seamless_image joins top to
# bottom too, and does both in a narrow band across the middle of the sheet: steep enough there to rule straight coasts at
# the same latitude in every world. Here the last quarter passes slowly into the noise that would come before the first.
func noise(salt: int, frequency: float, octaves: int, width: int, height: int) -> PackedFloat32Array:
	var source: FastNoiseLite = FastNoiseLite.new()
	source.seed = noise_base + salt
	source.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	source.frequency = frequency
	source.fractal_type = FastNoiseLite.FRACTAL_FBM
	source.fractal_octaves = octaves
	var skirt: int = width / 4
	var image: Image = source.get_image(width + skirt, height, false, false, true)
	image.convert(Image.FORMAT_RF)
	var wide: PackedFloat32Array = image.get_data().to_float32_array()
	var field: PackedFloat32Array = PackedFloat32Array()
	var last: int = width - skirt
	for y: int in range(height):
		var from: int = y * (width + skirt)
		field.append_array(wide.slice(from + skirt, from + skirt + width))
		for k: int in range(skirt):
			var over: float = smoothstep(0.0, 1.0, (k + 0.5) / skirt)
			# Two mixed noises are calmer than one: the root gives the mixture its strength back.
			var mixed: float = lerpf(wide[from + width + k], wide[from + k], over) - 0.5
			field[y * width + last + k] = clampf(0.5 + mixed / sqrt(over * over + (1.0 - over) * (1.0 - over)), 0.0, 1.0)
	return field

const WRAP: int = 8

# A field on a finer or coarser grid, smoothly, joined round the planet.
static func enlarge(field: PackedFloat32Array, width: int, height: int, to_width: int, to_height: int) -> PackedFloat32Array:
	var padded: PackedFloat32Array = PackedFloat32Array()
	for y: int in range(height):
		var row: PackedFloat32Array = field.slice(y * width, (y + 1) * width)
		padded.append_array(row.slice(width - WRAP))
		padded.append_array(row)
		padded.append_array(row.slice(0, WRAP))
	var image: Image = Image.create_from_data(width + WRAP * 2, height, false, Image.FORMAT_RF, padded.to_byte_array())
	var edge: int = WRAP * to_width / width
	image.resize(to_width + edge * 2, to_height, Image.INTERPOLATE_CUBIC if to_width > width else Image.INTERPOLATE_TRILINEAR)
	return image.get_region(Rect2i(edge, 0, to_width, to_height)).get_data().to_float32_array()

static func shrink(field: PackedFloat32Array, width: int, height: int, to_width: int, to_height: int) -> PackedFloat32Array:
	return enlarge(field, width, height, to_width, to_height)
