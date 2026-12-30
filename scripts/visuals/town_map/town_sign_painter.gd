class_name TownSignPainter
extends RefCounted

# The signs a town goes by (LandWays.get_signs), carved over its doors and hung on its hall: fish in a lake town, the
# beasts of the north over its hunters' doors, a sheaf where it lives by grain. And the places its families have asked to
# be left alone, standing or lost. Every sign is drawn in one flat colour inside a square `s` across, so it reads small.

const CARVED: Color = Color(0.93, 0.86, 0.68)
const BOARD: Color = Color(0.35, 0.24, 0.16)
const POST: Color = Color(0.42, 0.30, 0.20)
const RIBBONS: Array[Color] = [Color(0.72, 0.24, 0.20), Color(0.90, 0.86, 0.74), Color(0.26, 0.42, 0.58)]
const STONE: Color = Color(0.66, 0.65, 0.61)
const MOSS: Color = Color(0.34, 0.45, 0.22)

# A board with the town's sign on it.
static func board(c: CanvasItem, what: String, middle: Vector2, s: float, w: float) -> void:
	TownInk.shape(c, TownInk.quad(Rect2(middle - Vector2(s, s * 0.72), Vector2(s * 2.0, s * 1.44))), BOARD, w)
	mark(c, what, middle, s * 1.5, CARVED)

static func fill(c: CanvasItem, middle: Vector2, s: float, points: Array, color: Color) -> void:
	var shape: PackedVector2Array = PackedVector2Array()
	for point: Array in points:
		shape.append(middle + Vector2(point[0], point[1]) * s)
	c.draw_colored_polygon(shape, color)

static func stroke(c: CanvasItem, middle: Vector2, s: float, points: Array, color: Color, wide: float) -> void:
	var line: PackedVector2Array = PackedVector2Array()
	for point: Array in points:
		line.append(middle + Vector2(point[0], point[1]) * s)
	c.draw_polyline(line, color, wide * s)

