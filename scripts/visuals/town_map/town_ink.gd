class_name TownInk
extends RefCounted

# What the town's buildings are drawn with (TownBuildingPainter): ink lines and hand-laid colour, as on the world's atlas.
# A building stands up from its ground (raise): walls to a height, a roof whose near side shows more than its far one, and
# the strokes of what it is roofed with. Light comes from the northwest. Lines of one colour go in one call, since a town is
# a few hundred roofs.

const INK: Color = Color(0.17, 0.12, 0.09, 0.9)
const INK_WIDTH: Array[float] = [0.5, 0.42, 0.34]

const THATCH: String = "thatch"
const SHINGLE: String = "shingle"
const TILE: String = "tile"
const SLATE: String = "slate"
# Palm leaf, grass on birch bark, and the flat roof of dry country (BuildingLook).
const PALM: String = "palm"
const TURF: String = "turf"
const FLAT: String = "flat"

# What a roof of this colour is laid with: profiles name their roofs by colour (BuildingVisuals).
static func get_roofing(roof: Color) -> String:
	var nearest: String = THATCH
	var least: float = INF
	for pair: Array in [[THATCH, BuildingVisuals.ROOF_THATCH], [SHINGLE, BuildingVisuals.ROOF_TIMBER], [TILE, BuildingVisuals.ROOF_TILE], [SLATE, BuildingVisuals.ROOF_SLATE]]:
		var other: Color = pair[1]
		var far: float = absf(roof.r - other.r) + absf(roof.g - other.g) + absf(roof.b - other.b)
		if far < least:
			least = far
			nearest = pair[0]
	return nearest

static func luck(index: int, salt: int, seed_value: int) -> float:
	return LandscapePainter.hash01(index, salt, seed_value)

static func get_seed(state: Dictionary) -> int:
	return int(float(state.get("variant", 0.5)) * 9973.0)

static func get_width(state: Dictionary) -> float:
	return INK_WIDTH[clampi(int(state.get("lod", 0)), 0, 2)]

# --- Lines and shapes ---------------------------------------------------------------------------------------------

static func strokes(c: CanvasItem, points: PackedVector2Array, color: Color, width: float) -> void:
	if points.size() >= 2:
		c.draw_multiline(points, color, width)

static func outline(c: CanvasItem, points: PackedVector2Array, width: float, color: Color = INK) -> void:
	var closed: PackedVector2Array = points.duplicate()
	closed.append(points[0])
	c.draw_polyline(closed, color, width)

static func shape(c: CanvasItem, points: PackedVector2Array, color: Color, width: float) -> void:
	RegionMapLayer.draw_convex(c, points, color)
	outline(c, points, width)

static func quad(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])

static func ring(center: Vector2, radius: Vector2, sides: int = 14) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for index: int in sides:
		var angle: float = TAU * index / sides
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	return points

# A round thing with its shadow: tubs, pits, stumps.
static func disc(c: CanvasItem, center: Vector2, radius: Vector2, color: Color, width: float, shadow: float = 0.0) -> void:
	if shadow > 0.0:
		RegionMapLayer.draw_blob(c, center + Vector2(shadow, shadow * 0.8), radius, RegionMapStyle.COLOR_SHADOW, 12)
	shape(c, ring(center, radius), color, width)

# A box standing on the ground: its top, and the side toward the viewer.
static func crate(c: CanvasItem, r: Rect2, height: float, color: Color, width: float) -> void:
	c.draw_rect(Rect2(r.position + Vector2(height * 0.7, height * 0.2), r.size), RegionMapStyle.COLOR_SHADOW)
	shape(c, quad(Rect2(r.position - Vector2(0.0, height), r.size)), color.lightened(0.12), width)
	shape(c, quad(Rect2(Vector2(r.position.x, r.end.y - height), Vector2(r.size.x, height))), color.darkened(0.14), width)

# --- Ground -------------------------------------------------------------------------------------------------------

