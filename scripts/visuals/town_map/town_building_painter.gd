class_name TownBuildingPainter
extends RefCounted

# Town buildings as miniatures on their plots, inked and coloured by hand like the world's atlas (TownInk): seen from above
# and a little to the south, lit from the northwest. Each drawing fills its footprint (rect, in map units) with a yard and
# what a family works there, so a farm reads as a field, a quarry as a pit and a tannery as its vats.
#
# Drawings are laid out on a plot of 24 by 24 (spot, plan), whatever its size.
#
# state: "variant" (0..1, fixed per building), "lod" (TownMapStyle.lod_level), "weathered" (0..1, from missing upkeep: roofs
# grey), "idle" (no family works it: fields lie fallow, fires are out, yards look unused), "material" its walls are of,
# the "wood" and "stone" it is of and the "clime" it stands in (BuildingLook), "season" (0 spring to 3 winter), and for a home "rung" (HomeLadder) and "lit" (a family lives there).

const SHADOW: Color = RegionMapStyle.COLOR_SHADOW
const WEATHER_COLOR: Color = Color(0.46, 0.43, 0.39)
# Walls of stone of no known kind (state "material", sprint S4): rough grey fieldstone, or the paler, even grey of dressed stone.
const STONE_WALL: Color = Color(0.56, 0.55, 0.52)
const DRESSED_WALL: Color = Color(0.72, 0.70, 0.66)
const BRICK_WALL: Color = Color(0.62, 0.34, 0.26)

const SPRING: int = 0
const SUMMER: int = 1
const AUTUMN: int = 2
const WINTER: int = 3
const LEAF: Array[Color] = [Color(0.50, 0.62, 0.30), Color(0.36, 0.52, 0.25), Color(0.72, 0.50, 0.22), Color(0.46, 0.40, 0.32)]
const EARTH: Color = Color(0.44, 0.33, 0.22)
const GLOW: Color = Color(0.98, 0.62, 0.22)
const DYES: Array[Color] = [Color(0.66, 0.24, 0.20), Color(0.28, 0.40, 0.58), Color(0.86, 0.72, 0.36), Color(0.90, 0.87, 0.78), Color(0.40, 0.50, 0.30)]
const HIDE: Color = Color(0.72, 0.54, 0.36)

static func draw(c: CanvasItem, rect: Rect2, profile: Dictionary, given: Dictionary) -> void:
	var state: Dictionary = given.duplicate()
	# What it is made of says how its walls stand and what it is roofed with.
	var made: Array[Color] = BuildingLook.dress(state, profile)
	var roof: Color = tint(made[0], state, true)
	var wall: Color = tint(made[1], state, false)
	match str(profile["drawing"]):
		"hut":
			draw_hut(c, rect, state, roof, wall)
		"field":
			draw_field(c, rect, state)
		"orchard":
			draw_orchard(c, rect, state)
		"vineyard":
			draw_vineyard(c, rect, state)
		"bees":
			draw_bees(c, rect, state)
		"garden":
			draw_garden(c, rect, state)
		"woodshed":
			draw_woodshed(c, rect, state, roof, wall)
		"camp":
			draw_camp(c, rect, state)
		"forge":
			draw_forge(c, rect, state, roof, wall)
		"bloomery":
			draw_bloomery(c, rect, state, roof, wall)
		"mender":
			draw_mender(c, rect, state)
		"quarry":
			draw_quarry(c, rect, state)
		"mine":
			draw_mine(c, rect, state, roof, wall, RegionMapStyle.COLOR_ROCK)
		"coal_mine":
			draw_mine(c, rect, state, roof, wall, Color(0.16, 0.15, 0.16))
		"stone_shed":
			draw_stone_shed(c, rect, state, roof, wall)
		"brick_clamp":
			draw_brick_clamp(c, rect, state, roof, wall)
		"potter":
			draw_potter(c, rect, state, roof, wall)
		"charcoal":
			draw_charcoal(c, rect, state, roof, wall)
		"lime_kiln":
			draw_lime_kiln(c, rect, state)
		"mortar_yard":
			draw_mortar_yard(c, rect, state, roof, wall)
		"mason_yard":
			draw_mason_yard(c, rect, state, roof, wall)
		"sculptor":
			draw_sculptor(c, rect, state, roof, wall)
		"carver":
			draw_carver(c, rect, state, roof, wall)
		"joiner":
			draw_joiner(c, rect, state, roof, wall)
		"weaver":
			draw_weaver(c, rect, state, roof, wall)
		"tannery":
			draw_tannery(c, rect, state, roof, wall)
		"mill":
			draw_mill(c, rect, state, roof, wall)
		"tileworks":
			draw_tileworks(c, rect, state, roof, wall)
		"paver_yard":
			draw_paver_yard(c, rect, state, roof, wall)
		"storehouse":
			draw_storehouse(c, rect, state, roof, wall)
		"hall":
			draw_hall(c, rect, state, roof, wall)
		"fisher":
			draw_fisher(c, rect, state, roof, wall)
		"lodge":
			draw_lodge(c, rect, state, roof, wall)
		"watch_post":
			draw_watch_post(c, rect, state, roof, wall)
		"fold":
			draw_fold(c, rect, state, roof, wall)
		"well":
			draw_well(c, rect, state, roof, wall)
		"post_mill":
			draw_post_mill(c, rect, state, roof, wall)
		"shop":
			TownTradePainter.draw(c, rect, state, roof, wall, str(profile["specialty"]))
		"house":
			draw_house(c, rect, state, roof, wall)
		var hand_work:
			TownHandWorkPainter.draw(c, rect, state, hand_work)

# A point of a drawing, and a building's ground plan, on a plot of 24 by 24.
static func spot(r: Rect2, x: float, y: float) -> Vector2:
	return r.position + r.size * Vector2(x, y) / 24.0

static func plan(r: Rect2, x: float, y: float, wide: float, deep: float) -> Rect2:
	return Rect2(spot(r, x, y), r.size * Vector2(wide, deep) / 24.0)

# How large a thing of one unit on that plot is drawn.
static func unit(r: Rect2) -> float:
	return r.size.x / 24.0

static func is_working(state: Dictionary) -> bool:
	return not state.get("idle", false)

static func get_season(state: Dictionary) -> int:
	return int(state.get("season", SUMMER))

# A workshop under one roof, at the back of its yard.
static func workshop(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color, x: float, y: float, wide: float, deep: float, more: Dictionary = {}) -> void:
	var u: float = unit(r)
	var options: Dictionary = {"height": 3.8 * u, "rise": 2.3 * u, "over": 0.8 * u, "door": 0.3 if float(state.get("variant", 0.5)) < 0.5 else 0.7, "door_width": 2.0 * u, "windows": [0.55, 0.85] if float(state.get("variant", 0.5)) < 0.5 else [0.15, 0.42]}
	options.merge(more, true)
	TownInk.raise(c, plan(r, x, y, wide, deep), roof, wall, state, options)

# --- Materials --------------------------------------------------------------------------------

static func tint(color: Color, state: Dictionary, is_roof: bool) -> Color:
	var result: Color = color
	if is_roof:
		result = result.lerp(WEATHER_COLOR, float(state.get("weathered", 0.0)) * 0.65)
	if state.get("idle", false):
		result = result.lerp(Color(result.get_luminance(), result.get_luminance(), result.get_luminance()), 0.35).darkened(0.08)
	return result

static func at(r: Rect2, fx: float, fy: float) -> Vector2:
	return r.position + r.size * Vector2(fx, fy)

# A rectangle with its corners cut: yards, beds, and pits look dug and trodden, not ruled.
static func soft_rect(r: Rect2, cut: float) -> PackedVector2Array:
	var p: Vector2 = r.position
	var e: Vector2 = r.end
	return PackedVector2Array([
		Vector2(p.x + cut, p.y), Vector2(e.x - cut, p.y), Vector2(e.x, p.y + cut), Vector2(e.x, e.y - cut),
		Vector2(e.x - cut, e.y), Vector2(p.x + cut, e.y), Vector2(p.x, e.y - cut), Vector2(p.x, p.y + cut)])

static func yard(c: CanvasItem, r: Rect2, state: Dictionary, inset: float = 0.0) -> void:
	var color: Color = TownMapStyle.COLOR_YARD
	if state.get("idle", false):
		color = RegionMapLayer.faded(color, 0.55)
	TownInk.ground(c, r.grow(-inset), color, state)

static func blob(c: CanvasItem, center: Vector2, radius: Vector2, color: Color, sides: int = 10) -> void:
	RegionMapLayer.draw_blob(c, center, radius, color, sides)

static func box(c: CanvasItem, r: Rect2, color: Color, shadow: float = 0.0) -> void:
	if shadow > 0.0:
		c.draw_rect(Rect2(r.position + Vector2(shadow, shadow * 1.2), r.size), SHADOW)
	c.draw_rect(r, color)

# Smoke drifting east on the breeze: a few soft puffs, more of them up close.
static func smoke(c: CanvasItem, top: Vector2, s: float, lod: int) -> void:
	var puffs: int = 2 + lod
	for i in range(puffs):
		var k: float = float(i)
		blob(c, top + Vector2(s * (0.4 + k * 0.9), -s * (0.6 + k * 0.7)), Vector2(s * (0.6 + k * 0.25), s * (0.5 + k * 0.2)), RegionMapLayer.faded(TownMapStyle.COLOR_SMOKE, 1.0 - k / (puffs + 1)), 8)

# Felled trunks stacked with their cut ends to the viewer: their length runs back to the north-east, in bark, over a shadow
# that lies on the ground beside them. Each row lies in the hollows of the one under it, so it is one log shorter.
static func log_pile(c: CanvasItem, origin: Vector2, columns: int, rows: int, r: float, w: float = 0.3) -> void:
	var back: Vector2 = Vector2(r * 2.1, -r * 1.5)
	var floor_y: float = origin.y + r * 2.0 + (rows - 1) * r * 1.73
	var east: float = origin.x + columns * r * 2.0
	RegionMapLayer.draw_convex(c, PackedVector2Array([Vector2(origin.x + r * 0.3, floor_y + r * 0.35), Vector2(east, floor_y + r * 0.35), Vector2(east + r * 1.3 * rows, floor_y - r * 0.2), Vector2(east + back.x + r * 1.1 * rows, floor_y + back.y), Vector2(origin.x + back.x, floor_y + back.y)]), SHADOW)
	var ends: Array[Vector2] = []
	for row: int in rows:
		for column: int in columns - row:
			ends.append(origin + Vector2(r + column * r * 2.0 + row * r, r + (rows - 1 - row) * r * 1.73))
	var along: Vector2 = back.normalized().orthogonal() * r
	for index: int in ends.size():
		var at: Vector2 = ends[index]
		var bark: Color = TownMapStyle.COLOR_TIMBER_DARK.lerp(TownMapStyle.COLOR_TIMBER, 0.25 + 0.2 * float(index * 7 % 3))
		TownInk.shape(c, PackedVector2Array([at + along, at + along + back, at + back + back.normalized() * r * 0.5, at - along + back, at - along]), bark, w)
		c.draw_line(at + along * -0.45 + back * 0.12, at + along * -0.45 + back * 0.95, bark.lightened(0.22), r * 0.22)
	for index: int in ends.size():
		var at: Vector2 = ends[index]
		var wide: float = r * (0.9 + 0.1 * float(index * 5 % 3) * 0.5)
		TownInk.shape(c, TownInk.ring(at, Vector2(wide, wide), 10), TownMapStyle.COLOR_LOG_END.darkened(0.07 * float(index * 4 % 3)), w)
		c.draw_arc(at, wide * 0.55, 0.0, TAU, 9, Color(TownMapStyle.COLOR_TIMBER, 0.55), w * 0.8)
		c.draw_circle(at, wide * 0.16, Color(TownMapStyle.COLOR_TIMBER, 0.8))

