class_name ScarPainter
extends RefCounted

# What is left where a house was (TownScars), in the town's own ink. Each is given the plot it stands on, `r`, a tile across,
# whose near side is the street. TownQuartersLayer paints them once into its atlas; the old town's are drawn where they lie.

const CHAR: Color = Color(0.15, 0.12, 0.10)
const ASH: Color = Color(0.42, 0.39, 0.35)
const RUBBLE: Color = Color(0.56, 0.52, 0.46)
const WEED: Color = Color(0.47, 0.55, 0.28)
const FRESH: Color = Color(0.89, 0.74, 0.49)
const FRESH_ROOF: Color = Color(0.93, 0.82, 0.52)
const EARTH: Color = Color(0.47, 0.36, 0.25)

static func soot(c: CanvasItem, middle: Vector2, radius: Vector2, strength: float) -> void:
	for ring: int in 5:
		RegionMapLayer.draw_convex(c, TownInk.ring(middle, radius * (1.0 - ring * 0.17)), Color(CHAR, strength * 0.3))

# Walls burnt to shoulder height round a floor of ash, a fallen beam or two, and the chimney, which never burns.
static func shell(c: CanvasItem, r: Rect2, variant: int) -> void:
	var u: float = r.size.x / 24.0
	var w: float = TownInk.get_width({"lod": 2})
	soot(c, r.get_center() + Vector2(0.0, 3.0) * u, Vector2(17.0, 12.0) * u, 0.55)
	var floor_at: Rect2 = Rect2(r.position + Vector2(2.0, 7.0) * u, Vector2(20.0, 14.0) * u)
	TownInk.shape(c, TownInk.quad(floor_at), ASH.darkened(0.25), w)
	# The far wall stands highest, its top bitten by the fire.
	var tops: Array = [7.0, 9.5, 5.0, 8.0, 3.0] if variant == 0 else [3.0, 4.5, 8.5, 6.0, 9.0]
	var far: PackedVector2Array = PackedVector2Array([floor_at.position])
	for index: int in tops.size():
		far.append(floor_at.position + Vector2(floor_at.size.x * index / 4.0, -float(tops[index]) * u))
	far.append(floor_at.position + Vector2(floor_at.size.x, 0.0))
	TownInk.shape(c, far, CHAR.lightened(0.10), w)
	for side: int in 2:
		var x: float = floor_at.position.x if side == 0 else floor_at.end.x
		var high: float = float(tops[0 if side == 0 else -1]) * u
		TownInk.shape(c, PackedVector2Array([Vector2(x, floor_at.position.y - high), Vector2(x, floor_at.position.y), Vector2(x, floor_at.end.y), Vector2(x, floor_at.end.y - high * 0.35)]), CHAR.lightened(0.04), w)
	# The near wall is down to its sill, with a gap where the door was.
	TownInk.strokes(c, PackedVector2Array([Vector2(floor_at.position.x, floor_at.end.y), Vector2(floor_at.position.x + 8.0 * u, floor_at.end.y), Vector2(floor_at.position.x + 13.0 * u, floor_at.end.y), floor_at.end]), CHAR, 2.0 * u)
	var beams: PackedVector2Array = PackedVector2Array([Vector2(4.0, 9.0), Vector2(18.0, 18.5), Vector2(8.0, 19.0), Vector2(15.0, 8.0)] if variant == 0 else [Vector2(3.5, 17.0), Vector2(20.0, 11.0), Vector2(12.0, 8.0), Vector2(10.0, 20.0)])
	for index: int in beams.size():
		beams[index] = r.position + beams[index] * u
	TownInk.strokes(c, beams, CHAR.darkened(0.3), 1.5 * u)
	TownInk.chimney(c, r.position + Vector2(17.5 if variant == 0 else 6.5, 12.0) * u, 4.0 * u, 11.0 * u, true, false, {"lod": 2, "variant": 0.3})

# A plot cleared and not built on: the line of the walls in the grass, the hearthstone, weeds.
static func bare(c: CanvasItem, r: Rect2) -> void:
	var u: float = r.size.x / 24.0
	var w: float = TownInk.get_width({"lod": 2})
	RegionMapLayer.draw_convex(c, TownInk.ring(r.get_center() + Vector2(0.0, 2.5) * u, Vector2(12.5, 9.0) * u), Color(EARTH, 0.45))
	for index: int in 16:
		var along: float = float(index) / 16.0
		var side: int = int(along * 4.0)
		var on: float = along * 4.0 - side
		var at: Vector2 = [Vector2(3.0 + 18.0 * on, 7.0), Vector2(21.0, 7.0 + 13.0 * on), Vector2(21.0 - 18.0 * on, 20.0), Vector2(3.0, 20.0 - 13.0 * on)][side]
		if index % 5 != 3:
			TownInk.disc(c, r.position + at * u, Vector2(1.5, 1.1) * u, RUBBLE.darkened(0.12 * (index % 3)), w * 0.7)
	TownInk.crate(c, Rect2(r.position + Vector2(14.0, 10.5) * u, Vector2(4.6, 3.4) * u), 2.2 * u, RUBBLE.darkened(0.3), w * 0.8)
	for index: int in 9:
		var at: Vector2 = r.position + Vector2(4.5 + TownInk.luck(index, 1, 77) * 15.0, 9.0 + TownInk.luck(index, 2, 77) * 10.0) * u
		TownInk.strokes(c, PackedVector2Array([at, at + Vector2(-1.1, -2.8) * u, at, at + Vector2(0.1, -3.4) * u, at, at + Vector2(1.3, -2.6) * u]), WEED.darkened(0.15 * (index % 2)), 0.7 * u)