static func mark(c: CanvasItem, what: String, m: Vector2, s: float, color: Color) -> void:
	match what:
		"fish":
			fill(c, m, s, [[-0.5, 0.0], [-0.25, -0.2], [0.05, -0.2], [0.27, -0.04], [0.5, -0.22], [0.44, 0.0], [0.5, 0.22], [0.27, 0.04], [0.05, 0.2], [-0.25, 0.2]], color)
			c.draw_circle(m + Vector2(-0.3, -0.05) * s, 0.045 * s, BOARD)
		"stag":
			head(c, m, s, color, 0.12)
			for side: float in [-1.0, 1.0]:
				stroke(c, m, s, [[0.07 * side, -0.02], [0.22 * side, -0.18], [0.24 * side, -0.46]], color, 0.07)
				stroke(c, m, s, [[0.17 * side, -0.13], [0.40 * side, -0.24], [0.42 * side, -0.40]], color, 0.06)
		"elk":
			head(c, m, s, color, 0.15)
			for side: float in [-1.0, 1.0]:
				fill(c, m, s, [[0.07 * side, 0.0], [0.28 * side, -0.06], [0.52 * side, -0.18], [0.48 * side, -0.42], [0.36 * side, -0.28], [0.30 * side, -0.44], [0.20 * side, -0.20]], color)
		"bear":
			c.draw_circle(m + Vector2(0.0, 0.05) * s, 0.32 * s, color)
			for side: float in [-1.0, 1.0]:
				c.draw_circle(m + Vector2(0.27 * side, -0.24) * s, 0.12 * s, color)
				c.draw_circle(m + Vector2(0.12 * side, -0.02) * s, 0.045 * s, BOARD)
			c.draw_circle(m + Vector2(0.0, 0.16) * s, 0.08 * s, BOARD)
		"boar":
			fill(c, m, s, [[-0.5, 0.06], [-0.3, -0.16], [-0.05, -0.32], [0.3, -0.26], [0.48, -0.05], [0.44, 0.28], [0.32, 0.28], [0.30, 0.12], [-0.05, 0.12], [-0.08, 0.28], [-0.20, 0.28], [-0.22, 0.10], [-0.42, 0.18]], color)
			c.draw_circle(m + Vector2(-0.26, -0.03) * s, 0.04 * s, BOARD)
		"heron":
			stroke(c, m, s, [[-0.46, -0.30], [-0.18, -0.34], [-0.08, -0.12], [0.02, 0.02]], color, 0.08)
			fill(c, m, s, [[-0.04, -0.06], [0.42, 0.06], [0.16, 0.18], [0.0, 0.12]], color)
			stroke(c, m, s, [[0.08, 0.12], [0.06, 0.46]], color, 0.05)
			stroke(c, m, s, [[0.16, 0.12], [0.18, 0.46]], color, 0.05)
		"ram":
			head(c, m, s, color, 0.17)
			for side: float in [-1.0, 1.0]:
				stroke(c, m, s, [[0.10 * side, -0.10], [0.30 * side, -0.24], [0.46 * side, -0.06], [0.38 * side, 0.14], [0.26 * side, 0.06]], color, 0.1)
		"sheaf":
			for lean: float in [-0.30, -0.15, 0.0, 0.15, 0.30]:
				stroke(c, m, s, [[lean * 0.5, 0.44], [0.0, 0.06], [lean, -0.40]], color, 0.08)
			stroke(c, m, s, [[-0.13, 0.08], [0.13, 0.08]], color, 0.1)
		"tree":
			fill(c, m, s, [[0.0, -0.48], [0.22, -0.16], [0.13, -0.16], [0.32, 0.18], [-0.32, 0.18], [-0.13, -0.16], [-0.22, -0.16]], color)
			stroke(c, m, s, [[0.0, 0.16], [0.0, 0.46]], color, 0.12)
		"pick":
			stroke(c, m, s, [[0.0, -0.30], [0.0, 0.46]], color, 0.1)
			stroke(c, m, s, [[-0.44, -0.12], [-0.20, -0.30], [0.20, -0.30], [0.44, -0.12]], color, 0.12)
		"hammer":
			stroke(c, m, s, [[0.0, -0.20], [0.0, 0.46]], color, 0.1)
			stroke(c, m, s, [[-0.30, -0.26], [0.30, -0.26]], color, 0.26)
		"shuttle":
			fill(c, m, s, [[-0.5, 0.0], [0.0, -0.18], [0.5, 0.0], [0.0, 0.18]], color)
			stroke(c, m, s, [[-0.2, 0.0], [0.2, 0.0]], BOARD, 0.08)
		"pot":
			fill(c, m, s, [[-0.16, -0.40], [0.16, -0.40], [0.12, -0.24], [0.32, 0.04], [0.18, 0.42], [-0.18, 0.42], [-0.32, 0.04], [-0.12, -0.24]], color)

# A beast's face, seen from the front.
static func head(c: CanvasItem, m: Vector2, s: float, color: Color, wide: float) -> void:
	fill(c, m, s, [[-wide, -0.06], [wide, -0.06], [wide * 0.62, 0.38], [-wide * 0.62, 0.38]], color)

# --- Places left alone -------------------------------------------------------------------------------------------

