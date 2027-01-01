class_name TownFolkPainter
extends RefCounted

# The people of the town map, drawn as its buildings are (TownInk): standing, seen from the south, lit from the northwest,
# in an ink line with a shadow to the east. Who someone is shows in the figure: men, women, children and the old, the way they
# are going, what they carry, their trade's dress and tool, and the climate they live in (TownFolkDress), and a fleece in winter. The tunic keeps to the family's colour. They are
# stout, with large heads, hands and tools, to be read from far off: the owner's choice of six (docs/media/town/people_designs.png).
#
# A figure is a list of rounds and boxes, each with SIDES corners, all of them in one mesh.
# Every look is worked out once and kept (`meshes`); drawing one again only moves it to its place.

const SIDES: int = 8
# A figure is laid out with its feet at 0 and its crown about 10 above them, then drawn at this size in map units.
const SIZE: float = 0.50
# How far the ink reaches round it, in the same measure.
const PEN: float = 0.5
# How much larger than the figure its head and its tools are laid out.
const HEAD: float = 1.32
const TOOL: float = 1.2

const MAN: int = 0
const WOMAN: int = 1
const CHILD: int = 2
const OLD_MAN: int = 3
const OLD_WOMAN: int = 4

# The way they face: toward the one looking (south), away, and to either side.
const SOUTH: int = 0
const NORTH: int = 1
const EAST: int = 2
const WEST: int = 3

const STEPS: int = 4

# What is carried or held.
const NOTHING: int = 0
const SACK: int = 1
const PAILS: int = 2
const FIREWOOD: int = 3
const BASKET: int = 4
const PLANK: int = 5
const HOE: int = 6
const AXE: int = 7
const PICK: int = 8
const CROOK: int = 9
const BOW: int = 10
const ROD: int = 11
const HAMMER: int = 12
const CART_LOGS: int = 13
const CART_STONE: int = 14
const CART_SACKS: int = 15
const CART_EMPTY: int = 16
const JAR: int = 17
const CLOTH: int = 18
const HIDE: int = 19
const SAW: int = 20
const TONGS: int = 21
const FISH: int = 22
const GAME: int = 23
const LOAVES: int = 24
const LAST_GEAR: int = LOAVES
# Held upright in the near hand.
const HELD: Array[int] = [HOE, AXE, PICK, CROOK, BOW, ROD, HAMMER, PLANK, SAW, TONGS]
# Carried up on the shoulder.
const SHOULDERED: Array[int] = [SACK, FIREWOOD, HIDE, JAR]

static func is_cart_of(gear: int) -> bool:
	return gear >= CART_LOGS and gear <= CART_EMPTY

# The tool a family takes to its work, by the workplace's base type.
const TOOLS: Dictionary = {
	"farm": HOE, "woodcutter": AXE, "quarry": PICK, "mine": PICK, "coal_mine": PICK, "brickworks": HOE, "herder": CROOK,
	"hunter": BOW, "fisher": ROD, "collier": AXE, "toolmaker": HAMMER, "stonecutter": HAMMER, "mason_yard": HAMMER,
	"stoneworks": HAMMER, "paver_yard": HAMMER, "sculptor": HAMMER, "carver": HAMMER, "joiner": SAW, "bloomery": TONGS, "bronze_foundry": TONGS,
	"lime_kiln": HOE, "limeworks": HOE, "mortar_yard": HOE,
}
# What goes to the store on a back or in the arms, where it isn't a sack.
const LOADS: Dictionary = {"woodcutter": FIREWOOD, "potter": JAR, "weaver": CLOTH, "tannery": HIDE, "fisher": FISH, "hunter": GAME}
# Work done in the open on the workplace's own ground, where it can be seen, unless a specialty has put it under a roof.
const IN_THE_OPEN: Array[String] = ["farm", "quarry", "brickworks", "herder"]
const ROOFED_DRAWINGS: Array[String] = ["shop", "mill", "post_mill"]

static func is_in_the_open(city: City, building: Building) -> bool:
	return IN_THE_OPEN.has(BuildingTiers.get_base_type(building.type)) and not ROOFED_DRAWINGS.has(str(LineSpecialties.get_profile(city, building)["drawing"]))
# Goods too heavy for a back go by handcart, once there is a workshop to keep one.
const CARTS: Dictionary = {
	"woodcutter": CART_LOGS, "joiner": CART_LOGS, "quarry": CART_STONE, "stonecutter": CART_STONE, "stoneworks": CART_STONE,
	"mine": CART_STONE, "coal_mine": CART_STONE, "bloomery": CART_STONE, "brickworks": CART_STONE, "lime_kiln": CART_SACKS,
	"limeworks": CART_SACKS, "miller": CART_SACKS, "collier": CART_SACKS,
}

const HAIRS: Array[Color] = [Color(0.30, 0.20, 0.13), Color(0.46, 0.31, 0.17), Color(0.66, 0.50, 0.28), Color(0.20, 0.15, 0.12)]
# Undyed and plant-dyed wool and linen: what goes with the family's colour.
const CLOTHS: Array[Color] = [Color(0.45, 0.35, 0.25), Color(0.52, 0.47, 0.38), Color(0.36, 0.36, 0.38), Color(0.50, 0.33, 0.25)]
const LINEN: Color = Color(0.90, 0.86, 0.75)
const KERCHIEFS: Array[Color] = [Color(0.84, 0.76, 0.60), Color(0.74, 0.55, 0.30), Color(0.52, 0.60, 0.68), Color(0.68, 0.38, 0.32)]
const GREY: Color = Color(0.82, 0.80, 0.76)
const STRAW: Color = Color(0.86, 0.72, 0.40)
const LEATHER: Color = Color(0.30, 0.20, 0.13)
const WOOD: Color = Color(0.56, 0.40, 0.24)
const TAN_END: Color = Color(0.80, 0.62, 0.44)
const WOOD_END: Color = Color(0.82, 0.66, 0.44)
const IRON: Color = Color(0.58, 0.60, 0.62)
const STONE: Color = Color(0.70, 0.69, 0.65)
const SACKING: Color = Color(0.80, 0.72, 0.52)
const INK: Color = Color(0.17, 0.12, 0.09, 1.0)
const SHADE: float = 0.20
const FUR_EDGE: Color = Color(0.80, 0.72, 0.60)

static var meshes: Dictionary = {}
static var corners: PackedInt32Array = PackedInt32Array()

# The parts of the figure being worked out: points, colours, and which of them get an ink line.
var points: PackedVector2Array = PackedVector2Array()
var colors: PackedColorArray = PackedColorArray()
var inked: Array[PackedVector2Array] = []
var lean: float = 0.0
# Where the parts being added are put: a head or a tool is laid out at its own size (HEAD, TOOL).
var place: Transform2D = Transform2D.IDENTITY

# One number for everything about a look but the tunic.
const LOOK_BITS: int = 30

static func get_look(who: int, facing: int, step: int, gear: int, luck: int, winter: bool, working: bool, near: bool, trade: int = 0, clime: int = TownFolkDress.TEMPERATE) -> int:
	return who | facing << 3 | step << 5 | gear << 7 | posmod(luck, 64) << 12 | int(winter) << 18 | int(working) << 19 | int(near) << 20 | trade << 21 | clime << 27

# The look's [points, colours], standing at the origin.
static func get_figure(look: int, tunic: Color) -> Array:
	return TownFolkPainter.new().make(look, tunic)

