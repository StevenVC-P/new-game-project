class_name TownTradePainter
extends RefCounted

# Specialised buildings (LineSpecialties): what a workshop becomes when its family gives itself to one kind of goods. Each is
# a building better than the workshop it was, in one of a few shapes, and its goods stand in the yard, so a cooper is known
# by the casks and an armourer by the mail. SHOPS says which shape and which goods; a new specialty needs a line there and,
# if nothing here will do, an entry in put(). The ones with ground of their own (orchard, vineyard, masons and so on) keep
# their drawings in TownBuildingPainter.
#
# Laid out on its 24 by 24 grid. Goods are drawn from the foot up, `u` the size of one unit: about six wide.

const IRON: Color = Color(0.34, 0.36, 0.40)
const STEEL: Color = Color(0.72, 0.75, 0.80)
const COPPER: Color = Color(0.76, 0.43, 0.25)
const BRONZE: Color = Color(0.72, 0.54, 0.27)
const GOLD: Color = Color(0.92, 0.74, 0.30)
const SALT: Color = Color(0.95, 0.95, 0.93)
const FLEECE: Color = Color(0.94, 0.92, 0.86)
const PITCH: Color = Color(0.17, 0.14, 0.13)
const SAND: Color = Color(0.86, 0.77, 0.54)
const FUR: Color = Color(0.42, 0.27, 0.17)

# {specialty: [shape, [[goods, across, down], ...]]}.
const SHOPS: Dictionary = {
	"dairy": ["wing", [["churns", 4.6, 21.0], ["cheeses", 12.0, 21.6], ["cow", 19.0, 21.0]]],
	"shearing_barn": ["gable", [["fleeces", 4.4, 21.0], ["sheep", 12.6, 21.4], ["sheep", 18.6, 20.0]]],
	"felt_yard": ["long", [["felts", 5.0, 21.4], ["felt_sheet", 12.4, 21.6], ["fleeces", 19.6, 21.2]]],
	"ox_yard": ["pen", [["ox", 7.0, 16.4], ["ox", 15.4, 15.6], ["ox", 11.0, 20.6]]],
	"horse_yard": ["pen", [["horse", 7.0, 16.8], ["horse", 15.6, 16.0], ["foal", 11.6, 21.0]]],
	"logging_camp": ["open", [["trunks", 7.4, 22.0], ["sledge", 18.0, 21.6]]],
	"tar_works": ["kiln", [["tar", 5.0, 21.8], ["tar", 11.6, 21.8], ["logs", 18.4, 21.6]], Color(0.42, 0.34, 0.26)],
	"ash_house": ["long", [["ash", 5.0, 20.4], ["lye", 12.4, 20.6], ["ash", 19.4, 20.8]]],
	"fish_smokehouse": ["smoke", [["fish", 5.0, 21.6], ["casks", 12.6, 21.8], ["fish", 19.0, 21.6]]],
	"saltworks": ["open", [["pans", 8.0, 21.8], ["salt", 19.0, 20.6]]],
	"salting_house": ["long", [["fish", 4.8, 21.6], ["casks", 12.0, 21.8], ["salt", 19.4, 20.8]]],
	"fish_oil_house": ["long", [["cauldron", 5.4, 21.4], ["jars", 12.6, 21.8], ["fish", 19.4, 21.6]]],
	"furriers_lodge": ["wing", [["furs", 5.0, 21.8], ["coats", 14.0, 21.6]]],
	"game_smokehouse": ["smoke", [["hams", 5.0, 21.6], ["game", 12.4, 21.6], ["hams", 19.2, 21.6]]],
	"bowyer": ["open", [["target", 5.0, 21.6], ["bows", 12.4, 21.6], ["arrows", 19.4, 21.8]]],
	"grindstone_yard": ["open", [["grindstone", 5.0, 21.4], ["millstones", 14.6, 21.2]]],
	"sawmill": ["open", [["saw", 6.4, 21.8], ["boards", 17.6, 22.0]]],
	"cooperage": ["open", [["casks", 5.0, 21.8], ["buckets", 12.2, 21.6], ["casks", 19.2, 21.8]]],
	"cabinetmaker": ["wing", [["dresser", 4.8, 21.8], ["table", 12.0, 21.4], ["chair", 19.0, 21.4]]],
	"cartwright": ["open", [["cart", 7.0, 21.6], ["plough", 18.0, 21.4]]],
	"boatyard": ["gable", [["hull", 11.6, 22.2]]],
	"turners_shop": ["long", [["lathe", 5.6, 21.6], ["bowls", 13.6, 21.6], ["bowls", 19.8, 21.6]]],
	"shield_maker": ["open", [["shields", 7.4, 21.6], ["shields", 17.4, 21.6]]],
	"siege_yard": ["gable", [["catapult", 8.0, 22.0], ["trunks", 19.0, 22.0]]],
	"basketry": ["long", [["osiers", 4.6, 21.6], ["baskets", 12.0, 21.6], ["baskets", 19.0, 21.6]]],
	"stonecutters_yard": ["open", [["cut_stone", 6.0, 21.6], ["millstones", 17.0, 21.2]]],
	"pottery_house": ["kiln", [["pots", 5.6, 21.6], ["glazed", 13.6, 21.6], ["clay", 20.0, 20.6]], Color(0.70, 0.36, 0.25)],
	"glasshouse": ["kiln", [["bottles", 5.6, 21.6], ["bottles", 13.0, 21.6], ["sand", 20.0, 20.6]], Color(0.80, 0.70, 0.54)],
	"fine_ware_kiln": ["kiln", [["fine_ware", 6.0, 21.6], ["fine_ware", 14.6, 21.6], ["clay", 20.6, 20.6]], Color(0.84, 0.80, 0.72)],
	"ironworks": ["works", [["ore", 4.8, 20.4], ["iron_bars", 12.0, 21.6], ["charcoal", 19.6, 20.4]]],
	"steelworks": ["works", [["steel_bars", 5.4, 21.6], ["steel_bars", 12.4, 21.6], ["charcoal", 19.6, 20.4]]],
	"bronze_foundry": ["works", [["bell", 5.4, 21.8], ["bronze_bars", 12.4, 21.6], ["copper_ore", 19.6, 20.4]]],
	"toolsmith": ["forge", [["tools", 6.0, 21.6], ["anvil", 13.0, 21.0], ["iron_bars", 19.6, 21.6]]],
	"weaponsmith": ["forge", [["swords", 5.6, 21.6], ["anvil", 12.6, 21.0], ["spears", 19.2, 21.8]]],
	"armourer": ["forge", [["armour", 4.6, 21.8], ["anvil", 11.6, 21.0], ["shields", 19.0, 21.6]]],
	"coppersmith": ["forge", [["copper_pots", 5.4, 21.6], ["anvil", 13.0, 21.0], ["copper_pots", 19.6, 21.6]]],
	"nailer": ["forge", [["kegs", 5.0, 21.6], ["anvil", 12.4, 21.0], ["kegs", 19.4, 21.6]]],
	"cutler": ["forge", [["knives", 5.6, 21.6], ["grindstone", 13.2, 21.4], ["knives", 20.0, 21.6]]],
	"jeweller": ["wing", [["jewels", 6.0, 21.6], ["strongbox", 14.0, 21.4]]],
	"wool_weavers": ["long", [["blankets", 12.0, 21.6]]],
	"linen_house": ["wing", [["bleaching", 12.0, 21.6]]],
	"ropewalk": ["walk", [["ropes", 12.0, 18.6], ["coils", 5.4, 22.4], ["coils", 18.4, 22.4]]],
	"dyeworks": ["long", [["dye_vats", 6.6, 21.4], ["dyed", 17.0, 21.6]]],
	"tailor": ["wing", [["dresses", 12.0, 21.6]]],
	"quilter": ["long", [["quilts", 12.0, 21.6]]],
	"paper_house": ["wing", [["sheets", 8.4, 21.6], ["books", 19.0, 21.6]]],
	"tanyard": ["long", [["tan_vats", 6.6, 21.4], ["hides", 17.6, 21.8]]],
	"cobbler": ["long", [["boots", 7.0, 21.6], ["hides", 18.0, 21.8]]],
	"saddler": ["open", [["saddle", 5.6, 21.6], ["saddle", 13.0, 21.6], ["harness", 19.6, 21.6]]],
	"leather_armourer": ["long", [["jerkin", 4.8, 21.8], ["jerkin", 10.6, 21.8], ["hides", 18.4, 21.8]]],
	"chandler": ["long", [["candles", 7.0, 21.6], ["cauldron", 18.4, 21.4]]],
	"soapworks": ["open", [["cauldron", 5.4, 21.4], ["cakes", 13.4, 21.6], ["ash", 20.0, 20.8]]],
	"bakehouse": ["long", [["oven", 5.4, 21.8], ["loaves", 13.6, 21.6], ["sacks", 19.0, 21.6]]],
	"brewhouse": ["wing", [["copper", 5.0, 21.6], ["casks", 12.6, 21.8], ["casks", 19.4, 21.8]]],
	"oil_press": ["open", [["press", 6.4, 22.0], ["jars", 14.0, 21.8], ["sacks", 19.0, 21.6]]],
}
# Those with a ground plan of their own (draw).
const GROUNDS: Array[String] = ["flax_farm", "market_garden", "block_quarry", "sand_pit"]
# Mines and pits, by what comes up.
const DUG: Dictionary = {"iron_mine": Color(0.56, 0.31, 0.20), "copper_mine": Color(0.34, 0.56, 0.47), "tin_mine": Color(0.66, 0.64, 0.60), "salt_mine": SALT}

