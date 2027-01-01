class_name GreatWorkSites
extends RefCounted

# Where a town's great works stand on the map (GreatWorks; docs/LAWS.md). Part of laying out the quarters
# (QuarterPlan), on its worker thread: roads are laid first, then the works take their ground, then lanes and homes fit
# round them. Water works look for the bank nearest their quarter's green; the rest stand beside the green.
#
# Each site: {"id", "quarter" (index in the plan), "at", "to"} in tiles. "to" is the far bank of a bridge, the end of a
# quay, or where a conduit comes in from the hills.

# Half the ground a hall takes, in the plan's half-tile cells, and its size in tiles.
const HALL_CELLS: int = 6
const HALL_SIZE: Vector2 = Vector2(6.0, 5.0)
const HALLS: Array[String] = ["shrine", "granary", "college"]
const WALL_REACH: float = 26.0
const WALL_CORE_ROOM: float = 1.5
const WALL_TOWER_EVERY: float = 9.0
const BANK_REACH: int = 64
const BRIDGE_LONGEST: int = 16
const QUAY_LENGTH: float = 5.0

static func place(plan: QuarterPlan, ways: Array[PackedVector2Array]) -> void:
	for index: int in plan.quarters.size():
		for id: String in plan.quarters[index].get("works", []):
			var site: Dictionary = {}
			if id in HALLS:
				site = find_hall(plan, index)
			elif id == "bridge":
				site = find_bridge(plan, plan.centers[index])
			elif id == "quay":
				site = find_quay(plan, plan.centers[index])
			elif id == "conduit":
				site = find_conduit(plan, index)
			if not site.is_empty():
				site.merge({"id": id, "quarter": index})
				plan.works.append(site)
	raise_walls(plan, ways + plan.spurs)

# Beside the green, on the side with the most open ground, clear of the road in.
static func find_hall(plan: QuarterPlan, index: int) -> Dictionary:
	var center: Vector2 = plan.centers[index]
	for ring: int in 6:
		for turn: int in 12:
			var angle: float = TAU * (turn + plan.roll(index, 9100, 0)) / 12.0
			var point: Vector2 = (center + Vector2.from_angle(angle) * (6.0 + ring * 1.5)).snapped(Vector2(0.5, 0.5))
			if not plan.is_free(point, HALL_CELLS) or not plan.is_owned(point, index):
				continue
			var dry: bool = true
			for corner: int in 9:
				dry = dry and plan.can_build(point + Vector2(corner % 3 - 1, corner / 3 - 1) * HALL_SIZE * 0.5, true)
			if dry:
				plan.take(point, HALL_CELLS, QuarterPlan.BUILT)
				return {"at": point, "to": point}
	return {}

static func is_water(plan: QuarterPlan, point: Vector2) -> bool:
	return plan.is_on_land_shown(point) and plan.flag_at(point) & QuarterPlan.WATER != 0

# The dry tile nearest `center` with water beside it, and the way the water lies.
static func find_banks(plan: QuarterPlan, center: Vector2) -> Array[Dictionary]:
	var banks: Array[Dictionary] = []
	for ring: int in range(2, BANK_REACH):
		var steps: int = ring * 6
		for step: int in steps:
			var point: Vector2 = center + Vector2.from_angle(TAU * step / steps) * ring
			if is_water(plan, point) or plan.is_in_core(point) or not plan.is_on_land_shown(point):
				continue
			for turn: int in 8:
				var heading: Vector2 = Vector2.from_angle(TAU * turn / 8.0)
				if is_water(plan, point + heading * 1.2) and is_water(plan, point + heading * 2.4):
					banks.append({"at": point, "heading": heading})
		if banks.size() > 40:
			break
	return banks