static func blocks(c: CanvasItem, origin: Vector2, columns: int, rows: int, size: Vector2, gap: float, color: Color, w: float = 0.3) -> void:
	for row in range(rows):
		for column in range(columns):
			TownInk.crate(c, Rect2(origin + Vector2(column * (size.x + gap), row * (size.y + gap) + size.y * 0.5), Vector2(size.x, size.y * 0.62)), size.y * 0.5, color, w * 0.8)

static func fire_ring(c: CanvasItem, center: Vector2, r: float, lit: bool) -> void:
	for i in range(7):
		var angle: float = TAU * i / 7.0
		blob(c, center + Vector2(cos(angle), sin(angle) * 0.8) * r, Vector2(r * 0.32, r * 0.26), RegionMapStyle.COLOR_STONE, 6)
	blob(c, center, Vector2(r * 0.6, r * 0.5), Color(0.22, 0.18, 0.14), 8)
	if lit:
		blob(c, center + Vector2(0.0, -r * 0.1), Vector2(r * 0.32, r * 0.3), Color(0.98, 0.62, 0.22), 7)
		blob(c, center + Vector2(0.0, -r * 0.15), Vector2(r * 0.15, r * 0.14), Color(1.0, 0.88, 0.5), 6)

# A family's bell tent in temporary shelter, seen from above: the canvas lit on the northwest
# and shaded on the southeast, seams running to the center pole, the doorway open to the south.
static func tent(c: CanvasItem, center: Vector2, s: float, which: int = 0) -> void:
	var w: float = 0.34
	var canvas: Color = [TownMapStyle.COLOR_TENT, TownMapStyle.COLOR_TENT.darkened(0.08), Color(0.78, 0.68, 0.52)][posmod(which, 3)]
	var half: float = s * 0.38
	var foot: Vector2 = center + Vector2(0.0, s * 0.4)
	var peak: Vector2 = foot - Vector2(0.0, s * 0.5)
	var back: Vector2 = Vector2(0.0, -s * 0.36)
	var west: Vector2 = foot - Vector2(half, 0.0)
	var east: Vector2 = foot + Vector2(half, 0.0)
	RegionMapLayer.draw_convex(c, PackedVector2Array([west + back * 0.6, east + back, east + back * 0.6 + Vector2(s * 0.22, 0.0), east + Vector2(s * 0.24, s * 0.07), west + Vector2(s * 0.12, s * 0.07)]), SHADOW)
	# Guy ropes and their pegs, then the two sides, then the open end.
	TownInk.strokes(c, PackedVector2Array([peak + back, peak + back - Vector2(0.0, s * 0.16), west + back * 0.5, west + back * 0.4 - Vector2(s * 0.13, 0.0), east + back * 0.5, east + back * 0.4 + Vector2(s * 0.13, 0.0)]), TownInk.INK, w * 0.6)
	TownInk.shape(c, PackedVector2Array([peak + back, peak, west, west + back]), canvas.lightened(0.12), w)
	TownInk.shape(c, PackedVector2Array([peak + back, peak, east, east + back]), canvas.darkened(0.18), w)
	TownInk.strokes(c, PackedVector2Array([peak + back * 0.5, west + back * 0.5, peak + back * 0.5, east + back * 0.5]), TownInk.INK.lightened(0.35), w * 0.5)
	TownInk.shape(c, PackedVector2Array([peak, west, east]), canvas.darkened(0.06), w)
	RegionMapLayer.draw_convex(c, PackedVector2Array([peak + Vector2(0.0, s * 0.1), foot - Vector2(half * 0.42, 0.0), foot + Vector2(half * 0.42, 0.0)]), TownMapStyle.COLOR_DOOR)
	TownInk.shape(c, PackedVector2Array([peak + Vector2(0.0, s * 0.1), foot + Vector2(half * 0.42, 0.0), foot + Vector2(half * 0.75, -s * 0.05)]), canvas.lightened(0.05), w * 0.8)
	c.draw_line(peak, peak - Vector2(0.0, s * 0.07), TownMapStyle.COLOR_TIMBER_DARK, w * 1.4)

# An unsheltered family: a bedroll on the bare ground.
static func bedroll(c: CanvasItem, center: Vector2, s: float) -> void:
	c.draw_colored_polygon(RegionMapLayer.rotated_rect(center + Vector2(s * 0.08, s * 0.1), Vector2(s * 0.45, s * 0.16), 0.3), SHADOW)
	TownInk.shape(c, RegionMapLayer.rotated_rect(center, Vector2(s * 0.45, s * 0.16), 0.3), Color(0.56, 0.36, 0.28), 0.34)
	TownInk.shape(c, RegionMapLayer.rotated_rect(center - Vector2(s * 0.33, s * 0.1), Vector2(s * 0.09, s * 0.13), 0.3), TownConstructionPainter.SACK, 0.3)

# A home grows with the family's fortunes (HomeLadder): a low cabin; a longer house with a chimney and beds of its own; then
# a tall one with a cross wing, a painted door and a tree.
static func draw_house(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color) -> void:
	var variant: float = float(state.get("variant", 0.5))
	var west: bool = variant < 0.5
	var rung: int = int(state["rung"])
	var flat: bool = state["roofing"] == TownInk.FLAT
	var lift: float = 1.9 * unit(r) if BuildingLook.is_raised(state) else 0.0
	var lit: bool = bool(state.get("lit", false))
	var w: float = TownInk.get_width(state)
	var u: float = unit(r)
	yard(c, r, state, -0.6)
	if rung >= 1:
		garden_beds(c, plan(r, 1.5 if west else 14.5, 19.0, 8.0, 4.2), state)
	var pane: Color = Color(0.96, 0.78, 0.42) if lit and get_season(state) == WINTER else TownMapStyle.COLOR_WINDOW
	match clampi(rung, 0, 2):
		0:
			TownInk.raise(c, plan(r, 4.0, 10.0, 15.0, 7.5), roof, wall.darkened(0.1), state, {"height": 4.2 * u, "rise": 3.0 * u, "over": 1.2 * u, "door": 0.35 if west else 0.65, "door_width": 2.8 * u, "light": pane, "lift": lift})
			woodpile(c, spot(r, 19.5, 18.0), u, w)
			if lit:
				smoke(c, spot(r, 11.5, 5.6), 1.0 * u, 0)
		1:
			var shingled: bool = state["roofing"] == TownInk.THATCH and variant > 0.7 and not state.has("clime")
			var laid: Color = tint(BuildingVisuals.ROOF_TIMBER, state, true) if shingled else roof
			var options: Dictionary = {"height": 5.0 * u, "rise": 3.4 * u, "over": 1.2 * u, "door": 0.5, "door_width": 2.8 * u, "windows": [0.2, 0.8], "light": pane, "lift": lift}
			if shingled:
				options["roofing"] = TownInk.SHINGLE
			TownInk.raise(c, plan(r, 2.5, 9.5, 19.0, 8.5), laid, wall, state, options)
			if flat or lift > 0.0:
				hearth_smoke(c, spot(r, 17.0 if west else 7.0, 6.0), u, lit)
			else:
				TownInk.chimney(c, spot(r, 18.0 if west else 6.5, 6.5), 2.4 * u, 4.4 * u, false, lit, state)
		_:
			var long: Dictionary = {"height": 6.6 * u, "rise": 3.4 * u, "over": 1.1 * u, "door": 0.72 if west else 0.28, "door_width": 2.8 * u, "door_color": DYES[int(variant * 97.0) % 3], "windows": [0.5, 0.92] if west else [0.08, 0.5], "light": pane, "lift": lift}
			TownInk.raise(c, plan(r, 2.0, 9.5, 20.0, 8.0), roof, wall.lightened(0.05), state, long)
			if flat or lift > 0.0:
				hearth_smoke(c, spot(r, 16.5 if west else 7.5, 4.4), u, lit)
			else:
				TownInk.chimney(c, spot(r, 17.5 if west else 6.5, 4.8), 2.4 * u, 4.6 * u, true, lit, state)
			# A flat-roofed house grows a room upward, not a gable.
			TownInk.raise(c, plan(r, 2.0 if west else 13.5, 11.0, 8.5, 8.0 if flat else 9.5), roof.darkened(0.04), wall.lightened(0.05), state, {"height": (9.4 if flat else 6.6) * u, "lift": lift, "rise": 4.4 * u, "over": 1.0 * u, "front": true, "windows": [0.5], "light": pane})
			TownInk.bush(c, spot(r, 21.5 if west else 2.5, 19.5), 2.2 * u, LEAF[get_season(state)], state)
	if str(state.get("sign", "")) != "" and int(state.get("lod", 2)) >= 1:
		TownSignPainter.board(c, state["sign"], spot(r, [7.5 if west else 15.5, 12.0, 17.0 if west else 7.0][clampi(rung, 0, 2)], [8.6, 8.2, 6.6][clampi(rung, 0, 2)]), 2.5 * u, w)

# Smoke finding its own way out, where a house has no chimney.
static func hearth_smoke(c: CanvasItem, at_point: Vector2, u: float, lit: bool) -> void:
	if lit:
		smoke(c, at_point, 0.9 * u, 0)

static func garden_beds(c: CanvasItem, r: Rect2, state: Dictionary) -> void:
	RegionMapLayer.draw_convex(c, TownInk.quad(r), Color(0.38, 0.29, 0.19))
	TownInk.outline(c, TownInk.quad(r), 0.25, Color(TownInk.INK, 0.5))
	if int(state.get("lod", 0)) < 1:
		return
	var rows: PackedVector2Array = PackedVector2Array()
	for row: int in 3:
		var y: float = r.position.y + r.size.y * (0.22 + row * 0.28)
		rows.append_array([Vector2(r.position.x + 0.3, y), Vector2(r.end.x - 0.3, y)])
	TownInk.strokes(c, rows, LEAF[get_season(state)] if get_season(state) != WINTER else EARTH.lightened(0.2), 0.42)

static func woodpile(c: CanvasItem, at_point: Vector2, u: float, w: float) -> void:
	for index: int in 5:
		var end: Vector2 = at_point + Vector2((index % 3) * 1.3 + (0.65 if index > 2 else 0.0), -1.1 if index > 2 else 0.0) * u
		TownInk.shape(c, TownInk.ring(end, Vector2.ONE * 0.75 * u, 7), TownMapStyle.COLOR_LOG_END, w * 0.6)

# A round hut of wattle under a cone of straw.
static func draw_hut(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color) -> void:
	var w: float = TownInk.get_width(state)
	var u: float = unit(r)
	yard(c, r, state, 0.4)
	var middle: Vector2 = spot(r, 11.0, 13.5)
	blob(c, middle + Vector2(3.0, 2.4) * u, Vector2(7.6, 5.0) * u, SHADOW, 14)
	TownInk.shape(c, TownInk.ring(middle + Vector2(0.0, 1.4) * u, Vector2(6.0, 4.4) * u), wall.darkened(0.3), w)
	RegionMapLayer.draw_convex(c, TownInk.quad(Rect2(middle + Vector2(-1.4, 2.6) * u, Vector2(2.8, 3.0) * u)), TownMapStyle.COLOR_DOOR)
	cone(c, middle + Vector2(0.0, -0.6) * u, Vector2(7.6, 5.0) * u, 6.5 * u, roof, state)
	fire_ring(c, spot(r, 19.5, 19.0), 1.7 * u, is_working(state))
	woodpile(c, spot(r, 2.6, 20.0), u, w)