# The same as a mesh, made once and kept, so a walker costs a frame one short command: building the crowd's shape anew for every frame took
# 1.2 ms for ninety people.
static func get_mesh(look: int, tunic: Color) -> ArrayMesh:
	var key: int = look | tunic.to_rgba32() << LOOK_BITS
	if not meshes.has(key):
		# A town has a few hundred looks; ten towns looked at in one sitting shouldn't pile up.
		if meshes.size() > 6000:
			meshes.clear()
		var figure: Array = get_figure(look, tunic)
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = figure[0]
		arrays[Mesh.ARRAY_COLOR] = figure[1]
		arrays[Mesh.ARRAY_INDEX] = get_corners((figure[0] as PackedVector2Array).size())
		var mesh: ArrayMesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		meshes[key] = mesh
	return meshes[key]

# Which corners make each triangle, for a list of so many points.
static func get_corners(count: int) -> PackedInt32Array:
	var wanted: int = count / SIDES * (SIDES - 2) * 3
	while corners.size() < wanted:
		var base: int = corners.size() / ((SIDES - 2) * 3) * SIDES
		for side: int in range(1, SIDES - 1):
			corners.append_array([base, base + side, base + side + 1])
	return corners.slice(0, wanted)

static func get_facing(way: Vector2) -> int:
	if absf(way.x) >= absf(way.y) * 0.8:
		return EAST if way.x >= 0.0 else WEST
	return SOUTH if way.y >= 0.0 else NORTH

# --- One figure ------------------------------------------------------------------------------------------------

func make(look: int, tunic: Color) -> Array:
	var who: int = look & 7
	var facing: int = look >> 3 & 3
	var step: int = look >> 5 & 3
	var gear: int = look >> 7 & 31
	var luck: int = look >> 12 & 63
	var winter: bool = look >> 18 & 1 == 1
	var working: bool = look >> 19 & 1 == 1
	var near: bool = look >> 20 & 1 == 1
	var trade: int = look >> 21 & 63
	var clime: int = look >> 27 & 7
	# A side view is laid out going east, and turned over for west.
	var side_on: bool = facing >= EAST
	# Standing, one foot forward, standing, the other foot.
	var swing: float = [0.0, 1.0, 0.0, -1.0][step]
	var rise: float = 0.0 if step % 2 == 1 else -0.3
	var is_cart: bool = is_cart_of(gear)
	if side_on and working:
		lean = 0.25 + 0.12 * absf(swing)
	elif side_on and (is_cart or who >= OLD_MAN):
		lean = 0.10
	var outfit: Array = TownFolkDress.OUTFITS[trade]
	var mark: int = outfit[5]
	var skin: Color = TownFolkDress.get_skin(clime, luck)
	var hair: Color = GREY if who >= OLD_MAN else (HAIRS[(luck / 4) % 4] if clime < TownFolkDress.STEPPE else HAIRS[(luck / 4) % 2 * 3])
	var cloth: Color = CLOTHS[(luck / 16) % 4]
	var in_skirt: bool = who == WOMAN or who == OLD_WOMAN or (who == CHILD and luck % 2 == 1)
	var dye: Color = get_dye(tunic)

	if is_cart and (side_on or facing == SOUTH):
		cart(facing, gear, near)
	if side_on or facing == SOUTH:
		load_on_back(gear, side_on, near)
		behind(mark, side_on, near)
	legs(side_on, swing, clime, mark, cloth, skin)
	var hands: Array[Vector2] = get_hands(gear, side_on, swing, working)
	var wide: float = (1.9 if side_on else 2.6) * (0.9 if in_skirt else 1.0)
	var is_bare: bool = not winter and (outfit[6] or clime == TownFolkDress.WARM or clime == TownFolkDress.TROPICAL)
	# Only grown men go bare to the waist in the heat.
	var is_stripped: bool = clime == TownFolkDress.TROPICAL and not in_skirt and who != CHILD
	var palm: Color = skin
	if mark == TownFolkDress.GLOVES:
		palm = LEATHER
	elif clime == TownFolkDress.COLD and (winter or trade == 0):
		palm = TownFolkDress.WOOLS[luck % 4]
	var sleeve: Color = dye.lerp(LINEN, 0.45) if clime == TownFolkDress.DESERT else dye
	if side_on:
		arm(Vector2(0.0, -5.8 + rise), hands[0], sleeve.darkened(0.25), palm, skin, is_bare, is_stripped)
	garment(clime, side_on, facing, in_skirt, is_stripped, who != CHILD, wide, rise, dye, skin, near)
	if outfit[3] != TownFolkDress.NONE:
		wear_over(outfit[3], outfit[4], facing, in_skirt, wide, rise, mark, near)
	elif in_skirt and facing != NORTH and clime in [TownFolkDress.TEMPERATE, TownFolkDress.COLD, TownFolkDress.WARM]:
		# The apron of whoever keeps a house.
		var at: float = 0.9 if side_on else 0.0
		box([at - 1.0, -4.0 + rise, at + 1.0, -4.0 + rise, at + 1.4, -1.2, at - 1.4, -1.2], LINEN, false)
	if winter:
		mantle(wide, rise, LINEN.darkened(0.08))
	elif clime == TownFolkDress.COLD and outfit[3] != TownFolkDress.MANTLE:
		# The coat's fur collar lies over whatever the trade puts on.
		box([-wide * 0.72, -7.3 + rise, wide * 0.72, -7.3 + rise, wide * 0.95, -6.2 + rise, -wide * 0.95, -6.2 + rise], FUR_EDGE, false)
	in_sight_of(mark, facing, side_on, wide, rise, near)
	if not side_on:
		arm(Vector2(-wide * 0.9, -5.9 + rise), hands[0], sleeve, palm, skin, is_bare, is_stripped)
	arm(Vector2(0.0 if side_on else wide * 0.9, -5.9 + rise), hands[1], sleeve.darkened(0.08), palm, skin, is_bare, is_stripped)
	place = Transform2D(0.0, Vector2.ONE * HEAD, 0.0, Vector2(0.4 if side_on else 0.0, -8.5 + rise))
	head(who, facing, side_on, skin.darkened(0.14) if mark == TownFolkDress.SOOT else skin, hair, cloth, in_skirt, winter, luck, near, trade, clime)
	# Loads hang from the shoulders; tools are made large, to be told apart.
	var size: float = 1.0 if gear in [PAILS, SACK, FIREWOOD, HIDE, JAR, CLOTH, LOAVES] else TOOL
	place = Transform2D(0.0, Vector2.ONE * size, 0.0, Vector2.ZERO)
	in_front(gear, facing, side_on, swing, hands[1] / size, working, near)
	if who >= OLD_MAN and gear == NOTHING:
		stick(hands[1] / size + Vector2(0.3, -0.8), Vector2(hands[1].x / size + 0.9, 0.0), WOOD.darkened(0.2), 0.3)
	place = Transform2D.IDENTITY
	if is_cart and facing == NORTH:
		cart(facing, gear, near)
	return finish(who, facing, is_cart)

# --- Clothes ----------------------------------------------------------------------------------------------------

