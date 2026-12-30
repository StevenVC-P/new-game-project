class_name TownMonumentPainter
extends RefCounted

# What a town has set in stone (TownMonuments), standing on the town map: a cairn, a carved post, a stone, a pillar or a
# figure. New ones have flowers at the foot and their sign cut deep. Worn ones have moss and a faint sign. Those no one can
# read lean, grown over, with nothing on them. A broken foot is left of one that was thrown or taken down.

const STONE: Color = Color(0.70, 0.68, 0.63)
const MOSS: Color = Color(0.36, 0.46, 0.24)
const PETALS: Array[Color] = [Color(0.86, 0.36, 0.32), Color(0.95, 0.86, 0.55), Color(0.93, 0.91, 0.88)]
const LEAN: float = 0.13
# Standing stones as they were found or cut: rounded, square-shouldered, and rough. Each keeps its own.
const CUTS: Array = [
	[[-0.3, 0.0], [-0.28, -0.85], [-0.1, -1.08], [0.14, -1.04], [0.27, -0.8], [0.3, 0.0]],
	[[-0.3, 0.0], [-0.3, -0.9], [-0.18, -1.02], [0.18, -1.02], [0.3, -0.9], [0.3, 0.0]],
	[[-0.34, 0.0], [-0.27, -0.78], [-0.2, -1.12], [0.1, -0.98], [0.25, -0.86], [0.33, 0.0]],
]

static func draw(c: CanvasItem, one: Dictionary, wear: int, lod: int) -> void:
	var tile: float = TownMapStyle.TILE
	var w: float = TownInk.INK_WIDTH[clampi(lod, 0, 2)]
	var foot: Vector2 = (Vector2(one["at"]) + Vector2(0.5, 0.8)) * tile
	var s: float = tile * float({"cairn": 0.75, "post": 0.8, "stone": 0.85, "pillar": 1.0, "figure": 1.1}[one["form"]])
	# Trodden ground in front, where people stop to read it.
	if wear < TownMonuments.OLD:
		TownQuartersLayer.blot(c, foot + Vector2(0, tile * 0.05), tile * 0.8, Color(TownSignPainter.BARE, 0.35 if wear == TownMonuments.FRESH else 0.2))
	var tilt: float = LEAN * (1.0 if hash(one["id"]) % 2 == 0 else -1.0) if wear == TownMonuments.OLD else 0.0
	var tint: Color = STONE.lerp(MOSS, 0.12 * wear)
	var sign: String = str(TownMonuments.get_reading(one)["sign"]) if wear < TownMonuments.OLD else ""
	var cut: Color = tint.darkened(0.55 if wear == TownMonuments.FRESH else 0.25)
	shadow(c, foot, s)
	match str(one["form"]):
		"cairn":
			cairn(c, foot, s, tint, sign, cut, w)
		"post":
			face(c, foot, s, tilt, [[-0.12, 0.0], [-0.12, -1.05], [0.0, -1.22], [0.12, -1.05], [0.12, 0.0]], TownSignPainter.POST, 0.07, w)
			glyph(c, sign, foot + Vector2(0, -s * 0.78), s * 0.24, TownSignPainter.CARVED if wear == TownMonuments.FRESH else TownSignPainter.POST.lightened(0.25))
			for band: float in [0.36, 0.5]:
				c.draw_line(foot + Vector2(-s * 0.11, -s * band), foot + Vector2(s * 0.11, -s * band), TownSignPainter.RIBBONS[0].lerp(TownSignPainter.POST, 0.4 * wear), s * 0.05)
		"stone":
			face(c, foot, s, tilt, CUTS[posmod(hash([one["id"], one["at"]]), CUTS.size())], tint, 0.16, w)
			glyph(c, sign, foot + Vector2(0, -s * 0.64), s * 0.42, cut)
			lines(c, foot + Vector2(0, -s * 0.3), s * 0.36, cut, w, wear)
		"pillar":
			steps(c, foot, s, tint, w)
			face(c, foot + Vector2(0, -s * 0.18), s, tilt, [[-0.16, 0.0], [-0.13, -1.0], [0.13, -1.0], [0.16, 0.0]], tint, 0.1, w)
			face(c, foot + Vector2(s * tilt, -s * 1.16), s, tilt, [[-0.2, 0.0], [-0.2, -0.09], [0.0, -0.26], [0.2, -0.09], [0.2, 0.0]], tint.lightened(0.08), 0.1, w)
			glyph(c, sign, foot + Vector2(0, -s * 0.9), s * 0.24, cut)
			lines(c, foot + Vector2(0, -s * 0.5), s * 0.18, cut, w, wear)
		"figure":
			steps(c, foot, s, tint, w)
			face(c, foot + Vector2(0, -s * 0.18), s, 0.0, [[-0.24, 0.0], [-0.24, -0.38], [0.24, -0.38], [0.24, 0.0]], tint, 0.12, w)
			glyph(c, sign, foot + Vector2(0, -s * 0.36), s * 0.27, cut)
			figure(c, foot + Vector2(0, -s * 0.56), s, tint.lightened(0.06), w, tilt)
	if wear == TownMonuments.FRESH and lod >= 1:
		for index: int in 5:
			c.draw_circle(foot + Vector2(s * (-0.34 + 0.17 * index), s * (0.07 + 0.05 * (index % 2))), s * 0.045, PETALS[(index + int(one["id"])) % 3])
	elif wear > TownMonuments.FRESH:
		# Grass in tufts, thicker the longer no one has come.
		for index: int in 2 + 2 * (wear - 1):
			var at: Vector2 = foot + Vector2(s * [-0.33, 0.27, -0.08, 0.42][index], s * (0.05 + 0.02 * (index % 2)))
			for blade: int in 4:
				c.draw_line(at + Vector2(s * 0.025 * blade, 0), at + Vector2(s * (0.055 * blade - 0.06), -s * (0.1 + 0.05 * float((blade + index) * 2 % 3)) * (0.8 + 0.3 * wear)), MOSS.lightened(0.08 * (blade % 2)), w)