# A cone of thatch, its straws falling from the peak.
static func cone(c: CanvasItem, foot: Vector2, radius: Vector2, tall: float, color: Color, state: Dictionary) -> void:
	var w: float = TownInk.get_width(state)
	var peak: Vector2 = foot + Vector2(0.0, -tall)
	var rim: PackedVector2Array = PackedVector2Array()
	for index: int in 13:
		var angle: float = PI * index / 12.0
		rim.append(foot + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	var whole: PackedVector2Array = PackedVector2Array([peak])
	whole.append_array(rim)
	RegionMapLayer.draw_convex(c, whole, color)
	var shade: PackedVector2Array = PackedVector2Array([peak])
	shade.append_array(rim.slice(0, 6))
	RegionMapLayer.draw_convex(c, shade, color.darkened(0.2))
	var straws: PackedVector2Array = PackedVector2Array()
	var count: int = [7, 14, 24][clampi(int(state.get("lod", 0)), 0, 2)]
	for index: int in count:
		var angle: float = PI * (index + 0.5) / count
		var end: Vector2 = foot + Vector2(cos(angle) * radius.x, sin(angle) * radius.y)
		var from: float = 0.1 + 0.6 * TownInk.luck(index, 21, TownInk.get_seed(state))
		straws.append_array([peak.lerp(end, from), peak.lerp(end, minf(1.0, from + 0.35))])
	TownInk.strokes(c, straws, Color(color.darkened(0.4), 0.6), 0.26)
	TownInk.outline(c, whole, w)

# --- Food ----------------------------------------------------------------------------------------

# A field lies in strips, each a family's own way with it, and goes through the year: sown earth greening, corn turning gold,
# stubble with its sheaves, and bare furrows in the winter.
static func draw_field(c: CanvasItem, r: Rect2, state: Dictionary) -> void:
	var variant: float = float(state.get("variant", 0.5))
	var seed_value: int = TownInk.get_seed(state)
	var season: int = get_season(state)
	var lod: int = int(state.get("lod", 0))
	var area: Rect2 = r.grow(-1.1)
	var u: float = unit(r)
	TownInk.ground(c, r.grow(0.8), Color(EARTH.lightened(0.12), 0.75), state, 1.06)
	var along: bool = variant < 0.5
	var strips: int = 3 + int(variant * 10.0) % 2
	var length: float = area.size.x if along else area.size.y
	var across: float = (area.size.y if along else area.size.x) / strips
	var place: Callable = func(share: float, over: float) -> Vector2:
		# The plough team swings a little as it goes, so no furrow is straight.
		var bend: float = sin(share * PI) * 0.7 * (1.0 if variant > 0.25 else -1.0)
		return area.position + (Vector2(share * length, over + bend) if along else Vector2(over + bend, share * length))
	for strip: int in strips:
		var chance: float = TownInk.luck(strip, 31, seed_value)
		var color: Color = get_crop(state, chance)
		var top: PackedVector2Array = PackedVector2Array()
		var bottom: PackedVector2Array = PackedVector2Array()
		for step: int in 7:
			top.append(place.call(step / 6.0, strip * across + 0.25))
			bottom.append(place.call(step / 6.0, (strip + 1) * across - 0.25))
		var points: PackedVector2Array = PackedVector2Array()
		var corners: PackedInt32Array = PackedInt32Array()
		for step: int in 7:
			points.append_array([top[step], bottom[step]])
			if step > 0:
				corners.append_array([step * 2 - 2, step * 2 - 1, step * 2, step * 2 - 1, step * 2 + 1, step * 2])
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), corners, points, PackedColorArray([color]))
		var dark: PackedVector2Array = PackedVector2Array()
		var light: PackedVector2Array = PackedVector2Array()
		var rows: int = maxi(2, roundi(across / [2.6, 1.7, 1.25][clampi(lod, 0, 2)]))
		for row: int in range(1, rows):
			var over: float = strip * across + 0.25 + (across - 0.5) * row / rows
			var furrow: PackedVector2Array = PackedVector2Array()
			for step: int in 7:
				furrow.append(place.call(step / 6.0, over))
				if step > 0:
					dark.append(furrow[step - 1])
					dark.append(furrow[step])
			if lod >= 1 and is_working(state) and season != WINTER:
				# Tufts and ears standing along the rows.
				var tufts: int = int(length / (2.8 if lod == 1 else 1.7))
				for tuft: int in tufts:
					var share: float = (tuft + TownInk.luck(tuft + row * 50, 32, seed_value + strip)) * 6.0 / tufts
					var step: int = mini(int(share), 5)
					var from: Vector2 = furrow[step].lerp(furrow[step + 1], share - step)
					light.append(from)
					light.append(from + Vector2(0.15, -0.75))
		TownInk.strokes(c, dark, Color(color.darkened(0.3), 0.75 if lod >= 1 else 0.4), 0.34 if lod >= 1 else 0.7)
		TownInk.strokes(c, light, Color(color.lightened(0.3) if season != SPRING else LEAF[SPRING], 0.85), 0.3)
		var edge: PackedVector2Array = top.duplicate()
		bottom.reverse()
		edge.append_array(bottom)
		TownInk.outline(c, edge, TownInk.get_width(state) * 0.7, Color(TownInk.INK, 0.55))
	if not is_working(state):
		return
	if season == AUTUMN:
		for index: int in 7:
			sheaf(c, area.position + area.size * Vector2(0.12 + 0.76 * TownInk.luck(index, 33, seed_value), 0.12 + 0.76 * TownInk.luck(index, 34, seed_value)), 1.0 * maxf(u, 1.0), state)
	# A hedge along the back, and the rick from last year's straw.
	for index: int in int(r.size.x / 3.2):
		if TownInk.luck(index, 35, seed_value) <= 0.35:
			continue
		if season == WINTER:
			TownInk.bare_tree(c, Vector2(r.position.x + 1.5 + index * 3.2, r.position.y - 0.2), 1.1, state)
		else:
			blob(c, Vector2(r.position.x + 1.6 + index * 3.2, r.position.y + 0.4), Vector2(1.7, 1.1), LEAF[season].darkened(0.22), 8)
			blob(c, Vector2(r.position.x + 1.3 + index * 3.2, r.position.y), Vector2(1.0, 0.65), LEAF[season], 7)
	if season != SUMMER:
		var stack: Vector2 = at(r, 0.9 if variant < 0.5 else 0.1, 0.92)
		blob(c, stack + Vector2(1.0, 0.6), Vector2(2.4, 1.6), SHADOW)
		cone(c, stack, Vector2(1.9, 1.2), 2.6, Color(0.84, 0.72, 0.40), state)

static func get_crop(state: Dictionary, chance: float) -> Color:
	if not is_working(state):
		# Weeds come up where no one ploughs.
		return RegionMapStyle.COLOR_FIELD_FALLOW.lerp(Color(0.48, 0.50, 0.28), 0.25 + chance * 0.4)
	if state.has("crop") and get_season(state) == SUMMER:
		return (state["crop"] as Color).darkened(chance * 0.08)
	match get_season(state):
		SPRING:
			return EARTH.lightened(0.08).lerp(LEAF[SPRING], 0.12 + chance * 0.4)
		SUMMER:
			return [Color(0.84, 0.72, 0.38), Color(0.72, 0.69, 0.36), Color(0.48, 0.60, 0.28)][int(chance * 2.99)]
		AUTUMN:
			return Color(0.80, 0.68, 0.42).lerp(EARTH.lightened(0.15), chance * 0.6)
	return EARTH.lerp(Color(0.62, 0.58, 0.52), 0.15 + chance * 0.15)

static func sheaf(c: CanvasItem, foot: Vector2, s: float, state: Dictionary) -> void:
	blob(c, foot + Vector2(s * 0.5, s * 0.2), Vector2(s, s * 0.5), SHADOW, 7)
	TownInk.shape(c, PackedVector2Array([foot + Vector2(-s * 0.8, -s * 1.7), foot + Vector2(s * 0.8, -s * 1.7), foot + Vector2(s * 0.25, -s * 0.8), foot + Vector2(s * 0.7, 0.0), foot + Vector2(-s * 0.7, 0.0), foot + Vector2(-s * 0.25, -s * 0.8)]), Color(0.92, 0.80, 0.46), TownInk.get_width(state) * 0.6)

static func draw_orchard(c: CanvasItem, r: Rect2, state: Dictionary) -> void:
	TownInk.ground(c, r, Color(0.50, 0.58, 0.32, 0.7), state)
	var season: int = get_season(state)
	for row: int in 4:
		for column: int in 4:
			var tree: Vector2 = spot(r, 3.6 + column * 5.6 + (row % 2) * 0.8, 4.0 + row * 5.4)
			TownInk.bush(c, tree, 1.9 * unit(r), LEAF[season], state)
			if int(state.get("lod", 0)) >= 1 and season != WINTER and is_working(state):
				for index: int in 5:
					var twig: Vector2 = tree + Vector2(TownInk.luck(index, 41, row * 9 + column) - 0.5, TownInk.luck(index, 42, row * 9 + column) - 0.5) * 2.6 * unit(r)
					blob(c, twig, Vector2(0.4, 0.4), Color(0.96, 0.84, 0.86) if season == SPRING else Color(0.78, 0.22, 0.16), 6)

static func draw_vineyard(c: CanvasItem, r: Rect2, state: Dictionary) -> void:
	TownInk.ground(c, r, Color(EARTH.lightened(0.2), 0.8), state)
	for row: int in 7:
		var y: float = 3.0 + row * 3.0
		c.draw_line(spot(r, 2.0, y + 0.6), spot(r, 22.0, y + 0.6), SHADOW, 0.9)
		c.draw_line(spot(r, 2.0, y), spot(r, 22.0, y), TownMapStyle.COLOR_TIMBER_DARK, 0.3)
		for vine: int in 11:
			blob(c, spot(r, 2.6 + vine * 1.9, y - 0.2), Vector2(0.95, 0.75) * unit(r), LEAF[get_season(state)].darkened(0.1 * (vine % 3)), 7)

# Skeps of straw in a flowering garden.
static func draw_bees(c: CanvasItem, r: Rect2, state: Dictionary) -> void:
	TownInk.ground(c, r, Color(0.52, 0.60, 0.32, 0.7), state)
	for index: int in 46:
		var flower: Vector2 = spot(r, 2.0 + 20.0 * TownInk.luck(index, 43, TownInk.get_seed(state)), 10.0 + 12.0 * TownInk.luck(index, 44, TownInk.get_seed(state)))
		blob(c, flower, Vector2(0.45, 0.4), [Color(0.72, 0.56, 0.82), Color(0.95, 0.88, 0.5), Color(0.93, 0.62, 0.62)][index % 3] if get_season(state) < AUTUMN else LEAF[AUTUMN], 5)
	for index: int in 5:
		var skep: Vector2 = spot(r, 3.5 + index * 4.2, 7.5 + (index % 2) * 1.4)
		blob(c, skep + Vector2(1.0, 0.7), Vector2(1.8, 1.1) * unit(r), SHADOW, 9)
		cone(c, skep, Vector2(1.5, 0.9) * unit(r), 2.6 * unit(r), Color(0.86, 0.72, 0.42), state)

# A forager's garden: dug beds among what grew there already.
static func draw_garden(c: CanvasItem, r: Rect2, state: Dictionary) -> void:
	var seed_value: int = TownInk.get_seed(state)
	yard(c, r, state)
	for index: int in 6:
		var bed: Rect2 = plan(r, 2.6 + (index % 2) * 10.4, 3.0 + (index / 2) * 6.4, 8.6, 4.4)
		if TownInk.luck(index, 45, seed_value) > 0.75:
			TownInk.bush(c, bed.get_center(), 2.0 * unit(r), LEAF[get_season(state)], state)
		else:
			garden_beds(c, bed, state)
	basket(c, spot(r, 21.0, 21.6), 1.2 * unit(r), Color(0.55, 0.28, 0.30), state)