func legs(side_on: bool, swing: float, clime: int, mark: int, cloth: Color, skin: Color) -> void:
	var hose: Color = cloth.darkened(0.15)
	var shoe: Color = LEATHER
	var booted: bool = mark == TownFolkDress.BOOTS or clime == TownFolkDress.COLD or clime == TownFolkDress.STEPPE
	if booted:
		hose = TownFolkDress.DARK_LEATHER if mark == TownFolkDress.BOOTS else LEATHER.lightened(0.1)
	elif clime == TownFolkDress.DESERT:
		hose = LINEN.darkened(0.15)
		shoe = TownFolkDress.LEATHER
	elif clime == TownFolkDress.WARM:
		hose = skin.darkened(0.06)
		shoe = TownFolkDress.LEATHER
	elif clime == TownFolkDress.TROPICAL:
		hose = skin.darkened(0.06)
		shoe = skin.darkened(0.12)
	for side: float in [-1.0, 1.0]:
		var foot: Vector2 = Vector2(side * swing * 1.5, 0.0) if side_on else Vector2(side * 1.15, -maxf(0.0, side * swing) * 0.9)
		var top: float = 0.0 if side_on else side * 0.95
		box([top - 0.85, -3.0, top + 0.85, -3.0, foot.x + 0.75, foot.y - 0.5, foot.x - 0.75, foot.y - 0.5], hose, true)
		oval(foot + Vector2(0.3 if side_on else side * 0.1, -0.5), Vector2(1.2, 0.75) if booted else Vector2(1.15, 0.65), shoe, true)

# The family's own clothes, in the cut of the climate: a barrel of a body, its east side in shade.
func garment(clime: int, side_on: bool, facing: int, in_skirt: bool, is_stripped: bool, is_grown: bool, wide: float, rise: float, dye: Color, skin: Color, near: bool) -> void:
	# How far down it comes, and how wide it is there.
	var low: float = (-1.0 if in_skirt else -2.3)
	var hem: float = (2.9 if in_skirt else 2.35)
	var main: Color = dye
	match clime:
		TownFolkDress.COLD:
			low = -0.8 if in_skirt else -1.2
			hem = 2.9 if in_skirt else 2.7
		TownFolkDress.WARM:
			low = -1.6 if in_skirt else -2.5
			hem = 2.7 if in_skirt else 2.5
		TownFolkDress.STEPPE:
			low = -1.0 if in_skirt else -1.4
			hem = 2.8
		TownFolkDress.DESERT:
			low = -0.7
			hem = 2.75
			main = dye.lerp(LINEN, 0.45)
		TownFolkDress.TROPICAL:
			low = -1.2 if in_skirt else -1.8
			hem = 2.3
	hem *= 0.85 if side_on else 1.0
	var top: Color = skin if is_stripped else main
	box([-wide * 0.7, -7.0 + rise, wide * 0.7, -7.0 + rise, wide, -6.1 + rise, wide * 0.9, -4.0 + rise, hem, low, -hem, low, -wide * 0.9, -4.0 + rise, -wide, -6.1 + rise], top, true)
	box([wide * 0.35, -6.9 + rise, wide * 0.7, -7.0 + rise, wide, -6.1 + rise, wide * 0.9, -4.0 + rise, hem, low, hem * 0.45, low, wide * 0.4, -4.0 + rise], top.darkened(SHADE), false)
	if near and not is_stripped:
		stick(Vector2(-wide * 0.78, -6.1 + rise), Vector2(-wide * 0.72, -4.3 + rise), top.lightened(0.3), 0.2, false)
	var front: float = wide * 0.35 if side_on else 0.0
	match clime:
		TownFolkDress.TEMPERATE:
			if near and not in_skirt:
				belt(wide, rise, LEATHER, 0.8)
				if facing == SOUTH:
					box([-0.45, -4.05 + rise, 0.45, -4.05 + rise, 0.45, -3.35 + rise, -0.45, -3.35 + rise], STRAW, false)
		TownFolkDress.COLD:
			# Fur along the hem, up the front and at the neck.
			band(hem, low, 0.85, FUR_EDGE)
			if facing != NORTH:
				stick(Vector2(front, -6.6 + rise), Vector2(front, low - 0.4), FUR_EDGE, 0.42, false)
			belt(wide, rise, TownFolkDress.MADDER, 0.6)
		TownFolkDress.WARM:
			band(hem, low, 0.5, LINEN)
			belt(wide, rise, dye.darkened(0.35), 0.5)
		TownFolkDress.STEPPE:
			# Wrapped across from the shoulder, with a broad sash.
			if facing != NORTH:
				stick(Vector2(wide * 0.45, -6.8 + rise), Vector2(-wide * 0.55, -4.2 + rise), LINEN.darkened(0.1), 0.36, false)
				stick(Vector2(-wide * 0.45, -3.2 + rise), Vector2(-hem * 0.5, low - 0.1), dye.darkened(0.3), 0.22, false)
			band(hem, low, 0.5, dye.darkened(0.35))
			belt(wide, rise, TownFolkDress.OCHRE, 1.1)
		TownFolkDress.DESERT:
			# The family's colour is in the sash and the edges of the robe.
			if facing != NORTH:
				for side: float in ([0.0] if side_on else [-0.7, 0.7]):
					stick(Vector2(front + side * 0.8, -6.8 + rise), Vector2(front + side, low - 0.1), dye, 0.32, false)
			band(hem, low, 0.5, dye)
			belt(wide, rise, dye.darkened(0.12), 1.1)
		TownFolkDress.TROPICAL:
			if is_stripped:
				# A cloth wrapped from the waist, and another over one shoulder.
				box([-wide * 0.93, -4.3 + rise, wide * 0.93, -4.3 + rise, hem * 1.04, low, -hem * 1.04, low], dye, true)
				box([wide * 0.3, -4.3 + rise, wide * 0.93, -4.3 + rise, hem * 1.04, low, hem * 0.45, low], dye.darkened(SHADE), false)
				stick(Vector2(-wide * 0.62, -6.7 + rise), Vector2(wide * 0.7, -4.4 + rise), dye.lightened(0.08), 0.62, false)
			elif is_grown:
				# Wrapped under the arms, the shoulders bare.
				box([-wide * 0.7, -7.0 + rise, wide * 0.7, -7.0 + rise, wide * 0.97, -6.1 + rise, -wide * 0.97, -6.1 + rise], skin, false)
			band(hem, low - 0.5, 0.45, TownFolkDress.OCHRE)
			belt(wide, rise, dye.darkened(0.3), 0.45)

func belt(wide: float, rise: float, color: Color, deep: float) -> void:
	box([-wide * 0.94, -4.1 + rise, wide * 0.94, -4.1 + rise, wide * 0.98, -4.1 + deep + rise, -wide * 0.98, -4.1 + deep + rise], color, false)

func band(hem: float, low: float, deep: float, color: Color) -> void:
	box([-hem * 0.95, low - deep, hem * 0.95, low - deep, hem, low, -hem, low], color, false)

func mantle(wide: float, rise: float, color: Color) -> void:
	box([-wide * 0.8, -7.2 + rise, wide * 0.8, -7.2 + rise, wide * 1.15, -5.6 + rise, wide * 0.5, -5.0 + rise, -wide * 0.5, -5.0 + rise, -wide * 1.15, -5.6 + rise], color, true)

