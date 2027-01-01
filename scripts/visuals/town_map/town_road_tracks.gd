class_name TownRoadTracks
extends RefCounted

# Where the wheels run on road ground. Road tiles say which ground is road: nothing is built there and walking is quick. A
# world road is stamped at the region's scale, so it is three town tiles wide, and where roads meet it is a field of them.
# Drawn whole, that was a brown slab. So the ground is drawn as trampled grass, and a cart track runs down its middle: the
# road tiles are thinned to lines one tile wide, the lines are smoothed, and the distance to them is baked for the shader
# (town_terrain.gdshader, track_mask). Only for drawing: nothing here is read by the simulation, and it is the same every time.

# Texels to a tile, and the distance from the line, in tiles, that a texel's full value stands for.
const FINE: int = 4
const REACH: float = 2.0
# A side line shorter than this, in tiles, is only the ragged edge of the ground.
const SPUR: int = 4
const AROUND: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1)]

# What a tile is, in the map these functions are given.
const ROAD: int = 1
const WATER: int = 2
# Loose ends this near each other, in tiles, are one road: a world road crossing the region slantwise comes out in pieces.
const JOIN: float = 11.0
# An end that leads nowhere grows over along this many tiles.
const FADES: float = 3.0

# Two bytes a texel: the distance to the nearest track, 255 for none within reach, and how plain the track is there, which
# falls to 0 where it gives out. ground holds ROAD, WATER or 0 for each tile; more are tracks already laid, which run
# out at their far end, on a green or a street.
static func bake(ground: PackedByteArray, size: Vector2i, more: Array[PackedVector2Array] = []) -> PackedByteArray:
	var fine: Vector2i = size * FINE
	var field: PackedByteArray = PackedByteArray()
	field.resize(fine.x * fine.y * 2)
	field.fill(255)
	for line: PackedVector2Array in more:
		for i: int in range(1, line.size()):
			stamp(field, fine, line[i - 1] * FINE, line[i] * FINE, Vector2(line[i - 1].distance_to(line[-1]), line[i].distance_to(line[-1])) / FADES)
	var lines: Array[PackedVector2Array] = find_lines(ground, size)
	var joints: Dictionary = find_joints(lines)
	for line: PackedVector2Array in lines:
		var total: float = 0.0
		for i: int in range(1, line.size()):
			total += line[i].distance_to(line[i - 1])
		var is_grown: Array[bool] = [gives_out(line[0], ground, size, joints), gives_out(line[-1], ground, size, joints)]
		var gone: float = 0.0
		for i: int in range(1, line.size()):
			var next: float = gone + line[i].distance_to(line[i - 1])
			var plain: Vector2 = Vector2.ONE
			if is_grown[0]:
				plain = plain.min(Vector2(gone, next) / FADES)
			if is_grown[1]:
				plain = plain.min(Vector2(total - gone, total - next) / FADES)
			stamp(field, fine, line[i - 1] * FINE, line[i] * FINE, plain)
			gone = next
	return field

# Whether a track's end is out in the open: not at the map's edge, in the water, or where another carries on.
static func gives_out(end: Vector2, ground: PackedByteArray, size: Vector2i, joints: Dictionary) -> bool:
	if end.x < 1.0 or end.y < 1.0 or end.x > size.x - 1.0 or end.y > size.y - 1.0 or joints.has(end.snapped(Vector2(0.1, 0.1))):
		return false
	return ground[int(end.y) * size.x + int(end.x)] != WATER

static func stamp(field: PackedByteArray, fine: Vector2i, a: Vector2, b: Vector2, plain: Vector2) -> void:
	var reach: float = REACH * FINE
	var low: Vector2i = Vector2i((a.min(b) - Vector2.ONE * reach).floor()).clamp(Vector2i.ZERO, fine - Vector2i.ONE)
	var high: Vector2i = Vector2i((a.max(b) + Vector2.ONE * reach).ceil()).clamp(Vector2i.ZERO, fine - Vector2i.ONE)
	var way: Vector2 = b - a
	var length: float = maxf(way.length_squared(), 0.0001)
	for y: int in range(low.y, high.y + 1):
		for x: int in range(low.x, high.x + 1):
			var at: Vector2 = Vector2(x + 0.5, y + 0.5)
			var along: float = clampf((at - a).dot(way) / length, 0.0, 1.0)
			var near: float = at.distance_to(a + way * along)
			var i: int = (y * fine.x + x) * 2
			if near < reach and int(near / reach * 255.0) < field[i]:
				field[i] = int(near / reach * 255.0)
				field[i + 1] = int(clampf(lerpf(plain.x, plain.y, along), 0.0, 1.0) * 255.0)