static func basket(c: CanvasItem, at_point: Vector2, s: float, color: Color, state: Dictionary) -> void:
	TownInk.disc(c, at_point, Vector2(s, s * 0.75), TownMapStyle.COLOR_TIMBER.lightened(0.15), TownInk.get_width(state) * 0.7, s * 0.4)
	blob(c, at_point, Vector2(s * 0.7, s * 0.5), color, 8)

# --- Wood ----------------------------------------------------------------------------------------

static func draw_woodshed(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color) -> void:
	var u: float = unit(r)
	var w: float = TownInk.get_width(state)
	yard(c, r, state)
	workshop(c, r, state, roof, wall, 3.0, 6.5, 11.5, 5.5)
	workshop(c, r, state, roof.darkened(0.06), wall, 14.8, 7.5, 6.6, 4.6, {"open": true, "height": 3.0 * u, "rise": 1.4 * u})
	log_pile(c, spot(r, 2.4, 14.6), 5, 3, 1.1 * u, w)
	# A trunk on its trestles, half sawn, and the block with the axe left in it.
	TownInk.shape(c, TownInk.quad(plan(r, 14.0, 15.6, 8.0, 1.5)), TownMapStyle.COLOR_TIMBER, w)
	TownInk.shape(c, TownInk.ring(spot(r, 22.0, 16.35), Vector2(0.55, 0.8) * u, 8), TownMapStyle.COLOR_LOG_END, w * 0.7)
	TownInk.disc(c, spot(r, 17.0, 20.4), Vector2(1.2, 0.95) * u, TownMapStyle.COLOR_LOG_END, w, 0.5)
	c.draw_line(spot(r, 17.0, 20.2), spot(r, 19.0, 18.2), TownMapStyle.COLOR_TIMBER_DARK, 0.45)
	chips(c, plan(r, 12.0, 18.0, 10.0, 4.5), TownMapStyle.COLOR_LOG_END, state)

# Shavings, chips, ash and spill: what a trade leaves on its own ground.
static func chips(c: CanvasItem, r: Rect2, color: Color, state: Dictionary, count: int = 16) -> void:
	if int(state.get("lod", 0)) < 1:
		return
	var marks: PackedVector2Array = PackedVector2Array()
	for index: int in count:
		var from: Vector2 = r.position + r.size * Vector2(TownInk.luck(index, 51, TownInk.get_seed(state)), TownInk.luck(index, 52, TownInk.get_seed(state)))
		marks.append_array([from, from + Vector2(0.55, 0.3 - 0.6 * TownInk.luck(index, 53, TownInk.get_seed(state)))])
	TownInk.strokes(c, marks, Color(color, 0.8), 0.32)

static func draw_camp(c: CanvasItem, r: Rect2, state: Dictionary) -> void:
	var w: float = TownInk.get_width(state)
	var u: float = unit(r)
	yard(c, r, state, 0.6)
	# A lean-to of poles and brush.
	RegionMapLayer.draw_convex(c, PackedVector2Array([spot(r, 6.0, 13.0), spot(r, 19.0, 13.0), spot(r, 21.0, 16.0), spot(r, 7.0, 16.0)]), SHADOW)
	RegionMapLayer.draw_convex(c, PackedVector2Array([spot(r, 5.0, 6.0), spot(r, 17.5, 6.0), spot(r, 18.5, 13.5), spot(r, 4.0, 13.5)]), Color(0.26, 0.20, 0.14))
	TownInk.slope(c, spot(r, 5.0, 4.6), spot(r, 17.5, 4.6), spot(r, 18.6, 11.4), spot(r, 3.9, 11.4), Color(0.50, 0.46, 0.27), TownInk.THATCH, state, 4)
	TownInk.outline(c, PackedVector2Array([spot(r, 5.0, 4.6), spot(r, 17.5, 4.6), spot(r, 18.6, 11.4), spot(r, 3.9, 11.4)]), w)
	log_pile(c, spot(r, 3.0, 17.4), 4, 2, 1.0 * u, w)
	basket(c, spot(r, 13.4, 20.0), 1.3 * u, Color(0.42, 0.50, 0.26), state)
	fire_ring(c, spot(r, 19.0, 18.4), 1.8 * u, is_working(state))

# A fisher's hut on the bank: a small hut, nets and fish drying, and a boat pulled up.
static func draw_fisher(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color) -> void:
	var u: float = unit(r)
	var w: float = TownInk.get_width(state)
	yard(c, r, state, 0.2)
	TownInk.raise(c, plan(r, 2.5, 9.0, 12.5, 7.0), roof, wall, state, {"height": 4.2 * u, "rise": 3.0 * u, "over": 1.0 * u, "door": 0.35, "door_width": 2.6 * u})
	c.draw_line(spot(r, 2.5, 18.5), spot(r, 13.5, 18.5), TownMapStyle.COLOR_TIMBER_DARK, 0.4)
	for index: int in 5:
		blob(c, spot(r, 3.6 + index * 2.2, 20.0), Vector2(0.7, 1.5) * u, Color(0.70, 0.75, 0.78), 6)
	var boat: PackedVector2Array = PackedVector2Array([spot(r, 19.0, 6.5), spot(r, 21.8, 10.0), spot(r, 21.6, 18.0), spot(r, 19.0, 21.0), spot(r, 16.6, 18.0), spot(r, 16.4, 10.0)])
	RegionMapLayer.draw_convex(c, PackedVector2Array([spot(r, 21.0, 8.0), spot(r, 23.6, 11.0), spot(r, 23.4, 19.0), spot(r, 20.6, 22.4), spot(r, 18.0, 20.0)]), SHADOW)
	TownInk.shape(c, boat, TownMapStyle.COLOR_TIMBER, w)
	RegionMapLayer.draw_convex(c, PackedVector2Array([spot(r, 19.0, 8.6), spot(r, 20.7, 11.0), spot(r, 20.5, 17.0), spot(r, 19.0, 19.0), spot(r, 17.7, 17.0), spot(r, 17.5, 11.0)]), TownMapStyle.COLOR_TIMBER_DARK)
	c.draw_line(spot(r, 17.0, 14.0), spot(r, 21.2, 14.0), TownMapStyle.COLOR_LOG_END, 0.6)

# A herder's fold: a pen of hurdles with the flock, and a small shed for the shearing.
static func draw_fold(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color) -> void:
	var w: float = TownInk.get_width(state)
	var u: float = unit(r)
	TownInk.ground(c, r, Color(0.55, 0.52, 0.32, 0.6), state)
	hurdles(c, plan(r, 2.2, 9.5, 19.6, 12.2), state)
	workshop(c, r, state, roof, wall, 3.0, 5.0, 10.0, 5.0)
	var flock: int = 9 if is_working(state) else 2
	for index: int in flock:
		var sheep: Vector2 = spot(r, 4.4 + (index % 4) * 4.6 + TownInk.luck(index, 61, TownInk.get_seed(state)) * 1.8, 13.0 + (index / 4) * 3.4 + TownInk.luck(index, 62, TownInk.get_seed(state)))
		var turned: float = 1.0 if TownInk.luck(index, 63, TownInk.get_seed(state)) > 0.4 else -1.0
		blob(c, sheep + Vector2(0.5, 0.6) * u, Vector2(1.4, 0.9) * u, SHADOW, 8)
		TownInk.shape(c, TownInk.ring(sheep, Vector2(1.3, 0.95) * u, 9), Color(0.94, 0.92, 0.86), w * 0.7)
		blob(c, sheep + Vector2(1.25 * turned, -0.25) * u, Vector2(0.55, 0.45) * u, Color(0.22, 0.19, 0.18), 6)

static func hurdles(c: CanvasItem, pen: Rect2, state: Dictionary) -> void:
	var rails: PackedVector2Array = PackedVector2Array()
	var posts: PackedVector2Array = PackedVector2Array()
	var corners: PackedVector2Array = TownInk.quad(pen)
	for side: int in 4:
		var from: Vector2 = corners[side]
		var to: Vector2 = corners[(side + 1) % 4]
		rails.append_array([from, to, from + Vector2(0.0, -0.9), to + Vector2(0.0, -0.9)])
		var count: int = maxi(3, int(from.distance_to(to) / 3.0))
		for index: int in count:
			posts.append_array([from.lerp(to, float(index) / count) + Vector2(0.0, 0.3), from.lerp(to, float(index) / count) + Vector2(0.0, -1.5)])
	TownInk.strokes(c, rails, TownMapStyle.COLOR_TIMBER, 0.34)
	TownInk.strokes(c, posts, TownMapStyle.COLOR_TIMBER_DARK, 0.5)

# A watch post: a cabin on tall legs with a ladder, a banner, and a fire for the watch.
static func draw_watch_post(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color) -> void:
	var u: float = unit(r)
	yard(c, r, state, 0.4)
	RegionMapLayer.draw_convex(c, PackedVector2Array([spot(r, 8.0, 19.0), spot(r, 16.0, 19.0), spot(r, 23.5, 22.5), spot(r, 15.0, 23.0)]), SHADOW)
	TownInk.strokes(c, PackedVector2Array([spot(r, 6.0, 19.0), spot(r, 7.4, 8.0), spot(r, 16.0, 19.0), spot(r, 14.6, 8.0), spot(r, 6.2, 18.0), spot(r, 14.8, 10.5), spot(r, 15.8, 18.0), spot(r, 7.2, 10.5)]), TownMapStyle.COLOR_TIMBER_DARK, 0.6)
	TownInk.raise(c, plan(r, 5.5, 5.5, 11.0, 5.0), roof, wall, state, {"height": 4.0 * u, "rise": 2.6 * u, "over": 1.0 * u, "windows": [0.3, 0.7]})
	c.draw_line(spot(r, 11.0, -1.5), spot(r, 11.0, -8.0), TownMapStyle.COLOR_TIMBER_DARK, 0.4)
	TownInk.shape(c, PackedVector2Array([spot(r, 11.0, -8.0), spot(r, 17.0, -6.8), spot(r, 11.0, -4.6)]), Color(0.70, 0.22, 0.17), TownInk.get_width(state) * 0.7)
	fire_ring(c, spot(r, 20.0, 20.0), 1.8 * u, is_working(state))

# A well (URB1a): a ring of its lining round dark water, a windlass and a small roof on two posts.
static func draw_well(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color) -> void:
	var u: float = unit(r)
	var w: float = TownInk.get_width(state)
	yard(c, r, state, 0.2)
	var middle: Vector2 = spot(r, 12.0, 16.0)
	blob(c, middle + Vector2(2.0, 1.6) * u, Vector2(6.0, 4.6) * u, SHADOW, 14)
	TownInk.shape(c, TownInk.ring(middle + Vector2(0.0, 1.8) * u, Vector2(5.4, 4.0) * u), wall.darkened(0.2), w)
	TownInk.shape(c, TownInk.ring(middle, Vector2(5.4, 4.0) * u), wall, w)
	TownInk.shape(c, TownInk.ring(middle, Vector2(3.7, 2.6) * u), Color(0.13, 0.24, 0.36), w * 0.8)
	TownInk.strokes(c, PackedVector2Array([spot(r, 6.8, 16.5), spot(r, 6.8, 6.5), spot(r, 17.2, 16.5), spot(r, 17.2, 6.5), spot(r, 6.8, 10.5), spot(r, 17.2, 10.5)]), TownMapStyle.COLOR_TIMBER_DARK, 0.7)
	c.draw_line(spot(r, 12.0, 10.5), spot(r, 12.0, 15.5), TownMapStyle.COLOR_LOG_END, 0.3)
	var eaves: PackedVector2Array = PackedVector2Array([spot(r, 5.6, 2.4), spot(r, 18.4, 2.4), spot(r, 19.4, 8.0), spot(r, 4.6, 8.0)])
	TownInk.slope(c, eaves[0], eaves[1], eaves[2], eaves[3], roof, state["roofing"], state, 5)
	TownInk.outline(c, eaves, w)

