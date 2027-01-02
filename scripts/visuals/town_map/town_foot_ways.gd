class_name TownFootWays
extends RefCounted

# The ways feet have worn, as they are drawn and walked. TownLogistics finds routes on a grid of half tiles in eight
# directions, so what they wear runs in straight lines with sharp bends, two lanes wide here and broken off there. Here the
# worn cells are thinned to lines (as TownRoadTracks does for cart roads), the lines are eased into the curves people
# would really walk, kept out of walls and water, and each is as wide as the feet on it have made it.
# Whoever walks there is drawn on the same curves (along), or people would walk beside their own path.
# Only for drawing: nothing here is read by the simulation, and it is the same every time.

# Texels to a tile in the baked mask; the shader is told (path_fine).
const FINE: int = 4
# How often each point is drawn toward the middle of its neighbours: the more, the wider the curves.
const EASED: int = 36
# No point is moved farther than this from where the route runs, in tiles.
const STRAYS: float = 1.3
# How far inside a wall or the water's edge a point has to be to count as in it.
const SKIN: float = 0.14
# Loose bits shorter than this, in cells, are where a way used to run: not worth a mark.
const SHORTEST: int = 6
# Half the width of the bare earth, in tiles, where few walk and where many do, and of a mere trail.
const NARROW: float = 0.21
const WIDE: float = 0.44
const TRAIL: float = 0.24
# Trips' wear that makes a way as wide as it gets.
const BUSY: float = 700.0
# Over this many points a way narrows to nothing where it ends in the open.
const FADES: int = 5

var version: Array = []
# Each line: {"points" (tiles), "level", "wear", "loose" [start, end]}.
var lines: Array[Dictionary] = []
# cell -> where the way through it is drawn, in tiles.
var moved: Dictionary = {}
var _blocked: PackedByteArray = PackedByteArray()
var _size: Vector2i = Vector2i.ZERO

static func read_version(city: City) -> Array:
	return [city.get_instance_id(), city.logistics.paths_version, city.logistics.layout_version, city.construction.roads_version]

# Whether nothing feet have worn, and nothing that stands in their way, has changed since the lines were worked out.
func is_current(city: City) -> bool:
	return version == read_version(city)

# Works the lines out again. `levels` are the cells to
# draw, which may be more than those worn (TownGroundLayer.extend_paths_to_roads).
func update(city: City, levels: Dictionary) -> void:
	version = read_version(city)
	_size = city.logistics.map_size()
	read_ground(city)
	trace(levels, city.logistics.cell_wear)

func read_ground(city: City) -> void:
	_blocked.resize(_size.x * _size.y)
	for y: int in _size.y:
		for x: int in _size.x:
			var tile: Dictionary = city.local_map[y][x]
			_blocked[y * _size.x + x] = 1 if tile["type"] == "water" or tile["occupied"] == true else 0

func is_blocked(tile: Vector2i) -> bool:
	return tile.x < 0 or tile.y < 0 or tile.x >= _size.x or tile.y >= _size.y or _blocked[tile.y * _size.x + tile.x] == 1

# Inside a wall, a field or the water, and not merely along its edge.
func is_inside(point: Vector2) -> bool:
	for side: Vector2 in [Vector2(SKIN, SKIN), Vector2(-SKIN, SKIN), Vector2(SKIN, -SKIN), Vector2(-SKIN, -SKIN)]:
		if not is_blocked(Vector2i((point + side).floor())):
			return false
	return true

func trace(levels: Dictionary, wear: Dictionary) -> void:
	lines.clear()
	moved.clear()
	var left: Dictionary = {}
	for cell: Vector2i in levels:
		left[cell] = true
	# One cell unworn between two that are: the way goes on.
	for cell: Vector2i in levels:
		for step: Vector2i in TownRoadTracks.AROUND:
			var beyond: Vector2i = cell + step * 2
			if levels.has(beyond) and not levels.has(cell + step) and not is_inside(TownLogistics.cell_position(cell + step)):
				left[cell + step] = true
	TownRoadTracks.thin(left)
	drop_scraps(left)
	for chain: Array in TownRoadTracks.trace(left):
		var line: Dictionary = {"points": ease_line(chain), "level": PackedFloat32Array(), "wear": PackedFloat32Array(),
			"loose": [is_loose(left, chain[0]), is_loose(left, chain[-1])]}
		for i: int in chain.size():
			line["level"].append(float(read_near(levels, chain[i])))
			line["wear"].append(read_near(wear, chain[i]))
			if not moved.has(chain[i]):
				moved[chain[i]] = line["points"][i]
		line["level"] = even_out(line["level"])
		line["wear"] = even_out(line["wear"])
		lines.append(line)

# The most of a cell and those beside it: a way two lanes wide is drawn as one, in the middle.
static func read_near(table: Dictionary, cell: Vector2i) -> float:
	var most: float = float(table.get(cell, 0.0))
	for step: Vector2i in TownRoadTracks.AROUND:
		most = maxf(most, float(table.get(cell + step, 0.0)))
	return most

# An end out in the open, with no door, stake or field to lead to.
func is_loose(left: Dictionary, cell: Vector2i) -> bool:
	if TownRoadTracks.get_next(left, cell).size() > 1:
		return false
	var at: Vector2i = Vector2i(TownLogistics.cell_position(cell).floor())
	for y: int in range(-1, 2):
		for x: int in range(-1, 2):
			if is_blocked(at + Vector2i(x, y)):
				return false
	return true