# Trodden ground that fades into the grass, its edge never straight.
static func ground(c: CanvasItem, r: Rect2, color: Color, state: Dictionary, reach: float = 1.0) -> void:
	var seed_value: int = get_seed(state)
	var center: Vector2 = r.get_center()
	var sides: int = 20
	var points: PackedVector2Array = PackedVector2Array([center])
	var colors: PackedColorArray = PackedColorArray([color])
	var clear: Color = Color(color, 0.0)
	for index: int in sides:
		var angle: float = TAU * index / sides
		# Between a round and a square, so it keeps to its plot.
		var toward: Vector2 = Vector2(cos(angle), sin(angle))
		var square: float = 1.0 / maxf(absf(toward.x), absf(toward.y))
		var out: Vector2 = toward * lerpf(1.0, square, 0.62) * r.size * 0.5 * reach
		points.append(center + out * (0.72 + 0.12 * luck(index, 11, seed_value)))
		colors.append(color)
		points.append(center + out * (0.98 + 0.08 * luck(index, 12, seed_value)))
		colors.append(clear)
	var corners: PackedInt32Array = PackedInt32Array()
	for index: int in sides:
		var inner: int = 1 + index * 2
		var next: int = 1 + ((index + 1) % sides) * 2
		corners.append_array([0, inner, next, inner, inner + 1, next + 1, inner, next + 1, next])
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), corners, points, colors)
	if int(state.get("lod", 0)) < 1:
		return
	# Ruts and pebbles.
	var marks: PackedVector2Array = PackedVector2Array()
	for index: int in int(r.get_area() / 40.0):
		var at: Vector2 = r.position + r.size * Vector2(0.14 + 0.72 * luck(index, 13, seed_value), 0.2 + 0.7 * luck(index, 14, seed_value))
		marks.append(at)
		marks.append(at + Vector2(0.5 + luck(index, 15, seed_value), 0.15))
	strokes(c, marks, Color(TownMapStyle.COLOR_EARTH_DARK, 0.35), 0.28)

# --- Roofs and walls ----------------------------------------------------------------------------------------------