static func draw(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color, specialty: String) -> void:
	if DUG.has(specialty):
		TownBuildingPainter.draw_mine(c, r, state, roof, wall, DUG[specialty])
		return
	match specialty:
		"flax_farm":
			draw_flax(c, r, state)
			return
		"market_garden":
			draw_market_garden(c, r, state, roof, wall)
			return
		"block_quarry":
			TownBuildingPainter.draw_quarry(c, r, state)
			TownBuildingPainter.crane(c, TownBuildingPainter.spot(r, 6.6, 10.0), 8.0 * TownBuildingPainter.unit(r), state)
			for block: int in 3:
				TownInk.crate(c, TownBuildingPainter.plan(r, 1.6 + block * 3.6, 18.6 + (block % 2) * 1.4, 3.2, 2.2), 1.8 * TownBuildingPainter.unit(r), RegionMapStyle.COLOR_STONE_LIGHT, TownInk.get_width(state))
			return
		"sand_pit":
			draw_sand_pit(c, r, state, roof, wall)
			return
	var shop: Array = SHOPS[specialty]
	raise(c, r, state, roof, wall, shop)
	var u: float = TownBuildingPainter.unit(r)
	for goods: Array in shop[1]:
		put(c, goods[0], TownBuildingPainter.spot(r, goods[1], goods[2]), u, state)

# --- The buildings -------------------------------------------------------------------------------------------------

static func raise(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color, shop: Array) -> void:
	var u: float = TownBuildingPainter.unit(r)
	var busy: bool = TownBuildingPainter.is_working(state)
	var lod: int = int(state.get("lod", 0))
	var west: bool = float(state.get("variant", 0.5)) < 0.5
	TownBuildingPainter.yard(c, r, state)
	match str(shop[0]):
		"long":
			TownBuildingPainter.workshop(c, r, state, roof, wall, 2.2, 8.0, 19.6, 6.4, {"height": 4.8 * u, "rise": 3.8 * u, "over": 1.0 * u, "door": 0.3 if west else 0.7, "door_width": 2.6 * u, "windows": [0.5, 0.66, 0.84] if west else [0.16, 0.34, 0.5]})
			TownInk.chimney(c, TownBuildingPainter.spot(r, 17.4 if west else 6.0, 4.4), 2.2 * u, 4.4 * u, true, busy, state)
		"wing":
			TownBuildingPainter.workshop(c, r, state, roof, wall, 2.0, 8.0, 20.0, 6.0, {"height": 5.6 * u, "rise": 3.4 * u, "over": 0.9 * u, "door": 0.62 if west else 0.38, "door_width": 2.4 * u, "windows": [0.5, 0.78, 0.92] if west else [0.08, 0.22, 0.5]})
			TownInk.chimney(c, TownBuildingPainter.spot(r, 18.6 if west else 4.6, 4.0), 2.2 * u, 4.2 * u, true, busy, state)
			TownInk.raise(c, TownBuildingPainter.plan(r, 2.0 if west else 14.4, 9.2, 7.6, 6.8), roof.darkened(0.05), wall, state, {"height": 5.6 * u, "rise": 4.4 * u, "over": 0.9 * u, "front": true, "windows": [0.3, 0.7]})
		"gable":
			TownBuildingPainter.workshop(c, r, state, roof.darkened(0.08), wall, 15.6, 9.0, 6.4, 5.6, {"height": 3.2 * u, "rise": 1.6 * u, "door": -1.0, "windows": [0.5]})
			TownInk.raise(c, TownBuildingPainter.plan(r, 3.0, 7.6, 13.4, 8.0), roof, wall, state, {"height": 4.8 * u, "rise": 5.8 * u, "over": 1.0 * u, "front": true, "door": 0.5, "door_width": 5.2 * u})
		"open":
			TownBuildingPainter.workshop(c, r, state, roof, wall, 2.2, 8.0, 12.6, 6.4, {"open": true, "height": 5.0 * u, "rise": 3.4 * u, "over": 1.0 * u})
			TownInk.raise(c, TownBuildingPainter.plan(r, 14.4, 8.4, 7.6, 7.2), roof.darkened(0.05), wall, state, {"height": 5.2 * u, "rise": 4.4 * u, "over": 0.9 * u, "front": true, "door": 0.5, "door_width": 2.6 * u})
		"kiln":
			TownBuildingPainter.workshop(c, r, state, roof, wall, 2.2, 8.0, 11.4, 6.4, {"height": 4.8 * u, "rise": 3.4 * u, "over": 0.9 * u, "windows": [0.6, 0.84] if west else [0.16, 0.4]})
			TownBuildingPainter.kiln(c, TownBuildingPainter.spot(r, 18.4, 13.0), Vector2(4.4, 2.6) * u, 12.0 * u, shop[2], state, 0.32)
		"works":
			# Two furnaces against a stone house with a great stack.
			TownBuildingPainter.workshop(c, r, state, roof, wall, 2.2, 7.4, 10.0, 6.4, {"open": true, "height": 5.0 * u, "rise": 3.2 * u, "over": 0.9 * u})
			TownInk.chimney(c, TownBuildingPainter.spot(r, 9.0, 4.0), 2.8 * u, 6.6 * u, true, busy, state)
			for furnace: int in 2:
				TownBuildingPainter.kiln(c, TownBuildingPainter.spot(r, 14.8 + furnace * 5.6, 14.0), Vector2(2.7, 1.8) * u, 8.0 * u, Color(0.62, 0.36, 0.26), state, 0.55)
		"forge":
			TownInk.raise(c, TownBuildingPainter.plan(r, 2.4, 7.8, 8.4, 7.4), roof, wall, state, {"height": 5.0 * u, "rise": 4.8 * u, "over": 0.9 * u, "front": true, "door": 0.5, "door_width": 2.6 * u})
			TownBuildingPainter.workshop(c, r, state, roof.darkened(0.07), wall, 10.8, 8.4, 11.0, 6.0, {"open": true, "height": 4.4 * u, "rise": 2.8 * u, "over": 0.9 * u})
			if busy:
				for fire: int in 2:
					var hearth: Vector2 = TownBuildingPainter.spot(r, 13.8 + fire * 5.0, 13.4)
					TownBuildingPainter.blob(c, hearth, Vector2(1.7, 0.9) * u, Color(TownBuildingPainter.GLOW, 0.8), 10)
					TownBuildingPainter.blob(c, hearth, Vector2(0.8, 0.45) * u, Color(1.0, 0.9, 0.55), 8)
				TownBuildingPainter.blob(c, TownBuildingPainter.spot(r, 16.4, 16.0), Vector2(6.0, 1.8) * u, Color(TownBuildingPainter.GLOW, 0.15), 14)
			TownInk.chimney(c, TownBuildingPainter.spot(r, 15.0, 6.0), 2.4 * u, 5.4 * u, true, busy, state)
		"smoke":
			# A tall house with no windows, smoke leaking from its ridge.
			TownBuildingPainter.workshop(c, r, state, roof.darkened(0.06), wall, 13.0, 9.0, 8.6, 5.4, {"height": 3.6 * u, "rise": 2.2 * u, "windows": [0.5]})
			TownInk.raise(c, TownBuildingPainter.plan(r, 4.0, 8.4, 9.0, 7.0), roof, wall.darkened(0.12), state, {"height": 7.4 * u, "rise": 4.4 * u, "over": 0.8 * u, "front": true, "door": 0.5, "door_width": 2.2 * u})
			if busy:
				for vent: int in 2:
					TownBuildingPainter.smoke(c, TownBuildingPainter.spot(r, 8.5, -3.0 + vent * 3.0), 1.3 * u, lod)
		"walk":
			TownBuildingPainter.workshop(c, r, state, roof, wall, 0.8, 8.0, 22.4, 4.4, {"open": true, "height": 3.8 * u, "rise": 2.6 * u, "over": 0.7 * u})
		"pen":
			TownBuildingPainter.workshop(c, r, state, roof, wall, 2.4, 5.4, 19.2, 4.8, {"height": 4.0 * u, "rise": 3.0 * u, "over": 0.9 * u, "door": 0.5, "door_width": 3.6 * u, "windows": [0.12, 0.26, 0.74, 0.88]})
			TownBuildingPainter.hurdles(c, TownBuildingPainter.plan(r, 2.0, 12.0, 20.0, 10.4), state)