# One way in, on open ground before it: two carved posts with cloth between them, and by them a low stone for a holy place or a
# small board for one kept for the children. Round the rest only a painted stake here and there (in
# the water for a fishing ground, never along its bank), so the trees and the shore are what is seen. One that was opened keeps its stone, sunk and bare, and a fallen post.
static func place(c: CanvasItem, kept: Dictionary, signs: Array, city: City, lod: int) -> void:
	var tile: float = TownMapStyle.TILE
	var w: float = TownInk.INK_WIDTH[clampi(lod, 0, 2)]
	var lost: bool = int(kept["lost"]) >= 0
	var gate: Vector2i = find_gate(city, kept["tiles"])
	var foot: Vector2 = (Vector2(gate) + Vector2(0.5, 0.75)) * tile
	if not lost:
		var is_water: bool = kept["kind"] != "grove"
		for corner: Vector2i in get_marks(kept["tiles"]):
			if gate.x < 0 or Vector2(corner).distance_to(Vector2(gate) + Vector2(0.5, 0.5)) > 2.0:
				if is_water:
					if not is_all_water(city, corner):
						continue
					c.draw_arc(Vector2(corner) * tile, tile * 0.16, 0.0, PI, 8, Color(1.0, 1.0, 1.0, 0.4), w)
				stake(c, Vector2(corner) * tile, tile, w)
	if gate.x < 0:
		return
	if lost:
		c.draw_line(foot + Vector2(-tile * 1.0, 0), foot + Vector2(-tile * 0.45, tile * 0.1), POST.darkened(0.25), tile * 0.1)
	else:
		# A post keeps to the gate's own ground where the next tile is water, trees or somebody's yard.
		var west: Vector2 = foot + Vector2(-tile * (0.75 if KeptCatch.is_open(city, gate + Vector2i.LEFT) else 0.36), 0)
		var east: Vector2 = foot + Vector2(tile * (0.75 if KeptCatch.is_open(city, gate + Vector2i.RIGHT) else 0.36), 0)
		post(c, west, tile, w)
		post(c, east, tile, w)
		cloths(c, west, east, tile, w)
	if str(kept["why"]) == "holy":
		stone(c, foot + Vector2(0, tile * 0.16), tile * (0.45 if lost else 0.5), "" if lost or signs.is_empty() else str(signs[0]), w)
	elif not lost:
		c.draw_line(foot + Vector2(0, tile * 0.1), foot + Vector2(0, -tile * 0.3), POST, tile * 0.07)
		board(c, "tree" if kept["kind"] == "grove" else "fish", foot + Vector2(0, -tile * 0.3), tile * 0.25, w)

# Where one goes in: open ground beside these tiles, to the south of them if there is any, else (-1, -1).
static func find_gate(city: City, tiles: Array) -> Vector2i:
	var best: Vector2i = Vector2i(-1, -1)
	var most: float = -INF
	var middle: Vector2 = Vector2.ZERO
	for spot: Vector2i in tiles:
		middle += Vector2(spot) / float(tiles.size())
	for spot: Vector2i in tiles:
		for side: Vector2i in [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]:
			var at: Vector2i = spot + side
			if tiles.has(at) or not KeptCatch.is_open(city, at):
				continue
			var worth: float = float(at.y) - 0.6 * absf(float(at.x) - middle.x)
			for beside: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT]:
				worth += 2.0 if KeptCatch.is_open(city, at + beside) else 0.0
			if worth > most:
				most = worth
				best = at
	return best

static func is_all_water(city: City, corner: Vector2i) -> bool:
	for back: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.UP, -Vector2i.ONE]:
		if str(city.woodland.tile_data(corner + back).get("type", "")) != "water":
			return false
	return true

# Points on the edge of these tiles, far enough apart that no two crowd each other.
static func get_marks(tiles: Array) -> Array[Vector2i]:
	var marks: Array[Vector2i] = []
	for run: Array in get_runs(tiles):
		for at: Vector2i in run:
			if marks.all(func(other: Vector2i) -> bool: return (other - at).length_squared() >= 9):
				marks.append(at)
	return marks