# One side of a roof, from its ridge (a to b) down to its eave (d to e), with the strokes of its roofing.
static func slope(c: CanvasItem, a: Vector2, b: Vector2, e: Vector2, d: Vector2, color: Color, roofing: String, state: Dictionary, salt: int) -> void:
	RegionMapLayer.draw_convex(c, PackedVector2Array([a, b, e, d]), color)
	var lod: int = clampi(int(state.get("lod", 0)), 0, 2)
	var seed_value: int = get_seed(state) + salt * 31
	var long: float = (a.distance_to(b) + d.distance_to(e)) * 0.5
	var tall: float = (a.distance_to(d) + b.distance_to(e)) * 0.5
	if tall < 0.6:
		return
	var dark: PackedVector2Array = PackedVector2Array()
	var light: PackedVector2Array = PackedVector2Array()
	if roofing == PALM:
		# Fronds laid in courses, each hanging over the one below.
		var courses: int = maxi(2, roundi(tall / [2.2, 1.6, 1.3][lod]))
		for row: int in courses:
			for index: int in maxi(4, int(long / [1.6, 0.9, 0.62][lod])):
				var u: float = clampf((index + luck(index + row * 60, 1, seed_value)) / maxf(4.0, int(long / [1.6, 0.9, 0.62][lod])), 0.0, 1.0)
				var v: float = float(row) / courses
				(light if (index + row) % 3 == 0 else dark).append_array([a.lerp(b, u).lerp(d.lerp(e, u), v), a.lerp(b, clampf(u + 0.015, 0.0, 1.0)).lerp(d.lerp(e, clampf(u + 0.015, 0.0, 1.0)), minf(1.04, v + (0.8 + 0.5 * luck(index + row * 60, 2, seed_value)) / courses))])
		strokes(c, dark, Color(color.darkened(0.45), 0.7), 0.3)
		strokes(c, light, Color(color.lightened(0.3), 0.75), 0.3)
		return
	if roofing == TURF:
		# Grass standing on it, and hanging a little over the eave.
		for index: int in clampi(int(long * tall * [0.25, 0.6, 1.0][lod]), 6, 120):
			var root: Vector2 = a.lerp(b, luck(index, 1, seed_value)).lerp(d.lerp(e, luck(index, 1, seed_value)), 0.06 + 0.94 * luck(index, 2, seed_value))
			(light if index % 3 == 0 else dark).append_array([root, root + Vector2((luck(index, 3, seed_value) - 0.4) * 0.5, -0.5 - 0.45 * luck(index, 4, seed_value))])
		strokes(c, dark, Color(color.darkened(0.35), 0.75), 0.28)
		strokes(c, light, Color(color.lightened(0.3), 0.8), 0.28)
		return
	if roofing == THATCH:
		# Straw, combed from the ridge to the eave and ragged where it ends.
		for index: int in clampi(int(long * tall * [0.2, 0.55, 0.9][lod]), 6, 110):
			var u: float = luck(index, 1, seed_value)
			var v: float = luck(index, 2, seed_value) * 0.86
			var straw: PackedVector2Array = light if index % 3 == 0 else dark
			straw.append(a.lerp(b, u).lerp(d.lerp(e, u), v))
			u = clampf(u + (luck(index, 3, seed_value) - 0.5) * 0.04, 0.0, 1.0)
			straw.append(a.lerp(b, u).lerp(d.lerp(e, u), v + 0.14 + 0.16 * luck(index, 4, seed_value)))
		strokes(c, dark, Color(color.darkened(0.38), 0.6), 0.26)
		strokes(c, light, Color(color.lightened(0.35), 0.7), 0.26)
		return
	var course: float = {SHINGLE: 1.05, TILE: 0.85, SLATE: 0.95}.get(roofing, 1.0) * [1.7, 1.15, 1.0][lod]
	var rows: int = maxi(2, roundi(tall / course))
	for row: int in range(1, rows):
		dark.append(a.lerp(d, float(row) / rows))
		dark.append(b.lerp(e, float(row) / rows))
	strokes(c, dark, Color(color.darkened(0.42), 0.55), 0.26)
	if lod < 1:
		return
	var wide: float = {SHINGLE: 1.5, TILE: 0.95, SLATE: 1.25}.get(roofing, 1.2)
	var across: int = maxi(3, roundi(long / wide))
	var joints: PackedVector2Array = PackedVector2Array()
	var worn: PackedVector2Array = PackedVector2Array()
	for row: int in rows:
		# The course's upper edge, lower edge and middle, each from end to end.
		var from: Vector2 = a.lerp(d, float(row) / rows)
		var to: Vector2 = b.lerp(e, float(row) / rows)
		var under: Vector2 = a.lerp(d, float(row + 1) / rows)
		var under_to: Vector2 = b.lerp(e, float(row + 1) / rows)
		for index: int in across:
			var u: float = (float(index) + 0.5 * float(row % 2) + 0.25 * luck(index + row * 40, 5, seed_value)) / across
			if u <= 0.02 or u >= 0.98:
				continue
			if lod >= 2:
				joints.append(from.lerp(to, u))
				joints.append(under.lerp(under_to, u))
			# Now and then one is paler, or newer.
			var odd: float = luck(index + row * 40, 6, seed_value)
			if odd > 0.8:
				var piece: PackedVector2Array = light if odd > 0.9 else worn
				var end: float = minf(1.0, u + 0.9 / across)
				piece.append((from.lerp(to, u) + under.lerp(under_to, u)) * 0.5)
				piece.append((from.lerp(to, end) + under.lerp(under_to, end)) * 0.5)
	strokes(c, light, Color(color.lightened(0.28), 0.6), tall / rows * 0.8)
	strokes(c, worn, Color(color.darkened(0.25), 0.5), tall / rows * 0.8)
	if lod >= 2:
		strokes(c, joints, Color(color.darkened(0.42), 0.45), 0.2)

