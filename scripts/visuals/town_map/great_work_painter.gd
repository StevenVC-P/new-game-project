class_name GreatWorkPainter
extends RefCounted

# The great works, drawn once over the quarters (TownQuartersLayer) in ink and hand-laid colour like the town's buildings
# (TownInk): seen from above and a little to the south, lit from the northwest. `built` runs from 0 to 1. Until it is 1 a
# work stands as far up as it has been paid for, in its scaffolding, for as many years as that takes.
#
# A bridge, a wall or a conduit may run any way. What stands along a line shows its top, and below that its south side.

const STONE: Color = Color(0.70, 0.67, 0.60)
const STONE_LIGHT: Color = Color(0.82, 0.79, 0.71)
const PAVING: Color = Color(0.66, 0.62, 0.53)
const SLATE: Color = Color(0.36, 0.40, 0.47)
const LEAD: Color = Color(0.47, 0.53, 0.56)
const GILT: Color = Color(0.88, 0.70, 0.30)
const WATER: Color = Color(0.33, 0.53, 0.64)
const PLANK: Color = Color(0.60, 0.46, 0.30)
const LAWN: Color = Color(0.42, 0.53, 0.28)
const YARD: Color = Color(0.60, 0.53, 0.39, 0.8)
const STATE: Dictionary = {"lod": 2, "variant": 0.37, "material": "stone"}
const LINE: float = 0.42
const JOINT: Color = Color(0.24, 0.20, 0.16, 0.38)

static func paint(c: CanvasItem, work: Dictionary, built: float) -> void:
	var unit: float = TownMapStyle.TILE
	var at: Vector2 = (work["at"] as Vector2) * unit
	var to: Vector2 = (work["to"] as Vector2) * unit
	match str(work["id"]):
		"bridge": bridge(c, at, to, built)
		"quay": quay(c, at, to, built)
		"conduit": conduit(c, at, to, built)
		_:
			var ground: Rect2 = Rect2(at - GreatWorkSites.HALL_SIZE * unit * 0.5, GreatWorkSites.HALL_SIZE * unit)
			TownInk.ground(c, ground, YARD, STATE, 1.08)
			match str(work["id"]):
				"shrine": shrine(c, ground, built)
				"granary": granary(c, ground, built)
				"college": college(c, ground, built)
			if built < 1.0:
				TownBuildingPainter.blocks(c, ground.position + Vector2(3.0, ground.size.y - 5.0), 4, 2, Vector2(2.6, 1.6), 0.5, STONE)
				TownBuildingPainter.log_pile(c, ground.position + Vector2(ground.size.x - 13.0, ground.size.y - 4.0), 4, 2, 0.9)

# --- Parts ----------------------------------------------------------------------------------------------------------

# A building of a work: whole with its roof once `up` is 1, and before that its bare walls in a scaffold.
static func range_of(c: CanvasItem, plan: Rect2, height: float, up: float, roof: Color, wall: Color, options: Dictionary) -> void:
	if up >= 1.0:
		var full: Dictionary = {"height": height, "over": 0.9}
		full.merge(options)
		TownInk.raise(c, plan, roof, wall, STATE, full)
	elif up > 0.0:
		shell(c, plan, height * up, wall)
		scaffold(c, plan, height * up + 2.0)

# Walls without a roof: the inside of the far one, the floor, and the near one.
static func shell(c: CanvasItem, plan: Rect2, height: float, color: Color) -> void:
	c.draw_rect(Rect2(plan.position + Vector2(height * 0.8, height * 0.3), plan.size), RegionMapStyle.COLOR_SHADOW)
	TownInk.shape(c, TownInk.quad(Rect2(plan.position - Vector2(0.0, height), plan.size)), color.lightened(0.1), LINE)
	var inner: Rect2 = Rect2(plan.position - Vector2(0.0, height), plan.size).grow(-1.4)
	TownInk.shape(c, TownInk.quad(inner), TownMapStyle.COLOR_EARTH, LINE * 0.8)
	c.draw_rect(Rect2(inner.position, Vector2(inner.size.x, minf(height, inner.size.y))), color.darkened(0.34))
	var front: Rect2 = Rect2(Vector2(plan.position.x, plan.end.y - height), Vector2(plan.size.x, height))
	TownInk.face(c, front, color, BuildingLook.ASHLAR, STATE)
	TownInk.outline(c, TownInk.quad(front), LINE)

static func scaffold(c: CanvasItem, plan: Rect2, height: float) -> void:
	var poles: PackedVector2Array = PackedVector2Array()
	var bays: int = maxi(2, roundi(plan.size.x / 7.0))
	var foot: float = plan.end.y + 1.2
	for pole: int in bays + 1:
		var x: float = lerpf(plan.position.x - 0.8, plan.end.x + 0.8, float(pole) / bays)
		poles.append_array([Vector2(x, foot), Vector2(x, foot - height - 1.5)])
	for level: int in range(1, int(height / 3.5) + 2):
		var y: float = foot - minf(level * 3.5, height)
		poles.append_array([Vector2(plan.position.x - 1.8, y), Vector2(plan.end.x + 1.8, y)])
	TownInk.strokes(c, poles, TownMapStyle.COLOR_TIMBER_DARK, 0.75)
	TownInk.strokes(c, poles, TownMapStyle.COLOR_LOG_END.darkened(0.12), 0.4)

# A tall window with a pointed head, standing on `foot`.
static func lancet(c: CanvasItem, foot: Vector2, size: Vector2, color: Color = TownMapStyle.COLOR_WINDOW) -> void:
	var half: float = size.x * 0.5
	TownInk.shape(c, PackedVector2Array([foot + Vector2(-half, 0.0), foot + Vector2(-half, -size.y * 0.7), foot - Vector2(0.0, size.y), foot + Vector2(half, -size.y * 0.7), foot + Vector2(half, 0.0)]), color, LINE * 0.7)