# Built since: pale new boards and yellow thatch among the greyed ones. The second is still a frame.
static func raw(c: CanvasItem, r: Rect2, variant: int) -> void:
	var u: float = r.size.x / 24.0
	var w: float = TownInk.get_width({"lod": 2})
	var state: Dictionary = {"lod": 2, "variant": 0.4, "material": "timber", "roofing": TownInk.THATCH}
	var plan: Rect2 = Rect2(r.position + Vector2(3.0, 9.0) * u, Vector2(18.0, 11.0) * u)
	if variant == 0:
		TownInk.raise(c, plan, FRESH_ROOF, FRESH, state, {"height": 7.0 * u, "rise": 5.5 * u, "over": 1.4 * u, "door": 0.5, "door_width": 3.6 * u, "windows": [0.2, 0.8]})
	else:
		TownInk.shape(c, TownInk.quad(plan), FRESH.darkened(0.25), w)
		var high: float = 8.0 * u
		var frame: PackedVector2Array = PackedVector2Array()
		for post: int in 4:
			var x: float = lerpf(plan.position.x, plan.end.x, post / 3.0)
			frame.append_array([Vector2(x, plan.end.y), Vector2(x, plan.end.y - high), Vector2(x, plan.position.y), Vector2(x, plan.position.y - high), Vector2(x, plan.end.y - high), Vector2(x, plan.get_center().y - high * 1.55), Vector2(x, plan.position.y - high), Vector2(x, plan.get_center().y - high * 1.55)])
		for rail: float in [plan.end.y - high, plan.position.y - high, plan.get_center().y - high * 1.55]:
			frame.append_array([Vector2(plan.position.x, rail), Vector2(plan.end.x, rail)])
		TownInk.strokes(c, frame, TownInk.INK, 1.9 * u)
		TownInk.strokes(c, frame, FRESH, 1.2 * u)
	# Boards for the next one.
	TownInk.crate(c, Rect2(r.position + Vector2(15.5, 21.0) * u, Vector2(7.0, 1.8) * u), 1.4 * u, FRESH.lightened(0.1), w * 0.7)

# Rows of mounds inside a low fence, each with its stake.
static func graves(c: CanvasItem, r: Rect2) -> void:
	var u: float = r.size.x / 24.0
	var w: float = TownInk.get_width({"lod": 2})
	RegionMapLayer.draw_convex(c, TownInk.quad(r.grow(-1.0 * u)), Color(WEED.darkened(0.25), 0.55))
	for row: int in 3:
		for index: int in 4:
			var at: Vector2 = r.position + Vector2(4.6 + index * 5.0 + 0.8 * TownInk.luck(index, row, 5), 7.0 + row * 6.0) * u
			TownInk.disc(c, at, Vector2(1.7, 2.2) * u, EARTH.lightened(0.10 * ((index + row) % 3)), w * 0.7)
			TownInk.strokes(c, PackedVector2Array([at - Vector2(0.0, 1.6) * u, at - Vector2(0.0, 4.8) * u, at - Vector2(1.1, 3.7) * u, at + Vector2(1.1, -3.7) * u]), TownMapStyle.COLOR_TIMBER_DARK, 0.65 * u)
	var posts: PackedVector2Array = PackedVector2Array([r.position + Vector2(1.0, 1.0) * u, Vector2(r.end.x - 1.0 * u, r.position.y + 1.0 * u), Vector2(r.end.x - 1.0 * u, r.position.y + 1.0 * u), r.end - Vector2(1.0, 1.0) * u, r.end - Vector2(1.0, 1.0) * u, Vector2(r.position.x + 14.0 * u, r.end.y - 1.0 * u), Vector2(r.position.x + 10.0 * u, r.end.y - 1.0 * u), Vector2(r.position.x + 1.0 * u, r.end.y - 1.0 * u), Vector2(r.position.x + 1.0 * u, r.end.y - 1.0 * u), r.position + Vector2(1.0, 1.0) * u])
	TownInk.strokes(c, posts, RUBBLE.darkened(0.25), 1.1 * u)