# A wall toward the viewer, put up as its building is (BuildingLook): a frame filled in, whole logs, canes, rubble, cut stone, brick or
# smooth earth.
static func face(c: CanvasItem, r: Rect2, color: Color, build: String, state: Dictionary) -> void:
	RegionMapLayer.draw_convex(c, quad(r), color.darkened(0.06))
	var lod: int = int(state.get("lod", 0))
	if lod < 1 or r.size.y < 0.8:
		# From far off only what carries: the lines of the logs.
		if build == BuildingLook.LOGS and r.size.y >= 2.0:
			strokes(c, PackedVector2Array([Vector2(r.position.x, r.get_center().y), Vector2(r.end.x, r.get_center().y)]), Color(color.darkened(0.5), 0.6), 0.5)
		return
	var seed_value: int = get_seed(state)
	var lines: PackedVector2Array = PackedVector2Array()
	match build:
		BuildingLook.FRAME:
			var bays: int = maxi(2, roundi(r.size.x / 3.0))
			for post: int in bays + 1:
				var x: float = r.position.x + r.size.x * post / bays
				lines.append_array([Vector2(x, r.position.y), Vector2(x, r.end.y)])
			if r.size.y > 2.6:
				lines.append_array([Vector2(r.position.x, r.get_center().y), Vector2(r.end.x, r.get_center().y)])
			if r.size.y > 3.6:
				# Braces at the corners.
				var bay: float = r.size.x / bays
				lines.append_array([Vector2(r.position.x, r.get_center().y), Vector2(r.position.x + bay, r.position.y), Vector2(r.end.x, r.get_center().y), Vector2(r.end.x - bay, r.position.y)])
			strokes(c, lines, Color(BuildingLook.get_timbers(state), 0.85), 0.4)
		BuildingLook.LOGS:
			var logs: int = maxi(3, roundi(r.size.y / 1.05))
			var thick: float = r.size.y / logs
			var lights: PackedVector2Array = PackedVector2Array()
			for row: int in logs:
				var y: float = r.position.y + thick * row
				var out: float = 0.5 if row % 2 == 0 else 0.15
				lines.append_array([Vector2(r.position.x - out, y + thick), Vector2(r.end.x + out, y + thick)])
				lights.append_array([Vector2(r.position.x, y + thick * 0.32), Vector2(r.end.x, y + thick * 0.32)])
				# The notched ends stand out past the corners.
				for x: float in [r.position.x - out, r.end.x + out]:
					shape(c, ring(Vector2(x, y + thick * 0.5), Vector2.ONE * thick * 0.44, 7), color.lightened(0.16), 0.2)
			strokes(c, lights, Color(color.lightened(0.24), 0.8), thick * 0.3)
			strokes(c, lines, Color(color.darkened(0.55), 0.85), 0.3)
		BuildingLook.CANES:
			for cane: int in maxi(4, int(r.size.x / (0.95 if lod == 1 else 0.62))):
				var x: float = r.position.x + (cane + 0.5) * (0.95 if lod == 1 else 0.62)
				lines.append_array([Vector2(x, r.position.y), Vector2(x, r.end.y)])
			strokes(c, lines, Color(color.darkened(0.42), 0.6), 0.22)
			strokes(c, PackedVector2Array([Vector2(r.position.x, r.position.y + r.size.y * 0.36), Vector2(r.end.x, r.position.y + r.size.y * 0.36), Vector2(r.position.x, r.position.y + r.size.y * 0.76), Vector2(r.end.x, r.position.y + r.size.y * 0.76)]), Color(color.darkened(0.55), 0.9), 0.36)
		BuildingLook.EARTH:
			# Beaten smooth by hand: damp at the foot, patched where it has been mended.
			c.draw_rect(Rect2(Vector2(r.position.x, r.end.y - minf(0.9, r.size.y * 0.25)), Vector2(r.size.x, minf(0.9, r.size.y * 0.25))), Color(color.darkened(0.35), 0.4))
			for patch: int in int(r.size.x / 5.0):
				var at: Vector2 = r.position + r.size * Vector2(0.1 + 0.8 * luck(patch, 41, seed_value), 0.3 + 0.4 * luck(patch, 42, seed_value))
				RegionMapLayer.draw_blob(c, at, Vector2(1.1, 0.55), Color(color.lightened(0.14) if patch % 2 == 0 else color.darkened(0.12), 0.7), 8)
			for crack: int in int(r.size.x / 4.0):
				var at: Vector2 = r.position + r.size * Vector2(luck(crack, 43, seed_value), 0.25 + 0.3 * luck(crack, 44, seed_value))
				lines.append_array([at, at + Vector2(0.25, 0.7), at + Vector2(0.25, 0.7), at + Vector2(0.05, 1.2)])
			strokes(c, lines, Color(color.darkened(0.45), 0.4), 0.18)
		BuildingLook.RUBBLE:
			# No two stones of one size or quite one colour.
			var rows: int = maxi(2, roundi(r.size.y / 1.15))
			var deep: float = r.size.y / rows
			var pale: PackedVector2Array = PackedVector2Array()
			var dark: PackedVector2Array = PackedVector2Array()
			for row: int in rows:
				var x: float = r.position.x - deep * 0.6 * luck(row, 45, seed_value)
				var index: int = 0
				while x < r.end.x:
					var wide: float = deep * (1.05 + 1.0 * luck(row * 50 + index, 46, seed_value))
					var tone: float = luck(row * 50 + index, 47, seed_value)
					var from: Vector2 = Vector2(maxf(x, r.position.x) + 0.12, r.position.y + deep * (row + 0.5))
					var to: Vector2 = Vector2(minf(x + wide, r.end.x) - 0.12, from.y)
					if to.x > from.x and (tone < 0.3 or tone > 0.64):
						(dark if tone < 0.3 else pale).append_array([from, to])
					x += wide
					if x < r.end.x:
						lines.append_array([Vector2(x, r.position.y + deep * row), Vector2(x + 0.12 * (tone - 0.5), r.position.y + deep * (row + 1))])
					index += 1
				if row > 0:
					var mid: float = r.position.x + r.size.x * (0.3 + 0.4 * luck(row, 48, seed_value))
					var sag: float = (luck(row, 49, seed_value) - 0.5) * 0.35
					lines.append_array([Vector2(r.position.x, r.position.y + deep * row), Vector2(mid, r.position.y + deep * row + sag), Vector2(mid, r.position.y + deep * row + sag), Vector2(r.end.x, r.position.y + deep * row)])
			strokes(c, pale, Color(color.lightened(0.24), 0.75), deep * 0.8)
			strokes(c, dark, Color(color.darkened(0.22), 0.75), deep * 0.8)
			strokes(c, lines, Color(color.darkened(0.55), 0.65), 0.24)
		_:
			var course: float = 0.55 if build == BuildingLook.BRICK else 1.0
			var rows: int = maxi(2, roundi(r.size.y / course))
			for row: int in range(1, rows):
				lines.append_array([Vector2(r.position.x, r.position.y + r.size.y * row / rows), Vector2(r.end.x, r.position.y + r.size.y * row / rows)])
			if lod >= 2:
				var across: int = maxi(3, roundi(r.size.x / (course * 1.9)))
				for row: int in rows:
					for index: int in across:
						var x: float = r.position.x + r.size.x * (index + 0.5 * float(row % 2) + 0.2) / across
						if x < r.end.x:
							lines.append_array([Vector2(x, r.position.y + r.size.y * row / rows), Vector2(x, r.position.y + r.size.y * (row + 1) / rows)])
			strokes(c, lines, Color(color.darkened(0.45), 0.4), 0.2)
			if build == BuildingLook.ASHLAR:
				# Long and short stones up the corners.
				var quoins: PackedVector2Array = PackedVector2Array()
				for row: int in rows:
					var long: float = 1.3 if row % 2 == 0 else 0.8
					var y: float = r.position.y + r.size.y * (row + 0.5) / rows
					quoins.append_array([Vector2(r.position.x, y), Vector2(r.position.x + long, y), Vector2(r.end.x - long, y), Vector2(r.end.x, y)])
				strokes(c, quoins, Color(color.lightened(0.3), 0.9), r.size.y / rows * 0.78)
	# The eave's shade.
	c.draw_rect(Rect2(r.position, Vector2(r.size.x, minf(0.8, r.size.y * 0.25))), Color(INK, 0.28))

