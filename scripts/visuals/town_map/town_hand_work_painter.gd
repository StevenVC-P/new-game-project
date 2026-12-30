class_name TownHandWorkPainter
extends RefCounted

# Hand work (BuildingTiers, tier 0): what a family does before it can build a workshop. No walls and no chimney, only the
# work itself on trodden ground, with at most a lean-to over it, so a workshop raised in its place is plain to see.
# Laid out on the 24 by 24 grid of TownBuildingPainter. (The hut, garden, gatherers' camp and mender are drawn there.)

const DRAWN: Array[String] = ["fish_weir", "snare_line", "grazing_pen", "stone_pit", "clay_pit", "hand_loom", "firing_pit", "smelting_hearth", "ore_pit", "charcoal_clamp", "whittling_bench", "hide_rack", "hand_quern", "coal_pit", "casting_pit", "stone_bench", "lime_clamp"]

const CLAY: Color = Color(0.62, 0.43, 0.30)
const ORE: Color = Color(0.54, 0.32, 0.22)
const COAL: Color = Color(0.15, 0.14, 0.14)
const BRUSH: Color = Color(0.50, 0.46, 0.27)

static func draw(c: CanvasItem, r: Rect2, state: Dictionary, work: String) -> void:
	var u: float = TownBuildingPainter.unit(r)
	var w: float = TownInk.get_width(state)
	var busy: bool = TownBuildingPainter.is_working(state)
	var lod: int = int(state.get("lod", 0))
	TownBuildingPainter.yard(c, r, state, 0.6)
	match work:
		"fish_weir":
			lean_to(c, r, state, 3.0, 4.0, 8.0)
			TownTradePainter.put(c, "fish", TownBuildingPainter.spot(r, 17.0, 11.0), u, state)
			# Panels of woven stakes, and the baskets the fish swim into.
			for panel: int in 2:
				TownBuildingPainter.hurdles(c, TownBuildingPainter.plan(r, 3.0, 15.0 + panel * 3.6, 9.0, 1.6), state)
			for trap: int in 2:
				var tip: Vector2 = TownBuildingPainter.spot(r, 15.0 + trap * 4.4, 20.6)
				TownInk.shape(c, TownTradePainter.poly(tip, u, [-1.6, -1.6, 1.6, -1.6, 0.4, 2.0, -0.4, 2.0]), TownMapStyle.COLOR_LOG_END.darkened(0.12), w * 0.8)
				TownInk.strokes(c, TownTradePainter.poly(tip, u, [-1.3, -0.6, 1.3, -0.6, -0.9, 0.5, 0.9, 0.5]), TownMapStyle.COLOR_TIMBER_DARK, 0.26)
		"snare_line":
			lean_to(c, r, state, 3.0, 4.4, 9.0)
			TownBuildingPainter.stretched_hide(c, TownBuildingPainter.plan(r, 15.6, 4.6, 4.6, 6.0), state)
			# Hoops of cord on bent sticks, and the morning's catch on a pole.
			for snare: int in 4:
				var peg: Vector2 = TownBuildingPainter.spot(r, 4.0 + snare * 3.4, 20.4 - (snare % 2) * 1.4)
				c.draw_line(peg, peg + Vector2(0.6, -3.0) * u, TownMapStyle.COLOR_TIMBER_DARK, 0.5)
				c.draw_arc(peg + Vector2(1.5, -1.0) * u, 0.9 * u, 0.0, TAU, 10, TownMapStyle.COLOR_LOG_END, 0.32)
			TownTradePainter.put(c, "game", TownBuildingPainter.spot(r, 19.4, 21.0), u, state)
		"grazing_pen":
			TownBuildingPainter.hurdles(c, TownBuildingPainter.plan(r, 3.0, 8.0, 18.0, 13.0), state)
			for animal: int in (5 if busy else 1):
				TownTradePainter.sheep(c, TownBuildingPainter.spot(r, 6.0 + (animal % 3) * 5.4 + (animal / 3) * 2.0, 12.4 + (animal / 3) * 4.6), u, 1.0 if animal % 2 == 0 else -1.0, w)
			lean_to(c, r, state, 3.4, 2.4, 7.0)
		"stone_pit":
			pit(c, r, state, 9.0, 9.6, 6.6, 4.6, RegionMapStyle.COLOR_STONE.darkened(0.12))
			for stone: int in 6:
				var at: Vector2 = TownBuildingPainter.spot(r, 15.4 + (stone % 3) * 2.8 - (stone / 3) * 0.8, 17.6 + (stone / 3) * 2.8)
				TownInk.disc(c, at, Vector2(1.5, 1.15) * u * (0.8 + 0.3 * TownInk.luck(stone, 3, 11)), RegionMapStyle.COLOR_STONE_LIGHT.darkened(0.08 * (stone % 3)), w, 0.4)
			pick(c, TownBuildingPainter.spot(r, 5.6, 20.0), u)
		"clay_pit":
			pit(c, r, state, 9.4, 9.0, 7.0, 4.8, CLAY.darkened(0.15))
			TownBuildingPainter.blocks(c, TownBuildingPainter.spot(r, 3.0, 17.4), 5, 2, Vector2(1.9, 1.2) * u, 0.5 * u, CLAY.lightened(0.18), w * 0.7)
			TownBuildingPainter.heap(c, TownBuildingPainter.spot(r, 19.4, 18.0), Vector2(2.8, 1.8) * u, CLAY, state)
		"hand_loom":
			lean_to(c, r, state, 3.0, 4.0, 9.0)
			loom(c, TownBuildingPainter.spot(r, 17.0, 15.6), u, w, busy)
			TownBuildingPainter.basket(c, TownBuildingPainter.spot(r, 6.0, 19.0), 1.7 * u, Color(0.93, 0.90, 0.82), state)
			TownBuildingPainter.basket(c, TownBuildingPainter.spot(r, 10.6, 20.2), 1.3 * u, TownBuildingPainter.DYES[1], state)
		"firing_pit":
			pit(c, r, state, 9.0, 10.4, 5.6, 3.8, Color(0.20, 0.16, 0.13))
			if busy:
				TownBuildingPainter.blob(c, TownBuildingPainter.spot(r, 9.0, 11.0), Vector2(3.8, 2.0) * u, TownBuildingPainter.GLOW, 10)
				TownBuildingPainter.smoke(c, TownBuildingPainter.spot(r, 9.0, 6.4), 1.4 * u, lod)
			for index: int in 3:
				TownBuildingPainter.pot(c, TownBuildingPainter.spot(r, 6.8 + index * 2.2, 12.0), 1.0 * u, CLAY.darkened(0.1 * index), state)
			for index: int in 5:
				TownBuildingPainter.pot(c, TownBuildingPainter.spot(r, 4.0 + index * 2.6, 20.8), (0.9 + 0.1 * (index % 3)) * u, [Color(0.74, 0.42, 0.26), Color(0.60, 0.34, 0.24)][index % 2], state)
			TownBuildingPainter.log_pile(c, TownBuildingPainter.spot(r, 16.6, 6.0), 3, 2, 0.9 * u, w)
			TownBuildingPainter.heap(c, TownBuildingPainter.spot(r, 19.4, 17.4), Vector2(2.4, 1.6) * u, CLAY, state)
		"smelting_hearth":
			hearth(c, r, state, 9.0, 10.0, Color(0.58, 0.40, 0.28))
			TownInk.shape(c, TownTradePainter.poly(TownBuildingPainter.spot(r, 15.0, 11.4), u, [0.0, 0.0, 4.4, -1.9, 4.4, 1.9]), TownBuildingPainter.HIDE.darkened(0.1), w)
			TownBuildingPainter.heap(c, TownBuildingPainter.spot(r, 5.6, 19.4), Vector2(3.0, 1.8) * u, ORE, state)
			TownBuildingPainter.heap(c, TownBuildingPainter.spot(r, 13.4, 20.0), Vector2(2.4, 1.4) * u, COAL, state)
			TownBuildingPainter.log_pile(c, TownBuildingPainter.spot(r, 17.4, 17.6), 2, 2, 0.95 * u, w)
		"ore_pit":
			pit(c, r, state, 9.4, 9.4, 6.4, 4.8, ORE.darkened(0.35))
			ladder(c, TownBuildingPainter.spot(r, 9.0, 10.0), u)
			TownBuildingPainter.heap(c, TownBuildingPainter.spot(r, 17.8, 17.6), Vector2(3.6, 2.2) * u, ORE, state)
			TownBuildingPainter.basket(c, TownBuildingPainter.spot(r, 7.0, 19.0), 1.6 * u, ORE, state)
			pick(c, TownBuildingPainter.spot(r, 11.4, 20.6), u)
		"charcoal_clamp":
			TownInk.ground(c, r, Color(0.24, 0.21, 0.18, 0.5), state, 0.8)
			TownBuildingPainter.blob(c, TownBuildingPainter.spot(r, 10.6, 13.6), Vector2(5.6, 2.8) * u, TownBuildingPainter.SHADOW, 14)
			TownBuildingPainter.cone(c, TownBuildingPainter.spot(r, 9.4, 12.6), Vector2(5.0, 2.6) * u, 5.6 * u, Color(0.40, 0.35, 0.22), state)
			if busy:
				TownBuildingPainter.smoke(c, TownBuildingPainter.spot(r, 9.4, 6.6), 1.5 * u, lod)
			TownBuildingPainter.log_pile(c, TownBuildingPainter.spot(r, 3.0, 18.0), 4, 2, 1.0 * u, w)
			TownBuildingPainter.heap(c, TownBuildingPainter.spot(r, 18.4, 18.6), Vector2(2.8, 1.6) * u, COAL, state)
		"whittling_bench":
			lean_to(c, r, state, 3.0, 4.0, 10.0)
			TownTradePainter.table(c, TownBuildingPainter.spot(r, 16.6, 16.4), u, 7.0, w)
			TownBuildingPainter.log_pile(c, TownBuildingPainter.spot(r, 3.0, 18.4), 3, 2, 0.9 * u, w)
			TownTradePainter.put(c, "baskets", TownBuildingPainter.spot(r, 13.0, 21.6), u * 0.85, state)
			TownBuildingPainter.chips(c, TownBuildingPainter.plan(r, 12.0, 16.0, 10.0, 5.0), TownMapStyle.COLOR_LOG_END, state)
		"hide_rack":
			for hide: int in 3:
				TownBuildingPainter.stretched_hide(c, TownBuildingPainter.plan(r, 3.0 + hide * 6.4, 5.0 + (hide % 2) * 1.4, 5.0, 7.0), state)
			TownTradePainter.vat(c, TownBuildingPainter.spot(r, 7.0, 18.6), u, Color(0.42, 0.24, 0.13) if busy else TownBuildingPainter.EARTH, w)
			TownBuildingPainter.basket(c, TownBuildingPainter.spot(r, 13.4, 19.4), 1.5 * u, Color(0.45, 0.30, 0.18), state)
			TownBuildingPainter.log_pile(c, TownBuildingPainter.spot(r, 17.0, 18.0), 2, 1, 0.9 * u, w)
		"hand_quern":
			lean_to(c, r, state, 3.0, 4.0, 10.0)
			# Two round stones, one turned on the other by a peg, on a cloth that catches the meal.
			var stone: Vector2 = TownBuildingPainter.spot(r, 15.6, 17.0)
			TownInk.shape(c, TownInk.ring(stone + Vector2(0.0, 0.8) * u, Vector2(4.8, 3.0) * u, 12), Color(0.90, 0.86, 0.74), w * 0.6)
			TownInk.disc(c, stone + Vector2(0.0, 0.4) * u, Vector2(2.7, 1.9) * u, RegionMapStyle.COLOR_STONE.darkened(0.1), w, 0.4)
			TownInk.disc(c, stone - Vector2(0.0, 0.7) * u, Vector2(2.5, 1.7) * u, RegionMapStyle.COLOR_STONE_LIGHT, w)
			TownBuildingPainter.blob(c, stone - Vector2(0.0, 0.7) * u, Vector2(0.5, 0.4) * u, TownInk.INK, 6)
			c.draw_line(stone + Vector2(1.6, -0.9) * u, stone + Vector2(1.6, -2.7) * u, TownMapStyle.COLOR_TIMBER_DARK, 0.6)
			TownBuildingPainter.sacks(c, TownBuildingPainter.spot(r, 5.0, 19.4), u, w)
			TownBuildingPainter.basket(c, TownBuildingPainter.spot(r, 18.6, 10.0), 1.5 * u, Color(0.86, 0.72, 0.42), state)
		"coal_pit":
			pit(c, r, state, 9.4, 9.4, 6.4, 4.6, Color(0.12, 0.11, 0.12))
			ladder(c, TownBuildingPainter.spot(r, 9.0, 10.0), u)
			TownBuildingPainter.heap(c, TownBuildingPainter.spot(r, 17.4, 17.8), Vector2(3.8, 2.2) * u, COAL, state)
			TownBuildingPainter.basket(c, TownBuildingPainter.spot(r, 7.4, 19.4), 1.6 * u, COAL, state)
		"casting_pit":
			hearth(c, r, state, 8.4, 9.6, Color(0.50, 0.38, 0.28))
			# Moulds of baked clay, and what came out of the last pouring.
			TownBuildingPainter.blocks(c, TownBuildingPainter.spot(r, 14.6, 8.0), 2, 2, Vector2(2.6, 1.8) * u, 0.7 * u, CLAY, w * 0.8)
			TownTradePainter.ingots(c, TownBuildingPainter.spot(r, 17.6, 19.6), u, TownTradePainter.BRONZE, w)
			TownBuildingPainter.heap(c, TownBuildingPainter.spot(r, 6.4, 19.6), Vector2(2.8, 1.6) * u, Color(0.36, 0.52, 0.44), state)
		"stone_bench":
			lean_to(c, r, state, 3.0, 4.0, 9.0)
			TownInk.crate(c, TownBuildingPainter.plan(r, 14.0, 13.0, 6.0, 3.4), 2.4 * u, RegionMapStyle.COLOR_STONE, w)
			TownBuildingPainter.blocks(c, TownBuildingPainter.spot(r, 3.4, 17.4), 3, 2, Vector2(2.4, 1.6) * u, 0.6 * u, RegionMapStyle.COLOR_STONE_LIGHT, w * 0.8)
			c.draw_line(TownBuildingPainter.spot(r, 15.6, 10.0), TownBuildingPainter.spot(r, 18.0, 8.4), TownMapStyle.COLOR_TIMBER_DARK, 0.7)
			TownBuildingPainter.chips(c, TownBuildingPainter.plan(r, 12.0, 15.0, 10.0, 6.0), RegionMapStyle.COLOR_STONE_LIGHT, state, 22)
		"lime_clamp":
			TownBuildingPainter.kiln(c, TownBuildingPainter.spot(r, 9.0, 12.6), Vector2(4.8, 2.8) * u, 4.4 * u, RegionMapStyle.COLOR_STONE, state, 0.8)
			TownBuildingPainter.heap(c, TownBuildingPainter.spot(r, 18.4, 17.6), Vector2(2.8, 1.8) * u, TownMapStyle.COLOR_LIME, state)
			TownBuildingPainter.log_pile(c, TownBuildingPainter.spot(r, 3.4, 18.6), 4, 1, 0.95 * u, w)