# --- The goods -----------------------------------------------------------------------------------------------------

# Points from a flat list of across and up, in units from `foot`.
static func poly(foot: Vector2, u: float, flat: Array) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for index: int in flat.size() / 2:
		points.append(foot + Vector2(flat[index * 2], flat[index * 2 + 1]) * u)
	return points

# Goods SHOPS names that put() can't draw, for the test (tests/trade_looks_validation.gd).
static var missing: Dictionary = {}

static func put(c: CanvasItem, goods: String, p: Vector2, u: float, state: Dictionary) -> void:
	var w: float = TownInk.get_width(state) * 0.8
	var wood: Color = TownMapStyle.COLOR_LOG_END
	var dark: Color = TownMapStyle.COLOR_TIMBER_DARK
	var stone: Color = RegionMapStyle.COLOR_STONE_LIGHT
	match goods:
		"casks", "tar", "kegs":
			var color: Color = {"casks": TownMapStyle.COLOR_TIMBER.lightened(0.08), "tar": PITCH.lightened(0.08), "kegs": TownMapStyle.COLOR_TIMBER}[goods]
			var size: float = 0.78 if goods == "kegs" else 1.0
			barrel(c, p + Vector2(0.0, -2.0) * u, u * size, color, w)
			barrel(c, p + Vector2(-1.7, 0.0) * u, u * size, color, w)
			barrel(c, p + Vector2(1.5, 0.0) * u, u * size, color.lightened(0.05), w)
			if goods == "kegs":
				for keg: float in [-1.7, 1.5]:
					TownInk.strokes(c, poly(p, u, [keg - 0.5, -2.0, keg - 0.2, -2.7, keg, -1.9, keg + 0.2, -2.8, keg + 0.5, -2.0, keg + 0.5, -2.6]), IRON, 0.3)
		"buckets":
			for index: int in 3:
				var at: Vector2 = p + Vector2(-2.0 + index * 2.0, -0.4 * (index % 2)) * u
				TownInk.shape(c, poly(at, u, [-0.85, -1.6, 0.85, -1.6, 0.6, 0.0, -0.6, 0.0]), wood.darkened(0.06 * index), w)
				c.draw_arc(at + Vector2(0.0, -1.6) * u, 0.8 * u, PI, TAU, 8, dark, 0.28)
		"baskets":
			for index: int in 3:
				var at: Vector2 = p + Vector2(-2.0 + index * 2.0, -1.4 if index == 1 else 0.0) * u
				TownInk.shape(c, poly(at, u, [-1.2, -1.5, 1.2, -1.5, 0.8, 0.0, -0.8, 0.0]), wood.darkened(0.1 * (index % 2)), w)
				TownInk.strokes(c, poly(at, u, [-1.05, -1.0, 1.05, -1.0, -0.9, -0.5, 0.9, -0.5]), dark, 0.22)
				c.draw_arc(at + Vector2(0.0, -1.5) * u, 1.0 * u, PI, TAU, 8, dark, 0.32)
		"osiers":
			for index: int in 6:
				c.draw_line(p + Vector2(-1.4 + index * 0.55, 0.0) * u, p + Vector2(-2.2 + index * 0.9, -5.6 - (index % 2) * 0.7) * u, Color(0.60, 0.52, 0.28).darkened(0.1 * (index % 3)), 0.42)
			c.draw_line(p + Vector2(-1.7, -2.0) * u, p + Vector2(1.9, -2.0) * u, dark, 0.5)
		"boards":
			TownBuildingPainter.planks(c, p + Vector2(-4.8, -5.4) * u, u, w)
		"logs":
			TownBuildingPainter.log_pile(c, p + Vector2(-3.4, -4.0) * u, 3, 2, 1.1 * u, w)
		"trunks":
			TownBuildingPainter.log_pile(c, p + Vector2(-4.6, -6.0) * u, 4, 3, 1.2 * u, w)
		"sledge":
			TownInk.strokes(c, poly(p, u, [-4.0, 0.0, 3.6, 0.0, 3.6, 0.0, 4.4, -1.2]), dark, 0.6)
			for index: int in 2:
				TownInk.shape(c, poly(p, u, [-3.8, -1.7 - index * 1.4, 3.2, -1.7 - index * 1.4, 3.2, -0.3 - index * 1.4, -3.8, -0.3 - index * 1.4]), TownMapStyle.COLOR_TIMBER.lightened(0.08 * index), w)
		"saw":
			# A trunk over the pit and the long saw standing in it.
			TownInk.shape(c, poly(p, u, [-4.6, -0.8, 4.6, -0.8, 4.6, 0.6, -4.6, 0.6]), Color(0.20, 0.15, 0.11), w)
			TownInk.shape(c, poly(p, u, [-5.0, -3.4, 5.0, -3.4, 5.0, -1.4, -5.0, -1.4]), TownMapStyle.COLOR_TIMBER.lightened(0.1), w)
			TownInk.shape(c, TownInk.ring(p + Vector2(5.0, -2.4) * u, Vector2(0.6, 1.0) * u, 8), wood, w)
			TownInk.shape(c, poly(p, u, [0.0, -6.6, 1.0, -6.6, 0.8, 0.2, 0.2, 0.2]), STEEL, w)
			c.draw_line(p + Vector2(-0.8, -6.6) * u, p + Vector2(1.8, -6.6) * u, dark, 0.6)
		"cart":
			wheel(c, p + Vector2(2.4, -1.6) * u, 1.7 * u, w)
			TownInk.shape(c, poly(p, u, [-4.0, -4.6, 4.2, -4.6, 3.6, -2.0, -3.4, -2.0]), wood.darkened(0.08), w)
			TownInk.strokes(c, poly(p, u, [-3.7, -3.3, 3.9, -3.3, -4.0, -2.6, -6.4, -0.6]), dark, 0.42)
			wheel(c, p + Vector2(-1.6, -1.4) * u, 1.8 * u, w)
		"plough":
			TownInk.strokes(c, poly(p, u, [-3.6, -0.6, 3.4, -1.8, 1.6, -1.4, 3.6, -5.0, 0.2, -1.2, 2.2, -4.6]), dark, 0.62)
			TownInk.shape(c, poly(p, u, [-0.6, -1.0, 1.4, -1.4, -0.4, 0.8]), IRON, w)
			wheel(c, p + Vector2(-3.4, -0.6) * u, 0.9 * u, w)
		"hull":
			# A boat in frame on the slip, planked halfway up.
			TownInk.strokes(c, poly(p, u, [-7.0, 0.4, 7.0, 0.4, -4.0, 0.4, -4.0, -1.2, 4.0, 0.4, 4.0, -1.2]), dark, 0.7)
			TownInk.shape(c, poly(p, u, [-7.6, -5.6, 7.2, -5.0, 5.2, -1.6, 3.0, -0.8, -4.0, -0.8, -6.0, -2.0]), Color(0.30, 0.21, 0.14), w)
			TownInk.shape(c, poly(p, u, [-6.9, -3.5, 6.3, -3.3, 5.2, -1.6, 3.0, -0.8, -4.0, -0.8, -6.0, -2.0]), wood, w)
			TownInk.strokes(c, poly(p, u, [-6.4, -2.5, 5.6, -2.3, -5.2, -1.6, 4.6, -1.5]), dark, 0.28)
			var ribs: PackedVector2Array = PackedVector2Array()
			for rib: int in 9:
				ribs.append_array(poly(p, u, [-6.0 + rib * 1.4, -3.4, -6.2 + rib * 1.5, -6.0]))
			TownInk.strokes(c, ribs, wood.darkened(0.12), 0.5)
		"lathe":
			TownInk.strokes(c, poly(p, u, [-3.0, 0.0, -3.0, -3.4, 2.6, 0.0, 2.6, -3.4, -3.4, -2.2, 3.0, -2.2]), dark, 0.6)
			TownInk.shape(c, poly(p, u, [-2.4, -3.6, 2.0, -3.4, 2.0, -2.8, -2.4, -2.6]), wood, w)
			c.draw_arc(p + Vector2(-2.6, -1.0) * u, 6.0 * u, -1.25, -0.35, 10, TownMapStyle.COLOR_TIMBER, 0.45)
		"bowls":
			table(c, p, u, 5.4, w)
			for index: int in 4:
				var at: Vector2 = p + Vector2(-2.0 + index * 1.35, -2.4) * u
				TownInk.shape(c, poly(at, u, [-0.7, -0.9, 0.7, -0.9, 0.35, 0.0, -0.35, 0.0]), [wood, TownMapStyle.COLOR_TIMBER, wood.darkened(0.15)][index % 3], w * 0.8)
		"dresser":
			TownInk.crate(c, Rect2(p + Vector2(-2.4, -1.6) * u, Vector2(4.8, 1.6) * u), 4.4 * u, Color(0.50, 0.28, 0.17), w)
			TownInk.strokes(c, poly(p, u, [-2.0, -2.8, 2.0, -2.8, -2.0, -1.4, 2.0, -1.4, 0.0, -4.0, 0.0, -0.3]), dark, 0.3)
		"table":
			table(c, p, u, 6.0, w)
			TownInk.disc(c, p + Vector2(0.0, -3.0) * u, Vector2(0.8, 0.6) * u, TownBuildingPainter.DYES[0], w)
		"chair":
			TownInk.shape(c, poly(p, u, [-1.4, -5.4, 0.8, -5.4, 0.8, -2.4, -1.4, -2.4]), Color(0.54, 0.31, 0.19), w)
			TownInk.shape(c, poly(p, u, [-1.4, -2.6, 1.8, -2.6, 2.2, -1.8, -1.2, -1.8]), Color(0.60, 0.36, 0.22), w)
			TownInk.strokes(c, poly(p, u, [-1.2, -1.8, -1.2, 0.0, 2.0, -1.8, 2.0, 0.0]), dark, 0.5)
		"shields":
			TownInk.strokes(c, poly(p, u, [-4.0, 0.0, -4.0, -3.0, 4.0, 0.0, 4.0, -3.0, -4.2, -2.6, 4.2, -2.6]), dark, 0.5)
			for index: int in 3:
				var at: Vector2 = p + Vector2(-2.7 + index * 2.7, -1.8) * u
				TownInk.disc(c, at, Vector2(1.45, 1.6) * u, [TownBuildingPainter.DYES[0], TownBuildingPainter.DYES[1], TownBuildingPainter.DYES[2]][index], w)
				TownInk.strokes(c, PackedVector2Array([at - Vector2(1.3, 0.0) * u, at + Vector2(1.3, 0.0) * u]), TownBuildingPainter.DYES[3], 0.5 * u)
				TownInk.disc(c, at, Vector2(0.45, 0.5) * u, STEEL, w * 0.7)
		"catapult":
			TownInk.shape(c, poly(p, u, [-5.4, -2.6, 5.4, -2.6, 5.4, -1.4, -5.4, -1.4]), TownMapStyle.COLOR_TIMBER, w)
			TownInk.strokes(c, poly(p, u, [-1.6, -2.6, 0.2, -6.4, 2.2, -2.6, 0.2, -6.4]), dark, 0.8)
			c.draw_line(p + Vector2(3.4, -2.4) * u, p + Vector2(-4.4, -8.4) * u, wood.darkened(0.1), 0.95)
			TownInk.disc(c, p + Vector2(-4.6, -8.6) * u, Vector2(1.1, 0.9) * u, stone, w)
			for side: float in [-3.8, 3.8]:
				wheel(c, p + Vector2(side, -0.8) * u, 1.3 * u, w)
		"cut_stone":
			for index: int in 4:
				TownInk.crate(c, Rect2(p + Vector2(-3.6 + (index % 2) * 3.6 + (index / 2) * 0.8, -1.6 - (index / 2) * 1.7) * u, Vector2(3.3, 1.5) * u), 1.4 * u, stone, w)
		"millstones":
			for index: int in 3:
				var at: Vector2 = p + Vector2(-3.4 + index * 3.2, -0.6 * (index % 2)) * u
				TownInk.disc(c, at + Vector2(0.0, 0.6) * u, Vector2(2.0, 1.5) * u, stone.darkened(0.2), w, 0.4)
				TownInk.disc(c, at, Vector2(2.0, 1.5) * u, stone, w)
				TownBuildingPainter.blob(c, at, Vector2(0.45, 0.35) * u, TownInk.INK, 6)
		"grindstone":
			TownInk.disc(c, p + Vector2(0.0, -3.0) * u, Vector2(2.4, 2.6) * u, stone.darkened(0.08), w)
			TownInk.strokes(c, poly(p, u, [-2.8, 0.0, 0.0, -3.0, 2.8, 0.0, 0.0, -3.0, 0.0, -3.0, 1.8, -3.8]), dark, 0.62)
		"pots", "glazed", "fine_ware", "jars", "copper_pots":
			var colors: Array = {"pots": [Color(0.74, 0.42, 0.26), Color(0.60, 0.34, 0.24), Color(0.82, 0.62, 0.42)], "glazed": [Color(0.28, 0.50, 0.40), Color(0.72, 0.56, 0.22), Color(0.26, 0.40, 0.56)], "fine_ware": [Color(0.94, 0.93, 0.90), Color(0.42, 0.56, 0.78), Color(0.94, 0.93, 0.90)], "jars": [Color(0.66, 0.48, 0.32), Color(0.56, 0.40, 0.28), Color(0.72, 0.56, 0.36)], "copper_pots": [COPPER, COPPER.lightened(0.15), COPPER.darkened(0.12)]}[goods]
			if goods != "jars":
				table(c, p, u, 6.0, w)
			for index: int in 4:
				TownBuildingPainter.pot(c, p + (Vector2(-2.9 + index * 1.95, 0.0) if goods == "jars" else Vector2(-2.4 + index * 1.6, -2.3)) * u, (0.95 if goods == "jars" else 0.85) * u, colors[index % 3], state)
		"bottles":
			table(c, p, u, 6.0, w)
			for index: int in 5:
				var at: Vector2 = p + Vector2(-2.4 + index * 1.2, -2.3) * u
				TownInk.shape(c, poly(at, u, [-0.2, -2.2, 0.2, -2.2, 0.5, -1.2, 0.5, 0.0, -0.5, 0.0, -0.5, -1.2]), [Color(0.44, 0.74, 0.66, 0.9), Color(0.40, 0.60, 0.82, 0.9), Color(0.82, 0.66, 0.34, 0.9)][index % 3], w * 0.7)
		"iron_bars", "steel_bars", "bronze_bars":
			ingots(c, p, u, {"iron_bars": IRON, "steel_bars": STEEL, "bronze_bars": BRONZE}[goods], w)
		"ore", "charcoal", "copper_ore", "sand", "clay", "salt", "ash", "fleeces":
			var color: Color = {"ore": Color(0.54, 0.32, 0.22), "charcoal": Color(0.15, 0.14, 0.14), "copper_ore": DUG["copper_mine"], "sand": SAND, "clay": Color(0.62, 0.43, 0.30), "salt": SALT, "ash": Color(0.70, 0.68, 0.65), "fleeces": FLEECE}[goods]
			TownBuildingPainter.heap(c, p, Vector2(3.0, 1.9) * u, color, state)
		"bell":
			TownInk.strokes(c, poly(p, u, [-2.8, 0.0, -2.4, -6.4, 2.8, 0.0, 2.4, -6.4, -3.0, -6.2, 3.0, -6.2]), dark, 0.65)
			TownInk.shape(c, poly(p, u, [-0.7, -5.8, 0.7, -5.8, 1.2, -3.0, 1.9, -1.6, -1.9, -1.6, -1.2, -3.0]), BRONZE, w)
		"anvil":
			TownInk.disc(c, p, Vector2(1.3, 1.0) * u, TownMapStyle.COLOR_TIMBER, w, 0.4)
			TownInk.shape(c, poly(p, u, [-2.4, -2.6, 2.4, -2.6, 1.0, -1.4, 0.8, -0.4, -0.8, -0.4, -1.0, -1.4]), IRON, w)
		"tools", "swords", "spears", "knives":
			rack(c, p, u, 6.0 if goods != "knives" else 5.0)
			for index: int in 5:
				var x: float = -2.2 + index * 1.1
				match goods:
					"tools":
						c.draw_line(p + Vector2(x, -4.0) * u, p + Vector2(x, -1.0) * u, TownMapStyle.COLOR_TIMBER, 0.42)
						if index % 2 == 0:
							TownInk.shape(c, poly(p, u, [x - 0.7, -1.4, x + 0.7, -1.4, x + 0.7, -0.6, x - 0.7, -0.6]), IRON, w * 0.7)
						else:
							c.draw_arc(p + Vector2(x, -0.9) * u, 0.8 * u, -0.4, PI, 8, STEEL, 0.42)
					"swords":
						TownInk.shape(c, poly(p, u, [x - 0.28, -3.8, x + 0.28, -3.8, x + 0.22, -0.9, x, -0.3, x - 0.22, -0.9]), STEEL, w * 0.7)
						c.draw_line(p + Vector2(x - 0.6, -3.8) * u, p + Vector2(x + 0.6, -3.8) * u, BRONZE, 0.42)
					"spears":
						c.draw_line(p + Vector2(x, 0.0) * u, p + Vector2(x + 0.4, -6.4) * u, TownMapStyle.COLOR_TIMBER, 0.36)
						TownInk.shape(c, poly(p, u, [x + 0.4, -8.2, x + 0.8, -6.8, x + 0.4, -6.2, x, -6.8]), STEEL, w * 0.6)
					"knives":
						TownInk.shape(c, poly(p, u, [x - 0.25, -2.6, x + 0.25, -2.6, x + 0.1, -0.8]), STEEL, w * 0.6)
						c.draw_line(p + Vector2(x, -3.7) * u, p + Vector2(x, -2.6) * u, FUR, 0.5)
		"armour", "jerkin":
			var plate: Color = STEEL if goods == "armour" else TownBuildingPainter.HIDE.darkened(0.12)
			TownBuildingPainter.blob(c, p + Vector2(1.0, 0.2) * u, Vector2(2.0, 0.8) * u, TownBuildingPainter.SHADOW, 8)
			c.draw_line(p, p + Vector2(0.0, -6.4) * u, dark, 0.6)
			TownInk.shape(c, poly(p, u, [-1.9, -5.4, 1.9, -5.4, 1.5, -3.2, 1.7, -1.4, -1.7, -1.4, -1.5, -3.2]), plate, w)
			TownInk.strokes(c, poly(p, u, [0.0, -5.2, 0.0, -1.6, -1.5, -2.6, 1.5, -2.6]), TownInk.INK, 0.26)
			TownInk.disc(c, p + Vector2(0.0, -6.6) * u, Vector2(0.95, 1.05) * u, plate.lightened(0.08), w)
		"jewels":
			table(c, p, u, 7.0, w)
			TownInk.shape(c, poly(p, u, [-3.2, -2.7, 3.2, -2.7, 3.2, -1.8, -3.2, -1.8]), Color(0.30, 0.16, 0.32), w)
			for index: int in 5:
				var at: Vector2 = p + Vector2(-2.4 + index * 1.2, -2.9) * u
				TownInk.shape(c, poly(at, u, [0.0, -0.8, 0.5, 0.0, 0.0, 0.6, -0.5, 0.0]), [GOLD, Color(0.80, 0.22, 0.26), GOLD, Color(0.26, 0.62, 0.52), Color(0.36, 0.48, 0.86)][index], w * 0.6)
		"strongbox":
			TownInk.crate(c, Rect2(p + Vector2(-2.4, -1.8) * u, Vector2(4.8, 1.8) * u), 2.4 * u, Color(0.46, 0.30, 0.18), w)
			TownInk.strokes(c, poly(p, u, [-1.3, -4.0, -1.3, 0.0, 1.3, -4.0, 1.3, 0.0]), IRON, 0.5)
			TownInk.disc(c, p + Vector2(0.0, -1.5) * u, Vector2(0.45, 0.5) * u, GOLD, w * 0.7)
		"blankets", "dyed", "dresses", "quilts", "sheets", "coats":
			hang(c, goods, p, u, state)
		"bleaching":
			# Lengths of linen laid on the grass for the sun.
			for index: int in 3:
				TownInk.shape(c, poly(p, u, [-9.4 + index * 0.5, -4.8 + index * 2.0, 8.6 + index * 0.5, -4.8 + index * 2.0, 8.8 + index * 0.5, -3.5 + index * 2.0, -9.2 + index * 0.5, -3.5 + index * 2.0]), Color(0.96, 0.95, 0.90), w * 0.7)
		"ropes":
			for index: int in 3:
				c.draw_line(p + Vector2(-10.4, -1.6 + index * 1.2) * u, p + Vector2(10.4, -1.6 + index * 1.2) * u, Color(0.80, 0.68, 0.42), 0.5)
			for side: float in [-10.4, 0.0, 10.4]:
				TownInk.strokes(c, poly(p, u, [side, -3.0, side, 2.0]), dark, 0.75)
		"coils":
			for index: int in 2:
				var at: Vector2 = p + Vector2(-1.4 + index * 2.9, 0.0) * u
				TownInk.disc(c, at, Vector2(1.35, 1.0) * u, Color(0.80, 0.68, 0.42), w, 0.3)
				TownBuildingPainter.blob(c, at, Vector2(0.55, 0.4) * u, Color(0.42, 0.33, 0.20), 7)
		"dye_vats", "tan_vats":
			var dyes: Array = [TownBuildingPainter.DYES[0], TownBuildingPainter.DYES[1], TownBuildingPainter.DYES[2]] if goods == "dye_vats" else [Color(0.42, 0.24, 0.13), Color(0.60, 0.42, 0.22), Color(0.30, 0.18, 0.11)]
			for index: int in 3:
				vat(c, p + Vector2(-3.4 + index * 3.4, -2.2 * (index % 2)) * u, u * 0.72, dyes[index] if TownBuildingPainter.is_working(state) else TownBuildingPainter.EARTH, w)
		"lye":
			vat(c, p + Vector2(0.0, -0.6) * u, u, Color(0.62, 0.62, 0.56), w)
		"hides":
			for index: int in 2:
				TownBuildingPainter.stretched_hide(c, Rect2(p + Vector2(-4.4 + index * 4.6, -5.8) * u, Vector2(4.0, 5.8) * u), state)
		"furs":
			for index: int in 2:
				var hung: Rect2 = Rect2(p + Vector2(-3.6 + index * 3.8, -5.8) * u, Vector2(3.3, 5.8) * u)
				TownInk.outline(c, TownInk.quad(hung), 0.5, dark)
				TownInk.shape(c, PackedVector2Array([TownBuildingPainter.at(hung, 0.25, 0.1), TownBuildingPainter.at(hung, 0.75, 0.1), TownBuildingPainter.at(hung, 0.95, 0.5), TownBuildingPainter.at(hung, 0.6, 0.92), TownBuildingPainter.at(hung, 0.4, 0.92), TownBuildingPainter.at(hung, 0.05, 0.5)]), FUR.lightened(0.22 * index), w)
		"boots":
			table(c, p, u, 8.0, w)
			for index: int in 4:
				var at: Vector2 = p + Vector2(-3.0 + index * 1.9, -2.3) * u
				TownInk.shape(c, poly(at, u, [-0.5, -2.0, 0.3, -2.0, 0.3, 0.0, -0.5, 0.0]), [FUR, Color(0.24, 0.17, 0.13), Color(0.60, 0.36, 0.20)][index % 3], w * 0.7)
				TownInk.shape(c, poly(at, u, [-0.5, -0.8, 1.0, -0.6, 1.0, 0.0, -0.5, 0.0]), [FUR, Color(0.24, 0.17, 0.13), Color(0.60, 0.36, 0.20)][index % 3], w * 0.7)
		"saddle":
			TownInk.strokes(c, poly(p, u, [-2.4, 0.0, -1.6, -3.0, 2.4, 0.0, 1.6, -3.0, -2.6, -3.0, 2.6, -3.0]), dark, 0.6)
			TownInk.shape(c, poly(p, u, [-2.0, -4.6, -0.8, -3.9, 0.8, -3.9, 2.0, -4.8, 1.9, -2.6, 0.8, -1.4, -0.8, -1.4, -1.9, -2.6]), Color(0.56, 0.30, 0.16), w)
		"harness":
			rack(c, p, u, 4.6)
			for index: int in 3:
				c.draw_arc(p + Vector2(-1.6 + index * 1.6, -2.5) * u, 0.72 * u, 0.0, TAU, 12, FUR.darkened(0.25), 0.6)
		"candles":
			for row: int in 2:
				var at: Vector2 = p + Vector2(0.0, -row * 3.0) * u
				rack(c, at, u, 9.0)
				var tallow: PackedVector2Array = PackedVector2Array()
				for candle: int in 9:
					tallow.append_array(poly(at, u, [-3.8 + candle * 0.95, -3.8, -3.8 + candle * 0.95, -1.6]))
				TownInk.strokes(c, tallow, Color(0.96, 0.91, 0.74), 0.62 * u)
		"cakes":
			TownBuildingPainter.blocks(c, p + Vector2(-3.4, -3.4) * u, 3, 2, Vector2(1.8, 1.2) * u, 0.5 * u, Color(0.90, 0.88, 0.76), w)
		"cauldron":
			TownBuildingPainter.fire_ring(c, p, 1.9 * u, TownBuildingPainter.is_working(state))
			TownInk.strokes(c, poly(p, u, [-2.6, 0.2, 0.0, -6.0, 2.6, 0.2, 0.0, -6.0]), dark, 0.5)
			TownInk.shape(c, poly(p, u, [-1.7, -3.2, 1.7, -3.2, 1.9, -2.2, 1.0, -0.9, -1.0, -0.9, -1.9, -2.2]), IRON.darkened(0.2), w)
		"oven":
			var dome: PackedVector2Array = PackedVector2Array()
			for index: int in 11:
				dome.append(p + Vector2(cos(PI + PI * index / 10.0) * 3.4, sin(PI + PI * index / 10.0) * 4.6) * u)
			TownInk.shape(c, dome, Color(0.72, 0.52, 0.38), w)
			TownInk.shape(c, poly(p, u, [-1.2, 0.0, -1.1, -1.3, 0.0, -2.0, 1.1, -1.3, 1.2, 0.0]), TownBuildingPainter.GLOW if TownBuildingPainter.is_working(state) else Color(0.16, 0.12, 0.10), w)
			if TownBuildingPainter.is_working(state):
				TownBuildingPainter.smoke(c, p + Vector2(0.0, -4.8) * u, 1.0 * u, int(state.get("lod", 0)))
		"loaves":
			table(c, p, u, 7.0, w)
			for index: int in 5:
				var at: Vector2 = p + Vector2(-2.6 + (index % 3) * 2.3 + (index / 3) * 1.1, -2.6 - (index / 3) * 0.9) * u
				TownInk.disc(c, at, Vector2(1.05, 0.65) * u, Color(0.84, 0.58, 0.28).lightened(0.08 * (index % 2)), w * 0.8)
		"sacks":
			TownBuildingPainter.sacks(c, p + Vector2(-0.8, -0.8) * u, u, w)
		"copper":
			# The brewer's copper, set in brick over its fire.
			TownInk.crate(c, Rect2(p + Vector2(-2.6, -1.8) * u, Vector2(5.2, 1.8) * u), 1.6 * u, TownMapStyle.COLOR_BRICK, w)
			TownInk.disc(c, p + Vector2(0.0, -3.0) * u, Vector2(2.3, 1.5) * u, COPPER, w)
			TownInk.disc(c, p + Vector2(0.0, -3.4) * u, Vector2(1.7, 1.0) * u, Color(0.80, 0.62, 0.30), w)
		"press":
			TownInk.crate(c, Rect2(p + Vector2(-3.0, -1.6) * u, Vector2(6.0, 1.6) * u), 0.8 * u, stone, w)
			TownInk.strokes(c, poly(p, u, [-2.8, -1.0, -2.8, -8.0, 2.8, -1.0, 2.8, -8.0]), dark, 0.85)
			TownInk.shape(c, poly(p, u, [-3.4, -8.4, 3.4, -8.4, 3.4, -7.0, -3.4, -7.0]), TownMapStyle.COLOR_TIMBER, w)
			c.draw_line(p + Vector2(0.0, -7.0) * u, p + Vector2(0.0, -4.0) * u, wood, 0.9)
			TownInk.shape(c, poly(p, u, [-2.2, -4.2, 2.2, -4.2, 2.2, -3.2, -2.2, -3.2]), TownMapStyle.COLOR_TIMBER.lightened(0.1), w)
		"churns":
			for index: int in 2:
				var at: Vector2 = p + Vector2(-1.4 + index * 2.8, 0.0) * u
				c.draw_line(at + Vector2(0.0, -2.8) * u, at + Vector2(0.0, -5.4) * u, dark, 0.45)
				TownInk.shape(c, poly(at, u, [-0.7, -3.2, 0.7, -3.2, 1.05, 0.0, -1.05, 0.0]), wood, w)
				TownInk.strokes(c, poly(at, u, [-0.8, -2.2, 0.8, -2.2, -1.0, -0.8, 1.0, -0.8]), IRON, 0.32)
		"cheeses":
			table(c, p, u, 6.6, w)
			for index: int in 4:
				TownInk.disc(c, p + Vector2(-2.1 + (index % 3) * 2.0 + (index / 3) * 1.0, -2.8 - (index / 3) * 1.1) * u, Vector2(0.95, 0.7) * u, Color(0.93, 0.78, 0.38), w * 0.8)
		"felts":
			for index: int in 5:
				var at: Vector2 = p + Vector2(-2.6 + (index % 3) * 2.4 + (index / 3) * 1.2, -1.1 - (index / 3) * 1.9) * u
				TownInk.disc(c, at, Vector2(1.15, 1.1) * u, [Color(0.62, 0.58, 0.52), TownBuildingPainter.DYES[0], TownBuildingPainter.DYES[4]][index % 3], w)
				c.draw_arc(at, 0.55 * u, 0.0, 5.0, 8, TownInk.INK, 0.26)
		"felt_sheet":
			TownInk.shape(c, poly(p, u, [-3.4, -4.6, 3.0, -4.6, 3.4, -0.2, -3.0, -0.2]), Color(0.72, 0.68, 0.60), w)
			TownInk.strokes(c, poly(p, u, [-2.4, -3.4, 2.2, -3.4, -2.2, -1.4, 2.4, -1.4]), TownBuildingPainter.DYES[0], 0.5)
		"sheep":
			sheep(c, p + Vector2(-1.4, -0.8) * u, u, 1.0, w)
			sheep(c, p + Vector2(1.7, 0.4) * u, u, -1.0, w)
		"cow":
			beast(c, p, u, Color(0.62, 0.36, 0.22), true, w)
		"ox":
			beast(c, p, u * 1.12, Color(0.76, 0.66, 0.52), true, w)
		"horse":
			beast(c, p, u * 1.12, Color(0.40, 0.24, 0.15), false, w)
		"foal":
			beast(c, p, u * 0.75, Color(0.62, 0.42, 0.26), false, w)
		"fish", "hams", "game":
			rack(c, p, u, 6.0)
			for index: int in 4:
				var at: Vector2 = p + Vector2(-2.2 + index * 1.45, -3.6) * u
				match goods:
					"fish":
						TownInk.shape(c, poly(at, u, [0.0, 0.0, 0.55, 1.0, 0.0, 2.2, -0.55, 1.0]), Color(0.70, 0.76, 0.80), w * 0.7)
						TownInk.strokes(c, poly(at, u, [0.0, 2.1, -0.45, 2.8, 0.0, 2.1, 0.45, 2.8]), Color(0.52, 0.58, 0.62), 0.36)
					"hams":
						TownInk.shape(c, poly(at, u, [-0.15, 0.0, 0.15, 0.0, 0.75, 1.5, 0.4, 2.5, -0.4, 2.5, -0.75, 1.5]), Color(0.66, 0.28, 0.22), w * 0.7)
					"game":
						TownInk.shape(c, poly(at, u, [-0.2, 0.0, 0.2, 0.0, 0.5, 1.6, 0.2, 2.8, -0.2, 2.8, -0.5, 1.6]), FUR.lightened(0.18 * (index % 2)), w * 0.7)
		"pans":
			for index: int in 6:
				var pan: Rect2 = Rect2(p + Vector2(-5.6 + (index % 3) * 3.8, -4.8 + (index / 3) * 2.6) * u, Vector2(3.4, 2.1) * u)
				TownInk.shape(c, TownInk.quad(pan), TownMapStyle.COLOR_TIMBER, w)
				RegionMapLayer.draw_convex(c, TownInk.quad(pan.grow(-0.4 * u)), SALT if index % 2 == 0 else Color(0.62, 0.74, 0.76))
		"target":
			TownInk.strokes(c, poly(p, u, [-1.8, 0.0, 0.0, -5.0, 1.8, 0.0, 0.0, -5.0]), dark, 0.6)
			for ring: int in 3:
				TownInk.disc(c, p + Vector2(0.0, -3.2) * u, Vector2(2.3, 2.3) * u * (1.0 - ring * 0.34), [Color(0.90, 0.82, 0.60), TownBuildingPainter.DYES[0], GOLD][ring], w)
		"bows":
			rack(c, p, u, 6.0)
			for index: int in 3:
				var at: Vector2 = p + Vector2(-1.4 + index * 1.9, -2.4) * u
				c.draw_arc(at, 2.3 * u, PI * 0.62, PI * 1.38, 10, TownMapStyle.COLOR_TIMBER.lightened(0.1 * index), 0.62)
				c.draw_line(at + Vector2.from_angle(PI * 0.62) * 2.3 * u, at + Vector2.from_angle(PI * 1.38) * 2.3 * u, SALT, 0.22)
		"arrows":
			barrel(c, p, u, TownMapStyle.COLOR_TIMBER, w)
			for index: int in 5:
				var tip: Vector2 = p + Vector2(-1.6 + index * 0.8, -5.6 - (index % 2) * 0.6) * u
				c.draw_line(p + Vector2(-0.6 + index * 0.3, -2.4) * u, tip, wood, 0.32)
				c.draw_line(tip, tip + Vector2(0.0, 1.0) * u, TownBuildingPainter.DYES[0] if index % 2 == 0 else SALT, 0.7)
		"books":
			table(c, p, u, 5.6, w)
			for index: int in 4:
				TownInk.shape(c, poly(p, u, [-1.8 + (index % 2) * 0.3, -3.1 - index * 0.75, 1.5 + (index % 2) * 0.3, -3.1 - index * 0.75, 1.5 + (index % 2) * 0.3, -2.4 - index * 0.75, -1.8 + (index % 2) * 0.3, -2.4 - index * 0.75]), [TownBuildingPainter.DYES[0], TownBuildingPainter.DYES[1], FUR, TownBuildingPainter.DYES[4]][index], w * 0.7)
		_:
			missing[goods] = true

