class_name TownConstructionPainter
extends RefCounted

# What is being built, and what the town keeps its goods in, as miniatures in the town map's
# style (TownBuildingPainter): staked plots, building sites that fill with stacked materials and
# then rise as timber frames, scaffolding around an upgrade, fences round fields, and the founders'
# stockpile.

const STAKE: Color = Color(0.78, 0.66, 0.44)
const STRING_LINE: Color = Color(0.94, 0.90, 0.78, 0.8)
const CLEARED: Color = Color(0.56, 0.46, 0.32, 0.7)
const PLOT_FILL: Color = Color(0.96, 0.90, 0.66, 0.22)
const SACK: Color = Color(0.80, 0.72, 0.52)
const CRATE: Color = Color(0.58, 0.42, 0.26)
const SHADOW_FLOOR: Color = Color(0.24, 0.17, 0.10, 0.35)

static func stake(c: CanvasItem, point: Vector2, s: float) -> void:
	c.draw_line(point + Vector2(s * 0.3, s * 0.4), point + Vector2(s * 0.9, s * 1.0), TownBuildingPainter.SHADOW, s * 0.5)
	c.draw_circle(point, s * 0.45, TownMapStyle.COLOR_TIMBER_DARK)
	c.draw_circle(point, s * 0.28, STAKE)

# A residential plot: stakes at the corners and a string line around the land.
static func plot(c: CanvasItem, r: Rect2, claimed: bool) -> void:
	var area: Rect2 = r.grow(-1.0)
	c.draw_colored_polygon(TownBuildingPainter.soft_rect(area, 1.0), CLEARED if claimed else PLOT_FILL)
	var corners: PackedVector2Array = PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y), area.position])
	c.draw_polyline(corners, STRING_LINE, 0.6)
	for i in range(4):
		stake(c, corners[i], 1.5)

# A building site. Supplying: cleared and staked ground with the materials piling up. Building:
# a timber frame rising with progress, its rafters closing in toward the end.
static func site(c: CanvasItem, r: Rect2, supply: float, progress: float, lod: int) -> void:
	var area: Rect2 = r.grow(-1.0)
	TownInk.ground(c, area, Color(CLEARED, 0.9), {"lod": lod, "variant": fposmod(r.position.x * 0.37 + r.position.y * 0.61, 1.0)})
	var corners: PackedVector2Array = PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y), area.position])
	if progress < 0.3:
		c.draw_polyline(corners, STRING_LINE, 0.25)
		for i in range(4):
			stake(c, corners[i], 0.9)
	if progress > 0.0:
		frame(c, TownBuildingPainter.plan(r, 3.0, 9.0, 18.0, 8.5), TownBuildingPainter.unit(r), progress, lod)
	# Materials in front of it: logs, sawn planks, and stone for the footings, more as they arrive.
	var u: float = TownBuildingPainter.unit(r)
	if supply > 0.0:
		TownBuildingPainter.log_pile(c, TownBuildingPainter.spot(r, 2.6, 19.0), 2 + int(supply > 0.5), 1 + int(supply > 0.75), u)
	if supply > 0.35:
		TownBuildingPainter.planks(c, TownBuildingPainter.spot(r, 10.0, 18.4), u, 0.3)
	if supply > 0.6:
		TownBuildingPainter.blocks(c, TownBuildingPainter.spot(r, 18.6, 18.8), 2, 2, Vector2(1.7, 1.2) * u, 0.2 * u, TownBuildingPainter.STONE_WALL)

# A timber with an inked edge.
static func beam(c: CanvasItem, from: Vector2, to: Vector2, color: Color, w: float) -> void:
	c.draw_line(from, to, TownInk.INK, w + 0.45)
	c.draw_line(from, to, color, w)

# The bones of the house that will stand here (TownInk.raise): posts, then plates, then rafters, as progress grows.
static func frame(c: CanvasItem, plan: Rect2, u: float, progress: float, lod: int) -> void:
	var timber: Color = TownMapStyle.COLOR_LOG_END.darkened(0.08)
	var w: float = maxf(0.5, u * 0.7)
	var tall: float = 5.0 * u * clampf(progress / 0.3, 0.25, 1.0)
	var up: Vector2 = Vector2(0.0, -tall)
	var ends: Array[Vector2] = [plan.position, Vector2(plan.end.x, plan.position.y), Vector2(plan.position.x, plan.end.y), plan.end]
	c.draw_rect(plan, SHADOW_FLOOR)
	TownInk.outline(c, TownInk.quad(plan), 0.4)
	var plates: float = clampf((progress - 0.3) / 0.3, 0.0, 1.0)
	var rafters: int = int(round(clampf((progress - 0.6) / 0.4, 0.0, 1.0) * 6.0))
	var ridge: float = plan.get_center().y - tall - 3.4 * u
	for row in range(2):
		var west: Vector2 = ends[row * 2]
		var east: Vector2 = ends[row * 2 + 1]
		for post in range(4):
			var foot: Vector2 = west.lerp(east, post / 3.0)
			beam(c, foot, foot + up, timber.darkened(0.2 * (1 - row)), w)
		if plates > 0.0:
			beam(c, west + up, west.lerp(east, plates) + up, timber.darkened(0.2 * (1 - row)), w)
		if row == 0:
			if plates >= 1.0:
				beam(c, ends[0] + up, ends[2] + up, timber.darkened(0.1), w)
				beam(c, ends[1] + up, ends[3] + up, timber.darkened(0.1), w)
			if rafters > 0:
				for i in range(rafters + 1):
					var x: float = lerpf(plan.position.x, plan.end.x, i / 6.0)
					beam(c, Vector2(x, plan.position.y - tall), Vector2(x, ridge), timber.darkened(0.2), w * 0.7)
				beam(c, Vector2(plan.position.x, ridge), Vector2(plan.end.x, ridge), TownMapStyle.COLOR_TIMBER, w)
	if rafters > 0:
		for i in range(rafters + 1):
			var x: float = lerpf(plan.position.x, plan.end.x, i / 6.0)
			beam(c, Vector2(x, plan.end.y - tall), Vector2(x, ridge), timber, w * 0.7)
	if lod >= 1:
		# A ladder against the front wall.
		var foot: Vector2 = Vector2(lerpf(plan.position.x, plan.end.x, 0.72), plan.end.y + 1.6 * u)
		var head: Vector2 = Vector2(1.2 * u, -tall - 1.6 * u)
		var rungs: PackedVector2Array = PackedVector2Array([foot, foot + head, foot + Vector2(1.6 * u, 0.0), foot + head + Vector2(1.6 * u, 0.0)])
		for i in range(1, 5):
			rungs.append_array([foot + head * i / 5.0, foot + head * i / 5.0 + Vector2(1.6 * u, 0.0)])
		TownInk.strokes(c, rungs, TownMapStyle.COLOR_TIMBER_DARK, 0.35)