# A slope of brush on poles, open in front.
static func lean_to(c: CanvasItem, r: Rect2, state: Dictionary, x: float, y: float, wide: float) -> void:
	var deep: float = 6.6
	RegionMapLayer.draw_convex(c, PackedVector2Array([TownBuildingPainter.spot(r, x + 0.6, y + deep), TownBuildingPainter.spot(r, x + wide, y + deep), TownBuildingPainter.spot(r, x + wide + 2.4, y + deep + 3.2), TownBuildingPainter.spot(r, x + 2.4, y + deep + 3.2)]), TownBuildingPainter.SHADOW)
	RegionMapLayer.draw_convex(c, TownInk.quad(TownBuildingPainter.plan(r, x + 0.5, y + deep - 1.0, wide - 1.0, 3.2)), Color(0.24, 0.18, 0.13))
	TownInk.strokes(c, PackedVector2Array([TownBuildingPainter.spot(r, x + 0.4, y + deep), TownBuildingPainter.spot(r, x + 0.4, y + deep + 2.6), TownBuildingPainter.spot(r, x + wide - 0.4, y + deep), TownBuildingPainter.spot(r, x + wide - 0.4, y + deep + 2.6)]), TownMapStyle.COLOR_TIMBER_DARK, 0.6)
	var brush: PackedVector2Array = PackedVector2Array([TownBuildingPainter.spot(r, x + 0.8, y), TownBuildingPainter.spot(r, x + wide - 0.8, y), TownBuildingPainter.spot(r, x + wide + 0.4, y + deep), TownBuildingPainter.spot(r, x - 0.4, y + deep)])
	TownInk.slope(c, brush[0], brush[1], brush[2], brush[3], BRUSH, TownInk.THATCH, state, 4)
	TownInk.outline(c, brush, TownInk.get_width(state))