static func barrel(c: CanvasItem, p: Vector2, u: float, color: Color, w: float) -> void:
	TownBuildingPainter.blob(c, p + Vector2(0.9, -0.1) * u, Vector2(1.5, 0.7) * u, TownBuildingPainter.SHADOW, 8)
	TownInk.shape(c, poly(p, u, [-1.05, -2.9, 1.05, -2.9, 1.4, -1.45, 1.05, 0.0, -1.05, 0.0, -1.4, -1.45]), color, w)
	TownInk.strokes(c, poly(p, u, [-1.25, -2.2, 1.25, -2.2, -1.25, -0.7, 1.25, -0.7]), IRON, 0.36)
	TownInk.shape(c, TownInk.ring(p + Vector2(0.0, -2.9) * u, Vector2(1.05, 0.45) * u, 9), color.lightened(0.2), w * 0.8)

static func wheel(c: CanvasItem, middle: Vector2, radius: float, w: float) -> void:
	TownInk.disc(c, middle, Vector2(radius, radius), TownMapStyle.COLOR_LOG_END.darkened(0.3), w)
	var spokes: PackedVector2Array = PackedVector2Array()
	for spoke: int in 3:
		spokes.append(middle - Vector2.from_angle(PI * spoke / 3.0) * radius)
		spokes.append(middle + Vector2.from_angle(PI * spoke / 3.0) * radius)
	TownInk.strokes(c, spokes, TownMapStyle.COLOR_TIMBER_DARK, 0.36)
	c.draw_arc(middle, radius * 0.9, 0.0, TAU, 14, TownMapStyle.COLOR_TIMBER, 0.5)