# Square to the shore at a point, out over the water.
static func face_water(plan: QuarterPlan, at: Vector2) -> Vector2:
	var pull: Vector2 = Vector2.ZERO
	for step: int in 81:
		var near: Vector2 = Vector2(step % 9 - 4, step / 9 - 4)
		pull += near if is_water(plan, at + near) else -near
	return pull.normalized()

# The shortest crossing near the quarter; between equals, the nearest. Straight over, or it would only cut off the
# corner of a bend.
static func find_bridge(plan: QuarterPlan, center: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var shortest: float = INF
	for bank: Dictionary in find_banks(plan, center):
		var heading: Vector2 = face_water(plan, bank["at"])
		if heading.dot(bank["heading"]) < 0.7:
			continue
		for step: int in range(3, BRIDGE_LONGEST * 2):
			var over: Vector2 = bank["at"] + heading * (step * 0.5)
			if is_water(plan, over):
				continue
			var cost: float = step + (bank["at"] as Vector2).distance_to(center) * 0.25
			if plan.is_on_land_shown(over) and cost < shortest and heading.dot(face_water(plan, over)) < -0.6:
				shortest = cost
				best = {"at": bank["at"] - heading, "to": over + heading}
			break
	if not best.is_empty():
		var line: Vector2 = best["to"] - best["at"]
		for step: int in int(line.length() * 2.0) + 1:
			plan.take(best["at"] + line.normalized() * step * 0.5, 1, QuarterPlan.STREET)
		lead_to(plan, best, center)
	return best

# A road from the quarter's green to its bridge, bent round water and the other works, and a little way on beyond it.
static func lead_to(plan: QuarterPlan, site: Dictionary, center: Vector2) -> void:
	var from: Vector2 = site["at"]
	var ahead: Vector2 = (site["to"] - from).normalized()
	var across: Vector2 = (center - from).orthogonal().normalized()
	var steps: int = maxi(2, int(from.distance_to(center) * 2.0))
	for bend: float in [2.0, -2.0, 5.0, -5.0, 9.0, -9.0, 14.0, -14.0]:
		var line: PackedVector2Array = PackedVector2Array()
		for step: int in steps + 1:
			var part: float = float(step) / steps
			line.append(from.lerp(center, part) + across * bend * sin(part * PI))
		if Array(line).any(func(point: Vector2) -> bool: return is_water(plan, point) or plan.is_in_core(point) or plan.taken_at(point) == QuarterPlan.BUILT):
			continue
		for point: Vector2 in line:
			plan.lay_way(point)
		plan.spurs.append(line)
		break
	var beyond: PackedVector2Array = PackedVector2Array()
	for step: int in 15:
		var point: Vector2 = site["to"] + ahead.rotated(sin(step * 0.3) * 0.3) * step * 0.5
		if is_water(plan, point) or not plan.is_on_land_shown(point) or plan.taken_at(point) == QuarterPlan.BUILT:
			break
		beyond.append(point)
	if beyond.size() > 4:
		for point: Vector2 in beyond:
			plan.lay_way(point)
		plan.spurs.append(beyond)

static func find_quay(plan: QuarterPlan, center: Vector2) -> Dictionary:
	for bank: Dictionary in find_banks(plan, center):
		var heading: Vector2 = face_water(plan, bank["at"])
		var at: Vector2 = bank["at"]
		while is_water(plan, at + heading * 0.5) == false and at.distance_to(bank["at"]) < 4.0:
			at += heading * 0.5
		var along: Vector2 = heading.orthogonal()
		var places: Array = range(-3, 4).map(func(step: int) -> Vector2: return at + along * step - heading * 0.8)
		if places.any(func(point: Vector2) -> bool: return not plan.is_on_land_shown(point) or plan.taken_at(point) == QuarterPlan.BUILT) or not [-2.6, 0.0, 2.6].all(func(step: float) -> bool: return is_water(plan, at + along * step + heading * QUAY_LENGTH)):
			continue
		for point: Vector2 in places:
			plan.take(point, 2, QuarterPlan.BUILT)
			plan.take(point + heading * 2.0, 2, QuarterPlan.BUILT)
		return {"at": at, "to": at + heading * QUAY_LENGTH}
	return {}

# In from the open country behind the quarter, to a fountain beside the green.
static func find_conduit(plan: QuarterPlan, index: int) -> Dictionary:
	var center: Vector2 = plan.centers[index]
	var out: Vector2 = (center - Vector2(QuarterPlan.CHUNK) * 0.5).normalized()
	var from: Vector2 = center + out.rotated((plan.roll(index, 9200, 0) - 0.5) * 0.8) * 34.0
	from = from.clamp(Vector2(plan.origin) + Vector2.ONE, Vector2(plan.origin + plan.size) - Vector2.ONE)
	var at: Vector2 = center + (from - center).normalized() * 3.0
	plan.take(at, 1, QuarterPlan.BUILT)
	# Lanes run under its arches, but no home stands there.
	var steps: int = int(from.distance_to(at) * 2.0)
	for step: int in steps:
		var point: Vector2 = at.lerp(from, float(step) / steps)
		for beside: Vector2 in [Vector2.ZERO, Vector2(0.0, 0.5), Vector2(0.0, -0.5), Vector2(0.5, 0.0), Vector2(-0.5, 0.0)]:
			if plan.taken_at(point + beside) == QuarterPlan.FREE:
				plan.take(point + beside, 0, QuarterPlan.WALL)
	return {"at": at, "to": from}

# Round the core and the quarters that stood when they were begun, in one line, with a gate at every road through it and
# one on each side of the town.
# Lanes may run under it, but no home stands in it.
static func raise_walls(plan: QuarterPlan, ways: Array[PackedVector2Array]) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for index: int in plan.quarters.size():
		if not bool(plan.quarters[index].get("walled", false)):
			continue
		for step: int in 24:
			points.append(plan.centers[index] + Vector2.from_angle(TAU * step / 24.0) * WALL_REACH)
	if points.is_empty():
		return
	var core: Rect2 = Rect2(Vector2.ZERO, Vector2(QuarterPlan.CHUNK)).grow(WALL_CORE_ROOM)
	points.append_array(PackedVector2Array([core.position, Vector2(core.end.x, core.position.y), core.end, Vector2(core.position.x, core.end.y)]))
	var room: Rect2 = Rect2(Vector2(plan.origin), Vector2(plan.size)).grow(-1.0)
	for index: int in points.size():
		points[index] = points[index].clamp(room.position, room.end)
	var hull: PackedVector2Array = Geometry2D.convex_hull(points)
	for corner: int in hull.size() - 1:
		var line: Vector2 = hull[corner + 1] - hull[corner]
		var steps: int = maxi(1, int(line.length() * 2.0))
		for step: int in steps:
			var point: Vector2 = hull[corner] + line * step / steps
			plan.wall.append(point)
			plan.wall_open.append(1 if is_water(plan, point) else 0)
			if plan.taken_at(point) == QuarterPlan.FREE:
				plan.take(point, 0, QuarterPlan.WALL)
	for way: PackedVector2Array in ways:
		for step: int in range(1, way.size()):
			if Geometry2D.is_point_in_polygon(way[step], hull) != Geometry2D.is_point_in_polygon(way[step - 1], hull):
				plan.gates.append(way[step])
	var middle: Vector2 = Vector2(QuarterPlan.CHUNK) * 0.5
	for side: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
		var best: int = -1
		for index: int in plan.wall.size():
			if plan.wall_open[index] == 0 and (best < 0 or (plan.wall[index] - middle).normalized().dot(side) > (plan.wall[best] - middle).normalized().dot(side)):
				best = index
		if best >= 0 and not Array(plan.gates).any(func(gate: Vector2) -> bool: return gate.distance_to(plan.wall[best]) < 12.0):
			plan.gates.append(plan.wall[best])