# A flat roof behind its parapet, the ends of its beams showing in the wall below.
static func terrace(c: CanvasItem, plan: Rect2, height: float, roof: Color, wall: Color, state: Dictionary, is_open: bool) -> void:
	var width: float = get_width(state)
	var lip: float = 0.0 if is_open else 1.0
	var deck: Rect2 = Rect2(plan.position - Vector2(0.0, height + lip), plan.size)
	if not is_open:
		var brow: Rect2 = Rect2(Vector2(plan.position.x, deck.end.y), Vector2(plan.size.x, lip))
		RegionMapLayer.draw_convex(c, quad(brow), wall.darkened(0.02))
	shape(c, quad(deck), wall.lightened(0.14) if not is_open else roof.darkened(0.12), width)
	if not is_open:
		var bed: Rect2 = deck.grow(-0.75)
		RegionMapLayer.draw_convex(c, quad(bed), roof)
		# The far and the west parapet throw their shade on it.
		c.draw_rect(Rect2(bed.position, Vector2(bed.size.x, 0.7)), Color(INK, 0.3))
		c.draw_rect(Rect2(bed.position, Vector2(0.5, bed.size.y)), Color(INK, 0.2))
		outline(c, quad(bed), width * 0.6, Color(INK, 0.6))
		outline(c, quad(Rect2(Vector2(plan.position.x, deck.end.y), Vector2(plan.size.x, height + lip))), width)
	var marks: PackedVector2Array = PackedVector2Array()
	if int(state.get("lod", 0)) >= 1:
		for beam: int in maxi(2, int(plan.size.x / 2.6)):
			var x: float = plan.position.x + plan.size.x * (beam + 0.5) / maxi(2, int(plan.size.x / 2.6))
			marks.append_array([Vector2(x - 0.28, deck.end.y + lip + 0.35), Vector2(x + 0.28, deck.end.y + lip + 0.35)])
		strokes(c, marks, BuildingLook.get_timbers(state), 0.55)
		if is_open:
			# Brush laid over poles.
			var poles: PackedVector2Array = PackedVector2Array()
			for pole: int in maxi(4, int(deck.size.x / 1.2)):
				var x: float = deck.position.x + deck.size.x * (pole + 0.5) / maxi(4, int(deck.size.x / 1.2))
				poles.append_array([Vector2(x, deck.position.y + 0.2), Vector2(x + 0.2, deck.end.y - 0.2)])
			strokes(c, poles, Color(roof.darkened(0.45), 0.6), 0.3)