static func table(c: CanvasItem, p: Vector2, u: float, wide: float, w: float) -> void:
	var half: float = wide * 0.5
	RegionMapLayer.draw_convex(c, poly(p, u, [-half + 0.6, 0.0, half, -1.0, half + 1.4, 0.2, half + 0.6, 0.6, -half + 1.4, 0.6]), TownBuildingPainter.SHADOW)
	TownInk.strokes(c, poly(p, u, [-half + 0.4, -1.8, -half + 0.4, 0.0, half - 0.4, -1.8, half - 0.4, 0.0]), TownMapStyle.COLOR_TIMBER_DARK, 0.55)
	TownInk.shape(c, poly(p, u, [-half, -2.7, half, -2.7, half, -1.7, -half, -1.7]), TownMapStyle.COLOR_LOG_END.darkened(0.08), w)

# Two posts and a rail to hang things from.
static func rack(c: CanvasItem, p: Vector2, u: float, wide: float) -> void:
	var half: float = wide * 0.5
	c.draw_line(p + Vector2(-half + 0.5, 0.3) * u, p + Vector2(half + 0.9, 0.3) * u, TownBuildingPainter.SHADOW, 0.9)
	TownInk.strokes(c, poly(p, u, [-half, 0.0, -half, -4.2, half, 0.0, half, -4.2, -half - 0.4, -3.8, half + 0.4, -3.8]), TownMapStyle.COLOR_TIMBER_DARK, 0.52)