# What the trade puts over it.
func wear_over(kind: int, color: Color, facing: int, in_skirt: bool, wide: float, rise: float, mark: int, near: bool) -> void:
	var side_on: bool = facing >= EAST
	var dark: Color = color.darkened(SHADE)
	match kind:
		TownFolkDress.APRON, TownFolkDress.LONG_APRON:
			var low: float = -0.8 if kind == TownFolkDress.LONG_APRON else -1.7
			if facing == NORTH:
				stick(Vector2(-wide * 0.6, -6.7 + rise), Vector2(wide * 0.3, -4.0 + rise), color, 0.26, false)
				stick(Vector2(wide * 0.6, -6.7 + rise), Vector2(-wide * 0.3, -4.0 + rise), color, 0.26, false)
				belt(wide, rise, color, 0.5)
				return
			var left: float = wide * 0.05 if side_on else -wide * 0.55
			var right: float = wide * 0.9 if side_on else wide * 0.55
			var flare: float = 0.5 if side_on else 0.9
			box([left, -6.3 + rise, right, -6.3 + rise, right + flare * 0.5, -4.0 + rise, right + flare, low, left - flare, low, left - flare * 0.5, -4.0 + rise], color, true)
			box([lerpf(left, right, 0.65), -6.3 + rise, right, -6.3 + rise, right + flare * 0.5, -4.0 + rise, right + flare, low, lerpf(left, right, 0.7), low], dark, false)
			if near:
				belt(wide, rise, color.darkened(0.35), 0.4)
			if mark == TownFolkDress.PATCHES:
				for spot: Array in [[Vector2(0.15, -5.3), 0.55, TownFolkDress.INDIGO], [Vector2(0.75, -3.0), 0.62, TownFolkDress.MADDER], [Vector2(0.2, -1.9), 0.6, TownFolkDress.OCHRE]]:
					oval(Vector2(lerpf(left, right, spot[0].x), spot[0].y + rise), Vector2(spot[1], spot[1]), spot[2], false)
		TownFolkDress.JERKIN:
			if side_on or facing == NORTH:
				box([-wide * 0.7, -6.95 + rise, wide * 0.7, -6.95 + rise, wide, -6.1 + rise, wide * 1.02, -2.9 + rise, -wide * 1.02, -2.9 + rise, -wide, -6.1 + rise], color, true)
				box([wide * 0.35, -6.95 + rise, wide * 0.7, -6.95 + rise, wide, -6.1 + rise, wide * 1.02, -2.9 + rise, wide * 0.4, -2.9 + rise], dark, false)
				return
			for side: float in [-1.0, 1.0]:
				box([side * wide * 0.35, -6.95 + rise, side * wide * 0.7, -6.95 + rise, side * wide, -6.1 + rise, side * wide * 1.02, -2.9 + rise, side * wide * 0.25, -2.9 + rise], dark if side > 0.0 else color, true)
		TownFolkDress.SMOCK:
			var low: float = -0.9 if in_skirt else -1.7
			var hem: float = wide * 1.12
			box([-wide * 0.85, -6.2 + rise, wide * 0.85, -6.2 + rise, wide * 0.98, -4.0 + rise, hem, low, -hem, low, -wide * 0.98, -4.0 + rise], color, true)
			box([wide * 0.35, -6.2 + rise, wide * 0.85, -6.2 + rise, wide * 0.98, -4.0 + rise, hem, low, hem * 0.45, low], dark, false)
			if near:
				for fold: float in [-0.45, 0.05]:
					stick(Vector2(wide * fold, -5.6 + rise), Vector2(hem * fold, low - 0.3), color.darkened(0.14), 0.13, false)
		TownFolkDress.SHAWL:
			var point: Vector2 = Vector2(-wide * 0.3 if side_on else 0.0, (-2.9 if facing == NORTH else -3.9) + rise)
			box([-wide * 1.08, -6.1 + rise, -wide * 0.65, -7.2 + rise, wide * 0.65, -7.2 + rise, wide * 1.08, -6.1 + rise, point.x, point.y], color, true)
			box([-wide * 0.86, -5.7 + rise, -wide * 0.62, -6.1 + rise, wide * 0.62, -6.1 + rise, wide * 0.86, -5.7 + rise, wide * 0.72, -5.5 + rise, -wide * 0.72, -5.5 + rise], TownFolkDress.MADDER, false)
			if near:
				stick(Vector2(-wide * 0.45, -4.95 + rise), Vector2(wide * 0.45, -4.95 + rise), TownFolkDress.INDIGO, 0.22, false)
		TownFolkDress.MANTLE:
			mantle(wide, rise, color)
			if near:
				for tuft: float in [-0.7, -0.2, 0.35]:
					stick(Vector2(wide * tuft, -6.5 + rise), Vector2(wide * (tuft + 0.08), -5.7 + rise), color.lightened(0.22), 0.16, false)

# What hangs behind them, drawn first when they are seen from the front.
func behind(mark: int, side_on: bool, near: bool) -> void:
	match mark:
		TownFolkDress.QUIVER:
			quiver(Vector2(-2.3, -8.6) if side_on else Vector2(2.5, -8.9), Vector2(-1.3, -4.8) if side_on else Vector2(0.9, -5.5), near)
		TownFolkDress.PANNIER:
			pannier(Vector2(-2.3, -5.6) if side_on else Vector2(0.0, -6.2), 1.5 if side_on else 3.0)

# And what is seen on them.
func in_sight_of(mark: int, facing: int, side_on: bool, wide: float, rise: float, near: bool) -> void:
	match mark:
		TownFolkDress.QUIVER:
			if facing == NORTH:
				quiver(Vector2(1.9, -8.6), Vector2(-0.7, -4.0), near)
			else:
				stick(Vector2(wide * 0.55, -6.7 + rise), Vector2(-wide * 0.6, -4.3 + rise), LEATHER, 0.24, false)
		TownFolkDress.PANNIER:
			if facing == NORTH:
				pannier(Vector2(0.0, -5.2), 2.0)
		TownFolkDress.SCARF:
			box([-wide * 0.62, -7.3 + rise, wide * 0.62, -7.3 + rise, wide * 0.55, -6.4 + rise, 0.3, -5.7 + rise, -0.3, -5.7 + rise, -wide * 0.55, -6.4 + rise], TownFolkDress.MADDER, false)
		TownFolkDress.ROPE:
			var at: Vector2 = Vector2(-wide * 0.45, -3.7 + rise)
			oval(at, Vector2(1.05, 1.25), STRAW, true)
			oval(at, Vector2(0.45, 0.6), LEATHER, false)
		TownFolkDress.BUTTONS:
			if near and facing != NORTH:
				for button: float in [-6.0, -5.1, -4.2]:
					oval(Vector2(wide * 0.45 if side_on else 0.0, button + rise), Vector2(0.3, 0.3), TownFolkDress.OCHRE.lightened(0.15), false)
		TownFolkDress.TAPE:
			if facing != NORTH:
				for side: float in ([0.6] if side_on else [-0.5, 0.5]):
					stick(Vector2(wide * side, -6.9 + rise), Vector2(wide * side * 0.9, -4.6 + rise), LINEN.lightened(0.2), 0.24, false)

func quiver(from: Vector2, to: Vector2, near: bool) -> void:
	stick(from, to, LEATHER.lightened(0.12), 0.75)
	if near:
		for feather: float in [-0.45, 0.0, 0.45]:
			stick(from + Vector2(feather, 0.1), from + Vector2(feather * 1.3 + 0.15, -1.1), LINEN if feather != 0.0 else TownFolkDress.MADDER, 0.21, false)

func pannier(at: Vector2, half: float) -> void:
	box([at.x - half, at.y - 1.5, at.x + half, at.y - 1.5, at.x + half * 0.75, at.y + 1.8, at.x - half * 0.75, at.y + 1.8], STRAW.darkened(0.2), true)
	for fruit: float in [-0.6, 0.0, 0.6]:
		oval(at + Vector2(fruit * half, -1.6), Vector2(0.55, 0.5), TownFolkDress.MADDER.lightened(0.1) if fruit != 0.0 else TownFolkDress.MOSS.lightened(0.15), false)

# The family's colour as cloth: deeper where it is pale, and never brighter than a dye could be.
static func get_dye(tunic: Color) -> Color:
	return Color.from_hsv(tunic.h, clampf(tunic.s * 1.5, 0.22, 0.62), clampf(tunic.v, 0.5, 0.68))