# A building on a ground plan. options: "height" of its walls, "rise" of its roof, "front" true when a gable faces the
# viewer, "door" and "windows" (shares along its front), "open" for a shed without a front wall, "over" for its eaves, "lift" for the
# posts it stands on.
static func raise(c: CanvasItem, plan: Rect2, roof: Color, wall: Color, state: Dictionary, options: Dictionary = {}) -> void:
	var height: float = float(options.get("height", 3.4))
	var rise: float = float(options.get("rise", 2.2))
	var over: float = float(options.get("over", 0.7))
	var roofing: String = str(options.get("roofing", state.get("roofing", THATCH)))
	var build: String = str(state.get("build", BuildingLook.get_build(str(state.get("material", "timber")), str(state.get("wood", "")))))
	var lift: float = float(options.get("lift", 0.0))
	height += lift
	var width: float = get_width(state)
	var top: float = plan.position.y - height
	var eave: float = plan.end.y - height
	var left: float = plan.position.x
	var right: float = plan.end.x
	RegionMapLayer.draw_convex(c, PackedVector2Array([
		Vector2(left + height * 0.3, plan.position.y), Vector2(right, plan.position.y - height * 0.2), Vector2(right + height * 0.95, plan.position.y + height * 0.45),
		Vector2(right + height * 0.95, plan.end.y + height * 0.4), Vector2(left + height * 0.6, plan.end.y + height * 0.4)]), RegionMapStyle.COLOR_SHADOW)
	var front: Rect2 = Rect2(Vector2(left, eave), Vector2(plan.size.x, height))
	if bool(options.get("open", false)):
		RegionMapLayer.draw_convex(c, quad(front), wall.darkened(0.62))
		var posts: PackedVector2Array = PackedVector2Array()
		for post: int in 4:
			posts.append_array([Vector2(lerpf(left + 0.3, right - 0.3, post / 3.0), eave), Vector2(lerpf(left + 0.3, right - 0.3, post / 3.0), plan.end.y)])
		strokes(c, posts, TownMapStyle.COLOR_TIMBER, 0.7)
	else:
		face(c, Rect2(front.position, Vector2(front.size.x, height - lift)), wall, build, state)
		if lift > 0.0:
			RegionMapLayer.draw_convex(c, quad(Rect2(Vector2(left, plan.end.y - lift), Vector2(plan.size.x, lift))), Color(0.13, 0.10, 0.07, 0.72))
			var stilts: PackedVector2Array = PackedVector2Array()
			for post: int in 5:
				var x: float = lerpf(left + 0.3, right - 0.3, post / 4.0)
				stilts.append_array([Vector2(x, plan.end.y - lift), Vector2(x, plan.end.y + 0.2)])
			strokes(c, stilts, BuildingLook.get_wood(state), 0.6)
	if roofing == FLAT:
		terrace(c, plan, height, roof, wall, state, bool(options.get("open", false)))
	elif bool(options.get("front", false)):
		var middle: float = plan.get_center().x
		var back_ridge: Vector2 = Vector2(middle, top - rise)
		var near_ridge: Vector2 = Vector2(middle, eave - rise + over * 0.4)
		RegionMapLayer.draw_convex(c, PackedVector2Array([Vector2(left, eave), Vector2(middle, eave - rise), Vector2(right, eave)]), wall.darkened(0.02))
		if int(state.get("lod", 0)) >= 1 and build in [BuildingLook.FRAME, BuildingLook.LOGS, BuildingLook.CANES]:
			strokes(c, PackedVector2Array([Vector2(left, eave), Vector2(right, eave), Vector2(middle, eave), Vector2(middle, eave - rise)]), Color(BuildingLook.get_timbers(state), 0.8), 0.36)
		outline(c, quad(front), width)
		var drop: float = over * rise / (plan.size.x * 0.5)
		var west: PackedVector2Array = PackedVector2Array([back_ridge, near_ridge, Vector2(left - over, eave + drop), Vector2(left - over, top + drop)])
		var east: PackedVector2Array = PackedVector2Array([back_ridge, near_ridge, Vector2(right + over, eave + drop), Vector2(right + over, top + drop)])
		slope(c, west[0], west[1], west[2], west[3], roof.lightened(0.1), roofing, state, 1)
		slope(c, east[0], east[1], east[2], east[3], roof.darkened(0.2), roofing, state, 2)
		outline(c, west, width)
		outline(c, east, width)
	else:
		outline(c, quad(front), width)
		var ridge: float = (top + eave) * 0.5 - rise
		var far: PackedVector2Array = PackedVector2Array([Vector2(left - over, ridge), Vector2(right + over, ridge), Vector2(right + over, minf(ridge, top - over * 0.3)), Vector2(left - over, minf(ridge, top - over * 0.3))])
		if far[2].y < ridge - 0.1:
			RegionMapLayer.draw_convex(c, far, roof.lightened(0.16))
			outline(c, far, width)
		var near: PackedVector2Array = PackedVector2Array([Vector2(left - over, ridge), Vector2(right + over, ridge), Vector2(right + over, eave + over * 0.6), Vector2(left - over, eave + over * 0.6)])
		slope(c, near[0], near[1], near[2], near[3], roof, roofing, state, 3)
		# The light falls from the west along it.
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), PackedInt32Array([0, 1, 2, 0, 2, 3]), near, PackedColorArray([Color(1.0, 0.95, 0.8, 0.16), Color(0.0, 0.0, 0.0, 0.1), Color(0.0, 0.0, 0.0, 0.2), Color(0.0, 0.0, 0.0, 0.04)]))
		outline(c, near, width)
		var cap: Color = roof.darkened(0.3) if roofing != THATCH else roof.lightened(0.18)
		c.draw_line(near[0], near[1], cap, 0.75)
		c.draw_line(near[0] - Vector2(0.0, 0.4), near[1] - Vector2(0.0, 0.4), INK, width * 0.8)
	if bool(options.get("open", false)):
		return
	var lod: int = int(state.get("lod", 0))
	if options.has("door") and float(options["door"]) >= 0.0:
		var wide: float = float(options.get("door_width", 1.7))
		var tall: float = minf((height - lift) * 0.82, wide * 1.9)
		var door: Rect2 = Rect2(Vector2(left + plan.size.x * float(options["door"]) - wide * 0.5, plan.end.y - lift - tall), Vector2(wide, tall))
		RegionMapLayer.draw_convex(c, quad(door), options.get("door_color", TownMapStyle.COLOR_DOOR))
		if lod >= 1:
			outline(c, quad(door), width * 0.8)
		if lift > 0.0:
			# The ladder up to it.
			var foot: Vector2 = Vector2(door.get_center().x, plan.end.y + lift * 0.7)
			strokes(c, PackedVector2Array([foot + Vector2(-0.7, 0), Vector2(foot.x - 0.5, door.end.y), foot + Vector2(0.7, 0), Vector2(foot.x + 0.5, door.end.y), foot + Vector2(-0.65, -lift * 0.5), foot + Vector2(0.65, -lift * 0.5), foot + Vector2(-0.6, -lift), foot + Vector2(0.6, -lift)]), BuildingLook.get_wood(state).lightened(0.15), 0.38)
	if lod >= 1:
		for share: float in options.get("windows", []):
			var size: Vector2 = Vector2(1.3, minf(1.3, height * 0.4)) * (0.72 if build == BuildingLook.EARTH else 1.0)
			var pane: Rect2 = Rect2(Vector2(left + plan.size.x * share - size.x * 0.5, eave + height * 0.24), size)
			RegionMapLayer.draw_convex(c, quad(pane), options.get("light", TownMapStyle.COLOR_WINDOW))
			outline(c, quad(pane), width * 0.7)