static func ingots(c: CanvasItem, p: Vector2, u: float, color: Color, w: float) -> void:
	for index: int in 6:
		var row: int = 0 if index < 3 else (1 if index < 5 else 2)
		var place: int = index - [0, 3, 5][row]
		TownInk.shape(c, poly(p + Vector2(-2.6 + place * 2.1 + row * 1.05, -row * 1.15) * u, u, [0.3, -1.15, 1.7, -1.15, 2.0, 0.0, 0.0, 0.0]), color.lightened(0.07 * row + 0.05 * (place % 2)), w)

static func vat(c: CanvasItem, p: Vector2, u: float, color: Color, w: float) -> void:
	TownInk.disc(c, p + Vector2(0.0, 0.7) * u, Vector2(2.9, 2.1) * u, TownMapStyle.COLOR_TIMBER.darkened(0.1), w, 0.4)
	TownInk.disc(c, p, Vector2(2.9, 2.0) * u, TownMapStyle.COLOR_TIMBER, w)
	TownInk.disc(c, p, Vector2(2.2, 1.4) * u, color, w * 0.8)

static func sheep(c: CanvasItem, p: Vector2, u: float, turned: float, w: float) -> void:
	TownBuildingPainter.blob(c, p + Vector2(0.5, 0.6) * u, Vector2(1.4, 0.9) * u, TownBuildingPainter.SHADOW, 8)
	TownInk.shape(c, TownInk.ring(p, Vector2(1.3, 0.95) * u, 9), FLEECE, w * 0.8)
	TownBuildingPainter.blob(c, p + Vector2(1.25 * turned, -0.25) * u, Vector2(0.55, 0.45) * u, Color(0.22, 0.19, 0.18), 6)