# The far hand and the near one.
func get_hands(gear: int, side_on: bool, swing: float, working: bool) -> Array[Vector2]:
	if working:
		return [Vector2(2.0, -4.2 - swing * 0.8), Vector2(2.4, -3.7 - swing * 0.8)]
	if is_cart_of(gear) and side_on:
		return [Vector2(-1.7, -3.6), Vector2(-1.9, -3.5)]
	var far: Vector2 = Vector2(swing * 1.35 + 0.2, -3.3) if side_on else Vector2(-3.1, -3.3 + swing * 0.3)
	var near: Vector2 = Vector2(-swing * 1.35 + 0.2, -3.3) if side_on else Vector2(3.1, -3.3 - swing * 0.3)
	if gear in HELD:
		near = Vector2(1.5 if side_on else 2.95, -4.65)
	elif gear in SHOULDERED:
		near = Vector2(1.1 if side_on else 2.8, -5.8)
	elif gear == LOAVES:
		return [Vector2(2.2, -4.5) if side_on else Vector2(-2.0, -4.1), Vector2(2.4, -4.3) if side_on else Vector2(2.0, -4.1)]
	elif gear == CLOTH:
		near = Vector2(1.3 if side_on else 2.6, -4.0)
	return [far, near]

# A sleeve to the wrist, or a short one on a bare arm, or none at all.
func arm(shoulder: Vector2, hand: Vector2, color: Color, palm: Color, skin: Color, is_bare: bool, is_stripped: bool) -> void:
	stick(shoulder, hand, skin.darkened(0.05) if is_bare else color, 0.8)
	if is_bare and not is_stripped:
		stick(shoulder, shoulder.lerp(hand, 0.42), color, 0.92, false)
	oval(hand, Vector2(0.85, 0.85), palm, true)

# Laid out round its middle; make puts it on the shoulders.
func head(who: int, facing: int, side_on: bool, skin: Color, hair: Color, cloth: Color, in_skirt: bool, winter: bool, luck: int, near: bool, trade: int, clime: int) -> void:
	# A child's head is large for its body.
	var size: float = 1.5 if who == CHILD else 1.28
	oval(Vector2.ZERO, Vector2(size, size * 1.08), skin, true)
	var worn: Array = TownFolkDress.get_hat(trade, clime, luck, winter, in_skirt) if who != CHILD else [TownFolkDress.NONE, LINEN]
	var hat: int = worn[0]
	var cover: Color = hair
	if hat == TownFolkDress.HOOD:
		cover = worn[1]
	elif winter:
		cover = cloth.darkened(0.1)
	elif clime == TownFolkDress.DESERT and who != CHILD:
		# A cloth against the sun and the sand, down to the shoulders.
		cover = LINEN.darkened(0.06) if not in_skirt else KERCHIEFS[luck % 4].lightened(0.1)
	elif in_skirt and who != CHILD and (clime != TownFolkDress.TROPICAL or hat in TownFolkDress.SOFT):
		# A kerchief, as most grown women wore, in the trade's colour if it has a soft cap.
		cover = worn[1] if hat in TownFolkDress.SOFT and trade != 0 else KERCHIEFS[luck % 4]
	if in_skirt and hat in TownFolkDress.SOFT:
		hat = TownFolkDress.NONE
	var bearded: bool = (who == OLD_MAN or (who == MAN and luck % 3 == 0)) and not winter
	match facing:
		NORTH:
			oval(Vector2(0.0, -0.1), Vector2(size * 1.06, size * 1.1), cover, false)
			if cover != hair or (in_skirt and who == CHILD) or (in_skirt and clime == TownFolkDress.TROPICAL):
				box([-size * 0.8, 0.0, size * 0.8, 0.0, size * 0.45, size * 1.5, -size * 0.45, size * 1.5], cover.darkened(0.08), false)
		SOUTH:
			if clime == TownFolkDress.DESERT and who != CHILD:
				for side: float in [-1.0, 1.0]:
					box([side * size * 0.72, -size * 0.5, side * size * 1.12, -size * 0.4, side * size * 1.2, size * 1.25, side * size * 0.55, size * 1.1], cover, false)
			box([-size, -size * 0.2, -size * 0.75, -size * 0.95, 0.0, -size * 1.22, size * 0.75, -size * 0.95, size, -size * 0.2, size * 0.5, -size * 0.45, -size * 0.5, -size * 0.45], cover, false)
			if near:
				for eye: float in [-0.45, 0.45]:
					oval(Vector2(eye, 0.1), Vector2(0.16, 0.2), INK, false)
			if bearded:
				box([-size * 0.7, size * 0.3, size * 0.7, size * 0.3, size * 0.4, size * 1.25, -size * 0.4, size * 1.25], hair, false)
		_:
			box([size * 0.75, -size * 0.55, size * 0.2, -size * 1.15, -size * 0.6, -size, -size * 1.08, -size * 0.2, -size * 0.9, size * 0.75, -size * 0.3, size * 0.6, -size * 0.05, -size * 0.35], cover, false)
			if clime == TownFolkDress.DESERT and who != CHILD:
				box([-size * 1.05, -size * 0.2, -size * 0.1, 0.0, -size * 0.1, size * 1.2, -size * 1.15, size * 1.3], cover.darkened(0.05), false)
			if near:
				oval(Vector2(size * 0.62, 0.05), Vector2(0.16, 0.2), INK, false)
			if bearded:
				box([size * 0.1, size * 0.3, size * 0.95, size * 0.3, size * 0.8, size * 1.2, size * 0.2, size * 0.95], hair, false)
	if near and hat == TownFolkDress.NONE and clime == TownFolkDress.TROPICAL and in_skirt and cover == hair:
		oval(Vector2(-size * 0.8, -size * 0.6), Vector2(0.45, 0.45), TownFolkDress.MADDER.lightened(0.25), false)
	put_on(hat, worn[1], size, facing, side_on, near)

