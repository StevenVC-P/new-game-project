class_name CityPainter
extends RefCounted

# What only a city has, in the town's own ink (TownInk): houses of three floors standing wall to wall, great houses
# round a court, gardens behind the last streets, stalls on the square, and the few tall things a city is known by from
# far off (docs/CITY_QUARTERS.md, On the map). QuarterPlan says where each stands and why; TownQuartersLayer paints each
# once into its atlas.
#
# Every picture is given the plot it stands on, `r`, whose near side is the street, and rises from there.

const PLASTER: Array[Color] = [Color(0.86, 0.79, 0.64), Color(0.80, 0.68, 0.50), Color(0.88, 0.84, 0.74), Color(0.76, 0.60, 0.45)]
const ASHLAR: Color = Color(0.80, 0.76, 0.67)
const TILES: Array[Color] = [Color(0.66, 0.31, 0.20), Color(0.58, 0.27, 0.19), Color(0.71, 0.39, 0.25), Color(0.52, 0.30, 0.22)]
const CLOTH: Array[Color] = [Color(0.68, 0.25, 0.20), Color(0.86, 0.72, 0.36), Color(0.28, 0.42, 0.55), Color(0.44, 0.54, 0.32), Color(0.90, 0.86, 0.76)]

static func pane(c: CanvasItem, at: Vector2, size: Vector2, w: float) -> void:
	TownInk.shape(c, TownInk.quad(Rect2(at - size * 0.5, size)), TownMapStyle.COLOR_WINDOW, w)

# Windows in rows up a front: `floors` of them, `across` in each.
static func panes(c: CanvasItem, front: Rect2, floors: int, across: int, size: Vector2, w: float, from_floor: int = 0) -> void:
	for floor_up: int in range(from_floor, floors):
		for index: int in across:
			pane(c, Vector2(front.position.x + front.size.x * (index + 0.5) / across, front.end.y - front.size.y * (floor_up + 0.55) / floors), size, w)

# A house on a city street, its plot narrow and its floors many. The plain ones are of timber, each floor standing out
# over the one below, with the gable to the street; the fine ones of dressed stone under slate.
static func row_house(c: CanvasItem, r: Rect2, variant: int, fine: bool, season: int) -> void:
	var state: Dictionary = {"lod": 2, "variant": 0.13 + variant * 0.23, "season": season, "material": "dressed_stone" if fine else "timber", "roofing": TownInk.SLATE if fine else TownInk.TILE}
	var u: float = r.size.x / 24.0
	var w: float = TownInk.get_width(state)
	var gable: bool = (variant % 2 == 0) != fine
	var floors: int = 3 if variant != 1 else 2
	var tall: float = (5.4 * floors + (2.2 if variant == 2 else 0.0)) * u
	var wall: Color = ASHLAR.darkened(0.04 * variant) if fine else PLASTER[variant]
	var roof: Color = GreatWorkPainter.SLATE.lightened(0.05 * variant) if fine else TILES[variant]
	var plan: Rect2 = Rect2(r.position + Vector2(0.4, 9.0) * u, Vector2(23.2, 13.0) * u)
	TownInk.raise(c, plan, roof, wall, state, {"height": tall, "rise": (7.5 if gable else 4.4) * u, "over": 0.7 * u, "front": gable, "door": 0.25 if variant % 3 == 0 else 0.72, "door_width": 3.4 * u, "door_color": CLOTH[variant % 4].darkened(0.3)})
	var front: Rect2 = Rect2(Vector2(plan.position.x, plan.end.y - tall), Vector2(plan.size.x, tall))
	if not fine:
		for floor_up: int in range(1, floors):
			var y: float = front.end.y - front.size.y * floor_up / floors
			c.draw_rect(Rect2(front.position.x, y, front.size.x, 1.1 * u), Color(TownInk.INK, 0.30))
			c.draw_line(Vector2(front.position.x, y), Vector2(front.end.x, y), TownMapStyle.COLOR_TIMBER_DARK, 0.9 * u)
	panes(c, front, floors, 3, Vector2(2.9, 3.0) * u, w * 0.7, 1)
	if variant % 2 == 1:
		# A shop on the street, its shutter let down for a counter under an awning.
		var shop: Rect2 = Rect2(front.position + Vector2(front.size.x * 0.08, front.size.y - 5.0 * u), Vector2(9.0, 3.0) * u)
		TownInk.shape(c, TownInk.quad(shop), TownMapStyle.COLOR_WINDOW, w * 0.7)
		awning(c, Rect2(shop.position - Vector2(0.6, 1.6) * u, Vector2(10.2, 3.0) * u), CLOTH[variant], w)
	TownInk.chimney(c, Vector2(plan.end.x - 4.0 * u, plan.position.y - tall - 0.5 * u), 2.6 * u, 5.0 * u, not fine, variant == 2, state)