# A hunter's lodge at the woods' edge: a long low lodge, hides stretched on frames, and a fire.
static func draw_lodge(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color) -> void:
	var u: float = unit(r)
	yard(c, r, state)
	workshop(c, r, state, roof, wall, 3.0, 6.5, 16.5, 6.0, {"rise": 3.0 * u})
	for index: int in 2:
		stretched_hide(c, plan(r, 2.6 + index * 6.0, 15.0, 4.6, 6.0), state)
	# Antlers over the way in.
	TownInk.strokes(c, PackedVector2Array([spot(r, 11.0, 5.4), spot(r, 9.6, 3.2), spot(r, 11.0, 5.4), spot(r, 12.4, 3.2), spot(r, 10.2, 4.2), spot(r, 9.2, 4.4), spot(r, 11.8, 4.2), spot(r, 12.8, 4.4)]), Color(0.93, 0.89, 0.78), 0.42)
	fire_ring(c, spot(r, 18.4, 18.4), 1.9 * u, is_working(state))

static func stretched_hide(c: CanvasItem, r: Rect2, state: Dictionary) -> void:
	c.draw_line(Vector2(r.position.x, r.end.y) + Vector2(0.6, 0.5), r.end + Vector2(1.4, 0.8), SHADOW, 0.9)
	var hide: PackedVector2Array = PackedVector2Array([at(r, 0.2, 0.14), at(r, 0.8, 0.14), at(r, 0.92, 0.5), at(r, 0.78, 0.86), at(r, 0.22, 0.86), at(r, 0.08, 0.5)])
	TownInk.shape(c, hide, HIDE, TownInk.get_width(state) * 0.7)
	TownInk.outline(c, TownInk.quad(r), 0.5, TownMapStyle.COLOR_TIMBER_DARK)

static func draw_carver(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color) -> void:
	var u: float = unit(r)
	var w: float = TownInk.get_width(state)
	yard(c, r, state)
	workshop(c, r, state, roof, wall, 4.0, 6.5, 13.0, 5.5)
	planks(c, spot(r, 2.4, 15.0), u, w)
	# A post with a carved head.
	blob(c, spot(r, 20.2, 19.6), Vector2(1.8, 0.8) * u, SHADOW, 8)
	TownInk.shape(c, TownInk.quad(plan(r, 18.2, 12.0, 2.0, 7.2)), TownMapStyle.COLOR_TIMBER, w)
	TownInk.shape(c, TownInk.ring(spot(r, 19.2, 11.0), Vector2(1.5, 1.6) * u, 9), TownMapStyle.COLOR_LOG_END, w)
	chips(c, plan(r, 11.0, 16.0, 11.0, 6.0), TownMapStyle.COLOR_LOG_END, state)

static func planks(c: CanvasItem, from: Vector2, u: float, w: float) -> void:
	c.draw_rect(Rect2(from + Vector2(1.0, 1.0) * u, Vector2(9.4, 5.6) * u), SHADOW)
	for index: int in 4:
		TownInk.shape(c, TownInk.quad(Rect2(from + Vector2((index % 2) * 0.6, index * 1.4) * u, Vector2(9.0, 1.4) * u)), TownMapStyle.COLOR_LOG_END.darkened(index * 0.05), w * 0.6)

# A joiner's shop, wide open in front, with a table, a wheel and a chair made and waiting.
static func draw_joiner(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color) -> void:
	var u: float = unit(r)
	var w: float = TownInk.get_width(state)
	yard(c, r, state)
	workshop(c, r, state, roof, wall, 3.0, 7.0, 18.0, 6.0, {"open": true, "height": 4.4 * u, "rise": 2.8 * u})
	planks(c, spot(r, 1.8, 16.0), u * 0.9, w)
	TownInk.crate(c, plan(r, 12.0, 17.0, 5.0, 2.6), 1.6 * u, TownMapStyle.COLOR_LOG_END, w * 0.8)
	var wheel: Vector2 = spot(r, 20.2, 18.4)
	TownInk.disc(c, wheel, Vector2(2.2, 2.2) * u, Color(TownMapStyle.COLOR_TIMBER, 0.35), w, 0.6)
	for index: int in 3:
		var spoke: Vector2 = Vector2.from_angle(PI * index / 3.0) * 2.1 * u
		c.draw_line(wheel - spoke, wheel + spoke, TownMapStyle.COLOR_TIMBER_DARK, 0.42)
	c.draw_arc(wheel, 2.1 * u, 0.0, TAU, 16, TownMapStyle.COLOR_TIMBER, 0.65)
	chips(c, plan(r, 4.0, 13.4, 17.0, 3.4), TownMapStyle.COLOR_LOG_END, state, 22)

# A weaver's shed under its thatch, and the season's cloth on the lines.
static func draw_weaver(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color) -> void:
	var u: float = unit(r)
	var w: float = TownInk.get_width(state)
	yard(c, r, state)
	workshop(c, r, state, roof, wall, 3.0, 6.8, 15.0, 5.8, {"windows": [0.5, 0.68, 0.86] if float(state.get("variant", 0.5)) < 0.5 else [0.14, 0.32, 0.5]})
	var first: int = TownInk.get_seed(state)
	for line: int in 2:
		var y: float = 14.4 + line * 4.6
		c.draw_line(spot(r, 2.0, y), spot(r, 22.0, y), TownMapStyle.COLOR_TIMBER_DARK, 0.3)
		for post: float in [2.0, 22.0]:
			c.draw_line(spot(r, post, y - 0.5), spot(r, post, y + 3.4), TownMapStyle.COLOR_TIMBER_DARK, 0.6)
		if not is_working(state):
			continue
		for cloth: int in 4:
			var hung: Rect2 = plan(r, 3.0 + cloth * 4.7, y, 4.0, 3.0)
			c.draw_rect(Rect2(hung.position + Vector2(0.8, 1.0), hung.size), SHADOW)
			TownInk.shape(c, PackedVector2Array([hung.position, Vector2(hung.end.x, hung.position.y), hung.end + Vector2(-0.3, 0.2), Vector2(hung.position.x + 0.2, hung.end.y - 0.2)]), DYES[(first + cloth + line * 2) % DYES.size()], w * 0.7)

# A tannery: vats of bark and water in the ground, and hides drying on their frames.
static func draw_tannery(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color) -> void:
	var u: float = unit(r)
	var w: float = TownInk.get_width(state)
	yard(c, r, state)
	workshop(c, r, state, roof, wall, 2.4, 6.4, 10.5, 5.6)
	for index: int in 2:
		stretched_hide(c, plan(r, 14.4 + index * 4.6, 4.4, 4.0, 6.6), state)
	for index: int in 6:
		var vat: Vector2 = spot(r, 4.4 + (index % 3) * 6.2, 15.6 + (index / 3) * 4.6)
		TownInk.shape(c, TownInk.ring(vat, Vector2(2.4, 1.8) * u), TownMapStyle.COLOR_TIMBER.darkened(0.1), w)
		TownInk.shape(c, TownInk.ring(vat + Vector2(0.0, 0.2) * u, Vector2(1.8, 1.25) * u), [Color(0.42, 0.24, 0.13), Color(0.60, 0.42, 0.22), Color(0.80, 0.77, 0.68)][index % 3] if is_working(state) else EARTH, w * 0.7)
	basket(c, spot(r, 21.6, 20.6), 1.4 * u, Color(0.45, 0.30, 0.18), state)

# A windmill: a round tower, its cap, and four sails; sacks at the door.
static func draw_mill(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color) -> void:
	var u: float = unit(r)
	var w: float = TownInk.get_width(state)
	yard(c, r, state)
	RegionMapLayer.draw_convex(c, PackedVector2Array([spot(r, 6.0, 20.0), spot(r, 15.0, 17.0), spot(r, 23.8, 19.0), spot(r, 23.5, 22.0), spot(r, 12.0, 22.6)]), SHADOW)
	var tower: PackedVector2Array = PackedVector2Array([spot(r, 7.4, 5.0), spot(r, 14.6, 5.0), spot(r, 16.6, 19.0), spot(r, 14.0, 21.0), spot(r, 8.0, 21.0), spot(r, 5.4, 19.0)])
	RegionMapLayer.draw_convex(c, tower, wall)
	RegionMapLayer.draw_convex(c, PackedVector2Array([spot(r, 11.6, 5.0), tower[1], tower[2], tower[3], spot(r, 12.4, 21.0)]), Color(0.0, 0.0, 0.0, 0.14))
	var courses: PackedVector2Array = PackedVector2Array()
	for row: int in range(1, 9):
		var share: float = row / 9.0
		courses.append_array([spot(r, lerpf(7.4, 5.5, share), lerpf(5.0, 19.0, share)), spot(r, lerpf(14.6, 16.5, share), lerpf(5.0, 19.0, share))])
	TownInk.strokes(c, courses, Color(wall.darkened(0.45), 0.4), 0.24)
	TownInk.outline(c, tower, w)
	TownInk.shape(c, TownInk.quad(plan(r, 9.6, 16.8, 2.8, 4.2)), TownMapStyle.COLOR_DOOR, w * 0.7)
	TownInk.shape(c, TownInk.quad(plan(r, 10.2, 10.6, 1.6, 1.8)), TownMapStyle.COLOR_WINDOW, w * 0.6)
	cone(c, spot(r, 11.0, 5.2), Vector2(4.6, 1.7) * u, 4.4 * u, roof, state)
	sails(c, spot(r, 11.0, 5.6), u, 9.4, state)
	sacks(c, spot(r, 18.4, 21.0), u, w)

static func sails(c: CanvasItem, hub: Vector2, u: float, reach: float, state: Dictionary) -> void:
	var w: float = TownInk.get_width(state)
	var turn: float = 0.35 + float(state.get("variant", 0.5))
	for sail: int in 4:
		var out: Vector2 = Vector2.from_angle(turn + PI * 0.5 * sail)
		var side: Vector2 = Vector2(-out.y, out.x)
		var cloth: PackedVector2Array = PackedVector2Array([hub + out * 2.0 * u, hub + out * reach * u, hub + (out * reach + side * 2.2) * u, hub + (out * 2.0 + side * 2.2) * u])
		if is_working(state):
			RegionMapLayer.draw_convex(c, cloth, Color(0.93, 0.89, 0.78, 0.92))
		var laths: PackedVector2Array = PackedVector2Array()
		for lath: int in 5:
			laths.append_array([hub + out * (2.0 + lath * (reach - 2.0) / 4.0) * u, hub + (out * (2.0 + lath * (reach - 2.0) / 4.0) + side * 2.2) * u])
		TownInk.strokes(c, laths, Color(TownMapStyle.COLOR_TIMBER_DARK, 0.8), 0.24)
		TownInk.outline(c, cloth, w * 0.7)
		c.draw_line(hub, hub + out * reach * 1.02 * u, TownMapStyle.COLOR_TIMBER_DARK, 0.6)
	TownInk.disc(c, hub, Vector2(0.9, 0.9) * u, TownMapStyle.COLOR_TIMBER, w)