func put_on(hat: int, color: Color, size: float, facing: int, side_on: bool, near: bool) -> void:
	var dark: Color = color.darkened(0.14)
	# The way the brim or the peak points.
	var ahead: float = 1.0 if side_on else 0.0
	match hat:
		TownFolkDress.STRAW, TownFolkDress.VEIL:
			if hat == TownFolkDress.VEIL:
				# A net from the brim to the shoulders, all round.
				box([-size * 1.15, -size * 0.55, size * 1.15, -size * 0.55, size * 1.25, size * 1.15, -size * 1.25, size * 1.15], LINEN.darkened(0.12), true)
				if near and facing != NORTH:
					for thread: float in [-0.5, 0.0, 0.5]:
						stick(Vector2(size * thread, -size * 0.4), Vector2(size * thread * 1.1, size * 1.0), LINEN.darkened(0.3), 0.1, false)
			oval(Vector2(0.0, -size * 0.55), Vector2(2.2, 0.52), dark, true)
			box([-size * 0.8, -size * 0.6, -size * 0.6, -size * 1.45, size * 0.6, -size * 1.45, size * 0.8, -size * 0.6], color, true)
			if near:
				box([-size * 0.78, -size * 0.85, size * 0.78, -size * 0.85, size * 0.8, -size * 0.62, -size * 0.8, -size * 0.62], LEATHER, false)
		TownFolkDress.BROAD:
			oval(Vector2(0.0, -size * 0.55), Vector2(2.3, 0.6), dark, true)
			oval(Vector2(0.0, -size * 0.95), Vector2(size * 0.85, size * 0.55), color, true)
		TownFolkDress.FELT:
			oval(Vector2(0.0, -size * 0.55), Vector2(1.45, 0.5), dark, true)
			box([-size * 0.8, -size * 0.6, -size * 0.6, -size * 1.45, size * 0.6, -size * 1.45, size * 0.8, -size * 0.6], color, true)
		TownFolkDress.CAP:
			box([-size * 1.0, -size * 0.5, -size * 0.85, -size * 1.15, -size * 0.2, -size * 1.6, size * 0.45, -size * 1.5, size * 0.9, -size * 1.05, size * 1.0, -size * 0.5], color, true)
			box([-size * 1.08, -size * 0.75, size * 1.08, -size * 0.75, size * 1.05, -size * 0.38, -size * 1.05, -size * 0.38], color.lightened(0.16), false)
		TownFolkDress.FLAT:
			box([-size * 0.9, -size * 0.85, size * 0.9, -size * 0.85, size * 0.95, -size * 0.45, -size * 0.95, -size * 0.45], dark, true)
			oval(Vector2(-0.3 * ahead - 0.2, -size * 1.05), Vector2(size * 1.3, size * 0.42), color, true)
		TownFolkDress.PUFF:
			oval(Vector2(0.0, -size * 1.3), Vector2(size * 1.12, size * 0.75), color, true)
			box([-size * 0.95, -size * 0.95, size * 0.95, -size * 0.95, size, -size * 0.45, -size, -size * 0.45], dark, true)
		TownFolkDress.TIED:
			box([-size * 1.05, -size * 0.35, -size * 0.85, -size * 1.0, -size * 0.3, -size * 1.3, size * 0.3, -size * 1.3, size * 0.85, -size * 1.0, size * 1.05, -size * 0.35, 0.0, -size * 0.55], color, true)
			# The knot and its ends.
			var knot: Vector2 = Vector2(-size * 1.05, -size * 0.35)
			stick(knot, knot + Vector2(-0.75, 0.75), dark, 0.3)
			stick(knot, knot + Vector2(-0.2, 1.0), color, 0.3)
		TownFolkDress.BAND:
			box([-size * 1.02, -size * 0.72, size * 1.02, -size * 0.72, size * 1.04, -size * 0.36, -size * 1.04, -size * 0.36], color, false)
		TownFolkDress.FEATHER:
			box([-size * 1.05, -size * 0.45, -size * 0.8, -size * 1.2, -size * 0.1, -size * 1.55, size * 0.6, -size * 1.2, size * (1.05 + 0.5 * ahead), -size * 0.45], color, true)
			box([-size * 1.05, -size * 0.7, size * (1.0 + 0.3 * ahead), -size * 0.7, size * (1.05 + 0.5 * ahead), -size * 0.42, -size * 1.05, -size * 0.42], dark, false)
			stick(Vector2(-size * 0.55, -size * 0.8), Vector2(-size * 1.35, -size * 2.0), TownFolkDress.MADDER, 0.3)
		TownFolkDress.CANDLE, TownFolkDress.IRON:
			oval(Vector2(0.0, -size * 0.85), Vector2(size * 1.0, size * 0.68), color, true)
			box([-size * 1.12, -size * 0.66, size * 1.12, -size * 0.66, size * 1.14, -size * 0.38, -size * 1.14, -size * 0.38], dark, true)
			if hat == TownFolkDress.IRON:
				oval(Vector2(-size * 0.35, -size * 1.05), Vector2(0.4, 0.28), color.lightened(0.45), false)
			elif facing != NORTH:
				var wick: Vector2 = Vector2(size * 0.7 * ahead, -size * 1.0)
				stick(wick, wick + Vector2(0.0, -0.8), LINEN, 0.28)
				oval(wick + Vector2(0.0, -1.25), Vector2(0.34, 0.55), Color(1.0, 0.80, 0.30), false)
		TownFolkDress.OILED:
			box([-size * (1.25 + 0.55 * ahead), -size * (0.2 - 0.25 * ahead), -size * 0.95, -size * 0.75, size * 0.95, -size * 0.75, size * 1.3, -size * 0.4, size * 1.25, -size * 0.25, -size * 0.5, -size * 0.3], dark, true)
			oval(Vector2(0.0, -size * 0.95), Vector2(size * 0.95, size * 0.62), color, true)
		TownFolkDress.FUR:
			oval(Vector2(0.0, -size * 1.1), Vector2(size * 0.95, size * 0.62), color, true)
			box([-size * 1.2, -size * 0.95, size * 1.2, -size * 0.95, size * 1.25, -size * 0.35, -size * 1.25, -size * 0.35], FUR_EDGE, true)
			if facing != SOUTH:
				box([-size * 1.2, -size * 0.4, -size * 0.35 if side_on else size * 1.2, -size * 0.4, -size * 0.4 if side_on else size * 1.0, size * 0.55, -size * 1.1, size * 0.55], FUR_EDGE, false)
		TownFolkDress.POINT:
			box([-size * 1.0, -size * 0.6, -size * 0.8, -size * 1.35, -size * 0.3, -size * 1.95, size * 0.3, -size * 1.95, size * 0.8, -size * 1.35, size * 1.0, -size * 0.6], color, true)
			box([-size * 1.18, -size * 0.85, size * 1.18, -size * 0.85, size * 1.1, -size * 0.38, -size * 1.1, -size * 0.38], LINEN.darkened(0.1), true)
		TownFolkDress.WOUND:
			oval(Vector2(0.0, -size * 1.2), Vector2(size * 0.85, size * 0.55), dark, true)
			oval(Vector2(0.0, -size * 0.78), Vector2(size * 1.18, size * 0.5), color, true)
			if near:
				stick(Vector2(-size * 0.9, -size * 0.6), Vector2(size * 0.5, -size * 1.1), color.lightened(0.25), 0.16, false)
		TownFolkDress.CONE:
			box([-2.45, -size * 0.35, -0.25, -size * 1.75, 0.25, -size * 1.75, 2.45, -size * 0.35, 1.6, -size * 0.2, -1.6, -size * 0.2], color, true)
			box([0.05, -size * 1.7, 0.25, -size * 1.75, 2.45, -size * 0.35, 1.6, -size * 0.2, 0.7, -size * 0.2], dark, false)

# --- What they carry --------------------------------------------------------------------------------------------

func load_on_back(gear: int, side_on: bool, near: bool) -> void:
	match gear:
		SACK:
			var at: Vector2 = Vector2(-1.9, -6.6) if side_on else Vector2(0.9, -7.4)
			oval(at, Vector2(1.6, 2.0), SACKING, true)
			oval(at + Vector2(0.5, 0.5), Vector2(0.9, 1.2), SACKING.darkened(0.14), false)
		FIREWOOD:
			if side_on:
				# Seen from the end: a round faggot on the back.
				oval(Vector2(-2.0, -6.6), Vector2(1.5, 1.9), WOOD.darkened(0.15), true)
				if near:
					for end: Vector2 in [Vector2(-2.5, -7.4), Vector2(-1.6, -7.2), Vector2(-2.6, -6.2), Vector2(-1.7, -5.8)]:
						oval(end, Vector2(0.38, 0.38), WOOD_END, false)
			else:
				for row: int in 3:
					stick(Vector2(-3.2 + row * 0.2, -6.0 - row * 0.8), Vector2(3.2 - row * 0.3, -6.2 - row * 0.8), WOOD.darkened(0.08 * (2 - row)), 0.5)
					oval(Vector2(-3.2 + row * 0.2, -6.0 - row * 0.8), Vector2(0.42, 0.42), WOOD_END, false)