# Where one was thrown down or taken down.
static func broken(c: CanvasItem, at: Vector2i, lod: int) -> void:
	var tile: float = TownMapStyle.TILE
	var w: float = TownInk.INK_WIDTH[clampi(lod, 0, 2)]
	var foot: Vector2 = (Vector2(at) + Vector2(0.45, 0.8)) * tile
	c.draw_line(foot, foot + Vector2(tile * 0.6, 0), TownBuildingPainter.SHADOW, tile * 0.12)
	face(c, foot, tile, 0.0, [[-0.24, 0.0], [-0.22, -0.2], [-0.08, -0.12], [0.04, -0.26], [0.2, -0.14], [0.24, 0.0]], STONE.darkened(0.1), 0.12, w)
	face(c, foot + Vector2(tile * 0.38, tile * 0.12), tile, 0.0, [[-0.14, 0.0], [-0.1, -0.13], [0.12, -0.16], [0.18, 0.0]], STONE.darkened(0.16), 0.08, w)

static func shadow(c: CanvasItem, foot: Vector2, s: float) -> void:
	RegionMapLayer.draw_convex(c, PackedVector2Array([foot + Vector2(-s * 0.28, s * 0.05), foot + Vector2(s * 0.42, s * 0.06), foot + Vector2(s * 1.15, -s * 0.28), foot + Vector2(s * 0.95, -s * 0.42), foot + Vector2(s * 0.25, -s * 0.22)]), TownBuildingPainter.SHADOW)

static func at_height(foot: Vector2, s: float, point: Array, tilt: float) -> Vector2:
	return foot + Vector2(float(point[0]) - float(point[1]) * tilt, float(point[1])) * s