static func drop_scraps(left: Dictionary) -> void:
	var seen: Dictionary = {}
	for start: Vector2i in left.keys():
		if seen.has(start):
			continue
		var piece: Array[Vector2i] = [start]
		seen[start] = true
		var next: int = 0
		while next < piece.size():
			for step: Vector2i in TownRoadTracks.AROUND:
				var beside: Vector2i = piece[next] + step
				if left.has(beside) and not seen.has(beside):
					seen[beside] = true
					piece.append(beside)
			next += 1
		if piece.size() < SHORTEST:
			for cell: Vector2i in piece:
				left.erase(cell)

# Drawn tight like a string between its two ends, as far as what stands there allows. The ends stay, so that ways that meet
# still do and a way still reaches its door.
func ease_line(chain: Array) -> PackedVector2Array:
	var at: PackedVector2Array = PackedVector2Array()
	for cell: Vector2i in chain:
		at.append(TownLogistics.cell_position(cell))
	var home: PackedVector2Array = at.duplicate()
	for _pass: int in EASED:
		for i: int in range(1, at.size() - 1):
			var to: Vector2 = at[i] * 0.5 + (at[i - 1] + at[i + 1]) * 0.25
			if to.distance_to(home[i]) <= STRAYS and not is_inside(to):
				at[i] = to
	return at

static func even_out(values: PackedFloat32Array) -> PackedFloat32Array:
	for _pass: int in 4:
		var eased: PackedFloat32Array = values.duplicate()
		for i: int in range(1, values.size() - 1):
			eased[i] = values[i] * 0.5 + (values[i - 1] + values[i + 1]) * 0.25
		values = eased
	return values

# A route as it is walked: along the worn ways where it follows them, easing from one to the next, in tiles.
func along(route: Array) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for cell: Vector2i in route:
		points.append(find_on_way(cell))
	for _pass: int in 3:
		for i: int in range(1, points.size() - 1):
			var to: Vector2 = points[i] * 0.5 + (points[i - 1] + points[i + 1]) * 0.25
			if not is_inside(to):
				points[i] = to
	return points

func find_on_way(cell: Vector2i) -> Vector2:
	if moved.has(cell):
		return moved[cell]
	var own: Vector2 = TownLogistics.cell_position(cell)
	var best: Vector2 = own
	var nearest: float = INF
	for step: Vector2i in TownRoadTracks.AROUND:
		if moved.has(cell + step) and own.distance_to(moved[cell + step]) < nearest:
			nearest = own.distance_to(moved[cell + step])
			best = moved[cell + step]
	return best

func get_mask_size() -> Vector2i:
	return _size * FINE + Vector2i.ONE

# How trodden the ground is, 0 to 255, a texel at a time: past two fifths of that it is bare earth (town_terrain.gdshader).
func bake() -> PackedByteArray:
	var size: Vector2i = get_mask_size()
	var field: PackedByteArray = PackedByteArray()
	field.resize(size.x * size.y * 4)
	for line: Dictionary in lines:
		var points: PackedVector2Array = line["points"]
		for i: int in range(1, points.size()):
			stamp(field, size, points[i - 1], points[i], get_make(line, i - 1), get_make(line, i))
	return field

# {x: half its width, y: how trodden its middle is} at a point of a line.
static func get_make(line: Dictionary, i: int) -> Vector2:
	var last: int = (line["points"] as PackedVector2Array).size() - 1
	var bare: float = clampf(float(line["level"][i]) - 1.0, 0.0, 1.0)
	var make: Vector2 = Vector2(lerpf(TRAIL, lerpf(NARROW, WIDE, clampf(float(line["wear"][i]) / BUSY, 0.0, 1.0)), bare), lerpf(0.36, 1.0, bare))
	if line["loose"][0]:
		make *= clampf(float(i) / FADES, 0.0, 1.0)
	if line["loose"][1]:
		make *= clampf(float(last - i) / FADES, 0.0, 1.0)
	return make

static func stamp(field: PackedByteArray, size: Vector2i, from: Vector2, to: Vector2, make_from: Vector2, make_to: Vector2) -> void:
	# The middle is 1, the edge of the earth 0.4, and the trampled grass beside it runs out to 0.
	var reach: float = maxf(make_from.x, make_to.x) / 0.6
	if reach <= 0.01:
		return
	var low: Vector2i = Vector2i(((from.min(to) - Vector2.ONE * reach) * FINE).floor()).clamp(Vector2i.ZERO, size - Vector2i.ONE)
	var high: Vector2i = Vector2i(((from.max(to) + Vector2.ONE * reach) * FINE).ceil()).clamp(Vector2i.ZERO, size - Vector2i.ONE)
	var way: Vector2 = to - from
	var length: float = maxf(way.length_squared(), 0.0001)
	for y: int in range(low.y, high.y + 1):
		for x: int in range(low.x, high.x + 1):
			var at: Vector2 = Vector2(x, y) / FINE
			var gone: float = clampf((at - from).dot(way) / length, 0.0, 1.0)
			var make: Vector2 = make_from.lerp(make_to, gone)
			if make.x <= 0.01:
				continue
			var value: int = int(clampf(1.0 - 0.6 * at.distance_to(from + way * gone) / make.x, 0.0, 1.0) * make.y * 255.0)
			var i: int = (y * size.x + x) * 4
			if value > field[i]:
				field[i] = value
				field[i + 3] = 255