# A post mill: a small timber mill turned to the wind on its trestle, what a town builds before it can raise a stone tower.
static func draw_post_mill(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color) -> void:
	var u: float = unit(r)
	var w: float = TownInk.get_width(state)
	yard(c, r, state)
	RegionMapLayer.draw_convex(c, PackedVector2Array([spot(r, 6.0, 20.0), spot(r, 15.0, 17.6), spot(r, 21.0, 19.0), spot(r, 20.6, 21.4), spot(r, 11.0, 22.0)]), SHADOW)
	TownInk.strokes(c, PackedVector2Array([spot(r, 5.6, 20.6), spot(r, 10.6, 14.0), spot(r, 16.4, 20.6), spot(r, 11.4, 14.0), spot(r, 11.0, 20.0), spot(r, 11.0, 13.0), spot(r, 5.2, 20.2), spot(r, 16.8, 20.2)]), TownMapStyle.COLOR_TIMBER_DARK, 0.9)
	TownInk.raise(c, plan(r, 7.4, 11.0, 7.2, 5.0), roof, TownMapStyle.COLOR_LOG_END.darkened(0.1), state.merged({"material": "timber", "build": BuildingLook.get_build("timber", str(state.get("wood", "")))}, true), {"height": 7.0 * u, "rise": 2.8 * u, "over": 0.6 * u, "front": true, "windows": [0.5]})
	TownInk.strokes(c, PackedVector2Array([spot(r, 14.4, 15.6), spot(r, 19.6, 20.8)]), TownMapStyle.COLOR_TIMBER, 0.6)
	sails(c, spot(r, 11.0, 8.4), u, 7.4, state)
	sacks(c, spot(r, 18.6, 21.4), u, w)

static func sacks(c: CanvasItem, foot: Vector2, u: float, w: float) -> void:
	for index: int in 3:
		TownInk.disc(c, foot + Vector2(index * 1.8 - (1.8 if index == 2 else 0.0), -1.5 if index == 2 else 0.0) * u, Vector2(1.1, 1.3) * u, TownConstructionPainter.SACK.darkened(index * 0.06), w * 0.7, 0.35)

# --- Metal ---------------------------------------------------------------------------------------

static func draw_forge(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color) -> void:
	var u: float = unit(r)
	var w: float = TownInk.get_width(state)
	yard(c, r, state)
	workshop(c, r, state, roof, wall, 2.6, 6.6, 9.4, 5.6)
	# The hearth's own bay stands open, and lights its yard.
	workshop(c, r, state, roof.darkened(0.07), wall, 12.4, 7.2, 8.4, 5.4, {"open": true, "height": 3.6 * u, "rise": 1.9 * u})
	if is_working(state):
		blob(c, spot(r, 17.2, 11.6), Vector2(1.9, 0.9) * u, Color(GLOW, 0.75), 10)
		blob(c, spot(r, 17.2, 11.7), Vector2(0.9, 0.5) * u, Color(1.0, 0.9, 0.55), 8)
		blob(c, spot(r, 16.8, 14.0), Vector2(4.6, 1.8) * u, Color(GLOW, 0.16), 14)
	TownInk.chimney(c, spot(r, 19.0, 6.2), 2.2 * u, 4.2 * u, false, is_working(state), state)
	# Anvil on its block, a heap of charcoal, and bars leaning to cool.
	TownInk.disc(c, spot(r, 14.2, 17.6), Vector2(1.3, 1.0) * u, TownMapStyle.COLOR_TIMBER, w, 0.4)
	TownInk.shape(c, PackedVector2Array([spot(r, 11.8, 15.4), spot(r, 16.4, 15.4), spot(r, 15.2, 16.6), spot(r, 14.8, 17.4), spot(r, 13.4, 17.4), spot(r, 13.2, 16.6)]), Color(0.30, 0.31, 0.34), w)
	heap(c, spot(r, 5.4, 18.8), Vector2(3.0, 1.9) * u, Color(0.15, 0.14, 0.14), state)
	TownInk.disc(c, spot(r, 20.2, 19.0), Vector2(1.7, 1.7) * u, RegionMapStyle.COLOR_STONE, w, 0.6)
	blob(c, spot(r, 20.2, 19.0), Vector2(0.45, 0.45) * u, TownMapStyle.COLOR_TIMBER_DARK, 6)

# A heap of something: coal, ore, clay, spoil.
static func heap(c: CanvasItem, middle: Vector2, radius: Vector2, color: Color, state: Dictionary) -> void:
	blob(c, middle + Vector2(radius.x * 0.4, radius.y * 0.3), radius, SHADOW, 12)
	var top: PackedVector2Array = PackedVector2Array()
	for index: int in 12:
		var angle: float = TAU * index / 12.0
		var out: float = 0.88 + 0.2 * TownInk.luck(index, 71, TownInk.get_seed(state))
		top.append(middle + Vector2(cos(angle) * radius.x * out, sin(angle) * radius.y * (out if sin(angle) > 0.0 else out * 1.35)))
	TownInk.shape(c, top, color, TownInk.get_width(state))
	blob(c, middle + Vector2(-radius.x * 0.25, -radius.y * 0.55), radius * Vector2(0.5, 0.4), color.lightened(0.16), 8)
	if int(state.get("lod", 0)) >= 1:
		var lumps: PackedVector2Array = PackedVector2Array()
		for index: int in 12:
			var lump: Vector2 = middle + Vector2((TownInk.luck(index, 72, 7) - 0.5) * radius.x * 1.5, (TownInk.luck(index, 73, 7) - 0.6) * radius.y * 1.4)
			lumps.append_array([lump, lump + Vector2(0.6, 0.3)])
		TownInk.strokes(c, lumps, Color(color.lightened(0.3), 0.7), 0.34)

# A shaft furnace of clay with its bellows, ore on one side and slag on the other.
static func draw_bloomery(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color) -> void:
	var u: float = unit(r)
	var w: float = TownInk.get_width(state)
	yard(c, r, state)
	workshop(c, r, state, roof, wall, 2.4, 6.8, 8.6, 5.0, {"open": true, "height": 3.4 * u, "rise": 1.8 * u})
	kiln(c, spot(r, 16.0, 13.4), Vector2(3.9, 2.4) * u, 9.0 * u, Color(0.66, 0.44, 0.30), state)
	# Bellows, of hide between boards.
	TownInk.shape(c, PackedVector2Array([spot(r, 11.6, 14.6), spot(r, 7.0, 12.6), spot(r, 7.0, 16.4)]), HIDE.darkened(0.1), w)
	heap(c, spot(r, 5.4, 20.0), Vector2(3.2, 1.8) * u, Color(0.54, 0.32, 0.22), state)
	heap(c, spot(r, 19.4, 20.4), Vector2(2.8, 1.5) * u, Color(0.24, 0.23, 0.25), state)

# A kiln or furnace standing on its round foot, narrower at the top, its mouth glowing.
static func kiln(c: CanvasItem, foot: Vector2, radius: Vector2, tall: float, color: Color, state: Dictionary, neck: float = 0.5) -> void:
	var w: float = TownInk.get_width(state)
	RegionMapLayer.draw_convex(c, PackedVector2Array([foot + Vector2(-radius.x * 0.4, radius.y), foot + Vector2(radius.x, -radius.y * 0.4), foot + Vector2(radius.x + tall * 0.6, tall * 0.12), foot + Vector2(radius.x + tall * 0.45, tall * 0.34)]), SHADOW)
	var body: PackedVector2Array = PackedVector2Array([foot + Vector2(-radius.x * neck, -tall), foot + Vector2(radius.x * neck, -tall), foot + Vector2(radius.x * lerpf(neck, 1.0, 0.72), -tall * 0.5), foot + Vector2(radius.x, 0.0), foot + Vector2(radius.x * 0.6, radius.y * 0.8), foot + Vector2(-radius.x * 0.6, radius.y * 0.8), foot + Vector2(-radius.x, 0.0), foot + Vector2(-radius.x * lerpf(neck, 1.0, 0.72), -tall * 0.5)])
	RegionMapLayer.draw_convex(c, body, color)
	RegionMapLayer.draw_convex(c, PackedVector2Array([foot + Vector2(radius.x * neck * 0.3, -tall), body[1], body[2], body[3], body[4], foot + Vector2(radius.x * 0.25, radius.y * 0.8)]), Color(0.0, 0.0, 0.0, 0.16))
	if int(state.get("lod", 0)) >= 1:
		var courses: PackedVector2Array = PackedVector2Array()
		for row: int in range(1, 7):
			var share: float = row / 7.0
			var half: float = radius.x * lerpf(neck, 1.0, minf(1.0, share * 1.15))
			courses.append_array([foot + Vector2(-half * 0.95, -tall * (1.0 - share)), foot + Vector2(half * 0.95, -tall * (1.0 - share))])
		TownInk.strokes(c, courses, Color(color.darkened(0.45), 0.4), 0.24)
	TownInk.outline(c, body, w)
	var lit: bool = is_working(state)
	TownInk.shape(c, TownInk.ring(foot + Vector2(0.0, -tall), Vector2(radius.x * neck, radius.y * neck * 0.8), 10), Color(0.16, 0.12, 0.10), w * 0.8)
	var mouth: PackedVector2Array = PackedVector2Array([foot + Vector2(-radius.x * 0.32, radius.y * 0.76), foot + Vector2(-radius.x * 0.3, -radius.y * 0.35), foot + Vector2(0.0, -radius.y * 0.75), foot + Vector2(radius.x * 0.3, -radius.y * 0.35), foot + Vector2(radius.x * 0.32, radius.y * 0.76)])
	TownInk.shape(c, mouth, GLOW if lit else Color(0.16, 0.12, 0.10), w * 0.8)
	if lit:
		blob(c, foot + Vector2(0.0, radius.y * 0.3), Vector2(radius.x * 0.16, radius.y * 0.35), Color(1.0, 0.92, 0.6), 7)
		smoke(c, foot + Vector2(0.0, -tall), radius.x * 0.42, int(state.get("lod", 0)))

# --- Stone and earth -----------------------------------------------------------------------------------

static func draw_quarry(c: CanvasItem, r: Rect2, state: Dictionary) -> void:
	var u: float = unit(r)
	var w: float = TownInk.get_width(state)
	var seed_value: int = TownInk.get_seed(state)
	TownInk.ground(c, r, Color(0.66, 0.62, 0.54, 0.75), state)
	# Ledges cut down into the rock, each with its shaded face to the north.
	for step: int in 4:
		var ledge: PackedVector2Array = PackedVector2Array()
		var radius: Vector2 = Vector2(9.6 - step * 2.0, 8.4 - step * 1.8) * u
		for index: int in 11:
			var angle: float = TAU * index / 11.0
			ledge.append(spot(r, 10.0 + step * 0.2, 11.0 + step * 0.5) + Vector2(cos(angle) * radius.x, sin(angle) * radius.y) * (0.92 + 0.13 * TownInk.luck(index, 81 + step, seed_value)))
		TownInk.shape(c, ledge, RegionMapStyle.COLOR_STONE_LIGHT.lerp(RegionMapStyle.COLOR_ROCK_DARK, step / 3.6), w)
		if int(state.get("lod", 0)) >= 1:
			var cuts: PackedVector2Array = PackedVector2Array()
			for index: int in range(6, 11):
				for part: int in 3:
					var top: Vector2 = ledge[index].lerp(ledge[(index + 1) % 11], part / 3.0)
					cuts.append_array([top, top + Vector2(0.1, 1.3 * u)])
			TownInk.strokes(c, cuts, Color(TownInk.INK, 0.35), 0.26)
	c.draw_line(spot(r, 14.5, 16.0), spot(r, 21.5, 23.0), Color(TownMapStyle.COLOR_EARTH, 0.85), 2.2 * u)
	crane(c, spot(r, 18.6, 11.6), 8.0 * u, state)
	blocks(c, spot(r, 18.4, 2.6), 2, 3, Vector2(2.2, 1.5) * u, 0.5 * u, RegionMapStyle.COLOR_STONE_LIGHT, w)