# A slab: its face to the viewer, its east side in shade, and light along its western edge.
static func face(c: CanvasItem, foot: Vector2, s: float, tilt: float, points: Array, color: Color, deep: float, w: float) -> void:
	var front: PackedVector2Array = PackedVector2Array()
	var behind: PackedVector2Array = PackedVector2Array()
	for point: Array in points:
		front.append(at_height(foot, s, point, tilt))
		behind.append(at_height(foot, s, point, tilt) + Vector2(deep, -deep * 0.45) * s)
	TownInk.shape(c, behind, color.darkened(0.34), w)
	RegionMapLayer.draw_convex(c, PackedVector2Array([front[-1], behind[-1], behind[-2], front[-2]]), color.darkened(0.34))
	TownInk.shape(c, front, color, w)
	c.draw_line(front[0] + Vector2(s * 0.035, -s * 0.02), front[1] + Vector2(s * 0.035, s * 0.02), color.lightened(0.22), w * 1.3)

static func steps(c: CanvasItem, foot: Vector2, s: float, color: Color, w: float) -> void:
	face(c, foot, s, 0.0, [[-0.42, 0.0], [-0.42, -0.1], [0.42, -0.1], [0.42, 0.0]], color.darkened(0.08), 0.12, w)
	face(c, foot + Vector2(0, -s * 0.09), s, 0.0, [[-0.32, 0.0], [-0.32, -0.1], [0.32, -0.1], [0.32, 0.0]], color, 0.1, w)

# Field stones heaped up, with a flat one set against them for the sign.
static func cairn(c: CanvasItem, foot: Vector2, s: float, color: Color, sign: String, cut: Color, w: float) -> void:
	for stone: Array in [[-0.3, -0.1, 0.2], [0.3, -0.1, 0.2], [0.0, -0.12, 0.22], [-0.16, -0.34, 0.18], [0.17, -0.34, 0.18], [0.0, -0.55, 0.16], [0.02, -0.74, 0.11]]:
		var at: Vector2 = foot + Vector2(stone[0], stone[1]) * s
		TownInk.shape(c, TownInk.ring(at, Vector2(float(stone[2]) * 1.12, float(stone[2]) * 0.82) * s, 8), color.darkened(0.1 + 0.12 * float(int(float(stone[2]) * 100.0) % 3)), w)
		c.draw_line(at + Vector2(-float(stone[2]) * 0.6, -float(stone[2]) * 0.4) * s, at + Vector2(0.0, -float(stone[2]) * 0.6) * s, color.lightened(0.2), w)
	if sign != "":
		face(c, foot + Vector2(0, s * 0.06), s, 0.0, [[-0.17, 0.0], [-0.16, -0.36], [0.15, -0.38], [0.17, 0.0]], color.lightened(0.05), 0.04, w)
		glyph(c, sign, foot + Vector2(0, -s * 0.13), s * 0.26, cut)

# Somebody in a long cloak, one arm raised.
static func figure(c: CanvasItem, foot: Vector2, s: float, color: Color, w: float, tilt: float) -> void:
	face(c, foot, s, tilt, [[-0.17, 0.0], [-0.11, -0.42], [-0.08, -0.5], [0.08, -0.5], [0.12, -0.4], [0.18, 0.0]], color, 0.06, w)
	TownInk.shape(c, PackedVector2Array([at_height(foot, s, [0.06, -0.46], tilt), at_height(foot, s, [0.24, -0.66], tilt), at_height(foot, s, [0.29, -0.61], tilt), at_height(foot, s, [0.11, -0.36], tilt)]), color.darkened(0.12), w)
	TownInk.shape(c, TownInk.ring(at_height(foot, s, [0.0, -0.58], tilt), Vector2(0.09, 0.1) * s, 9), color, w)
	c.draw_line(at_height(foot, s, [-0.03, -0.42], tilt), at_height(foot, s, [-0.06, -0.05], tilt), color.darkened(0.25), w)
	c.draw_line(at_height(foot, s, [0.05, -0.36], tilt), at_height(foot, s, [0.07, -0.05], tilt), color.darkened(0.25), w)