# A buttress against a near wall, its foot wider than its head.
static func buttress(c: CanvasItem, foot: Vector2, height: float, color: Color) -> void:
	TownInk.shape(c, PackedVector2Array([foot + Vector2(-1.1, 0.8), foot + Vector2(-0.7, -height), foot + Vector2(0.7, -height), foot + Vector2(1.1, 0.8)]), color.lightened(0.08), LINE * 0.7)

# A square tower: its near wall in courses, and its top with a parapet round it.
static func square_tower(c: CanvasItem, plan: Rect2, height: float, color: Color) -> void:
	RegionMapLayer.draw_convex(c, PackedVector2Array([Vector2(plan.end.x, plan.position.y), Vector2(plan.end.x + height * 0.75, plan.position.y + height * 0.35),
		Vector2(plan.end.x + height * 0.75, plan.end.y + height * 0.35), Vector2(plan.position.x + height * 0.4, plan.end.y + height * 0.3), Vector2(plan.position.x, plan.end.y)]), RegionMapStyle.COLOR_SHADOW)
	var front: Rect2 = Rect2(Vector2(plan.position.x, plan.end.y - height), Vector2(plan.size.x, height))
	TownInk.face(c, front, color, BuildingLook.ASHLAR, STATE)
	c.draw_rect(Rect2(front.position + Vector2(front.size.x * 0.72, 0.0), Vector2(front.size.x * 0.28, height)), Color(0.0, 0.0, 0.0, 0.1))
	TownInk.outline(c, TownInk.quad(front), LINE)
	var top: Rect2 = Rect2(plan.position - Vector2(0.4, height), plan.size + Vector2(0.8, 0.0))
	TownInk.shape(c, TownInk.quad(top), color.lightened(0.16), LINE)
	TownInk.shape(c, TownInk.quad(top.grow(-1.3)), color.darkened(0.25), LINE * 0.7)

# A spire on a square foot, its west side lit.
static func spire(c: CanvasItem, top: Rect2, tall: float, color: Color) -> void:
	var peak: Vector2 = top.get_center() - Vector2(0.0, tall)
	var near: Vector2 = Vector2(top.get_center().x, top.end.y)
	TownInk.slope(c, peak, peak, near, Vector2(top.position.x, top.end.y - 1.2), color.lightened(0.14), TownInk.SLATE, STATE, 5)
	TownInk.slope(c, peak, peak, Vector2(top.end.x, top.end.y - 1.2), near, color.darkened(0.16), TownInk.SLATE, STATE, 6)
	TownInk.outline(c, PackedVector2Array([peak, Vector2(top.end.x, top.end.y - 1.2), near, Vector2(top.position.x, top.end.y - 1.2)]), LINE)
	c.draw_line(peak, near, Color(TownInk.INK, 0.5), LINE * 0.7)

# --- Halls ----------------------------------------------------------------------------------------------------------

static func shrine(c: CanvasItem, ground: Rect2, built: float) -> void:
	var nave: Rect2 = Rect2(ground.position + Vector2(18.0, 25.0), Vector2(43.0, 19.0))
	var tower: Rect2 = Rect2(ground.position + Vector2(7.0, 29.0), Vector2(12.0, 13.0))
	var up: float = clampf(built / 0.65, 0.0, 1.0)
	range_of(c, nave, 9.0, up, LEAD, STONE, {"rise": 6.0, "roofing": TownInk.SLATE})
	if up >= 1.0:
		for bay: int in 6:
			if bay < 5:
				lancet(c, Vector2(lerpf(nave.position.x, nave.end.x, (bay + 1.0) / 6.0), nave.end.y - 1.8), Vector2(2.0, 5.6))
			buttress(c, Vector2(lerpf(nave.position.x, nave.end.x, (bay + 0.5) / 6.0), nave.end.y), 6.4, STONE)
	var height: float = 23.0 * clampf(built * 1.1, 0.0, 1.0)
	if height > 1.0:
		square_tower(c, tower, height, STONE_LIGHT)
	if built < 1.0:
		scaffold(c, tower, height + 1.0)
		return
	var top: Rect2 = Rect2(tower.position - Vector2(0.0, height), tower.size).grow(-0.9)
	spire(c, top, 19.0, SLATE)
	c.draw_circle(top.get_center() - Vector2(0.0, 19.8), 1.1, GILT)
	lancet(c, Vector2(tower.get_center().x - 2.2, tower.end.y - 15.0), Vector2(1.9, 4.6))
	lancet(c, Vector2(tower.get_center().x + 2.2, tower.end.y - 15.0), Vector2(1.9, 4.6))
	lancet(c, Vector2(tower.get_center().x, tower.end.y), Vector2(4.2, 7.0), TownMapStyle.COLOR_DOOR)
	# The dead lie south of it, under a yew.
	for stone: int in 9:
		var foot: Vector2 = ground.position + Vector2(27.0 + (stone % 5) * 6.0 + TownInk.luck(stone, 1, 7) * 2.0, 51.0 + (stone / 5) * 4.6)
		TownInk.disc(c, foot, Vector2(0.9, 1.2), RegionMapStyle.COLOR_STONE_LIGHT.darkened(0.1 * TownInk.luck(stone, 2, 7)), 0.3, 0.7)
	TownInk.bush(c, ground.position + Vector2(64.0, 50.0), 3.6, Color(0.20, 0.33, 0.18), STATE)