# A standing stone: a face to the viewer with its carving, a side in shade, and grass grown up round its foot.
static func stone(c: CanvasItem, foot: Vector2, s: float, sign: String, w: float) -> void:
	RegionMapLayer.draw_convex(c, PackedVector2Array([foot + Vector2(-s * 0.4, s * 0.06), foot + Vector2(s * 0.5, s * 0.08), foot + Vector2(s * 1.35, -s * 0.3), foot + Vector2(s * 1.1, -s * 0.5), foot + Vector2(s * 0.3, -s * 0.3)]), TownBuildingPainter.SHADOW)
	TownInk.shape(c, PackedVector2Array([foot + Vector2(s * 0.36, 0), foot + Vector2(s * 0.28, -s * 0.98), foot + Vector2(s * 0.46, -s * 0.94), foot + Vector2(s * 0.62, -s * 0.12)]), STONE.darkened(0.32), w)
	TownInk.shape(c, PackedVector2Array([foot + Vector2(-s * 0.42, 0), foot + Vector2(-s * 0.36, -s * 0.8), foot + Vector2(-s * 0.1, -s * 1.1), foot + Vector2(s * 0.28, -s * 0.98), foot + Vector2(s * 0.36, 0)]), STONE, w)
	c.draw_line(foot + Vector2(-s * 0.3, -s * 0.78), foot + Vector2(-s * 0.08, -s * 1.02), STONE.lightened(0.25), w * 1.4)
	if sign != "":
		mark(c, sign, foot + Vector2(-s * 0.03, -s * 0.52), s * 0.58, STONE.darkened(0.5))
	for index: int in 7:
		var at: Vector2 = foot + Vector2(s * (-0.5 + index * 0.18), s * 0.06)
		c.draw_line(at, at + Vector2(s * 0.05 * float(index % 3 - 1), -s * (0.14 + 0.05 * float(index * 2 % 3))), MOSS, w * 1.3)

static func stake(c: CanvasItem, foot: Vector2, tile: float, w: float) -> void:
	c.draw_line(foot + Vector2(0, tile * 0.02), foot + Vector2(tile * 0.24, tile * 0.02), TownBuildingPainter.SHADOW, tile * 0.07)
	TownInk.shape(c, TownInk.quad(Rect2(foot + Vector2(-tile * 0.05, -tile * 0.36), Vector2(tile * 0.1, tile * 0.38))), POST, w * 0.8)
	c.draw_line(foot + Vector2(-tile * 0.05, -tile * 0.27), foot + Vector2(tile * 0.05, -tile * 0.27), RIBBONS[posmod(hash(Vector2i(foot)), 3)], tile * 0.09)

# The edge of these tiles as straight runs, [from, to] in tiles, north to south.
static func get_runs(tiles: Array) -> Array:
	var runs: Array = []
	for side: Array in [[Vector2i.UP, Vector2i.ZERO, Vector2i.RIGHT], [Vector2i.DOWN, Vector2i.DOWN, Vector2i.RIGHT], [Vector2i.LEFT, Vector2i.ZERO, Vector2i.DOWN], [Vector2i.RIGHT, Vector2i.RIGHT, Vector2i.DOWN]]:
		for spot: Vector2i in tiles:
			if tiles.has(spot + side[0]) or tiles.has(spot - side[2]) and not tiles.has(spot - side[2] + side[0]):
				continue
			var end: Vector2i = spot
			while tiles.has(end + side[2]) and not tiles.has(end + side[2] + side[0]):
				end += side[2]
			runs.append([spot + side[1], end + side[1] + side[2]])
	runs.sort_custom(func(a: Array, b: Array) -> bool: return a[1].y < b[1].y or a[1].y == b[1].y and a[1].x < b[1].x)
	return runs

static func post(c: CanvasItem, foot: Vector2, tile: float, w: float) -> void:
	c.draw_line(foot + Vector2(tile * 0.03, tile * 0.02), foot + Vector2(tile * 0.4, tile * 0.02), TownBuildingPainter.SHADOW, tile * 0.09)
	TownInk.shape(c, TownInk.quad(Rect2(foot + Vector2(-tile * 0.06, -tile * 0.78), Vector2(tile * 0.12, tile * 0.8))), POST, w)
	TownInk.shape(c, PackedVector2Array([foot + Vector2(-tile * 0.09, -tile * 0.78), foot + Vector2(0, -tile * 0.92), foot + Vector2(tile * 0.09, -tile * 0.78)]), CARVED.darkened(0.12), w)