# A cow, an ox or a horse, side on.
static func beast(c: CanvasItem, p: Vector2, u: float, color: Color, horned: bool, w: float) -> void:
	TownBuildingPainter.blob(c, p + Vector2(0.6, 0.0) * u, Vector2(3.0, 0.7) * u, TownBuildingPainter.SHADOW, 9)
	TownInk.strokes(c, poly(p, u, [-1.7, -1.6, -1.8, 0.0, -1.1, -1.6, -1.1, 0.0, 1.2, -1.6, 1.2, 0.0, 1.8, -1.6, 1.9, 0.0]), color.darkened(0.3), 0.5)
	if horned:
		TownInk.shape(c, poly(p, u, [-2.3, -3.6, 1.9, -3.7, 2.3, -2.6, 1.8, -1.4, -2.0, -1.4, -2.5, -2.4]), color, w)
		TownInk.shape(c, poly(p, u, [2.0, -4.2, 3.0, -4.0, 3.7, -2.8, 3.1, -2.4, 2.0, -2.8]), color.darkened(0.08), w)
		TownInk.strokes(c, poly(p, u, [2.2, -4.2, 1.9, -5.0, 2.9, -4.1, 3.3, -4.9]), SALT, 0.4)
	else:
		TownInk.shape(c, poly(p, u, [-2.2, -3.6, 1.7, -3.6, 2.1, -2.7, 1.7, -1.6, -2.0, -1.6, -2.4, -2.5]), color, w)
		TownInk.shape(c, poly(p, u, [1.1, -3.4, 2.4, -5.9, 3.1, -5.5, 2.2, -2.8]), color, w)
		TownInk.shape(c, poly(p, u, [2.3, -6.0, 3.0, -5.9, 4.2, -4.6, 3.8, -4.2, 2.6, -4.9]), color.darkened(0.06), w)
		TownInk.strokes(c, poly(p, u, [1.2, -3.7, 2.2, -5.9, -2.3, -3.3, -3.1, -1.4]), color.darkened(0.5), 0.55)