# Two legs and a long arm with a block on its rope.
static func crane(c: CanvasItem, foot: Vector2, tall: float, state: Dictionary) -> void:
	var peak: Vector2 = foot + Vector2(0.0, -tall)
	var tip: Vector2 = peak + Vector2(-tall * 0.75, tall * 0.22)
	TownInk.strokes(c, PackedVector2Array([foot + Vector2(-tall * 0.24, 0.0), peak, foot + Vector2(tall * 0.24, 0.0), peak, foot + Vector2(tall * 0.1, tall * 0.02), tip]), TownMapStyle.COLOR_TIMBER_DARK, 0.62)
	c.draw_line(tip, tip + Vector2(0.0, tall * 0.42), Color(0.3, 0.26, 0.2), 0.28)
	if is_working(state):
		TownInk.shape(c, TownInk.quad(Rect2(tip + Vector2(-tall * 0.12, tall * 0.42), Vector2(tall * 0.24, tall * 0.16))), RegionMapStyle.COLOR_STONE_LIGHT, TownInk.get_width(state) * 0.8)

# A mine: a timbered mouth in its own hill of spoil, the winding frame over the shaft, and what came up.
static func draw_mine(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color, dug: Color) -> void:
	var u: float = unit(r)
	var w: float = TownInk.get_width(state)
	TownInk.ground(c, r, Color(0.50, 0.42, 0.33, 0.75), state)
	heap(c, spot(r, 8.0, 9.4), Vector2(7.0, 5.2) * u, Color(0.52, 0.46, 0.36), state)
	var mouth: Rect2 = plan(r, 4.8, 8.6, 6.0, 5.4)
	TownInk.shape(c, TownInk.quad(mouth), Color(0.08, 0.07, 0.07), w)
	TownInk.strokes(c, PackedVector2Array([mouth.position, Vector2(mouth.position.x, mouth.end.y), Vector2(mouth.end.x, mouth.position.y), mouth.end, mouth.position - Vector2(0.8, 0.0) * u, Vector2(mouth.end.x + 0.8 * u, mouth.position.y)]), TownMapStyle.COLOR_TIMBER.lightened(0.1), 0.9 * u)
	# Rails of timber out to where the tubs are tipped.
	TownInk.strokes(c, PackedVector2Array([spot(r, 6.6, 14.0), spot(r, 9.0, 21.5), spot(r, 9.0, 14.0), spot(r, 11.4, 21.5)]), TownMapStyle.COLOR_TIMBER_DARK, 0.4)
	TownInk.crate(c, plan(r, 7.6, 17.0, 3.6, 2.4), 1.4 * u, TownMapStyle.COLOR_TIMBER, w * 0.8)
	blob(c, spot(r, 9.4, 16.6), Vector2(1.4, 0.7) * u, dug, 8)
	# The winding frame.
	TownInk.shape(c, TownInk.quad(plan(r, 16.0, 10.6, 5.0, 3.6)), Color(0.10, 0.09, 0.09), w)
	TownInk.strokes(c, PackedVector2Array([spot(r, 15.2, 14.6), spot(r, 17.6, 3.6), spot(r, 21.8, 14.6), spot(r, 19.4, 3.6), spot(r, 16.0, 10.8), spot(r, 21.0, 10.8), spot(r, 17.6, 3.6), spot(r, 19.4, 3.6)]), TownMapStyle.COLOR_TIMBER_DARK, 0.7)
	TownInk.disc(c, spot(r, 18.5, 4.4), Vector2(1.6, 1.6) * u, TownMapStyle.COLOR_TIMBER, w)
	c.draw_line(spot(r, 18.5, 4.8), spot(r, 18.5, 12.4), Color(0.3, 0.26, 0.2), 0.3)
	heap(c, spot(r, 18.6, 20.0), Vector2(3.8, 2.1) * u, dug, state)

static func draw_stone_shed(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color) -> void:
	var u: float = unit(r)
	var w: float = TownInk.get_width(state)
	yard(c, r, state)
	workshop(c, r, state, roof, wall, 3.4, 6.6, 9.4, 5.6)
	workshop(c, r, state, roof.darkened(0.06), wall, 13.0, 7.2, 8.0, 5.0, {"open": true, "height": 3.2 * u, "rise": 1.6 * u})
	blocks(c, spot(r, 2.6, 15.4), 3, 2, Vector2(3.0, 2.0) * u, 0.7 * u, RegionMapStyle.COLOR_STONE_LIGHT, w)
	# One on the banker, half dressed.
	TownInk.crate(c, plan(r, 15.4, 17.0, 4.6, 2.8), 2.0 * u, RegionMapStyle.COLOR_STONE, w)
	chips(c, plan(r, 13.0, 18.0, 9.0, 4.5), RegionMapStyle.COLOR_STONE_LIGHT, state)

# A clamp: green bricks stacked, plastered over and fired where they stand, with more drying under straw.
static func draw_brick_clamp(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color) -> void:
	var u: float = unit(r)
	var w: float = TownInk.get_width(state)
	yard(c, r, state)
	workshop(c, r, state, roof, wall, 13.4, 6.4, 8.0, 5.0)
	TownInk.crate(c, plan(r, 2.6, 6.6, 9.0, 5.6), 4.6 * u, TownMapStyle.COLOR_BRICK, w)
	TownInk.crate(c, plan(r, 4.0, 5.2, 6.2, 3.6), 5.6 * u, TownMapStyle.COLOR_BRICK.lightened(0.06), w)
	for index: int in 3:
		TownInk.shape(c, TownInk.quad(plan(r, 3.8 + index * 2.6, 10.0, 1.4, 2.2)), GLOW if is_working(state) else Color(0.16, 0.12, 0.10), w * 0.7)
	if is_working(state):
		smoke(c, spot(r, 7.0, 0.4), 1.6 * u, int(state.get("lod", 0)))
	for row: int in 2:
		blocks(c, spot(r, 2.6, 15.6 + row * 3.6), 7, 1, Vector2(2.1, 1.2) * u, 0.6 * u, TownMapStyle.COLOR_BRICK.lightened(0.26), w * 0.7)
	heap(c, spot(r, 20.0, 15.4), Vector2(2.4, 1.6) * u, Color(0.60, 0.42, 0.30), state)

# A potter's kiln like a bottle, the workshop, and boards of pots set out to dry.
static func draw_potter(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color) -> void:
	var u: float = unit(r)
	var w: float = TownInk.get_width(state)
	yard(c, r, state)
	workshop(c, r, state, roof, wall, 2.4, 6.8, 10.6, 5.6)
	kiln(c, spot(r, 18.0, 11.6), Vector2(4.0, 2.6) * u, 9.6 * u, TownMapStyle.COLOR_BRICK.lightened(0.08), state, 0.34)
	for row: int in 2:
		TownInk.shape(c, TownInk.quad(plan(r, 2.2, 17.6 + row * 3.6, 15.0, 0.9)), TownMapStyle.COLOR_TIMBER, w * 0.7)
		for index: int in 6:
			pot(c, spot(r, 3.6 + index * 2.5, 17.6 + row * 3.6), (0.85 + 0.35 * TownInk.luck(index, 91 + row, TownInk.get_seed(state))) * u, [Color(0.74, 0.42, 0.26), Color(0.60, 0.34, 0.24), Color(0.82, 0.62, 0.42)][(index + row) % 3], state)
	heap(c, spot(r, 20.4, 19.6), Vector2(2.4, 1.6) * u, Color(0.60, 0.42, 0.30), state)

static func pot(c: CanvasItem, foot: Vector2, s: float, color: Color, state: Dictionary) -> void:
	TownInk.shape(c, PackedVector2Array([foot + Vector2(-s * 0.45, -s * 2.0), foot + Vector2(s * 0.45, -s * 2.0), foot + Vector2(s * 0.95, -s * 1.1), foot + Vector2(s * 0.5, 0.0), foot + Vector2(-s * 0.5, 0.0), foot + Vector2(-s * 0.95, -s * 1.1)]), color, TownInk.get_width(state) * 0.6)

# A charcoal burner's hearth: wood stacked under turf, smoking day and night, on black ground.
static func draw_charcoal(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color) -> void:
	var u: float = unit(r)
	var w: float = TownInk.get_width(state)
	TownInk.ground(c, r, Color(0.24, 0.21, 0.18, 0.72), state)
	var foot: Vector2 = spot(r, 9.0, 13.0)
	blob(c, foot + Vector2(2.6, 1.4) * u, Vector2(8.2, 4.4) * u, SHADOW, 16)
	var mound: PackedVector2Array = PackedVector2Array()
	for index: int in 15:
		var angle: float = PI + PI * index / 14.0
		mound.append(foot + Vector2(cos(angle) * 7.6, sin(angle) * 8.4) * u)
	for index: int in range(1, 9):
		var angle: float = PI * index / 9.0
		mound.append(foot + Vector2(cos(angle) * 7.6, sin(angle) * 3.4) * u)
	TownInk.shape(c, mound, Color(0.38, 0.34, 0.22), w)
	RegionMapLayer.draw_convex(c, PackedVector2Array([foot + Vector2(1.0, -8.2) * u, foot + Vector2(5.2, -6.2) * u, foot + Vector2(7.4, -1.5) * u, foot + Vector2(6.4, 1.6) * u, foot + Vector2(3.0, 3.0) * u]), Color(0.0, 0.0, 0.0, 0.2))
	var turfs: PackedVector2Array = PackedVector2Array()
	for index: int in 30:
		var turf: Vector2 = foot + Vector2((TownInk.luck(index, 95, 3) - 0.5) * 12.0, -6.6 * TownInk.luck(index, 96, 3) + 1.6) * u
		turfs.append_array([turf, turf + Vector2(1.0, 0.25) * u])
	TownInk.strokes(c, turfs, Color(0.52, 0.54, 0.30, 0.8), 0.4)
	if is_working(state):
		for vent: int in 3:
			blob(c, foot + Vector2(-4.0 + vent * 4.0, 0.4) * u, Vector2(0.6, 0.45) * u, GLOW, 6)
		smoke(c, foot + Vector2(0.0, -8.6) * u, 2.0 * u, int(state.get("lod", 0)))
		smoke(c, foot + Vector2(3.0, -6.6) * u, 1.3 * u, 0)
	log_pile(c, spot(r, 2.0, 18.4), 5, 2, 1.1 * u, w)
	TownInk.raise(c, plan(r, 17.4, 9.6, 5.4, 4.0), roof, wall.darkened(0.25), state, {"height": 2.8 * u, "rise": 2.4 * u, "over": 0.7 * u, "front": true, "door": 0.5, "door_width": 1.6 * u})
	heap(c, spot(r, 18.8, 19.6), Vector2(3.4, 1.9) * u, Color(0.12, 0.11, 0.12), state)

static func draw_lime_kiln(c: CanvasItem, r: Rect2, state: Dictionary) -> void:
	var u: float = unit(r)
	var w: float = TownInk.get_width(state)
	yard(c, r, state)
	kiln(c, spot(r, 9.0, 13.6), Vector2(6.4, 3.8) * u, 9.4 * u, RegionMapStyle.COLOR_STONE, state, 0.74)
	heap(c, spot(r, 19.0, 17.6), Vector2(3.4, 2.2) * u, TownMapStyle.COLOR_LIME, state)
	log_pile(c, spot(r, 16.0, 7.0), 3, 2, 1.0 * u, w)
	blocks(c, spot(r, 2.4, 19.6), 4, 1, Vector2(2.4, 1.6) * u, 0.7 * u, RegionMapStyle.COLOR_STONE, w)