# A line of cloth strips between two posts.
static func cloths(c: CanvasItem, from: Vector2, to: Vector2, tile: float, w: float) -> void:
	var up: Vector2 = Vector2(0, -tile * 0.7)
	var sag: Vector2 = Vector2(0, from.distance_to(to) * 0.035)
	c.draw_polyline(PackedVector2Array([from + up, from.lerp(to, 0.5) + up + sag, to + up]), POST.lightened(0.2), w)
	var strips: int = maxi(1, roundi(from.distance_to(to) / tile * 1.7) - 1)
	for step: int in range(1, strips + 1):
		var part: float = step / float(strips + 1)
		var top: Vector2 = from.lerp(to, part) + up + sag * (1.0 - absf(part - 0.5) * 2.0)
		c.draw_line(top, top + Vector2(tile * 0.04, tile * 0.3), RIBBONS[step % 3], tile * 0.1)

# Where a place has been asked for and not yet answered: stakes, so the player sees which ground is meant.
static func asked(c: CanvasItem, tiles: Array) -> void:
	var tile: float = TownMapStyle.TILE
	for spot: Vector2i in tiles:
		c.draw_rect(Rect2(Vector2(spot) * tile, Vector2.ONE * tile), Color(CARVED, 0.16))
	for run: Array in get_runs(tiles):
		c.draw_line(Vector2(run[0]) * tile, Vector2(run[1]) * tile, CARVED, tile * 0.08)
		TownConstructionPainter.stake(c, Vector2(run[0]) * tile, 1.2)
		TownConstructionPainter.stake(c, Vector2(run[1]) * tile, 1.2)

# --- Companies on the land (LandCompanies) -------------------------------------------------------------------------------

const STUMP: Color = Color(0.71, 0.56, 0.36)
const BARE: Color = Color(0.50, 0.40, 0.26, 0.55)
const CAMP: Vector2 = Vector2(1.4, 1.2)
const CAMP_REACH: float = 2.7

# Where a company works, or did: stumps on trodden ground until something grows or is built there, and its camp while it stays.
static func scar(c: CanvasItem, kept: Dictionary, city: City, lod: int) -> void:
	var tile: float = TownMapStyle.TILE
	var w: float = TownInk.INK_WIDTH[clampi(lod, 0, 2)]
	var stays: bool = int(kept["until"]) < 0
	var camp: Vector2 = Vector2(kept["at"]) + CAMP
	var bare: Array = (kept["stumps"] as Array).filter(func(at: Vector2i) -> bool: return KeptCatch.is_open(city, at))
	for at: Vector2i in bare:
		TownQuartersLayer.blot(c, (Vector2(at) + Vector2(0.5, 0.5)) * tile, tile * 1.25, BARE)
	if stays:
		TownQuartersLayer.blot(c, camp * tile, tile * 3.2, Color(BARE, 0.9))
	if lod >= 1:
		var stumps: Array[Array] = []
		for at: Vector2i in bare:
			var rng: RandomNumberGenerator = RandomNumberGenerator.new()
			rng.seed = hash([at, "stump"])
			for _stump: int in [1, 1, 2, 2, 3][rng.randi() % 5]:
				var spot: Vector2 = Vector2(at) + Vector2(rng.randf_range(0.05, 0.95), rng.randf_range(0.05, 0.95))
				if not stays or spot.distance_to(camp) > CAMP_REACH:
					stumps.append([spot * tile, tile * rng.randf_range(0.075, 0.13), rng.randf()])
		stumps.sort_custom(func(a: Array, b: Array) -> bool: return a[0].y < b[0].y)
		for one: Array in stumps:
			stump(c, one[0], one[1], one[2], w)
	if stays:
		camp_at(c, camp * tile, str(kept["what"]), tile, w, lod)