static func granary(c: CanvasItem, ground: Rect2, built: float) -> void:
	for row: int in 2:
		var barn: Rect2 = Rect2(ground.position + Vector2(8.0, 16.0 + row * 25.0), Vector2(56.0, 12.0))
		var up: float = clampf(built * 2.0 - row, 0.0, 1.0)
		range_of(c, barn, 8.0, up, TownMapStyle.COLOR_TILE_ORANGE.darkened(0.14), STONE, {"rise": 4.6, "roofing": TownInk.TILE})
		if up < 1.0:
			continue
		for pier: int in 8:
			buttress(c, Vector2(lerpf(barn.position.x + 1.4, barn.end.x - 1.4, pier / 7.0), barn.end.y), 5.6, STONE)
		for bay: int in 7:
			var foot: Vector2 = Vector2(lerpf(barn.position.x + 1.4, barn.end.x - 1.4, (bay + 0.5) / 7.0), barn.end.y)
			if bay == 3:
				lancet(c, foot, Vector2(3.8, 5.6), TownMapStyle.COLOR_DOOR)
			else:
				# Slits, to keep the grain dry.
				TownInk.strokes(c, PackedVector2Array([foot + Vector2(-0.8, -2.2), foot + Vector2(-0.8, -4.8), foot + Vector2(0.8, -2.2), foot + Vector2(0.8, -4.8)]), TownMapStyle.COLOR_WINDOW, 0.5)
		TownBuildingPainter.sacks(c, Vector2(barn.get_center().x + 6.0, barn.end.y + 2.6), 0.9, LINE)

static func college(c: CanvasItem, ground: Rect2, built: float) -> void:
	var court: Rect2 = Rect2(ground.position + Vector2(8.0, 13.0), Vector2(56.0, 41.0))
	var deep: float = 10.0
	var lawn: Rect2 = court.grow(-deep * 0.8)
	c.draw_rect(lawn, LAWN)
	c.draw_rect(Rect2(lawn.get_center().x - 1.6, lawn.position.y, 3.2, lawn.size.y), PAVING)
	c.draw_rect(Rect2(lawn.position.x, lawn.get_center().y - 1.0, lawn.size.x, 2.6), PAVING)
	TownInk.disc(c, lawn.get_center() + Vector2(0.0, 0.4), Vector2(3.0, 2.4), STONE_LIGHT, LINE, 0.9)
	TownInk.disc(c, lawn.get_center() + Vector2(0.0, 0.2), Vector2(1.9, 1.4), WATER, LINE * 0.7)
	var look: Dictionary = {"rise": 3.6, "roofing": TownInk.SLATE}
	var gable: Dictionary = {"rise": 4.2, "roofing": TownInk.SLATE, "front": true}
	range_of(c, Rect2(court.position, Vector2(court.size.x, deep)), 6.5, clampf(built * 4.0, 0.0, 1.0), SLATE, STONE_LIGHT, look.merged({"windows": [0.27, 0.35, 0.43, 0.57, 0.65, 0.73]}))
	for side: int in 2:
		var wing: Rect2 = Rect2(Vector2(court.position.x if side == 0 else court.end.x - deep, court.position.y + 2.0), Vector2(deep, court.size.y - 2.0))
		range_of(c, wing, 6.5, clampf(built * 4.0 - 1.0 - side, 0.0, 1.0), SLATE, STONE_LIGHT, gable.merged({"windows": [0.3, 0.7]}))
	var front: Rect2 = Rect2(Vector2(court.position.x + deep, court.end.y - deep + 0.6), Vector2(court.size.x - deep * 2.0, deep - 1.6))
	range_of(c, front, 6.0, clampf(built * 4.0 - 3.0, 0.0, 1.0), SLATE, STONE_LIGHT, look.merged({"windows": [0.1, 0.24, 0.76, 0.9]}))
	if built < 1.0:
		return
	var gate: Rect2 = Rect2(Vector2(court.get_center().x - 5.0, front.position.y + 1.0), Vector2(10.0, front.size.y))
	square_tower(c, gate, 14.0, STONE_LIGHT)
	lancet(c, Vector2(gate.get_center().x, gate.end.y), Vector2(4.6, 6.6), TownMapStyle.COLOR_DOOR)
	lancet(c, Vector2(gate.get_center().x, gate.end.y - 8.2), Vector2(2.4, 3.8))
	for corner: float in [0.6, 9.4]:
		var foot: Vector2 = Vector2(gate.position.x + corner, gate.end.y - 14.0)
		TownInk.shape(c, PackedVector2Array([foot + Vector2(-0.9, 0.0), foot - Vector2(0.0, 4.4), foot + Vector2(0.9, 0.0)]), SLATE, LINE * 0.7)

# --- Along a line ---------------------------------------------------------------------------------------------------

# A band of colour between two lines of as many points.
static func strip(c: CanvasItem, above: PackedVector2Array, below: PackedVector2Array, color: Color) -> void:
	var corners: PackedInt32Array = PackedInt32Array()
	for index: int in above.size() - 1:
		corners.append_array([index, index + 1, above.size() + index, index + 1, above.size() + index + 1, above.size() + index])
	if not corners.is_empty():
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), corners, above + below, PackedColorArray([color]))

