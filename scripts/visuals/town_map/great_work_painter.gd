class_name GreatWorkPainter
extends RefCounted

# The great works, drawn once over the quarters (TownQuartersLayer) in the town's style: seen from above and a little
# to the south, lit from the northwest. `built` runs from 0 to 1. Until it is 1 a work stands as far up as it has been
# paid for, in its scaffolding, for as many years as that takes.

const STONE: Color = Color(0.74, 0.71, 0.65)
const STONE_SHADE: Color = Color(0.56, 0.54, 0.50)
const STONE_LIGHT: Color = Color(0.86, 0.84, 0.78)
const SLATE: Color = Color(0.36, 0.40, 0.47)
const LEAD: Color = Color(0.50, 0.56, 0.58)
const GILT: Color = Color(0.88, 0.70, 0.30)
const WATER: Color = Color(0.42, 0.62, 0.72)
const PLANK: Color = Color(0.62, 0.48, 0.31)
const COURT: Color = Color(0.72, 0.67, 0.56)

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
			c.draw_colored_polygon(TownBuildingPainter.soft_rect(ground, unit * 0.6), COURT)
			match str(work["id"]):
				"shrine": shrine(c, ground, built)
				"granary": granary(c, ground, built)
				"college": college(c, ground, built)
			if built < 1.0:
				TownConstructionPainter.scaffold(c, ground.grow(-unit * 0.5), built)
				TownBuildingPainter.blocks(c, ground.position + Vector2(2.0, ground.size.y - 6.0), 4, 2, Vector2(2.6, 1.6), 0.5, STONE)

# Walls to a height, seen from the south: a dark footing, then the lit face as high as it stands.
static func block(c: CanvasItem, r: Rect2, height: float, color: Color) -> void:
	c.draw_rect(Rect2(r.position + Vector2(height * 0.5, height * 0.4), r.size), TownBuildingPainter.SHADOW)
	c.draw_rect(r, color.darkened(0.28))
	c.draw_rect(Rect2(r.position - Vector2(0.0, height), Vector2(r.size.x, r.size.y)), color)
	c.draw_rect(Rect2(Vector2(r.position.x, r.end.y - height), Vector2(r.size.x, height)), color.darkened(0.14))

static func roof(c: CanvasItem, r: Rect2, height: float, color: Color) -> void:
	var top: Rect2 = Rect2(r.position - Vector2(1.0, height + 1.0), r.size + Vector2(2.0, 1.0))
	var ridge: float = top.position.y + top.size.y * 0.42
	c.draw_rect(Rect2(top.position, Vector2(top.size.x, ridge - top.position.y)), color.lightened(0.12))
	c.draw_rect(Rect2(Vector2(top.position.x, ridge), Vector2(top.size.x, top.end.y - ridge)), color.darkened(0.12))
	c.draw_line(Vector2(top.position.x, ridge), Vector2(top.end.x, ridge), color.lightened(0.3), 0.6)

static func windows(c: CanvasItem, r: Rect2, count: int, size: Vector2) -> void:
	for index: int in count:
		c.draw_rect(Rect2(Vector2(r.position.x + r.size.x * (index + 0.5) / count - size.x * 0.5, r.end.y - size.y - 1.4), size), TownMapStyle.COLOR_WINDOW)

static func shrine(c: CanvasItem, ground: Rect2, built: float) -> void:
	var nave: Rect2 = Rect2(ground.position + ground.size * Vector2(0.24, 0.36), ground.size * Vector2(0.64, 0.42))
	var tower: Rect2 = Rect2(ground.position + ground.size * Vector2(0.10, 0.40), Vector2(13.0, 16.0))
	block(c, nave, 9.0 * minf(1.0, built * 1.6), STONE)
	if built > 0.65:
		roof(c, nave, 9.0, LEAD)
		windows(c, nave, 5, Vector2(1.8, 5.0))
	block(c, tower, 22.0 * built, STONE_LIGHT)
	if built >= 1.0:
		var foot: Vector2 = Vector2(tower.get_center().x, tower.position.y - 22.0)
		c.draw_colored_polygon(PackedVector2Array([foot + Vector2(-7.0, 9.0), foot + Vector2(0.0, -16.0), foot + Vector2(0.0, 9.0)]), SLATE.lightened(0.15))
		c.draw_colored_polygon(PackedVector2Array([foot + Vector2(0.0, 9.0), foot + Vector2(0.0, -16.0), foot + Vector2(7.0, 9.0)]), SLATE.darkened(0.1))
		c.draw_circle(foot + Vector2(0.0, -17.0), 1.5, GILT)
		c.draw_rect(Rect2(Vector2(tower.get_center().x - 1.6, tower.end.y - 14.0), Vector2(3.2, 6.0)), TownMapStyle.COLOR_WINDOW)

