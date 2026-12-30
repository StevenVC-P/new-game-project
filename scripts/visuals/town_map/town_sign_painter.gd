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

# Carved posts and cloth round the trees or water that are kept, and in the south a stone for a holy place or a board for one
# kept for the children. One that was opened keeps a fallen post and its stone, with nothing tied to it.
static func place(c: CanvasItem, kept: Dictionary, signs: Array, lod: int) -> void:
	var tile: float = TownMapStyle.TILE
	var w: float = TownInk.INK_WIDTH[clampi(lod, 0, 2)]
	var lost: bool = int(kept["lost"]) >= 0
	var tiles: Array = kept["tiles"]
	if not lost:
		ring(c, tiles, tile, w)
	# Before the middle of its southern edge.
	var front: Vector2i = tiles[0]
	for spot: Vector2i in tiles:
		if spot.y > front.y or spot.y == front.y and absi(spot.x - (kept["at"] as Vector2i).x) < absi(front.x - (kept["at"] as Vector2i).x):
			front = spot
	var foot: Vector2 = (Vector2(front) + Vector2(0.5, 1.1)) * tile
	if lost:
		c.draw_line(foot + Vector2(-tile * 1.5, 0), foot + Vector2(-tile * 0.75, tile * 0.16), POST.darkened(0.25), tile * 0.16)
	if str(kept["why"]) == "holy":
		var tall: float = tile * (0.75 if lost else 1.5)
		TownInk.shape(c, PackedVector2Array([foot + Vector2(-tile * 0.4, 0), foot + Vector2(-tile * 0.32, -tall * 0.8), foot + Vector2(-tile * 0.05, -tall), foot + Vector2(tile * 0.3, -tall * 0.78), foot + Vector2(tile * 0.38, 0)]), STONE.darkened(0.15) if lost else STONE, w)
		if not lost and not signs.is_empty():
			mark(c, signs[0], foot + Vector2(0, -tall * 0.45), tile * 0.55, STONE.darkened(0.45))
	elif not lost:
		c.draw_line(foot, foot + Vector2(0, -tile), POST, tile * 0.1)
		board(c, "tree" if kept["kind"] == "grove" else "fish", foot + Vector2(0, -tile * 1.05), tile * 0.42, w)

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

static func ring(c: CanvasItem, tiles: Array, tile: float, w: float) -> void:
	var runs: Array = get_runs(tiles)
	var feet: Dictionary = {}
	for run: Array in runs:
		cloths(c, Vector2(run[0]) * tile, Vector2(run[1]) * tile, tile, w)
		feet[run[0]] = true
		feet[run[1]] = true
	var order: Array = feet.keys()
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or a.y == b.y and a.x < b.x)
	for foot: Vector2i in order:
		post(c, Vector2(foot) * tile, tile, w)

static func post(c: CanvasItem, foot: Vector2, tile: float, w: float) -> void:
	c.draw_line(foot + Vector2(tile * 0.05, tile * 0.03), foot + Vector2(tile * 0.5, tile * 0.03), TownBuildingPainter.SHADOW, tile * 0.12)
	TownInk.shape(c, TownInk.quad(Rect2(foot + Vector2(-tile * 0.08, -tile * 0.8), Vector2(tile * 0.16, tile * 0.83))), POST, w)
	c.draw_circle(foot + Vector2(0, -tile * 0.84), tile * 0.12, CARVED.darkened(0.12))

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