# A hole dug by hand: its spoil thrown round it, its far side in shade.
static func pit(c: CanvasItem, r: Rect2, state: Dictionary, x: float, y: float, wide: float, deep: float, color: Color) -> void:
	var u: float = TownBuildingPainter.unit(r)
	var middle: Vector2 = TownBuildingPainter.spot(r, x, y)
	var rim: PackedVector2Array = PackedVector2Array()
	var floor_edge: PackedVector2Array = PackedVector2Array()
	for index: int in 14:
		var out: Vector2 = Vector2.from_angle(TAU * index / 14.0) * (0.92 + 0.14 * TownInk.luck(index, 17, TownInk.get_seed(state)))
		rim.append(middle + out * Vector2(wide + 1.0, deep + 0.8) * u)
		floor_edge.append(middle + out * Vector2(wide, deep) * u)
	RegionMapLayer.draw_convex(c, rim, Color(color.lightened(0.28), 0.8))
	TownInk.shape(c, floor_edge, color, TownInk.get_width(state))
	RegionMapLayer.draw_convex(c, TownInk.ring(middle + Vector2(0.4, 1.0) * u, Vector2(wide * 0.72, deep * 0.62) * u, 12), color.darkened(0.25))

# A low hearth of clay and stones, its fire in the open.
static func hearth(c: CanvasItem, r: Rect2, state: Dictionary, x: float, y: float, color: Color) -> void:
	var u: float = TownBuildingPainter.unit(r)
	var middle: Vector2 = TownBuildingPainter.spot(r, x, y)
	var busy: bool = TownBuildingPainter.is_working(state)
	TownInk.disc(c, middle + Vector2(0.0, 1.0) * u, Vector2(5.2, 3.5) * u, color.darkened(0.15), TownInk.get_width(state), 1.0)
	TownInk.disc(c, middle, Vector2(4.8, 3.1) * u, color, TownInk.get_width(state))
	TownInk.disc(c, middle, Vector2(3.0, 1.8) * u, TownBuildingPainter.GLOW if busy else Color(0.18, 0.14, 0.12), TownInk.get_width(state) * 0.8)
	if busy:
		TownBuildingPainter.blob(c, middle, Vector2(1.5, 0.9) * u, Color(1.0, 0.9, 0.55), 8)
		TownBuildingPainter.smoke(c, middle - Vector2(0.0, 2.4) * u, 1.5 * u, int(state.get("lod", 0)))