# A chimney standing on a roof; `s` across.
static func chimney(c: CanvasItem, foot: Vector2, s: float, tall: float, brick: bool, lit: bool, state: Dictionary) -> void:
	# Of brick under a fine roof, unless the town builds of a stone that says where it is.
	var color: Color = TownMapStyle.COLOR_BRICK if brick and str(state.get("build", "")) not in [BuildingLook.RUBBLE, BuildingLook.ASHLAR] else BuildingLook.get_stone(state).darkened(0.08)
	var body: Rect2 = Rect2(foot - Vector2(s * 0.5, tall), Vector2(s, tall))
	RegionMapLayer.draw_convex(c, PackedVector2Array([Vector2(body.end.x, body.position.y + tall * 0.3), body.end + Vector2(tall * 0.5, tall * 0.1), body.end + Vector2(tall * 0.4, tall * 0.35), Vector2(body.position.x, body.end.y)]), RegionMapStyle.COLOR_SHADOW)
	shape(c, quad(body), color.darkened(0.05), get_width(state))
	RegionMapLayer.draw_convex(c, quad(Rect2(body.position, Vector2(s * 0.4, tall))), Color(1.0, 0.97, 0.88, 0.2))
	shape(c, quad(Rect2(body.position - Vector2(s * 0.15, s * 0.1), Vector2(s * 1.3, s * 0.4))), color.lightened(0.12), get_width(state))
	if lit:
		TownBuildingPainter.smoke(c, body.position + Vector2(s * 0.5, 0.0), s * 1.1, int(state.get("lod", 0)))

