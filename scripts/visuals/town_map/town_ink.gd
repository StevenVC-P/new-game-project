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
	var course: float = {SHINGLE: 1.05, TILE: 0.85, SLATE: 0.95}[roofing] * [1.7, 1.15, 1.0][lod]
	var rows: int = maxi(2, roundi(tall / course))
	for row: int in range(1, rows):
		dark.append(a.lerp(d, float(row) / rows))
		dark.append(b.lerp(e, float(row) / rows))
	strokes(c, dark, Color(color.darkened(0.42), 0.55), 0.26)
	if lod < 1:
		return
	var wide: float = {SHINGLE: 1.5, TILE: 0.95, SLATE: 1.25}[roofing]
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

# A wall toward the viewer: posts and rails in timber, courses in stone or brick.
static func face(c: CanvasItem, r: Rect2, color: Color, material: String, state: Dictionary) -> void:
	RegionMapLayer.draw_convex(c, quad(r), color.darkened(0.06))
	if int(state.get("lod", 0)) < 1 or r.size.y < 0.8:
		return
	var lines: PackedVector2Array = PackedVector2Array()
	if material == "timber":
		var bays: int = maxi(2, roundi(r.size.x / 3.0))
		for post: int in bays + 1:
			var x: float = r.position.x + r.size.x * post / bays
			lines.append_array([Vector2(x, r.position.y), Vector2(x, r.end.y)])
		if r.size.y > 2.6:
			lines.append_array([Vector2(r.position.x, r.get_center().y), Vector2(r.end.x, r.get_center().y)])
		strokes(c, lines, Color(TownMapStyle.COLOR_TIMBER_DARK, 0.75), 0.34)
	else:
		var course: float = 0.55 if material == "brick" else 0.85
		var rows: int = maxi(2, roundi(r.size.y / course))
		for row: int in range(1, rows):
			lines.append_array([Vector2(r.position.x, r.position.y + r.size.y * row / rows), Vector2(r.end.x, r.position.y + r.size.y * row / rows)])
		if int(state.get("lod", 0)) >= 2:
			var across: int = maxi(3, roundi(r.size.x / (course * 1.9)))
			for row: int in rows:
				for index: int in across:
					var x: float = r.position.x + r.size.x * (index + 0.5 * float(row % 2) + 0.2) / across
					if x < r.end.x:
						lines.append_array([Vector2(x, r.position.y + r.size.y * row / rows), Vector2(x, r.position.y + r.size.y * (row + 1) / rows)])
		strokes(c, lines, Color(color.darkened(0.45), 0.4), 0.2)
	# The eave's shade.
	c.draw_rect(Rect2(r.position, Vector2(r.size.x, minf(0.8, r.size.y * 0.25))), Color(INK, 0.28))

# A building on a ground plan. options: "height" of its walls, "rise" of its roof, "front" true when a gable faces the
# viewer, "door" and "windows" (shares along its front), "open" for a shed without a front wall, "over" for its eaves.
static func raise(c: CanvasItem, plan: Rect2, roof: Color, wall: Color, state: Dictionary, options: Dictionary = {}) -> void:
	var height: float = float(options.get("height", 3.4))
	var rise: float = float(options.get("rise", 2.2))
	var over: float = float(options.get("over", 0.7))
	var roofing: String = str(options.get("roofing", state.get("roofing", THATCH)))
	var material: String = str(state.get("material", "timber"))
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
		face(c, front, wall, material, state)
	if bool(options.get("front", false)):
		var middle: float = plan.get_center().x
		var back_ridge: Vector2 = Vector2(middle, top - rise)
		var near_ridge: Vector2 = Vector2(middle, eave - rise + over * 0.4)
		RegionMapLayer.draw_convex(c, PackedVector2Array([Vector2(left, eave), Vector2(middle, eave - rise), Vector2(right, eave)]), wall.darkened(0.02))
		if int(state.get("lod", 0)) >= 1 and material == "timber":
			strokes(c, PackedVector2Array([Vector2(left, eave), Vector2(right, eave), Vector2(middle, eave), Vector2(middle, eave - rise)]), Color(TownMapStyle.COLOR_TIMBER_DARK, 0.75), 0.34)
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
		var tall: float = minf(height * 0.82, wide * 1.9)
		var door: Rect2 = Rect2(Vector2(left + plan.size.x * float(options["door"]) - wide * 0.5, plan.end.y - tall), Vector2(wide, tall))
		RegionMapLayer.draw_convex(c, quad(door), options.get("door_color", TownMapStyle.COLOR_DOOR))
		if lod >= 1:
			outline(c, quad(door), width * 0.8)
	if lod >= 1:
		for share: float in options.get("windows", []):
			var size: Vector2 = Vector2(1.3, minf(1.3, height * 0.4))
			var pane: Rect2 = Rect2(Vector2(left + plan.size.x * share - size.x * 0.5, eave + height * 0.24), size)
			RegionMapLayer.draw_convex(c, quad(pane), options.get("light", TownMapStyle.COLOR_WINDOW))
			outline(c, quad(pane), width * 0.7)

# A chimney standing on a roof; `s` across.
static func chimney(c: CanvasItem, foot: Vector2, s: float, tall: float, brick: bool, lit: bool, state: Dictionary) -> void:
	var color: Color = TownMapStyle.COLOR_BRICK if brick else RegionMapStyle.COLOR_STONE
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