# The middle lines of the road ground, smoothed, in tiles.
static func find_lines(ground: PackedByteArray, size: Vector2i) -> Array[PackedVector2Array]:
	var left: Dictionary = {}
	for i: int in ground.size():
		if ground[i] == ROAD:
			left[Vector2i(i % size.x, i / size.x)] = true
	var lines: Array[PackedVector2Array] = []
	thin(left)
	# The ends with nothing after them: [line, whether it is the line's start].
	var loose: Array[Array] = []
	for chain: Array in trace(left):
		var is_loose: Array[bool] = [get_next(left, chain[0]).size() <= 1, get_next(left, chain[-1]).size() <= 1]
		if is_loose[0] != is_loose[1] and chain.size() <= SPUR and not chain.any(func(tile: Vector2i) -> bool: return is_at_edge(tile, size)):
			continue
		# A corner of road ground cut off by the map's edge is no road here.
		if chain.size() <= SPUR and chain.all(func(tile: Vector2i) -> bool: return is_at_edge(tile, size)):
			continue
		var line: PackedVector2Array = PackedVector2Array()
		for tile: Vector2i in chain:
			line.append(Vector2(tile) + Vector2(0.5, 0.5))
		for end: int in 2:
			if is_loose[end]:
				# Thinning wears the ends back too: carry them on to where the road ground stops, or into the water of a ford.
				line = carry_on(line, ground, size, end == 0)
				loose.append([lines.size(), end == 0])
		lines.append(smooth(line, 3))
	join(lines, loose, ground, size)
	return lines

# Where two lines or more have an end, which so isn't one.
static func find_joints(lines: Array[PackedVector2Array]) -> Dictionary:
	var seen: Dictionary = {}
	var found: Dictionary = {}
	for line: PackedVector2Array in lines:
		for end: Vector2 in [line[0], line[-1]]:
			var key: Vector2 = end.snapped(Vector2(0.1, 0.1))
			if seen.has(key):
				found[key] = true
			seen[key] = true
	return found

static func is_at_edge(tile: Vector2i, size: Vector2i) -> bool:
	return tile.x <= 1 or tile.y <= 1 or tile.x >= size.x - 2 or tile.y >= size.y - 2

# What lies under a point: ROAD, WATER, 0 for other ground, or -1 off the map.
static func ground_at(point: Vector2, ground: PackedByteArray, size: Vector2i) -> int:
	var tile: Vector2i = Vector2i(point.floor())
	if tile.x < 0 or tile.y < 0 or tile.x >= size.x or tile.y >= size.y:
		return -1
	return ground[tile.y * size.x + tile.x]

static func get_way(line: PackedVector2Array, at_start: bool) -> Vector2:
	var end: Vector2 = line[0] if at_start else line[-1]
	var inner: Vector2 = line[mini(3, line.size() - 1)] if at_start else line[maxi(0, line.size() - 4)]
	return (end - inner).normalized()

static func carry_on(line: PackedVector2Array, ground: PackedByteArray, size: Vector2i, at_start: bool) -> PackedVector2Array:
	var end: Vector2 = line[0] if at_start else line[-1]
	var way: Vector2 = get_way(line, at_start)
	if way == Vector2.ZERO:
		return line
	var added: PackedVector2Array = PackedVector2Array()
	var wanted: int = 0
	for step: int in range(1, 7):
		var under: int = ground_at(end + way * step, ground, size)
		added.append(end + way * step)
		if under == ROAD:
			wanted = step
		elif under != 0:
			wanted = step
			break
		elif step - wanted >= 2:
			break
	for step: int in wanted:
		if at_start:
			line.insert(0, added[step])
		else:
			line.append(added[step])
	return line