# Scaffolding poles around a building being upgraded in place, the more the further along.
static func scaffold(c: CanvasItem, r: Rect2, progress: float) -> void:
	var area: Rect2 = r.grow(-0.6)
	var timber: Color = TownMapStyle.COLOR_LOG_END
	var poles: int = 2 + int(progress * 4.0)
	for i in range(poles):
		var t: float = float(i) / float(max(1, poles - 1))
		for y: float in [area.position.y + area.size.y * 0.15, area.end.y - area.size.y * 0.2]:
			var point: Vector2 = Vector2(area.position.x + area.size.x * t, y)
			c.draw_circle(point + Vector2(0.4, 0.5), 0.5, TownBuildingPainter.SHADOW)
			c.draw_circle(point, 0.45, timber.darkened(0.25))
	c.draw_line(Vector2(area.position.x, area.position.y + area.size.y * 0.15), Vector2(area.end.x, area.position.y + area.size.y * 0.15), timber, 0.35)
	c.draw_line(Vector2(area.position.x, area.end.y - area.size.y * 0.2), Vector2(area.end.x, area.end.y - area.size.y * 0.2), timber, 0.35)

# A post-and-rail fence round a field, with a gap on its south side for the family's gate.
# progress below 1 draws the posts set so far and no rails.
static func fence(c: CanvasItem, r: Rect2, progress: float) -> void:
	var area: Rect2 = r.grow(-0.5)
	var corners: Array[Vector2] = [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]
	var timber: Color = TownMapStyle.COLOR_TIMBER_DARK
	var gate: float = area.size.x * 0.12
	var posts_per_side: int = maxi(2, int(area.size.x / 4.0))
	var total: int = posts_per_side * 4
	var standing: int = total if progress >= 1.0 else int(progress * float(total))
	var drawn: int = 0
	for side in range(4):
		var a: Vector2 = corners[side]
		var b: Vector2 = corners[(side + 1) % 4]
		if progress >= 1.0:
			if side == 2:
				# South side, drawn east to west: rails on both sides of the gate.
				var middle: Vector2 = (a + b) * 0.5
				c.draw_line(a, middle + Vector2(gate, 0.0), timber, 0.35)
				c.draw_line(middle - Vector2(gate, 0.0), b, timber, 0.35)
			else:
				c.draw_line(a, b, timber, 0.35)
		for i in range(posts_per_side):
			if drawn >= standing:
				return
			var point: Vector2 = a.lerp(b, float(i) / float(posts_per_side))
			c.draw_circle(point + Vector2(0.3, 0.35), 0.42, TownBuildingPainter.SHADOW)
			c.draw_circle(point, 0.38, STAKE.darkened(0.2))
			drawn += 1

# The founders' stockpile: sacks, crates, and a log stack under the open sky.
static func stockpile(c: CanvasItem, r: Rect2, lod: int) -> void:
	var u: float = TownBuildingPainter.unit(r)
	var w: float = TownInk.INK_WIDTH[clampi(lod, 0, 2)]
	TownBuildingPainter.yard(c, r, {"lod": lod, "variant": 0.4}, 0.8)
	TownBuildingPainter.log_pile(c, TownBuildingPainter.spot(r, 2.4, 3.6), 4, 3, 1.0 * u, w)
	TownBuildingPainter.planks(c, TownBuildingPainter.spot(r, 3.0, 12.0), u, w)
	TownInk.crate(c, TownBuildingPainter.plan(r, 13.4, 5.4, 4.4, 3.4), 2.6 * u, CRATE, w)
	TownInk.crate(c, TownBuildingPainter.plan(r, 18.2, 6.4, 3.4, 2.8), 2.0 * u, CRATE.lightened(0.1), w)
	TownInk.crate(c, TownBuildingPainter.plan(r, 15.2, 9.6, 3.4, 2.6), 2.0 * u, CRATE.darkened(0.1), w)
	for i in range(2):
		var barrel: Vector2 = TownBuildingPainter.spot(r, 19.4 + 0.6 * i, 14.0 + 3.6 * i)
		TownInk.disc(c, barrel, Vector2(1.5, 1.9) * u, TownMapStyle.COLOR_TIMBER, w, 0.6 * u)
		TownInk.disc(c, barrel - Vector2(0.0, 1.1 * u), Vector2(1.3, 0.8) * u, TownMapStyle.COLOR_TIMBER.lightened(0.18), w)
	TownBuildingPainter.sacks(c, TownBuildingPainter.spot(r, 6.4, 19.4), u, w)
	TownBuildingPainter.sacks(c, TownBuildingPainter.spot(r, 12.4, 20.4), u, w)