static func shifted(line: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	return Transform2D(0.0, by) * line

# The side of a straight line that is turned to the viewer.
static func get_near_side(along: Vector2) -> Vector2:
	var side: Vector2 = along.orthogonal()
	return side if side.y > 0.0 or is_zero_approx(side.y) and side.x > 0.0 else -side

# A row of arches under a level edge, from `from` to `to`: the wall above them, and the dark under each.
static func arches(c: CanvasItem, from: Vector2, to: Vector2, height: float, count: int, pier: float, color: Color, under: Color) -> void:
	var drop: Vector2 = Vector2(0.0, height)
	TownInk.shape(c, PackedVector2Array([from, to, to + drop, from + drop]), color, LINE)
	var joints: PackedVector2Array = PackedVector2Array()
	for bay: int in count:
		var start: Vector2 = from.lerp(to, (bay + pier) / count)
		var end: Vector2 = from.lerp(to, (bay + 1.0 - pier) / count)
		var arch: PackedVector2Array = PackedVector2Array()
		for step: int in 11:
			var part: float = step / 10.0
			arch.append(start.lerp(end, part) + drop - Vector2(0.0, height * 0.76 * sqrt(maxf(0.0, 1.0 - pow(part * 2.0 - 1.0, 2.0)))))
		RegionMapLayer.draw_convex(c, arch, under)
		c.draw_polyline(arch, TownInk.INK, LINE * 0.8)
		joints.append_array([from.lerp(to, float(bay) / count) + drop * 0.45, start + drop * 0.45, from.lerp(to, float(bay) / count) + drop * 0.72, start + drop * 0.72])
	joints.append_array([from + drop * 0.13, to + drop * 0.13])
	TownInk.strokes(c, joints, JOINT, 0.3)

# A paved deck on stone arches, with a parapet each side. Half built, it reaches out from the near bank and stops.
static func bridge(c: CanvasItem, from: Vector2, to: Vector2, built: float) -> void:
	var unit: float = TownMapStyle.TILE
	var along: Vector2 = (to - from).normalized()
	var near: Vector2 = get_near_side(along) * unit * 0.56
	var length: float = from.distance_to(to)
	var bays: int = maxi(2, roundi(length / (unit * 1.7)))
	var done: int = clampi(floori(built * bays), 0, bays)
	# The feet of the piers stand in the river before the deck does.
	for pier: int in range(1, bays):
		if float(pier) / bays > built + 0.3:
			break
		var at: Vector2 = from + along * length * pier / bays + Vector2(0.0, 5.0)
		TownInk.shape(c, PackedVector2Array([at - near * 1.6, at - near + along * 2.6, at + near + along * 2.6, at + near * 1.7, at + near - along * 2.6, at - near - along * 2.6]), STONE.darkened(0.16), LINE)
	if done == 0:
		return
	var end: Vector2 = from + along * length * done / bays
	RegionMapLayer.draw_convex(c, PackedVector2Array([from - near + Vector2(5.0, 9.0), end - near + Vector2(5.0, 9.0), end + near + Vector2(5.0, 9.0), from + near + Vector2(5.0, 9.0)]), Color(0.03, 0.07, 0.12, 0.34))
	if absf(along.x) > 0.2:
		arches(c, from + near, end + near, 7.5, done, 0.14, STONE.darkened(0.08), Color(0.07, 0.13, 0.20, 0.86))
	TownInk.shape(c, PackedVector2Array([from - near, end - near, end + near, from + near]), PAVING, LINE)
	pave(c, from - near * 0.8, along, near * 1.6, from.distance_to(end), 2.6)
	TownInk.strokes(c, PackedVector2Array([from - near * 0.34, end - near * 0.34, from + near * 0.34, end + near * 0.34]), Color(0.30, 0.24, 0.16, 0.28), 1.3)
	for side: float in [-1.0, 1.0]:
		var edge: Vector2 = near * side
		c.draw_line(from + edge, end + edge, TownInk.INK, 2.5)
		c.draw_line(from + edge, end + edge, STONE_LIGHT if side < 0.0 else STONE_LIGHT.darkened(0.08), 1.7)
		# A refuge over every pier, to stand aside from the carts.
		for pier: int in range(1, done):
			var at: Vector2 = from + along * length * pier / bays + edge
			TownInk.shape(c, PackedVector2Array([at - along * 2.4, at + edge * 0.34 - along * 0.9, at + edge * 0.34 + along * 0.9, at + along * 2.4]), STONE_LIGHT, LINE * 0.8)
		for bank: Vector2 in [from, end] if done == bays else [from]:
			TownInk.disc(c, bank + edge, Vector2(1.9, 1.7), STONE_LIGHT, LINE, 1.0)
	if done < bays:
		# The wooden frame the next arch is laid over.
		var next: Vector2 = end + along * length / bays
		TownInk.strokes(c, PackedVector2Array([end - near, next - near, end + near, next + near, next - near, next + near, end - near, next + near, end + near, next - near]), TownMapStyle.COLOR_TIMBER, 0.8)

# Flags across a floor that starts along `across` from `from`.
static func pave(c: CanvasItem, from: Vector2, along: Vector2, across: Vector2, length: float, size: float) -> void:
	var joints: PackedVector2Array = PackedVector2Array()
	var rows: int = maxi(1, roundi(across.length() / size))
	for step: int in range(1, int(length / size)):
		joints.append_array([from + along * size * step, from + along * size * step + across])
	for row: int in range(1, rows):
		for step: int in int(length / size):
			if TownInk.luck(step, row, 41) > 0.35:
				joints.append_array([from + across * row / rows + along * size * step, from + across * row / rows + along * size * (step + 1)])
	TownInk.strokes(c, joints, JOINT, 0.28)

# Planks on trestles, just wide enough for a cart: what a quarter's first families put over the river.
static func timber_bridge(c: CanvasItem, from: Vector2, to: Vector2) -> void:
	var along: Vector2 = (to - from).normalized()
	var near: Vector2 = get_near_side(along) * TownMapStyle.TILE * 0.38
	var length: float = from.distance_to(to)
	var trestles: int = maxi(1, roundi(length / 15.0))
	RegionMapLayer.draw_convex(c, PackedVector2Array([from - near + Vector2(3.0, 6.0), to - near + Vector2(3.0, 6.0), to + near + Vector2(3.0, 6.0), from + near + Vector2(3.0, 6.0)]), Color(0.03, 0.07, 0.12, 0.30))
	var legs: PackedVector2Array = PackedVector2Array()
	for trestle: int in range(1, trestles + 1):
		var at: Vector2 = from + along * length * trestle / (trestles + 1)
		legs.append_array([at + near, at + near * 1.35 + Vector2(0.0, 5.4), at - near, at - near * 1.35 + Vector2(0.0, 5.4), at + near - along * 3.6, at + near + Vector2(0.0, 3.4), at + near + along * 3.6, at + near + Vector2(0.0, 3.4)])
	TownInk.strokes(c, legs, TownInk.INK, 1.5)
	TownInk.strokes(c, legs, TownMapStyle.COLOR_TIMBER, 0.9)
	planking(c, from, to, near)
	var rails: PackedVector2Array = PackedVector2Array()
	for side: float in [-1.0, 1.0]:
		var rise: Vector2 = near * side * 1.04 - Vector2(0.0, 2.2)
		rails.append_array([from + rise, to + rise])
		for post: int in trestles * 2 + 3:
			var at: Vector2 = from.lerp(to, float(post) / (trestles * 2 + 2))
			rails.append_array([at + near * side * 1.04, at + rise - Vector2(0.0, 0.4)])
	TownInk.strokes(c, rails, TownInk.INK, 1.1)
	TownInk.strokes(c, rails, TownMapStyle.COLOR_TIMBER.lightened(0.1), 0.6)

# Boards laid crosswise, some newer than others.
static func planking(c: CanvasItem, from: Vector2, to: Vector2, near: Vector2) -> void:
	RegionMapLayer.draw_convex(c, PackedVector2Array([from - near, to - near, to + near, from + near]), PLANK)
	var gaps: PackedVector2Array = PackedVector2Array()
	var fresh: PackedVector2Array = PackedVector2Array()
	var worn: PackedVector2Array = PackedVector2Array()
	var boards: int = maxi(2, int(from.distance_to(to) / 1.9))
	for board: int in range(1, boards):
		var at: Vector2 = from.lerp(to, float(board) / boards)
		gaps.append_array([at - near, at + near])
		var odd: float = TownInk.luck(board, 3, int(from.x + from.y))
		if odd > 0.66:
			var middle: Vector2 = from.lerp(to, (board + 0.5) / boards)
			(fresh if odd > 0.84 else worn).append_array([middle - near, middle + near])
	TownInk.strokes(c, fresh, PLANK.lightened(0.16), 1.5)
	TownInk.strokes(c, worn, PLANK.darkened(0.14), 1.5)
	TownInk.strokes(c, gaps, Color(TownMapStyle.COLOR_TIMBER_DARK, 0.75), 0.34)
	TownInk.outline(c, PackedVector2Array([from - near, to - near, to + near, from + near]), LINE)

static func quay(c: CanvasItem, from: Vector2, to: Vector2, built: float) -> void:
	var along: Vector2 = (to - from).normalized()
	var bank: Vector2 = along.orthogonal()
	var unit: float = TownMapStyle.TILE
	var half: float = unit * 3.5
	var back: Vector2 = from - along * unit * 1.2
	var lip: Vector2 = from + along * 5.0
	var floor_plan: PackedVector2Array = PackedVector2Array([back - bank * half, back + bank * half, lip + bank * half, lip - bank * half])
	# The wall down to the water, on whichever sides face the viewer.
	RegionMapLayer.draw_convex(c, shifted(floor_plan, Vector2(3.0, 5.5)), Color(0.03, 0.07, 0.12, 0.28))
	for side: int in 4:
		var a: Vector2 = floor_plan[side]
		var b: Vector2 = floor_plan[(side + 1) % 4]
		if (b - a).orthogonal().dot(floor_plan[(side + 2) % 4] - b) < 0.0 == ((b - a).orthogonal().y > 0.0):
			TownInk.shape(c, PackedVector2Array([a, b, b + Vector2(0.0, 3.6), a + Vector2(0.0, 3.6)]), STONE.darkened(0.2), LINE)
			c.draw_line(a + Vector2(0.0, 1.8), b + Vector2(0.0, 1.8), JOINT, 0.3)
	TownInk.shape(c, floor_plan, PAVING, LINE)
	pave(c, back - bank * half, along, bank * half * 2.0, back.distance_to(lip), 3.0)
	c.draw_line(lip - bank * half, lip + bank * half, TownInk.INK, 2.6)
	c.draw_line(lip - bank * half, lip + bank * half, STONE_LIGHT, 1.8)
	for pier: int in 3:
		var up: float = clampf(built * 3.0 - pier, 0.0, 1.0)
		var root: Vector2 = from + bank * (pier - 1) * unit * 2.6 + along * 5.0
		if up <= 0.0:
			continue
		var tip: Vector2 = root + along * maxf(0.0, from.distance_to(to) - 5.0) * up
		jetty(c, root, tip)
		if built >= 1.0:
			boat(c, tip + bank * 7.0 - along * 9.0, along, pier)
	if built < 1.0:
		return
	# What is waiting to be loaded, and the crane that loads it.
	for lot: int in 7:
		var at: Vector2 = from + bank * (lot - 3) * unit * 0.95 - along * (4.0 + 5.0 * TownInk.luck(lot, 1, 19))
		match lot % 3:
			0: TownInk.crate(c, Rect2(at - Vector2(1.8, 1.4), Vector2(3.6, 2.6)), 2.4, PLANK, LINE)
			1: TownBuildingPainter.sacks(c, at, 0.8, LINE)
			2:
				TownInk.disc(c, at, Vector2(1.5, 1.2), TownMapStyle.COLOR_TIMBER, LINE, 1.0)
				TownInk.disc(c, at - Vector2(0.0, 2.0), Vector2(1.4, 1.0), TownMapStyle.COLOR_TIMBER.lightened(0.15), LINE)
	TownBuildingPainter.crane(c, from + bank * unit * 1.3 + along * 2.0, 13.0, STATE)

# A landing of planks on posts driven into the bed.
static func jetty(c: CanvasItem, root: Vector2, tip: Vector2) -> void:
	var along: Vector2 = (tip - root).normalized()
	var near: Vector2 = get_near_side(along) * 3.2 if root.distance_to(tip) > 0.1 else Vector2.ZERO
	RegionMapLayer.draw_convex(c, PackedVector2Array([root - near + Vector2(2.0, 4.5), tip - near + Vector2(2.0, 4.5), tip + near + Vector2(2.0, 4.5), root + near + Vector2(2.0, 4.5)]), Color(0.03, 0.07, 0.12, 0.3))
	var posts: PackedVector2Array = PackedVector2Array()
	var count: int = maxi(1, int(root.distance_to(tip) / 11.0))
	for post: int in count:
		var at: Vector2 = tip.lerp(root, float(post) / count) - along
		for side: float in [-1.0, 1.0]:
			posts.append_array([at + near * side * 1.06 - Vector2(0.0, 1.8), at + near * side * 1.06 + Vector2(0.0, 4.0)])
	TownInk.strokes(c, posts, TownInk.INK, 1.9)
	TownInk.strokes(c, posts, TownMapStyle.COLOR_TIMBER, 1.2)
	planking(c, root, tip, near)

# A boat lying alongside: ribs and thwarts, its mast down and the sail furled along it.
static func boat(c: CanvasItem, middle: Vector2, along: Vector2, which: int) -> void:
	var side: Vector2 = along.orthogonal()
	var hull: PackedVector2Array = PackedVector2Array()
	var inner: PackedVector2Array = PackedVector2Array()
	for step: int in 14:
		var angle: float = TAU * step / 14.0
		# Sharper at the bow than the stern.
		var reach: float = cos(angle)
		var wide: float = sin(angle) * (1.0 - 0.35 * maxf(0.0, reach))
		hull.append(middle + along * reach * 8.6 + side * wide * 3.0)
		inner.append(middle + along * reach * 7.2 + side * wide * 2.1 - Vector2(0.0, 0.2))
	RegionMapLayer.draw_convex(c, shifted(hull, Vector2(1.6, 2.2)), Color(0.03, 0.07, 0.12, 0.34))
	TownInk.shape(c, hull, TownMapStyle.COLOR_TIMBER.lightened(0.06), LINE)
	TownInk.shape(c, inner, TownMapStyle.COLOR_TIMBER_DARK, LINE * 0.7)
	var ribs: PackedVector2Array = PackedVector2Array()
	for thwart: int in 4:
		var at: Vector2 = middle + along * (thwart * 3.0 - 4.6)
		ribs.append_array([at - side * 1.9, at + side * 1.9])
	TownInk.strokes(c, ribs, PLANK, 0.9)
	c.draw_line(middle - along * 5.0, middle + along * 6.4, TownInk.INK, 2.1)
	c.draw_line(middle - along * 5.0, middle + along * 6.4, TownMapStyle.COLOR_TENT if which != 1 else Color(0.62, 0.30, 0.22), 1.4)

# Arches striding in from the hills, and a fountain where they end.
static func conduit(c: CanvasItem, fountain: Vector2, source: Vector2, built: float) -> void:
	var along: Vector2 = (fountain - source).normalized()
	var bay: float = 11.0
	var bays: int = int(source.distance_to(fountain) * built / bay)
	var lift: Vector2 = Vector2(0.0, -9.0)
	var near: Vector2 = get_near_side(along) * 1.9
	if built >= 1.0:
		TownInk.ground(c, Rect2(fountain - Vector2(15.0, 12.0), Vector2(30.0, 24.0)), YARD, STATE)
	if bays > 0:
		var end: Vector2 = source + along * bay * bays
		var level: PackedVector2Array = PackedVector2Array([source - near, end - near, end + near, source + near])
		RegionMapLayer.draw_convex(c, shifted(level, Vector2(6.0, 3.5)), RegionMapStyle.COLOR_SHADOW)
		# From the far end to the near one, so a nearer arch stands before a farther.
		for index: int in bays:
			var which: int = index if along.y >= 0.0 else bays - 1 - index
			conduit_bay(c, source + along * bay * which, along * bay, near, lift)
		var top: PackedVector2Array = shifted(level, lift)
		TownInk.shape(c, top, STONE_LIGHT, LINE)
		c.draw_line(source + lift, end + lift, TownInk.INK, 1.9)
		c.draw_line(source + lift, end + lift, WATER, 1.3)
		c.draw_line(source + lift - near * 0.15, end + lift - near * 0.15, WATER.lightened(0.35), 0.3)
	if built < 1.0:
		return
	TownInk.disc(c, fountain, Vector2(9.0, 6.8), STONE, LINE, 2.0)
	TownInk.disc(c, fountain - Vector2(0.0, 1.6), Vector2(9.0, 6.8), STONE_LIGHT, LINE)
	TownInk.disc(c, fountain - Vector2(0.0, 1.4), Vector2(7.2, 5.2), WATER, LINE * 0.8)
	for ripple: float in [0.45, 0.72]:
		TownInk.outline(c, TownInk.ring(fountain - Vector2(0.0, 1.2), Vector2(7.2, 5.2) * ripple), 0.3, Color(1.0, 1.0, 1.0, 0.35))
	TownInk.shape(c, TownInk.quad(Rect2(fountain - Vector2(1.0, 7.4), Vector2(2.0, 6.4))), STONE, LINE)
	TownInk.disc(c, fountain - Vector2(0.0, 7.6), Vector2(2.9, 1.7), STONE_LIGHT, LINE)
	TownInk.disc(c, fountain - Vector2(0.0, 7.8), Vector2(2.0, 1.0), WATER.lightened(0.2), LINE * 0.6)

# One arch of it: a pier, and the curve from that pier to the next. The ground shows through.
static func conduit_bay(c: CanvasItem, from: Vector2, step: Vector2, near: Vector2, lift: Vector2) -> void:
	var edge: PackedVector2Array = PackedVector2Array()
	var curve: PackedVector2Array = PackedVector2Array()
	for part: int in 9:
		var along: float = part / 8.0
		edge.append(from + step * along + near + lift)
		curve.append(from + step * along + near + lift * (0.34 + 0.44 * sqrt(maxf(0.0, 1.0 - pow(along * 2.0 - 1.0, 2.0)))))
	strip(c, edge, curve, STONE.darkened(0.06))
	c.draw_polyline(curve, TownInk.INK, LINE * 0.8)
	var wide: Vector2 = step.normalized() * 1.3
	TownInk.shape(c, PackedVector2Array([from - wide + near + lift * 0.4, from + wide + near + lift * 0.4, from + wide * 1.25 + near, from - wide * 1.25 + near]), STONE, LINE * 0.8)
	# Its side, where the line runs away from the viewer and its face is too narrow to see.
	if absf(step.normalized().x) < 0.5:
		TownInk.shape(c, PackedVector2Array([from - near + lift * 0.5, from + near + lift * 0.5, from + near, from - near]), STONE, LINE * 0.8)

# --- The walls ------------------------------------------------------------------------------------------------------

# The town walls go up all round at once, a course at a time, and are open where a river runs through.
static func walls(c: CanvasItem, plan: QuarterPlan, built: float) -> void:
	var unit: float = TownMapStyle.TILE
	var height: float = maxf(0.8, 9.0 * built)
	var count: int = plan.wall.size()
	# Its runs between the gaps over water; one that carries on over the list's end is a single run.
	var first: int = maxi(0, plan.wall_open.find(1))
	var run: PackedVector2Array = PackedVector2Array()
	for step: int in count + 1:
		var index: int = (first + step) % count
		if plan.wall_open[index] == 0:
			run.append(plan.wall[index] * unit)
		if plan.wall_open[index] != 0 or step == count:
			if run.size() >= 2:
				wall_run(c, run, height, built)
			run = PackedVector2Array()
	# Farther towers first, so a nearer one stands before them.
	var posts: Array[Dictionary] = []
	var every: int = maxi(1, int(GreatWorkSites.WALL_TOWER_EVERY * 2.0))
	for index: int in range(0, count, every):
		var at: Vector2 = plan.wall[index]
		if plan.wall_open[index] == 0 and built > 0.5 and not Array(plan.gates).any(func(gate: Vector2) -> bool: return gate.distance_to(at) < 2.5):
			posts.append({"at": at * unit, "gate": false})
	for gate: Vector2 in plan.gates:
		posts.append({"at": gate * unit, "gate": true, "along": get_wall_way(plan, gate)})
	posts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["at"].y < b["at"].y)
	for post: Dictionary in posts:
		if post["gate"]:
			gatehouse(c, post["at"], post["along"], height, built)
		else:
			tower(c, post["at"], height * 1.4, 5.4, false)