# Joins loose ends that lie near each other and look toward each other, over dry ground, nearest first.
static func join(lines: Array[PackedVector2Array], loose: Array[Array], ground: PackedByteArray, size: Vector2i) -> void:
	var ends: Array[Array] = []
	for one: Array in loose:
		var line: PackedVector2Array = lines[one[0]]
		var at: Vector2 = line[0] if one[1] else line[-1]
		if ground_at(at, ground, size) in [ROAD, 0]:
			ends.append([at, get_way(line, one[1]), one[0]])
	var pairs: Array[Array] = []
	for first: int in ends.size():
		for second: int in range(first + 1, ends.size()):
			var between: Vector2 = ends[second][0] - ends[first][0]
			var apart: float = between.length()
			if ends[first][2] == ends[second][2] or apart > JOIN or apart < 0.01:
				continue
			if ends[first][1].dot(between) < -0.3 * apart or ends[second][1].dot(-between) < -0.3 * apart:
				continue
			pairs.append([apart, first, second])
	pairs.sort()
	var taken: Dictionary = {}
	for pair: Array in pairs:
		if taken.has(pair[1]) or taken.has(pair[2]):
			continue
		var a: Array = ends[pair[1]]
		var b: Array = ends[pair[2]]
		var curve: PackedVector2Array = PackedVector2Array()
		var is_dry: bool = true
		var steps: int = maxi(2, int(pair[0]))
		for step: int in steps + 1:
			var point: Vector2 = (a[0] as Vector2).bezier_interpolate(a[0] + a[1] * pair[0] * 0.35, b[0] + b[1] * pair[0] * 0.35, b[0], float(step) / steps)
			is_dry = is_dry and ground_at(point, ground, size) in [ROAD, 0]
			curve.append(point)
		if is_dry:
			taken[pair[1]] = true
			taken[pair[2]] = true
			lines.append(curve)

# Corners eased and steps between tiles drawn out into a curve. The ends stay, so lines that meet still do.
static func smooth(line: PackedVector2Array, passes: int) -> PackedVector2Array:
	for _pass: int in passes:
		var eased: PackedVector2Array = line.duplicate()
		for i: int in range(1, line.size() - 1):
			eased[i] = line[i] * 0.5 + (line[i - 1] + line[i + 1]) * 0.25
		line = eased
	return line

# Zhang and Suen's thinning: takes tiles off the edges, from both sides in turn, until lines are left.
static func thin(left: Dictionary) -> void:
	var is_changed: bool = true
	while is_changed:
		is_changed = false
		for side: int in 2:
			var gone: Array[Vector2i] = []
			for tile: Vector2i in left:
				var near: Array[bool] = []
				var count: int = 0
				for step: Vector2i in AROUND:
					near.append(left.has(tile + step))
					count += int(near[-1])
				if count < 2 or count > 6:
					continue
				var turns: int = 0
				for i: int in 8:
					turns += int(not near[i] and near[(i + 1) % 8])
				if turns != 1:
					continue
				var is_open: bool = (not (near[0] and near[2] and near[4]) and not (near[2] and near[4] and near[6])) if side == 0 else (not (near[0] and near[2] and near[6]) and not (near[0] and near[4] and near[6]))
				if is_open:
					gone.append(tile)
			for tile: Vector2i in gone:
				left.erase(tile)
				is_changed = true

# The tiles a line goes on to from here. A diagonal step counts only where no straight one leads the same way.
static func get_next(left: Dictionary, tile: Vector2i) -> Array[Vector2i]:
	var next: Array[Vector2i] = []
	for step: Vector2i in AROUND:
		if not left.has(tile + step):
			continue
		if step.x != 0 and step.y != 0 and (left.has(tile + Vector2i(step.x, 0)) or left.has(tile + Vector2i(0, step.y))):
			continue
		next.append(tile + step)
	return next

# Lines between the places where they end or meet.
static func trace(left: Dictionary) -> Array[Array]:
	var chains: Array[Array] = []
	var walked: Dictionary = {}
	var starts: Array = left.keys().filter(func(tile: Vector2i) -> bool: return get_next(left, tile).size() != 2)
	# Rings have no end to start from; what is still unwalked after the rest is one.
	for start: Vector2i in starts + left.keys():
		for first: Vector2i in get_next(left, start):
			if walked.has([start, first]):
				continue
			var chain: Array = [start, first]
			walked[[start, first]] = true
			walked[[first, start]] = true
			while chain[-1] != start:
				var onward: Array[Vector2i] = get_next(left, chain[-1])
				if onward.size() != 2:
					break
				var next: Vector2i = onward[0] if onward[0] != chain[-2] else onward[1]
				if walked.has([chain[-1], next]):
					break
				walked[[chain[-1], next]] = true
				walked[[next, chain[-1]]] = true
				chain.append(next)
			chains.append(chain)
	return chains