# A load of the trade's own making.
func goods(gear: int, side_on: bool, hand: Vector2, near: bool) -> void:
	match gear:
		HIDE:
			# Rolled, over the shoulder.
			var from: Vector2 = Vector2(-3.4, -6.5) if side_on else Vector2(0.6, -7.9)
			var to: Vector2 = Vector2(2.4, -7.3) if side_on else Vector2(3.6, -6.3)
			stick(from, to, TownFolkDress.LEATHER.lightened(0.15), 1.05)
			oval(to, Vector2(0.75, 1.0), TAN_END, true)
			oval(to, Vector2(0.35, 0.5), TownFolkDress.LEATHER, false)
		JAR:
			var at: Vector2 = Vector2(0.3, -8.0) if side_on else Vector2(3.0, -7.6)
			oval(at, Vector2(1.35, 1.5), TownFolkDress.CLAY, true)
			box([at.x - 0.6, at.y - 2.0, at.x + 0.6, at.y - 2.0, at.x + 0.5, at.y - 1.2, at.x - 0.5, at.y - 1.2], TownFolkDress.CLAY.darkened(0.1), true)
			if near:
				stick(at + Vector2(-1.1, -0.2), at + Vector2(1.1, -0.2), LINEN, 0.2, false)
		CLOTH:
			# Bolts under the arm.
			for bolt: int in 2:
				var at: Vector2 = hand + Vector2(-0.2, -0.3 - bolt * 1.3)
				var half: float = 2.6 if side_on else 1.5
				stick(at - Vector2(half, 0.0), at + Vector2(half, 0.0), [TownFolkDress.INDIGO, TownFolkDress.MADDER][bolt], 0.75)
				oval(at + Vector2(half, 0.0), Vector2(0.4, 0.6), LINEN, false)
		LOAVES:
			var at: Vector2 = Vector2(2.9, -4.7) if side_on else Vector2(0.0, -4.3)
			box([at.x - 2.4, at.y, at.x + 2.4, at.y, at.x + 2.2, at.y + 0.8, at.x - 2.2, at.y + 0.8], WOOD, true)
			for loaf: float in [-1.4, 0.0, 1.4]:
				oval(at + Vector2(loaf, -0.5), Vector2(0.85, 0.65), Color(0.78, 0.54, 0.26), true)
		FISH:
			for fish: int in 2:
				var at: Vector2 = hand + Vector2(-0.45 + fish * 0.9, 1.5 + fish * 0.25)
				oval(at, Vector2(0.48, 1.25), Color(0.62, 0.72, 0.78), true)
				box([at.x - 0.1, at.y + 1.0, at.x + 0.1, at.y + 1.0, at.x + 0.55, at.y + 1.75, at.x - 0.55, at.y + 1.75], Color(0.48, 0.58, 0.66), false)
		GAME:
			var at: Vector2 = hand + Vector2(0.1, 1.3)
			oval(at, Vector2(0.72, 1.35), Color(0.62, 0.47, 0.32), true)
			oval(at + Vector2(0.0, 1.35), Vector2(0.5, 0.5), Color(0.70, 0.56, 0.40), true)
			for ear: float in [-0.25, 0.25]:
				stick(at + Vector2(ear, 1.6), at + Vector2(ear * 1.6, 2.5), Color(0.70, 0.56, 0.40), 0.19)

func in_front(gear: int, facing: int, side_on: bool, swing: float, hand: Vector2, working: bool, near: bool) -> void:
	match gear:
		SACK, FIREWOOD:
			if facing == NORTH:
				load_on_back(gear, side_on, near)
		PAILS:
			var reach: float = 2.6 if side_on else 3.1
			stick(Vector2(-reach, -6.4), Vector2(reach, -6.4), WOOD, 0.3)
			for turned: float in [-1.0, 1.0]:
				var pail: Vector2 = Vector2(turned * reach, -3.2 + turned * swing * 0.2)
				stick(Vector2(turned * reach, -6.4), pail + Vector2(0.0, -0.8), LEATHER, 0.12)
				box([pail.x - 0.95, pail.y - 0.9, pail.x + 0.95, pail.y - 0.9, pail.x + 0.72, pail.y + 0.9, pail.x - 0.72, pail.y + 0.9], WOOD.lightened(0.08), true)
				oval(pail + Vector2(0.0, -0.9), Vector2(0.9, 0.32), Color(0.45, 0.66, 0.76), false)
		BASKET:
			var at: Vector2 = Vector2(1.9, -4.1) if side_on else Vector2(2.3, -4.0)
			box([at.x - 1.25, at.y - 0.6, at.x + 1.25, at.y - 0.6, at.x + 0.9, at.y + 0.9, at.x - 0.9, at.y + 0.9], STRAW.darkened(0.22), true)
			oval(at + Vector2(0.0, -0.6), Vector2(1.15, 0.45), Color(0.62, 0.68, 0.36), false)
		PLANK:
			if side_on:
				stick(Vector2(-4.6, -7.7), Vector2(4.6, -8.0), WOOD_END.darkened(0.1), 0.45)
			else:
				stick(Vector2(1.6, -10.6), Vector2(1.9, -4.6), WOOD_END.darkened(0.1), 0.55)
		HIDE, JAR, CLOTH, FISH, GAME:
			goods(gear, side_on, hand, near)
		LOAVES:
			if facing != NORTH:
				goods(gear, side_on, hand, near)
		HOE, AXE, PICK, CROOK, ROD, HAMMER, BOW, SAW, TONGS:
			tool(gear, side_on, swing, hand, working)

func tool(gear: int, side_on: bool, swing: float, hand: Vector2, working: bool) -> void:
	var foot: Vector2 = hand + Vector2(-0.6, 1.6)
	var tip: Vector2 = hand + Vector2(-1.7 if side_on else 0.3, -5.0)
	if working:
		# Up over the shoulder, and down to the ground in front.
		foot = hand + Vector2(-0.9, 0.3)
		tip = Vector2(4.8, -7.6) if swing > 0.0 else (Vector2(5.4, -3.6) if is_zero_approx(swing) else Vector2(5.2, -0.6))
	elif gear == CROOK or gear == ROD:
		foot = Vector2(hand.x + 0.3, 0.0 if gear == CROOK else -3.6)
		tip = Vector2(hand.x + (0.4 if gear == CROOK else 2.2), -10.4 if gear == CROOK else -12.4)
	elif gear == HAMMER or gear == SAW or gear == TONGS:
		tip = hand + Vector2(0.4, -2.0)
		foot = hand + Vector2(-0.1, 0.5)
	if gear == BOW:
		for part: Array in [[Vector2(0.9, -4.0), Vector2(0.0, -2.2)], [Vector2(0.0, -2.2), Vector2(0.0, 1.4)], [Vector2(0.0, 1.4), Vector2(0.9, 3.0)]]:
			stick(hand + part[0] * Vector2(-1.0, 1.0), hand + part[1] * Vector2(-1.0, 1.0), WOOD.darkened(0.2), 0.24)
		return
	stick(foot, tip, WOOD, 0.24)
	var along: Vector2 = (tip - foot).normalized()
	var across: Vector2 = along.orthogonal() * (1.0 if side_on and not working else -1.0)
	match gear:
		HOE:
			stick(tip, tip + across * 1.5 - along * 0.3, IRON, 0.42)
		AXE:
			var edge: Vector2 = tip - along * 0.5
			box([edge.x, edge.y, tip.x, tip.y, (tip + across * 1.6 + along * 0.4).x, (tip + across * 1.6 + along * 0.4).y, (edge + across * 1.6 - along * 0.6).x, (edge + across * 1.6 - along * 0.6).y], IRON, true)
		PICK:
			stick(tip - across * 1.7 - along * 0.6, tip, IRON, 0.32)
			stick(tip, tip + across * 1.7 - along * 0.6, IRON, 0.32)
		SAW:
			box([tip.x - 0.3, tip.y - 2.6, tip.x + 0.3, tip.y - 2.6, tip.x + 0.75, tip.y + 0.6, tip.x - 0.75, tip.y + 0.6], IRON.lightened(0.15), true)
		TONGS:
			stick(tip, tip + Vector2(-0.6, -2.4), IRON.darkened(0.25), 0.27)
			stick(tip, tip + Vector2(0.6, -2.4), IRON.darkened(0.25), 0.27)
			oval(tip + Vector2(0.0, -2.7), Vector2(0.6, 0.5), Color(0.96, 0.52, 0.18), true)
		HAMMER:
			stick(tip - across * 0.8, tip + across * 0.8, IRON.darkened(0.15), 0.5)
		CROOK:
			stick(tip, tip + Vector2(0.9, -0.5), WOOD, 0.24)
			stick(tip + Vector2(0.9, -0.5), tip + Vector2(1.3, 0.5), WOOD, 0.24)