# Which way the wall runs where it is nearest a point.
static func get_wall_way(plan: QuarterPlan, point: Vector2) -> Vector2:
	var nearest: int = 0
	for index: int in plan.wall.size():
		if plan.wall[index].distance_squared_to(point) < plan.wall[nearest].distance_squared_to(point):
			nearest = index
	var count: int = plan.wall.size()
	return (plan.wall[(nearest + 1) % count] - plan.wall[(nearest + count - 1) % count]).normalized()

static func wall_run(c: CanvasItem, run: PackedVector2Array, height: float, built: float) -> void:
	var near: PackedVector2Array = PackedVector2Array()
	var far: PackedVector2Array = PackedVector2Array()
	for index: int in run.size():
		var along: Vector2 = (run[mini(index + 1, run.size() - 1)] - run[maxi(0, index - 1)]).normalized()
		var side: Vector2 = get_near_side(along) * 2.5
		# Where it turns from running east to running north the near side would jump across: keep to one side.
		if index > 0 and side.dot(near[index - 1] - run[index - 1]) < 0.0:
			side = -side
		near.append(run[index] + side)
		far.append(run[index] - side)
	var lift: Vector2 = Vector2(0.0, -height)
	strip(c, run, shifted(run, Vector2(height * 0.95, height * 0.5)), RegionMapStyle.COLOR_SHADOW)
	strip(c, shifted(near, lift), near, STONE.darkened(0.1))
	strip(c, shifted(far, lift), far, STONE.darkened(0.1))
	var joints: PackedVector2Array = PackedVector2Array()
	for index: int in run.size() - 1:
		for course: int in range(1, int(height / 1.8) + 1):
			joints.append_array([near[index] + lift * course * 1.8 / maxf(height, 1.8), near[index + 1] + lift * course * 1.8 / maxf(height, 1.8)])
	TownInk.strokes(c, joints, JOINT, 0.3)
	c.draw_polyline(near, TownInk.INK, LINE)
	strip(c, shifted(far, lift), shifted(near, lift), STONE_LIGHT.darkened(0.08) if built >= 1.0 else TownMapStyle.COLOR_EARTH.lightened(0.1))
	for edge: PackedVector2Array in [far, near]:
		c.draw_polyline(shifted(edge, lift), TownInk.INK, LINE)
	if built < 1.0:
		return
	# Teeth along the top, an opening to every one.
	var teeth: PackedVector2Array = PackedVector2Array()
	for edge: PackedVector2Array in [far, near]:
		for index: int in edge.size() - 1:
			for tooth: float in [0.05, 0.55]:
				teeth.append_array([edge[index].lerp(edge[index + 1], tooth) + lift, edge[index].lerp(edge[index + 1], tooth + 0.3) + lift])
	TownInk.strokes(c, teeth, TownInk.INK, 2.3)
	TownInk.strokes(c, shifted(teeth, Vector2(-0.1, -0.2)), STONE_LIGHT.lightened(0.15), 1.5)