static func granary(c: CanvasItem, ground: Rect2, built: float) -> void:
	for row: int in 2:
		var barn: Rect2 = Rect2(ground.position + ground.size * Vector2(0.10, 0.22 + row * 0.40), ground.size * Vector2(0.80, 0.24))
		var up: float = clampf(built * 2.0 - row, 0.0, 1.0)
		if up <= 0.0:
			continue
		block(c, barn, 8.0 * up, STONE)
		if up >= 1.0:
			roof(c, barn, 8.0, TownMapStyle.COLOR_TILE_ORANGE.darkened(0.12))
			for buttress: int in 7:
				c.draw_rect(Rect2(Vector2(barn.position.x + barn.size.x * (buttress + 0.5) / 7.0 - 0.8, barn.end.y - 6.0), Vector2(1.6, 6.5)), STONE_SHADE)

static func college(c: CanvasItem, ground: Rect2, built: float) -> void:
	var court: Rect2 = Rect2(ground.position + ground.size * 0.12, ground.size * 0.76)
	var deep: float = 11.0
	var sides: Array[Rect2] = [Rect2(court.position, Vector2(court.size.x, deep)), Rect2(court.position, Vector2(deep, court.size.y)),
		Rect2(Vector2(court.end.x - deep, court.position.y), Vector2(deep, court.size.y)), Rect2(Vector2(court.position.x, court.end.y - deep), Vector2(court.size.x, deep))]
	c.draw_rect(court, Color(0.46, 0.56, 0.32))
	for index: int in sides.size():
		var up: float = clampf(built * 4.0 - index, 0.0, 1.0)
		if up <= 0.0:
			continue
		block(c, sides[index], 6.0 * up, STONE_LIGHT)
		if up >= 1.0:
			roof(c, sides[index], 6.0, SLATE)
	if built >= 1.0:
		windows(c, sides[3], 7, Vector2(1.6, 3.2))
		block(c, Rect2(Vector2(court.get_center().x - 5.0, court.end.y - deep), Vector2(10.0, deep + 1.5)), 13.0, STONE_LIGHT)
		c.draw_rect(Rect2(Vector2(court.get_center().x - 2.0, court.end.y - 6.0), Vector2(4.0, 7.0)), TownMapStyle.COLOR_DOOR)

# A deck on stone piers, with a parapet each side. Half built, it reaches out from the near bank and stops.
static func bridge(c: CanvasItem, from: Vector2, to: Vector2, built: float) -> void:
	var line: Vector2 = to - from
	var along: Vector2 = line.normalized()
	var across: Vector2 = along.orthogonal() * TownMapStyle.TILE * 0.65
	var length: float = line.length()
	var reach: float = length * built
	var piers: int = maxi(1, int(length / (TownMapStyle.TILE * 1.6)))
	c.draw_line(from + Vector2(4.0, 6.0), from + along * reach + Vector2(4.0, 6.0), TownBuildingPainter.SHADOW, across.length() * 2.2)
	for pier: int in range(1, piers + 1):
		var at: Vector2 = from + along * length * pier / (piers + 1)
		c.draw_colored_polygon(PackedVector2Array([at - across * 1.5, at + along * 3.0 - across, at + along * 3.0 + across, at + across * 1.5, at - along * 3.0 + across, at - along * 3.0 - across]), STONE_SHADE)
	if reach < 1.0:
		return
	c.draw_colored_polygon(PackedVector2Array([from - across, from + along * reach - across, from + along * reach + across, from + across]), COURT)
	for side: float in [-1.0, 1.0]:
		c.draw_line(from + across * side, from + along * reach + across * side, STONE_LIGHT if side < 0.0 else STONE, 2.0)

# Planks on trestles, just wide enough for a cart: what a quarter's first families put over the river.
static func timber_bridge(c: CanvasItem, from: Vector2, to: Vector2) -> void:
	var along: Vector2 = (to - from).normalized()
	var across: Vector2 = along.orthogonal() * TownMapStyle.TILE * 0.4
	var length: float = from.distance_to(to)
	c.draw_line(from + Vector2(3.0, 4.0), to + Vector2(3.0, 4.0), TownBuildingPainter.SHADOW, across.length() * 2.0)
	c.draw_colored_polygon(PackedVector2Array([from - across, to - across, to + across, from + across]), PLANK)
	for plank: int in range(1, int(length / 3.0)):
		var at: Vector2 = from + along * plank * 3.0
		c.draw_line(at - across, at + across, PLANK.darkened(0.25), 0.6)
	for side: float in [-1.0, 1.0]:
		c.draw_line(from + across * side, to + across * side, PLANK.darkened(0.45), 1.4)