static func draw_mortar_yard(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color) -> void:
	var u: float = unit(r)
	var w: float = TownInk.get_width(state)
	yard(c, r, state)
	workshop(c, r, state, roof, wall, 2.8, 6.6, 11.0, 5.2, {"open": true})
	for index: int in 2:
		var tub: Vector2 = spot(r, 6.4 + index * 7.4, 17.6)
		TownInk.disc(c, tub, Vector2(3.0, 2.3) * u, TownMapStyle.COLOR_TIMBER, w, 0.8)
		TownInk.shape(c, TownInk.ring(tub, Vector2(2.3, 1.65) * u), TownMapStyle.COLOR_LIME.darkened(0.12), w * 0.7)
		c.draw_line(tub, tub + Vector2(2.6, -3.6) * u, TownMapStyle.COLOR_TIMBER_DARK, 0.45)
	heap(c, spot(r, 19.0, 9.6), Vector2(3.0, 2.2) * u, Color(0.84, 0.75, 0.52), state)

static func draw_mason_yard(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color) -> void:
	var u: float = unit(r)
	var w: float = TownInk.get_width(state)
	yard(c, r, state)
	workshop(c, r, state, roof, wall, 2.6, 6.4, 11.0, 5.8)
	blocks(c, spot(r, 2.4, 15.2), 3, 2, Vector2(3.0, 2.1) * u, 0.7 * u, RegionMapStyle.COLOR_STONE_LIGHT, w)
	# An arch laid out on the ground to be sure of it.
	c.draw_arc(spot(r, 17.4, 21.6), 3.6 * u, PI, TAU, 12, RegionMapStyle.COLOR_STONE_LIGHT, 1.3 * u)
	c.draw_arc(spot(r, 17.4, 21.6), 4.3 * u, PI, TAU, 12, TownInk.INK, w * 0.8)
	c.draw_arc(spot(r, 17.4, 21.6), 2.9 * u, PI, TAU, 12, TownInk.INK, w * 0.8)
	crane(c, spot(r, 20.0, 14.8), 9.0 * u, state)

static func draw_sculptor(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color) -> void:
	var u: float = unit(r)
	var w: float = TownInk.get_width(state)
	yard(c, r, state)
	workshop(c, r, state, roof, wall, 2.8, 6.6, 12.0, 5.6)
	# A figure on its plinth.
	TownInk.crate(c, plan(r, 15.6, 17.4, 5.0, 3.0), 1.8 * u, RegionMapStyle.COLOR_STONE, w)
	TownInk.shape(c, PackedVector2Array([spot(r, 17.2, 11.4), spot(r, 19.2, 11.4), spot(r, 19.8, 16.8), spot(r, 16.4, 16.8)]), RegionMapStyle.COLOR_STONE_LIGHT, w)
	TownInk.shape(c, TownInk.ring(spot(r, 18.2, 10.4), Vector2(1.1, 1.2) * u, 9), RegionMapStyle.COLOR_STONE_LIGHT.lightened(0.1), w)
	blocks(c, spot(r, 2.6, 16.4), 2, 1, Vector2(3.4, 2.8) * u, 0.9 * u, RegionMapStyle.COLOR_STONE_LIGHT, w)
	chips(c, plan(r, 10.0, 16.0, 12.0, 6.5), RegionMapStyle.COLOR_STONE_LIGHT, state)

static func draw_tileworks(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color) -> void:
	var u: float = unit(r)
	var w: float = TownInk.get_width(state)
	yard(c, r, state)
	workshop(c, r, state, roof, wall, 2.4, 6.6, 11.0, 5.6)
	kiln(c, spot(r, 18.4, 11.8), Vector2(3.8, 2.4) * u, 6.4 * u, TownMapStyle.COLOR_BRICK, state, 0.62)
	for row: int in 2:
		TownInk.shape(c, TownInk.quad(plan(r, 2.2, 16.8 + row * 3.6, 19.6, 0.8)), TownMapStyle.COLOR_TIMBER, w * 0.7)
		blocks(c, spot(r, 2.8, 15.4 + row * 3.6), 9, 1, Vector2(1.6, 1.3) * u, 0.5 * u, TownMapStyle.COLOR_TILE_ORANGE, w * 0.6)

static func draw_paver_yard(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color) -> void:
	var u: float = unit(r)
	var w: float = TownInk.get_width(state)
	yard(c, r, state)
	workshop(c, r, state, roof, wall, 2.6, 6.2, 9.6, 5.0, {"open": true})
	# A stretch laid to show the work, and slabs stacked to go.
	for row: int in 3:
		for column: int in 4:
			TownInk.shape(c, TownInk.quad(plan(r, 2.4 + column * 3.0 + (row % 2) * 0.8, 14.2 + row * 2.6, 2.8, 2.4)), RegionMapStyle.COLOR_STONE.lightened(0.12 * TownInk.luck(row * 4 + column, 97, TownInk.get_seed(state))), w * 0.6)
	for index: int in 2:
		TownInk.crate(c, plan(r, 17.0, 9.0 + index * 7.6, 4.6, 3.4), 2.6 * u, RegionMapStyle.COLOR_STONE, w)

# --- The town's own --------------------------------------------------------------------------------

# A storehouse: a long barn with a cross porch for the carts, and what is waiting to go in.
static func draw_storehouse(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color) -> void:
	var u: float = unit(r)
	var w: float = TownInk.get_width(state)
	yard(c, r, state)
	# No two towns build them alike: a long store with a loading porch at one end or in the middle, or a great barn with a
	# lean-to on its side.
	var way: int = clampi(int(float(state.get("variant", 0.5)) * 4.0), 0, 3)
	if way == 3:
		workshop(c, r, state, roof.darkened(0.08), wall.darkened(0.06), 14.4, 9.4, 7.4, 7.4, {"height": 3.4 * u, "rise": 1.8 * u, "door": -1.0, "windows": [0.5]})
		TownInk.raise(c, plan(r, 2.6, 8.8, 12.6, 9.4), roof, wall, state, {"height": 4.8 * u, "rise": 5.4 * u, "over": 0.9 * u, "front": true, "door": 0.5, "door_width": 4.8 * u})
		TownInk.crate(c, plan(r, 15.6, 18.6, 3.6, 2.6), 1.9 * u, TownConstructionPainter.CRATE, w)
		sacks(c, spot(r, 4.6, 21.6), u, w)
		return
	var porch: float = [3.2, 8.6, 14.0][way]
	workshop(c, r, state, roof, wall, 2.0, 7.4, 20.0, 7.6, {"height": 4.6 * u, "rise": 3.4 * u, "door": -1.0, "windows": [[0.62, 0.88], [0.14, 0.86], [0.12, 0.38]][way]})
	TownInk.raise(c, plan(r, porch, 10.4, 6.8, 6.4), roof.darkened(0.05), wall, state, {"height": 4.8 * u, "rise": 3.2 * u, "over": 0.7 * u, "front": true, "door": 0.5, "door_width": 4.2 * u})
	if not (state.get("signs", []) as Array).is_empty():
		TownSignPainter.board(c, state["signs"][0], spot(r, porch + 3.4, 9.4), 1.7 * u, w)
	var goods: float = 13.0 if way == 0 else 2.6
	TownInk.crate(c, plan(r, goods, 18.4, 3.6, 2.6), 1.9 * u, TownConstructionPainter.CRATE, w)
	TownInk.crate(c, plan(r, goods + 2.4, 19.8, 2.8, 2.2), 1.5 * u, TownConstructionPainter.CRATE.lightened(0.08), w)
	sacks(c, spot(r, 9.6 if way == 2 else 18.4, 20.6), u, w)

# A meeting hall: the longest roof in the town, steep and low-eaved, with its posts carved and its banner out.
static func draw_hall(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color) -> void:
	var u: float = unit(r)
	var w: float = TownInk.get_width(state)
	TownInk.ground(c, r, Color(0.64, 0.57, 0.42, 0.7), state)
	workshop(c, r, state, roof, wall, 1.4, 9.0, 21.2, 8.0, {"height": 4.4 * u, "rise": 5.6 * u, "over": 1.3 * u, "door": -1.0, "windows": [0.1, 0.22, 0.78, 0.9]})
	TownInk.raise(c, plan(r, 8.4, 11.6, 7.2, 7.4), roof.darkened(0.04), wall, state, {"height": 4.8 * u, "rise": 5.0 * u, "over": 1.0 * u, "front": true, "door": 0.5, "door_width": 3.2 * u, "door_color": Color(0.50, 0.18, 0.14)})
	# Horns where the rafters cross.
	for end: float in [0.4, 23.6]:
		TownInk.strokes(c, PackedVector2Array([spot(r, end, 3.4), spot(r, end - 0.9, 1.2), spot(r, end, 3.4), spot(r, end + 0.9, 1.2)]), TownMapStyle.COLOR_TIMBER_DARK, 0.6)
	for side: float in [5.4, 18.6]:
		c.draw_line(spot(r, side, 21.6), spot(r, side, 14.0), TownMapStyle.COLOR_TIMBER_DARK, 0.55)
		TownInk.shape(c, PackedVector2Array([spot(r, side, 14.2), spot(r, side + 2.6, 14.2), spot(r, side + 2.6, 18.6), spot(r, side + 1.3, 17.6), spot(r, side, 18.6)]), Color(0.62, 0.20, 0.16), w * 0.7)
	# The town's signs: the first over the door, and one on each banner.
	var signs: Array = state.get("signs", [])
	if not signs.is_empty():
		TownSignPainter.board(c, signs[0], spot(r, 12.0, 8.6), 2.0 * u, w)
		TownSignPainter.mark(c, signs[0], spot(r, 6.7, 16.0), 2.5 * u, TownSignPainter.CARVED)
		TownSignPainter.mark(c, signs.back(), spot(r, 19.9, 16.0), 2.5 * u, TownSignPainter.CARVED)
	fire_ring(c, spot(r, 12.0, 22.0), 1.4 * u, true)

static func draw_mender(c: CanvasItem, r: Rect2, state: Dictionary) -> void:
	var u: float = unit(r)
	var w: float = TownInk.get_width(state)
	yard(c, r, state, 0.8)
	# A workbench under a striped awning.
	RegionMapLayer.draw_convex(c, PackedVector2Array([spot(r, 5.4, 12.0), spot(r, 17.0, 12.0), spot(r, 19.6, 15.0), spot(r, 7.6, 15.0)]), SHADOW)
	TownInk.strokes(c, PackedVector2Array([spot(r, 4.4, 9.4), spot(r, 4.4, 14.4), spot(r, 16.6, 9.4), spot(r, 16.6, 14.4)]), TownMapStyle.COLOR_TIMBER_DARK, 0.6)
	for stripe: int in 6:
		RegionMapLayer.draw_convex(c, PackedVector2Array([spot(r, 5.0 + stripe * 1.83, 4.0), spot(r, 5.0 + (stripe + 1) * 1.83, 4.0), spot(r, 4.0 + (stripe + 1) * 2.17, 10.0), spot(r, 4.0 + stripe * 2.17, 10.0)]), Color(0.86, 0.79, 0.62) if stripe % 2 == 0 else Color(0.68, 0.36, 0.26))
	TownInk.outline(c, PackedVector2Array([spot(r, 5.0, 4.0), spot(r, 16.0, 4.0), spot(r, 17.0, 10.0), spot(r, 4.0, 10.0)]), w)
	TownInk.crate(c, plan(r, 5.6, 14.4, 9.4, 2.2), 1.6 * u, TownMapStyle.COLOR_TIMBER, w)
	TownInk.strokes(c, PackedVector2Array([spot(r, 7.0, 13.4), spot(r, 9.0, 12.6), spot(r, 11.0, 13.4), spot(r, 13.4, 13.0)]), Color(0.32, 0.33, 0.36), 0.6)
	fire_ring(c, spot(r, 19.0, 18.4), 1.6 * u, is_working(state))
	log_pile(c, spot(r, 3.0, 19.0), 3, 2, 0.9 * u, w)