static func ladder(c: CanvasItem, foot: Vector2, u: float) -> void:
	var rungs: PackedVector2Array = TownTradePainter.poly(foot, u, [0.0, 0.0, 2.6, -6.4, 1.7, 0.4, 4.3, -6.0])
	for rung: int in range(1, 5):
		rungs.append(foot + Vector2(2.6, -6.4) * u * rung / 5.0)
		rungs.append(foot + (Vector2(1.7, 0.4) + Vector2(2.6, -6.4) * rung / 5.0) * u)
	TownInk.strokes(c, rungs, TownMapStyle.COLOR_LOG_END.darkened(0.15), 0.45)

static func pick(c: CanvasItem, foot: Vector2, u: float) -> void:
	c.draw_line(foot, foot + Vector2(3.4, -2.2) * u, TownMapStyle.COLOR_TIMBER, 0.55)
	TownInk.strokes(c, TownTradePainter.poly(foot, u, [2.4, -3.6, 3.6, -2.4, 3.6, -2.4, 4.0, -0.8]), TownTradePainter.IRON, 0.6)

# An upright loom: two posts, a beam, the warp hanging with its weights, and the cloth growing down from the top.
static func loom(c: CanvasItem, foot: Vector2, u: float, w: float, busy: bool) -> void:
	RegionMapLayer.draw_convex(c, TownTradePainter.poly(foot, u, [-3.4, 0.0, 3.6, 0.0, 6.0, 1.6, -1.0, 1.6]), TownBuildingPainter.SHADOW)
	var warp: PackedVector2Array = PackedVector2Array()
	for thread: int in 9:
		warp.append_array(TownTradePainter.poly(foot, u, [-2.6 + thread * 0.65, -8.6, -2.6 + thread * 0.65, -1.2]))
	TownInk.strokes(c, warp, Color(0.92, 0.88, 0.78), 0.26)
	if busy:
		TownInk.shape(c, TownTradePainter.poly(foot, u, [-2.8, -8.8, 2.8, -8.8, 2.8, -4.8, -2.8, -4.8]), TownBuildingPainter.DYES[0], w * 0.7)
		TownInk.strokes(c, TownTradePainter.poly(foot, u, [-2.8, -7.4, 2.8, -7.4, -2.8, -6.2, 2.8, -6.2]), TownBuildingPainter.DYES[2], 0.4)
	TownInk.strokes(c, TownTradePainter.poly(foot, u, [-3.4, 0.0, -3.0, -9.6, 3.4, 0.0, 3.0, -9.6, -3.8, -9.0, 3.8, -9.0]), TownMapStyle.COLOR_TIMBER_DARK, 0.75)