# Two towers with the way through between them.
static func gatehouse(c: CanvasItem, at: Vector2, along: Vector2, height: float, built: float) -> void:
	var side: Vector2 = along if along.y >= 0.0 else -along
	tower(c, at - side * 8.6, height * 1.6, 5.2, built >= 1.0)
	var near: Vector2 = get_near_side(along) * 3.6
	var lift: Vector2 = Vector2(0.0, -height * 1.25)
	var from: Vector2 = at - side * 5.0
	var to: Vector2 = at + side * 5.0
	if absf(along.x) > 0.35:
		TownInk.shape(c, PackedVector2Array([from + near + lift, to + near + lift, to + near, from + near]), STONE.darkened(0.06), LINE)
		var arch: PackedVector2Array = PackedVector2Array()
		for step: int in 11:
			var part: float = step / 10.0
			arch.append(from.lerp(to, 0.2 + 0.6 * part) + near + lift * (0.34 + 0.36 * sqrt(maxf(0.0, 1.0 - pow(part * 2.0 - 1.0, 2.0)))))
		arch.append_array([from.lerp(to, 0.8) + near, from.lerp(to, 0.2) + near])
		TownInk.shape(c, arch, TownMapStyle.COLOR_DOOR.darkened(0.3), LINE)
	TownInk.shape(c, PackedVector2Array([from - near + lift, to - near + lift, to + near + lift, from + near + lift]), STONE_LIGHT, LINE)
	tower(c, at + side * 8.6, height * 1.6, 5.2, built >= 1.0)