# A small round tree or bush in a yard.
static func bush(c: CanvasItem, at: Vector2, radius: float, color: Color, state: Dictionary) -> void:
	if int(state.get("season", 1)) == 3:
		bare_tree(c, at, radius, state)
		return
	RegionMapLayer.draw_blob(c, at + Vector2(radius * 0.5, radius * 0.5), Vector2(radius, radius * 0.8), RegionMapStyle.COLOR_SHADOW, 10)
	shape(c, ring(at, Vector2(radius, radius * 0.92), 9), color, get_width(state) * 0.8)
	RegionMapLayer.draw_blob(c, at + Vector2(-radius * 0.28, -radius * 0.3), Vector2(radius * 0.5, radius * 0.42), color.lightened(0.18), 8)

# The same tree in winter: a trunk and its bare branches.
static func bare_tree(c: CanvasItem, at: Vector2, radius: float, state: Dictionary) -> void:
	var foot: Vector2 = at + Vector2(0.0, radius * 0.9)
	var fork: Vector2 = at + Vector2(0.0, radius * 0.25)
	c.draw_line(foot, foot + Vector2(radius * 1.1, radius * 0.25), RegionMapStyle.COLOR_SHADOW, radius * 0.35)
	c.draw_line(foot, fork, INK, maxf(0.3, radius * 0.28))
	var twigs: PackedVector2Array = PackedVector2Array()
	for branch: int in 5:
		var angle: float = lerpf(-PI * 0.95, -PI * 0.05, branch / 4.0) + (luck(branch, int(at.x * 3.0), get_seed(state)) - 0.5) * 0.4
		var tip: Vector2 = fork + Vector2.from_angle(angle) * radius * 1.05
		var knee: Vector2 = fork.lerp(tip, 0.55)
		twigs.append_array([fork, tip, knee, knee + Vector2.from_angle(angle - 0.6) * radius * 0.45, knee, knee + Vector2.from_angle(angle + 0.6) * radius * 0.45])
	strokes(c, twigs, Color(0.34, 0.27, 0.21), maxf(0.22, radius * 0.11))