static func quay(c: CanvasItem, from: Vector2, to: Vector2, built: float) -> void:
	var along: Vector2 = (to - from).normalized()
	var bank: Vector2 = along.orthogonal()
	var unit: float = TownMapStyle.TILE
	var half: float = unit * 3.5
	c.draw_colored_polygon(PackedVector2Array([from - bank * half - along * unit * 1.2, from + bank * half - along * unit * 1.2, from + bank * half + along * 5.0, from - bank * half + along * 5.0]), STONE)
	c.draw_line(from - bank * half + along * 5.0, from + bank * half + along * 5.0, STONE_LIGHT, 1.6)
	for pier: int in 3:
		var up: float = clampf(built * 3.0 - pier, 0.0, 1.0)
		var root: Vector2 = from + bank * (pier - 1) * unit * 2.6 + along * 5.0
		if up <= 0.0:
			continue
		var tip: Vector2 = root + along * maxf(0.0, (to - from).length() - 5.0) * up
		c.draw_line(root + Vector2(1.5, 2.5), tip + Vector2(1.5, 2.5), TownBuildingPainter.SHADOW, 6.0)
		c.draw_line(root, tip, PLANK, 6.0)
		c.draw_line(root - bank * 2.6, tip - bank * 2.6, PLANK.darkened(0.3), 0.7)
		if built >= 1.0:
			# A boat lying alongside, its sail furled.
			var boat: Vector2 = tip + bank * 6.5 - along * 8.0
			c.draw_colored_polygon(PackedVector2Array([boat + along * 8.0, boat + along * 3.0 + bank * 2.8, boat - along * 6.0 + bank * 2.4, boat - along * 6.0 - bank * 2.4, boat + along * 3.0 - bank * 2.8]), TownMapStyle.COLOR_TIMBER_DARK)
			c.draw_line(boat - along * 4.0, boat + along * 5.0, TownMapStyle.COLOR_TENT, 1.6)

# Arches striding in from the hills, and a fountain where they end.
static func conduit(c: CanvasItem, fountain: Vector2, source: Vector2, built: float) -> void:
	var line: Vector2 = fountain - source
	var along: Vector2 = line.normalized()
	var reach: float = line.length() * built
	var lift: Vector2 = Vector2(0.0, -7.0)
	c.draw_line(source + Vector2(5.0, 5.0), source + along * reach + Vector2(5.0, 5.0), TownBuildingPainter.SHADOW, 3.0)
	var step: float = 0.0
	while step <= reach:
		var foot: Vector2 = source + along * step
		c.draw_line(foot, foot + lift, STONE_SHADE, 2.6)
		step += 9.0
	if reach > 1.0:
		c.draw_line(source + lift, source + along * reach + lift, STONE, 4.4)
		c.draw_line(source + lift, source + along * reach + lift, WATER, 1.5)
	if built >= 1.0:
		TownBuildingPainter.blob(c, fountain, Vector2(9.0, 7.0), STONE_LIGHT, 12)
		TownBuildingPainter.blob(c, fountain, Vector2(6.6, 4.8), WATER, 12)
		c.draw_circle(fountain - Vector2(0.0, 2.0), 1.7, STONE)

# The town walls go up all round at once, a course at a time, and are open where a river runs through.
static func walls(c: CanvasItem, plan: QuarterPlan, built: float) -> void:
	var unit: float = TownMapStyle.TILE
	var height: float = maxf(0.8, 7.0 * built)
	var lift: Vector2 = Vector2(0.0, -height)
	var count: int = plan.wall.size()
	for pass_index: int in 4:
		var run: PackedVector2Array = PackedVector2Array()
		for index: int in count + 1:
			var is_open: bool = index == count or plan.wall_open[index] != 0
			if not is_open:
				run.append(plan.wall[index] * unit + (Vector2(4.0, 4.5) * built if pass_index == 0 else Vector2.ZERO if pass_index == 1 else lift))
			if is_open:
				if run.size() >= 2:
					c.draw_polyline(run, [TownBuildingPainter.SHADOW, STONE_SHADE.darkened(0.1), STONE, STONE_LIGHT][pass_index], [5.0, 5.5, 5.0, 1.4][pass_index])
				run = PackedVector2Array()
	var every: int = maxi(1, int(GreatWorkSites.WALL_TOWER_EVERY * 2.0))
	for index: int in range(0, count, every):
		if plan.wall_open[index] == 0 and built > 0.5:
			tower(c, plan.wall[index] * unit, height * 1.35, 5.0)
	for gate: Vector2 in plan.gates:
		var at: Vector2 = gate * unit
		tower(c, at - Vector2(6.5, 0.0), height * 1.6, 4.6)
		tower(c, at + Vector2(6.5, 0.0), height * 1.6, 4.6)
		c.draw_rect(Rect2(at + Vector2(-2.6, -height * 0.7), Vector2(5.2, height * 0.7 + 2.0)), TownMapStyle.COLOR_DOOR)

static func tower(c: CanvasItem, at: Vector2, height: float, radius: float) -> void:
	c.draw_circle(at + Vector2(3.0, 3.5), radius, TownBuildingPainter.SHADOW)
	c.draw_circle(at, radius, STONE_SHADE)
	c.draw_rect(Rect2(at + Vector2(-radius, -height), Vector2(radius * 2.0, height)), STONE_SHADE.lightened(0.08))
	c.draw_circle(at - Vector2(0.0, height), radius, STONE_LIGHT)
	c.draw_circle(at - Vector2(0.0, height), radius * 0.62, STONE)