# A two-wheeled handcart drawn along behind: a bed of boards, its load, and shafts to the hands.
func cart(facing: int, gear: int, near: bool) -> void:
	if facing >= EAST:
		stick(Vector2(-5.0, -3.2), Vector2(-1.6, -3.6), WOOD.darkened(0.2), 0.28)
		cart_load(Vector2(-7.6, -4.2), 3.1, gear, near)
		box([-10.9, -4.5, -4.4, -4.5, -4.7, -2.7, -10.6, -2.7], WOOD, true)
		if near:
			box([-10.8, -3.7, -4.5, -3.7, -4.55, -3.45, -10.75, -3.45], WOOD.darkened(0.3), false)
		oval(Vector2(-7.7, -1.9), Vector2(1.95, 1.95), WOOD.darkened(0.38), true)
		oval(Vector2(-7.7, -1.9), Vector2(1.4, 1.4), WOOD.lightened(0.05), false)
		if near:
			stick(Vector2(-9.0, -1.9), Vector2(-6.4, -1.9), WOOD.darkened(0.38), 0.16)
			stick(Vector2(-7.7, -3.2), Vector2(-7.7, -0.6), WOOD.darkened(0.38), 0.16)
		oval(Vector2(-7.7, -1.9), Vector2(0.45, 0.45), IRON.darkened(0.3), false)
		return
	# Coming or going: the cart is above the one who draws it when they come toward us, below when they go.
	var y: float = -7.0 if facing == SOUTH else 4.6
	for turned: float in [-1.0, 1.0]:
		stick(Vector2(turned * 1.9, y + (2.5 if facing == SOUTH else -2.6)), Vector2(turned * 2.0, -3.9), WOOD.darkened(0.2), 0.26)
		oval(Vector2(turned * 3.3, y + 0.5), Vector2(0.55, 1.8), WOOD.darkened(0.38), true)
	box([-2.8, y - 2.0, 2.8, y - 2.0, 2.8, y + 1.6, -2.8, y + 1.6], WOOD, true)
	cart_load(Vector2(0.0, y - 0.9), 2.4, gear, near)
	box([-2.8, y + 0.4, 2.8, y + 0.4, 2.8, y + 1.7, -2.8, y + 1.7], WOOD.darkened(0.16), false)

func cart_load(at: Vector2, wide: float, gear: int, near: bool) -> void:
	match gear:
		CART_LOGS:
			for row: int in 2:
				stick(at + Vector2(-wide - 0.4 + row * 0.4, -0.5 - row * 0.95), at + Vector2(wide + 0.4 - row * 0.5, -0.5 - row * 0.95), WOOD.darkened(0.12 * (1 - row)), 0.62)
				oval(at + Vector2(-wide - 0.4 + row * 0.4, -0.5 - row * 0.95), Vector2(0.55, 0.6), WOOD_END, false)
		CART_STONE:
			for block: int in 3:
				var x: float = at.x - wide * 0.85 + block * wide * 0.62
				var tall: float = [1.3, 1.9, 1.2][block]
				box([x, at.y - tall, x + wide * 0.55, at.y - tall - 0.1, x + wide * 0.6, at.y + 0.3, x - 0.1, at.y + 0.3], STONE.darkened(block * 0.07), true)
		CART_SACKS:
			for sack: int in 3:
				oval(at + Vector2(-wide * 0.62 + sack * wide * 0.62, -0.6 - (0.5 if sack == 1 else 0.0)), Vector2(1.15, 1.25), SACKING.darkened(sack * 0.07), true)

# --- Drawing parts ------------------------------------------------------------------------------------------------

func stick(from: Vector2, to: Vector2, color: Color, half: float, is_inked: bool = true) -> void:
	var side: Vector2 = (to - from).normalized().orthogonal() * half
	box([from.x - side.x, from.y - side.y, to.x - side.x, to.y - side.y, to.x + side.x, to.y + side.y, from.x + side.x, from.y + side.y], color, is_inked and half > 0.2)

func oval(at: Vector2, radius: Vector2, color: Color, is_inked: bool) -> void:
	var ring: PackedVector2Array = PackedVector2Array()
	for side: int in SIDES:
		ring.append(at + Vector2.from_angle(TAU * (side + 0.5) / SIDES) * radius * 1.04)
	add(ring, color, is_inked)

# Up to SIDES corners, as x and y in turn; the last is said again to fill up.
func box(flat: Array, color: Color, is_inked: bool) -> void:
	var ring: PackedVector2Array = PackedVector2Array()
	for corner: int in SIDES:
		var i: int = mini(corner, flat.size() / 2 - 1) * 2
		ring.append(Vector2(flat[i], flat[i + 1]))
	add(ring, color, is_inked)

func add(laid: PackedVector2Array, color: Color, is_inked: bool) -> void:
	var ring: PackedVector2Array = place * laid
	if not is_zero_approx(lean):
		for i: int in SIDES:
			# Above the hips, whoever bends or is old leans forward.
			if ring[i].x > -4.0:
				ring[i].x += maxf(0.0, -ring[i].y - 2.5) * lean
	points.append_array(ring)
	for _corner: int in SIDES:
		colors.append(color)
	if is_inked:
		inked.append(ring)

# The ink line is every inked part a little larger and dark, all of them under all the colours: one outline round the whole.
func finish(who: int, facing: int, is_cart: bool) -> Array:
	var size: float = SIZE * ([1.0, 0.96, 0.64, 0.96, 0.92][who] as float)
	var whole: PackedVector2Array = PackedVector2Array()
	var tints: PackedColorArray = PackedColorArray()
	var turned: Vector2 = Vector2(-1.0, 1.0) if facing == WEST else Vector2.ONE
	# Shadows fall east whichever way anyone faces.
	var shadows: Array = [[Vector2(1.7, -0.1), Vector2(3.4, 1.1)]]
	if is_cart:
		shadows.append([Vector2(-7.0 * turned.x + 1.2, -0.1), Vector2(4.2, 1.0)] if facing >= EAST else [Vector2(1.2, -5.0 if facing == SOUTH else 6.4), Vector2(3.8, 1.1)])
	for shadow: Array in shadows:
		for side: int in SIDES:
			whole.append((shadow[0] + Vector2.from_angle(TAU * side / SIDES) * shadow[1]) * size)
			tints.append(RegionMapStyle.COLOR_SHADOW)
	for ring: PackedVector2Array in inked:
		var middle: Vector2 = Vector2.ZERO
		for point: Vector2 in ring:
			middle += point / SIDES
		for point: Vector2 in ring:
			var out: Vector2 = point - middle
			whole.append((point + out.normalized() * PEN) * turned * size)
			tints.append(INK)
	for i: int in points.size():
		whole.append(points[i] * turned * size)
		tints.append(colors[i])
	return [whole, tints]