static func awning(c: CanvasItem, r: Rect2, color: Color, w: float) -> void:
	TownInk.shape(c, PackedVector2Array([r.position + Vector2(r.size.x * 0.06, 0.0), Vector2(r.end.x - r.size.x * 0.06, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), color, w * 0.8)
	for stripe: int in range(1, 6, 2):
		var x: float = r.position.x + r.size.x * stripe / 6.0
		c.draw_line(Vector2(x, r.position.y + 0.2), Vector2(x, r.end.y - 0.2), color.lightened(0.45), r.size.x / 9.0)

# A rich family's house: two wings and a gate round a court, two plots each way.
static func great_house(c: CanvasItem, r: Rect2, variant: int, season: int) -> void:
	var state: Dictionary = {"lod": 2, "variant": 0.3 + variant * 0.4, "season": season, "material": "dressed_stone" if variant == 0 else "brick", "roofing": TownInk.SLATE if variant == 0 else TownInk.TILE}
	var wall: Color = ASHLAR if variant == 0 else TownBuildingPainter.BRICK_WALL
	var roof: Color = GreatWorkPainter.SLATE if variant == 0 else TILES[1]
	var u: float = r.size.x / 48.0
	var w: float = TownInk.get_width(state)
	TownInk.shape(c, TownInk.quad(Rect2(r.position + Vector2(2.0, 15.0) * u, Vector2(44.0, 31.0) * u)), GreatWorkPainter.PAVING, w)
	var back: Rect2 = Rect2(r.position + Vector2(2.0, 12.0) * u, Vector2(44.0, 11.0) * u)
	TownInk.raise(c, back, roof, wall, state, {"height": 13.0 * u, "rise": 5.0 * u, "over": 1.0 * u, "door": 0.5, "door_width": 4.0 * u})
	panes(c, Rect2(back.position + Vector2(11.0, back.size.y / u - 13.0) * u, Vector2(22.0, 13.0) * u), 2, 4, Vector2(2.6, 3.4) * u, w * 0.7, 1)
	TownInk.bush(c, r.position + Vector2(24.0, 32.0) * u, 4.2 * u, TownBuildingPainter.LEAF[season], state)
	for side: int in 2:
		var wing: Rect2 = Rect2(r.position + Vector2(2.0 if side == 0 else 35.0, 20.0) * u, Vector2(11.0, 24.0) * u)
		TownInk.raise(c, wing, roof.darkened(0.05), wall, state, {"height": 11.0 * u, "rise": 6.0 * u, "over": 0.8 * u, "front": true})
		panes(c, Rect2(Vector2(wing.position.x, wing.end.y - 11.0 * u), Vector2(11.0, 11.0) * u), 2, 2, Vector2(2.4, 3.0) * u, w * 0.7)
	var gate: Rect2 = Rect2(r.position + Vector2(13.0, 43.5) * u, Vector2(22.0, 1.5) * u)
	TownInk.crate(c, Rect2(gate.position, Vector2(8.0 * u, gate.size.y)), 4.0 * u, wall, w)
	TownInk.crate(c, Rect2(gate.position + Vector2(14.0 * u, 0.0), Vector2(8.0 * u, gate.size.y)), 4.0 * u, wall, w)

# Behind the outer streets: beds and a fruit tree, or a tree and a hen yard.
static func garden(c: CanvasItem, r: Rect2, variant: int, season: int) -> void:
	var state: Dictionary = {"lod": 2, "variant": 0.2 + variant * 0.5, "season": season}
	var u: float = r.size.x / 24.0
	TownInk.ground(c, r.grow(-1.0 * u), GreatWorkPainter.LAWN.darkened(0.04), state)
	if variant == 0:
		TownBuildingPainter.garden_beds(c, Rect2(r.position + Vector2(3.0, 11.0) * u, Vector2(17.0, 9.0) * u), state)
		TownInk.bush(c, r.position + Vector2(17.0, 6.5) * u, 4.6 * u, TownBuildingPainter.LEAF[season], state)
	else:
		TownInk.bush(c, r.position + Vector2(7.5, 8.0) * u, 5.4 * u, TownBuildingPainter.LEAF[season], state)
		TownInk.bush(c, r.position + Vector2(17.5, 15.0) * u, 4.0 * u, TownBuildingPainter.LEAF[season].darkened(0.08), state)

static func stalls(c: CanvasItem, r: Rect2, variant: int, _season: int) -> void:
	var u: float = r.size.x / 24.0
	for index: int in 2:
		var stall: Rect2 = Rect2(r.position + Vector2(1.5 + index * 11.0, 7.0 + ((index + variant) % 2) * 5.0) * u, Vector2(9.5, 6.0) * u)
		c.draw_rect(Rect2(stall.position + Vector2(1.6, 2.4) * u, stall.size), RegionMapStyle.COLOR_SHADOW)
		TownInk.shape(c, TownInk.quad(Rect2(stall.position + Vector2(0.8, 4.0) * u, Vector2(8.0, 3.6) * u)), TownMapStyle.COLOR_TIMBER, 0.28)
		awning(c, stall, CLOTH[(variant * 2 + index) % CLOTH.size()], 0.32)

# --- What a quarter is known by ----------------------------------------------------------------------------------------

# `foot` is the middle of its near side; `t` is a tile.
static func mark(c: CanvasItem, kind: String, foot: Vector2, t: float, season: int) -> void:
	var state: Dictionary = {"lod": 2, "variant": 0.41, "season": season, "material": "dressed_stone", "roofing": TownInk.SLATE}
	var w: float = TownInk.get_width(state)
	match kind:
		"temple":
			var nave: Rect2 = Rect2(foot + Vector2(-0.75, -1.25) * t, Vector2(2.1, 1.2) * t)
			TownInk.raise(c, nave, GreatWorkPainter.LEAD, ASHLAR, state, {"height": 0.95 * t, "rise": 0.75 * t, "over": 0.06 * t})
			for bay: int in 5:
				GreatWorkPainter.lancet(c, Vector2(lerpf(nave.position.x, nave.end.x, (bay + 0.6) / 5.2), nave.end.y - 0.16 * t), Vector2(0.16, 0.56) * t)
			var tower: Rect2 = Rect2(foot + Vector2(-1.45, -1.0) * t, Vector2(0.85, 0.85) * t)
			GreatWorkPainter.square_tower(c, tower, 1.9 * t, ASHLAR.lightened(0.05))
			GreatWorkPainter.spire(c, Rect2(tower.position - Vector2(0.0, 1.9 * t), tower.size).grow(-0.05 * t), 1.55 * t, GreatWorkPainter.SLATE)
			c.draw_circle(tower.get_center() - Vector2(0.0, 3.5 * t), 0.07 * t, GreatWorkPainter.GILT)
			GreatWorkPainter.lancet(c, Vector2(tower.get_center().x, tower.end.y - 1.15 * t), Vector2(0.2, 0.45) * t)
			GreatWorkPainter.lancet(c, Vector2(tower.get_center().x, tower.end.y), Vector2(0.34, 0.6) * t, TownMapStyle.COLOR_DOOR)
		"market_hall":
			# Open below, where the scales stand, and a long room above.
			var hall: Rect2 = Rect2(foot + Vector2(-1.3, -1.2) * t, Vector2(2.6, 1.15) * t)
			TownInk.raise(c, hall, TILES[0], PLASTER[2], state.merged({"material": "timber", "roofing": TownInk.TILE}, true), {"height": 1.35 * t, "rise": 0.8 * t, "over": 0.1 * t})
			for bay: int in 5:
				var arch: Vector2 = Vector2(lerpf(hall.position.x, hall.end.x, (bay + 0.5) / 5.0), hall.end.y)
				GreatWorkPainter.lancet(c, arch, Vector2(0.38, 0.62) * t, Color(0.19, 0.15, 0.12))
				pane(c, arch - Vector2(0.0, 0.95 * t), Vector2(0.2, 0.26) * t, w * 0.7)
			turret(c, Vector2(hall.get_center().x, hall.position.y - 1.55 * t), t * 0.9, w)
		"guildhall":
			var hall: Rect2 = Rect2(foot + Vector2(-1.0, -1.3) * t, Vector2(2.0, 1.25) * t)
			var brick: Dictionary = state.merged({"material": "brick", "roofing": TownInk.TILE}, true)
			TownInk.raise(c, hall, TILES[1], TownBuildingPainter.BRICK_WALL, brick, {"height": 1.5 * t, "rise": 1.0 * t, "over": 0.05 * t, "front": true})
			stepped_gable(c, Vector2(hall.get_center().x, hall.end.y - 1.5 * t), hall.size.x, 1.1 * t, TownBuildingPainter.BRICK_WALL, w)
			panes(c, Rect2(Vector2(hall.position.x, hall.end.y - 1.5 * t), Vector2(hall.size.x, 1.5 * t)), 3, 5, Vector2(0.18, 0.28) * t, w * 0.7, 1)
			GreatWorkPainter.lancet(c, Vector2(hall.get_center().x, hall.end.y), Vector2(0.5, 0.62) * t, TownMapStyle.COLOR_DOOR)
			for side: int in 2:
				var pole: Vector2 = Vector2(hall.position.x + hall.size.x * (0.18 + 0.64 * side), hall.end.y - 0.85 * t)
				TownInk.shape(c, PackedVector2Array([pole, pole + Vector2(0.26, 0.0) * t, pole + Vector2(0.26, 0.5) * t, pole + Vector2(0.13, 0.4) * t, pole + Vector2(0.0, 0.5) * t]), CLOTH[side * 2], w * 0.7)
		"belfry":
			# The town's bell and its watch, the tallest thing in it.
			var tower: Rect2 = Rect2(foot + Vector2(-0.6, -1.1) * t, Vector2(1.2, 1.1) * t)
			GreatWorkPainter.square_tower(c, tower, 2.5 * t, ASHLAR.darkened(0.05))
			for floor_up: int in 3:
				GreatWorkPainter.lancet(c, Vector2(tower.get_center().x, tower.end.y - (0.75 + floor_up * 0.6) * t), Vector2(0.18, 0.36) * t)
			GreatWorkPainter.lancet(c, Vector2(tower.get_center().x, tower.end.y), Vector2(0.36, 0.56) * t, TownMapStyle.COLOR_DOOR)
			var lantern: Rect2 = Rect2(tower.position + Vector2(0.24, 0.24) * t - Vector2(0.0, 2.5 * t), Vector2(0.72, 0.62) * t)
			GreatWorkPainter.square_tower(c, lantern, 0.6 * t, ASHLAR)
			GreatWorkPainter.lancet(c, Vector2(lantern.get_center().x, lantern.end.y - 0.06 * t), Vector2(0.34, 0.44) * t, Color(0.2, 0.16, 0.12))
			GreatWorkPainter.spire(c, Rect2(lantern.position - Vector2(0.0, 0.6 * t), lantern.size), 0.75 * t, Color(0.35, 0.50, 0.44))
			TownInk.disc(c, Vector2(tower.get_center().x, tower.end.y - 2.28 * t), Vector2(0.2, 0.2) * t, GreatWorkPainter.GILT, w * 0.8)
		"inn":
			var inn_state: Dictionary = state.merged({"material": "timber", "roofing": TownInk.TILE}, true)
			TownInk.raise(c, Rect2(foot + Vector2(-1.25, -1.5) * t, Vector2(2.5, 0.8) * t), TILES[3], PLASTER[0], inn_state, {"height": 0.95 * t, "rise": 0.5 * t, "over": 0.06 * t})
			TownInk.shape(c, TownInk.quad(Rect2(foot + Vector2(-0.45, -0.75) * t, Vector2(1.7, 0.72) * t)), TownMapStyle.COLOR_EARTH, w)
			var wing: Rect2 = Rect2(foot + Vector2(-1.25, -1.0) * t, Vector2(0.95, 0.95) * t)
			TownInk.raise(c, wing, TILES[2], PLASTER[0], inn_state, {"height": 0.95 * t, "rise": 0.5 * t, "over": 0.05 * t, "front": true, "door": 0.5, "door_width": 0.26 * t})
			panes(c, Rect2(Vector2(wing.position.x, wing.end.y - 0.95 * t), Vector2(wing.size.x, 0.95 * t)), 2, 3, Vector2(0.14, 0.17) * t, w * 0.7, 1)
			TownInk.crate(c, Rect2(foot + Vector2(0.55, -0.4) * t, Vector2(0.5, 0.22) * t), 0.16 * t, TownMapStyle.COLOR_TIMBER, w)

static func turret(c: CanvasItem, foot: Vector2, t: float, w: float) -> void:
	var body: Rect2 = Rect2(foot + Vector2(-0.18, -0.45) * t, Vector2(0.36, 0.45) * t)
	TownInk.shape(c, TownInk.quad(body), PLASTER[2], w)
	pane(c, body.get_center(), Vector2(0.14, 0.24) * t, w * 0.7)
	TownInk.shape(c, PackedVector2Array([Vector2(body.get_center().x, body.position.y - 0.55 * t), Vector2(body.end.x + 0.06 * t, body.position.y), Vector2(body.position.x - 0.06 * t, body.position.y)]), GreatWorkPainter.SLATE, w)

static func stepped_gable(c: CanvasItem, foot: Vector2, wide: float, tall: float, color: Color, w: float) -> void:
	var points: PackedVector2Array = [foot + Vector2(-wide * 0.5, 0.0)]
	var steps: int = 5
	for step: int in steps:
		var x: float = -wide * 0.5 * (1.0 - float(step) / steps)
		points.append(foot + Vector2(x, -tall * (step + 0.6) / steps))
		points.append(foot + Vector2(x + wide * 0.5 / steps, -tall * (step + 0.6) / steps))
	for index: int in range(points.size() - 1, -1, -1):
		points.append(Vector2(foot.x * 2.0 - points[index].x, points[index].y))
	c.draw_colored_polygon(points, color)
	TownInk.outline(c, points, w)