static func lines(c: CanvasItem, middle: Vector2, wide: float, color: Color, w: float, wear: int) -> void:
	for row: int in 3 if wear == TownMonuments.FRESH else (2 if wear == TownMonuments.FAINT else 0):
		var half: float = wide * (0.5 - 0.09 * float(row * 2 % 3))
		c.draw_line(middle + Vector2(-half, row * wide * 0.24), middle + Vector2(half, row * wide * 0.24), color, w)

# The sign for what it says, inside a square `s` across.
static func glyph(c: CanvasItem, what: String, m: Vector2, s: float, color: Color) -> void:
	var fill: Callable = func(points: Array) -> void: TownSignPainter.fill(c, m, s, points, color)
	var stroke: Callable = func(points: Array, wide: float = 0.12) -> void: TownSignPainter.stroke(c, m, s, points, color, wide)
	match what:
		"":
			return
		"names":
			for row: int in 4:
				stroke.call([[-0.4, -0.38 + 0.25 * row], [0.4 - 0.2 * (row % 2), -0.38 + 0.25 * row]], 0.1)
		"sun":
			c.draw_circle(m, s * 0.2, color)
			for ray: int in 8:
				var way: Vector2 = Vector2.from_angle(TAU * ray / 8.0)
				c.draw_line(m + way * s * 0.3, m + way * s * 0.48, color, s * 0.09)
		"sword":
			fill.call([[-0.07, -0.34], [0.0, -0.5], [0.07, -0.34], [0.07, 0.2], [-0.07, 0.2]])
			stroke.call([[-0.24, 0.2], [0.24, 0.2]])
			stroke.call([[0.0, 0.2], [0.0, 0.48]])
		"shield":
			fill.call([[-0.36, -0.42], [0.36, -0.42], [0.34, 0.02], [0.0, 0.48], [-0.34, 0.02]])
		"branch":
			stroke.call([[-0.4, 0.38], [0.0, 0.02], [0.4, -0.4]], 0.08)
			# Each leaf from the stem outward: west ones up, east ones level.
			for leaf: Array in [[-0.2, 0.2, -1.0], [-0.2, 0.2, 1.0], [0.05, -0.04, -1.0], [0.05, -0.04, 1.0], [0.28, -0.28, -1.0]]:
				var from: Array = [leaf[0], leaf[1]]
				if float(leaf[2]) < 0.0:
					fill.call([from, [from[0] - 0.16, from[1] - 0.16], [from[0] - 0.08, from[1] - 0.4], [from[0] + 0.06, from[1] - 0.2]])
				else:
					fill.call([from, [from[0] + 0.18, from[1] - 0.06], [from[0] + 0.4, from[1] + 0.1], [from[0] + 0.18, from[1] + 0.16]])
		"scales":
			stroke.call([[0.0, -0.46], [0.0, 0.46]], 0.09)
			stroke.call([[-0.4, -0.3], [0.4, -0.3]], 0.09)
			fill.call([[-0.5, 0.02], [-0.22, 0.02], [-0.36, 0.2]])
			fill.call([[0.22, 0.02], [0.5, 0.02], [0.36, 0.2]])
		"crown":
			fill.call([[-0.42, 0.32], [-0.46, -0.26], [-0.2, 0.0], [0.0, -0.38], [0.2, 0.0], [0.46, -0.26], [0.42, 0.32]])
		"hands":
			for side: float in [-1.0, 1.0]:
				stroke.call([[0.46 * side, 0.36], [0.1 * side, 0.06], [0.0, -0.1]], 0.16)
			c.draw_circle(m + Vector2(0, -0.2) * s, s * 0.16, color)
		"wheel":
			c.draw_arc(m, s * 0.4, 0.0, TAU, 14, color, s * 0.1)
			for spoke: int in 3:
				var way: Vector2 = Vector2.from_angle(PI * spoke / 3.0) * s * 0.4
				c.draw_line(m - way, m + way, color, s * 0.07)
		"coin":
			c.draw_arc(m, s * 0.38, 0.0, TAU, 14, color, s * 0.1)
			c.draw_circle(m, s * 0.14, color)
		_:
			TownSignPainter.mark(c, what, m, s, color)