static func tower(c: CanvasItem, at: Vector2, height: float, radius: float, has_roof: bool) -> void:
	var flat: Vector2 = Vector2(radius, radius * 0.72)
	RegionMapLayer.draw_convex(c, PackedVector2Array([at + Vector2(0.0, -flat.y), at + Vector2(height * 0.7, height * 0.3 - flat.y), at + Vector2(height * 0.7 + radius, height * 0.35), at + Vector2(height * 0.6, height * 0.35 + flat.y), at + Vector2(0.0, flat.y)]), RegionMapStyle.COLOR_SHADOW)
	var body: PackedVector2Array = PackedVector2Array([at + Vector2(-radius, -height), at + Vector2(radius, -height)])
	for step: int in 9:
		body.append(at + Vector2(cos(PI * step / 8.0) * flat.x, sin(PI * step / 8.0) * flat.y))
	TownInk.shape(c, body, STONE, LINE)
	# Round, so it darkens to the east, and its courses sag.
	RegionMapLayer.draw_convex(c, PackedVector2Array([at + Vector2(radius * 0.45, -height), at + Vector2(radius, -height), at + Vector2(radius, 0.0), at + Vector2(radius * 0.45, flat.y * 0.85)]), Color(0.05, 0.04, 0.03, 0.18))
	RegionMapLayer.draw_convex(c, PackedVector2Array([at + Vector2(-radius * 0.8, -height), at + Vector2(-radius * 0.35, -height), at + Vector2(-radius * 0.35, flat.y * 0.9), at + Vector2(-radius * 0.8, flat.y * 0.55)]), Color(1.0, 0.97, 0.88, 0.16))
	var joints: PackedVector2Array = PackedVector2Array()
	for course: int in range(1, int((height + flat.y) / 2.0)):
		var last: Vector2 = Vector2.INF
		for step: int in 7:
			var point: Vector2 = at + Vector2(cos(PI * step / 6.0) * flat.x, sin(PI * step / 6.0) * flat.y - course * 2.0)
			if last != Vector2.INF:
				joints.append_array([last, point])
			last = point
	TownInk.strokes(c, joints, JOINT, 0.28)
	if height > 9.0:
		c.draw_line(at + Vector2(0.0, -height * 0.42), at + Vector2(0.0, -height * 0.42 - 2.6), TownMapStyle.COLOR_WINDOW, 0.9)
	var head: Vector2 = at - Vector2(0.0, height)
	TownInk.shape(c, TownInk.ring(head, flat * 1.12, 18), STONE_LIGHT, LINE)
	if has_roof:
		TownBuildingPainter.cone(c, head, flat * 1.16, radius * 1.9, SLATE, STATE.merged({"roofing": TownInk.SLATE}))
		return
	TownInk.shape(c, TownInk.ring(head, flat * 0.72, 16), STONE.darkened(0.22), LINE * 0.8)
	var gaps: PackedVector2Array = PackedVector2Array()
	for step: int in 9:
		var toward: Vector2 = Vector2.from_angle(TAU * step / 9.0) * flat
		gaps.append_array([head + toward * 0.76, head + toward * 1.1])
	TownInk.strokes(c, gaps, Color(TownInk.INK, 0.6), 0.8)