# A stump: its bark, the cut on top with a ring in it, and now and then the brushwood left beside it.
static func stump(c: CanvasItem, at: Vector2, r: float, lot: float, w: float) -> void:
	c.draw_line(at + Vector2(r * 0.4, r * 0.5), at + Vector2(r * 1.9, r * 0.5), TownBuildingPainter.SHADOW, r * 0.9)
	var bark: Color = TownMapStyle.COLOR_TIMBER_DARK.lerp(STUMP, 0.15)
	TownInk.shape(c, PackedVector2Array([at + Vector2(-r, -r * 0.2), at + Vector2(r, -r * 0.2), at + Vector2(r * 1.15, r * 0.6), at + Vector2(r * 0.4, r * 0.85), at + Vector2(-r * 0.5, r * 0.85), at + Vector2(-r * 1.15, r * 0.55)]), bark, w * 0.7)
	TownInk.shape(c, TownInk.ring(at + Vector2(0, -r * 0.2), Vector2(r, r * 0.68), 9), STUMP.darkened(0.25 * lot), w * 0.7)
	c.draw_circle(at + Vector2(0, -r * 0.2), r * 0.25, STUMP.darkened(0.35))
	if lot > 0.72:
		for index: int in 4:
			var from: Vector2 = at + Vector2(r * (1.6 + 0.35 * index), r * (0.9 - 0.3 * (index % 2)))
			c.draw_line(from, from + Vector2(r * (1.3 - 0.5 * index), -r * (0.7 + 0.2 * index)), [bark, MOSS.darkened(0.2)][index % 2], w)

# Its tents round a fire, what it has taken stacked before them, and a small board with its trade.
static func camp_at(c: CanvasItem, middle: Vector2, what: String, tile: float, w: float, lod: int) -> void:
	TownBuildingPainter.tent(c, middle + Vector2(-tile * 1.35, -tile * 0.75), tile * 0.95, 1)
	TownBuildingPainter.tent(c, middle + Vector2(-tile * 0.2, -tile * 1.15), tile * 0.95, 2)
	TownBuildingPainter.tent(c, middle + Vector2(tile * 1.0, -tile * 0.8), tile * 0.95, 0)
	TownBuildingPainter.fire_ring(c, middle + Vector2(-tile * 0.1, -tile * 0.2), tile * 0.2, true)
	var state: Dictionary = {"lod": lod}
	if what == "woods":
		TownBuildingPainter.log_pile(c, middle + Vector2(-tile * 1.45, tile * 0.45), 5, 3, tile * 0.13, w)
		TownBuildingPainter.log_pile(c, middle + Vector2(tile * 0.35, tile * 0.75), 4, 2, tile * 0.13, w)
	else:
		for index: int in 3:
			TownTradePainter.put(c, "fish", middle + Vector2(tile * (-1.1 + index * 0.95), tile * (0.95 + 0.12 * (index % 2))), tile / 8.0, state)
	var foot: Vector2 = middle + Vector2(tile * 1.75, tile * 0.35)
	c.draw_line(foot, foot + Vector2(tile * 0.35, 0), TownBuildingPainter.SHADOW, tile * 0.07)
	c.draw_line(foot, foot + Vector2(0, -tile * 0.5), POST, tile * 0.07)
	board(c, "tree" if what == "woods" else "fish", foot + Vector2(0, -tile * 0.55), tile * 0.25, w)

# On the world map: a stump, struck through, where the player's town had the last of a place's woods or fish.
static func draw_bare(c: CanvasItem, at: Vector2, radius: float, what: String) -> void:
	c.draw_circle(at, radius, Color(0.96, 0.91, 0.78))
	c.draw_arc(at, radius, 0.0, TAU, 24, UiKit.INK, radius * 0.16, true)
	mark(c, what, at, radius * 1.3, UiKit.INK)
	c.draw_line(at + Vector2(-radius * 0.7, radius * 0.7), at + Vector2(radius * 0.7, -radius * 0.7), Color(0.68, 0.18, 0.12), radius * 0.24)