# Cloth of one kind and another on a line: blankets, dyed lengths, finished clothes, quilting, paper.
static func hang(c: CanvasItem, goods: String, p: Vector2, u: float, state: Dictionary) -> void:
	var w: float = TownInk.get_width(state) * 0.7
	var half: float = {"blankets": 9.6, "dyed": 4.6, "dresses": 9.6, "quilts": 9.6, "sheets": 6.0, "coats": 7.0}[goods]
	var count: int = {"blankets": 4, "dyed": 3, "dresses": 6, "quilts": 4, "sheets": 5, "coats": 4}[goods]
	TownInk.strokes(c, poly(p, u, [-half, 0.4, -half, -5.4, half, 0.4, half, -5.4]), TownMapStyle.COLOR_TIMBER_DARK, 0.6)
	c.draw_line(p + Vector2(-half, -5.0) * u, p + Vector2(half, -5.0) * u, TownMapStyle.COLOR_TIMBER_DARK, 0.3)
	if not TownBuildingPainter.is_working(state):
		return
	var step: float = half * 2.0 / count
	for index: int in count:
		var x: float = -half + step * (index + 0.5)
		var wide: float = step * 0.4
		var color: Color = TownBuildingPainter.DYES[(index + TownInk.get_seed(state)) % 5]
		match goods:
			"dresses", "coats":
				if goods == "coats":
					color = FUR.lightened(0.14 * (index % 3))
				TownInk.shape(c, poly(p, u, [x - 0.5, -5.0, x + 0.5, -5.0, x + 1.3, -0.8, x - 1.3, -0.8]), color, w)
				TownInk.strokes(c, poly(p, u, [x - 0.5, -4.7, x - 1.4, -3.0, x + 0.5, -4.7, x + 1.4, -3.0]), color.darkened(0.12), 0.75 * u)
			"sheets":
				TownInk.shape(c, poly(p, u, [x - wide, -5.0, x + wide, -5.0, x + wide, -2.4, x - wide, -2.4]), Color(0.97, 0.95, 0.88), w)
			_:
				var cloth: PackedVector2Array = poly(p, u, [x - wide, -5.0, x + wide, -5.0, x + wide - 0.1, -0.6, x - wide + 0.1, -0.8])
				TownInk.shape(c, cloth, color if goods != "quilts" else color.lerp(FLEECE, 0.45), w)
				if goods == "blankets":
					TownInk.strokes(c, poly(p, u, [x - wide, -3.9, x + wide, -3.9, x - wide, -1.9, x + wide, -1.9]), FLEECE, 0.6)
				elif goods == "quilts":
					var stitches: PackedVector2Array = PackedVector2Array()
					for stitch: int in 4:
						stitches.append_array(poly(p, u, [x - wide, -4.8 + stitch, x + wide, -3.8 + stitch, x + wide, -4.8 + stitch, x - wide, -3.8 + stitch]))
					TownInk.strokes(c, stitches, color.darkened(0.25), 0.26)

# --- Land with a trade of its own ----------------------------------------------------------------------------------

# Flax: blue in the summer, pulled and stooked in the autumn.
static func draw_flax(c: CanvasItem, r: Rect2, state: Dictionary) -> void:
	TownBuildingPainter.draw_field(c, r, state.merged({"crop": Color(0.46, 0.60, 0.36)}))
	var season: int = TownBuildingPainter.get_season(state)
	if season == TownBuildingPainter.WINTER or not TownBuildingPainter.is_working(state):
		return
	var blooms: PackedVector2Array = PackedVector2Array()
	for index: int in (170 if season == TownBuildingPainter.SUMMER else 60):
		var at: Vector2 = TownBuildingPainter.spot(r, 2.0 + 20.0 * TownInk.luck(index, 21, 5), 2.4 + 19.4 * TownInk.luck(index, 22, 5))
		blooms.append(at)
		blooms.append(at + Vector2(0.7, 0.0))
	TownInk.strokes(c, blooms, Color(0.42, 0.54, 0.86) if season != TownBuildingPainter.AUTUMN else Color(0.86, 0.76, 0.48), 0.65)

# Beds of one thing and another under a gardener's shed, and the pickling jars.
static func draw_market_garden(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color) -> void:
	var u: float = TownBuildingPainter.unit(r)
	var season: int = TownBuildingPainter.get_season(state)
	TownBuildingPainter.yard(c, r, state)
	TownInk.raise(c, TownBuildingPainter.plan(r, 2.0, 5.6, 7.0, 4.2), roof, wall, state, {"height": 3.4 * u, "rise": 2.4 * u, "over": 0.8 * u, "door": 0.5, "door_width": 1.8 * u})
	put(c, "jars", TownBuildingPainter.spot(r, 5.4, 12.4), u * 0.8, state)
	for bed: int in 8:
		var plot: Rect2 = TownBuildingPainter.plan(r, 10.8 if bed < 5 else 2.0, 2.0 + bed * 4.2 if bed < 5 else 14.8 + (bed - 5) * 2.8, 11.2 if bed < 5 else 7.4, 3.0 if bed < 5 else 2.0)
		TownInk.shape(c, TownInk.quad(plot), TownBuildingPainter.EARTH, TownInk.get_width(state) * 0.6)
		if season == TownBuildingPainter.WINTER or not TownBuildingPainter.is_working(state):
			continue
		var plants: int = int(plot.size.x / (1.5 * u))
		for plant: int in plants:
			var at: Vector2 = Vector2(plot.position.x + (plant + 0.5) * plot.size.x / plants, plot.get_center().y)
			TownBuildingPainter.blob(c, at, Vector2(0.62, 0.62) * u, [Color(0.46, 0.66, 0.30), Color(0.34, 0.52, 0.28), Color(0.56, 0.68, 0.40)][bed % 3], 7)
			if season != TownBuildingPainter.SPRING:
				TownBuildingPainter.blob(c, at, Vector2(0.3, 0.3) * u, [Color(0.86, 0.42, 0.20), Color(0.80, 0.86, 0.66), Color(0.56, 0.22, 0.40), Color(0.90, 0.74, 0.28)][bed % 4], 6)

static func draw_sand_pit(c: CanvasItem, r: Rect2, state: Dictionary, roof: Color, wall: Color) -> void:
	var u: float = TownBuildingPainter.unit(r)
	TownInk.ground(c, r, Color(SAND, 0.85), state)
	TownHandWorkPainter.pit(c, r, state, 10.0, 9.6, 8.0, 5.8, SAND.darkened(0.12))
	TownBuildingPainter.workshop(c, r, state, roof, wall, 16.0, 16.4, 5.6, 4.0)
	TownBuildingPainter.heap(c, TownBuildingPainter.spot(r, 5.4, 19.0), Vector2(3.6, 2.2) * u, SAND, state)
	put(c, "cart", TownBuildingPainter.spot(r, 12.0, 21.4), u * 0.8, state)
