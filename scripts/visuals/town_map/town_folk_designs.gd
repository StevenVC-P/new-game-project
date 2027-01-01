extends TownFolkPainter

# Six ways to draw the town's people, for the owner to choose one (tests/visual/people_designs_capture.gd). The one chosen
# goes into TownFolkPainter and this file goes.

const BIG_HEADS: int = 1
const TALL: int = 2
const PEGS: int = 3
const FROM_ABOVE: int = 4
const PEN_STROKES: int = 5
const STOUT: int = 6

const WOOD_PALE: Color = Color(0.88, 0.73, 0.52)

# Where the parts being added are put, so a head, tool or load made for one figure fits another.
var place: Transform2D = Transform2D.IDENTITY
# How high above the feet they bend.
var hip: float = 3.5
# Parts are drawn in ink, whatever colour they were given.
var in_ink: bool = false

var who: int
var facing: int
var step: int
var gear: int
var luck: int
var winter: bool
var working: bool
var side_on: bool
var swing: float
var skin: Color
var hair: Color
var cloth: Color
var in_skirt: bool
var is_cart: bool
var holds: bool

func add(ring: PackedVector2Array, color: Color, is_inked: bool) -> void:
	var moved: PackedVector2Array = place * ring
	if not is_zero_approx(lean):
		for i: int in SIDES:
			if moved[i].x > -4.0:
				moved[i].x += maxf(0.0, -moved[i].y - hip) * lean
	points.append_array(moved)
	for _corner: int in SIDES:
		colors.append(INK if in_ink else color)
	if is_inked:
		inked.append(moved)

func make(look: int, tunic: Color) -> Array:
	who = look & 7
	facing = look >> 3 & 3
	step = look >> 5 & 3
	gear = look >> 7 & 31
	luck = look >> 12 & 63
	winter = look >> 18 & 1 == 1
	working = look >> 19 & 1 == 1
	side_on = facing >= EAST
	swing = [0.0, 1.0, 0.0, -1.0][step]
	skin = SKINS[luck % 4]
	hair = GREY if who >= OLD_MAN else HAIRS[(luck / 4) % 4]
	cloth = CLOTHS[(luck / 16) % 4]
	in_skirt = who == WOMAN or who == OLD_WOMAN or (who == CHILD and luck % 2 == 1)
	is_cart = gear >= CART_LOGS
	holds = gear in [HOE, AXE, PICK, CROOK, BOW, ROD, HAMMER, PLANK]
	if side_on and working:
		lean = 0.3 + 0.14 * absf(swing)
	elif side_on and (is_cart or who >= OLD_MAN):
		lean = 0.12
	match TownFolkPainter.design:
		BIG_HEADS: return big_heads(tunic)
		TALL: return tall(tunic)
		PEGS: return pegs(tunic)
		FROM_ABOVE: return from_above(tunic)
		PEN_STROKES: return pen_strokes(tunic)
	return stout(tunic)

# --- Shared ---------------------------------------------------------------------------------------------------------

# The family's colour as strong cloth: deeper where it is pale, and never brighter than a dye could be.
static func dye_of(tunic: Color) -> Color:
	return Color.from_hsv(tunic.h, clampf(tunic.s * 1.5, 0.22, 0.62), clampf(tunic.v, 0.5, 0.68))

func scaled(size: float) -> void:
	place = Transform2D(0.0, Vector2.ONE * size, 0.0, Vector2.ZERO)

# The head of the figure in the game, `size` times as large, put at `at`.
func set_head(at: Vector2, size: float, has_face: bool) -> void:
	place = Transform2D(0.0, Vector2.ONE * size, 0.0, at - Vector2(0.35 if side_on else 0.0, -8.75) * size)
	head(who, facing, side_on, 0.0, skin, hair, cloth, in_skirt, winter, luck, has_face)
	place = Transform2D.IDENTITY

func load_behind(size: float) -> void:
	if is_cart and (side_on or facing == SOUTH):
		cart(facing, gear, true)
	if side_on or facing == SOUTH:
		scaled(size)
		load_on_back(gear, side_on, true)
		place = Transform2D.IDENTITY

func load_before(size: float, hand: Vector2) -> void:
	scaled(size)
	if gear == PAILS and size < 0.8:
		# Out past a round body.
		place = Transform2D(0.0, Vector2(size * 1.45, size), 0.0, Vector2(0.0, 0.5))
	in_front(gear, facing, side_on, swing, hand / size, working, true)
	if who >= OLD_MAN and gear == NOTHING:
		stick(hand / size + Vector2(0.3, -0.8), Vector2(hand.x / size + 0.9, 0.0), WOOD.darkened(0.2), 0.3)
	place = Transform2D.IDENTITY
	if is_cart and facing == NORTH:
		cart(facing, gear, true)

# Where the two hands are, for a figure with its shoulders `high` up, `wide` apart and arms `reach` long: [far, near].
func get_hands(high: float, wide: float, reach: float) -> Array[Vector2]:
	var far: Vector2 = Vector2(swing * reach * 0.5 + 0.2, -high + reach) if side_on else Vector2(-wide, -high + reach + swing * 0.3)
	var near: Vector2 = Vector2(-swing * reach * 0.5 + 0.2, -high + reach) if side_on else Vector2(wide, -high + reach - swing * 0.3)
	if working:
		far = Vector2(reach * 0.75, -high + reach * 0.65 - swing * 0.8)
		near = Vector2(reach * 0.9, -high + reach * 0.85 - swing * 0.8)
	elif is_cart and side_on:
		far = Vector2(-1.7, -3.6)
		near = Vector2(-1.9, -3.5)
	elif holds:
		near = Vector2(reach * 0.55 if side_on else wide * 0.95, -high + reach * 0.5)
	elif gear == SACK or gear == FIREWOOD:
		near = Vector2(reach * 0.4 if side_on else wide * 0.9, -high + 0.2)
	return [far, near]

# As TownFolkPainter.finish, with a size and an ink line of the design's own.
func ink_round(size: float, pen: float, shadow: Vector2) -> Array:
	size *= [1.0, 0.96, 0.64, 0.96, 0.92][who]
	var whole: PackedVector2Array = PackedVector2Array()
	var tints: PackedColorArray = PackedColorArray()
	var turned: Vector2 = Vector2(-1.0, 1.0) if facing == WEST else Vector2.ONE
	var shadows: Array = [[Vector2(shadow.x * 0.5, -0.1), shadow]]
	if is_cart and TownFolkPainter.design != FROM_ABOVE:
		shadows.append([Vector2(-7.0 * turned.x + 1.2, -0.1), Vector2(4.2, 1.0)] if side_on else [Vector2(1.2, -5.0 if facing == SOUTH else 6.4), Vector2(3.8, 1.1)])
	for one: Array in shadows:
		for side: int in SIDES:
			whole.append((one[0] + Vector2.from_angle(TAU * side / SIDES) * one[1]) * size)
			tints.append(RegionMapStyle.COLOR_SHADOW)
	for ring: PackedVector2Array in inked:
		var middle: Vector2 = Vector2.ZERO
		for point: Vector2 in ring:
			middle += point / SIDES
		for point: Vector2 in ring:
			whole.append((point + (point - middle).normalized() * pen) * turned * size)
			tints.append(INK)
	for i: int in points.size():
		whole.append(points[i] * turned * size)
		tints.append(colors[i])
	return [whole, tints]

# --- 1. Big heads -----------------------------------------------------------------------------------------------------
# Storybook villagers: a large head with a face, hair and hat to tell them by, on a small round body.

func big_heads(tunic: Color) -> Array:
	var dye: Color = dye_of(tunic)
	var bob: float = 0.0 if step % 2 == 1 else -0.35
	hip = 1.5
	lean *= 0.8
	load_behind(0.72)
	for side: float in [-1.0, 1.0]:
		var foot: Vector2 = Vector2(side * swing * 1.25, 0.0) if side_on else Vector2(side * 0.85, -maxf(0.0, side * swing) * 0.7)
		box([foot.x * 0.4 - 0.6 + (0.0 if side_on else side * 0.4), -1.9, foot.x * 0.4 + 0.6 + (0.0 if side_on else side * 0.4), -1.9, foot.x + 0.6, foot.y - 0.4, foot.x - 0.6, foot.y - 0.4], cloth.darkened(0.2), true)
		oval(foot + Vector2(0.2 if side_on else 0.0, -0.4), Vector2(0.95, 0.55), LEATHER, true)
	var hands: Array[Vector2] = get_hands(4.3, 2.4, 1.9)
	if side_on:
		stick(Vector2(0.0, -4.1 + bob), hands[0], dye.darkened(SHADE), 0.6)
		oval(hands[0], Vector2(0.65, 0.65), skin, true)
	var wide: float = 1.45 if side_on else 1.75
	var hem: float = (2.5 if in_skirt else 1.95) * (0.85 if side_on else 1.0)
	var low: float = -0.7 if in_skirt else -1.3
	var coat: Color = dye.darkened(0.1) if winter else dye
	box([-wide * 0.75, -5.2 + bob, wide * 0.75, -5.2 + bob, wide, -4.4 + bob, hem, low, -hem, low, -wide, -4.4 + bob], coat, true)
	box([wide * 0.3, -5.1 + bob, wide * 0.75, -5.1 + bob, wide, -4.4 + bob, hem, low, hem * 0.45, low], coat.darkened(SHADE), false)
	if in_skirt and facing != NORTH and not winter:
		var at: float = 0.8 if side_on else 0.0
		box([at - 0.8, -3.6 + bob, at + 0.8, -3.6 + bob, at + 1.15, low - 0.2, at - 1.15, low - 0.2], LINEN, false)
	elif not in_skirt:
		box([-wide * 1.04, -3.0 + bob, wide * 1.04, -3.0 + bob, wide * 1.08, -2.4 + bob, -wide * 1.08, -2.4 + bob], LEATHER, false)
	if not side_on:
		stick(Vector2(-wide * 0.85, -4.2 + bob), hands[0], coat, 0.6)
		oval(hands[0], Vector2(0.65, 0.65), skin, true)
	stick(Vector2(0.0 if side_on else wide * 0.85, -4.2 + bob), hands[1], coat.darkened(0.06), 0.6)
	oval(hands[1], Vector2(0.65, 0.65), skin, true)
	if winter:
		oval(Vector2(0.0, -4.9 + bob), Vector2(wide * 1.05, 0.65), KERCHIEFS[luck % 4], true)
	set_head(Vector2(0.35 if side_on else 0.0, -7.1 + bob), 1.72, true)
	if facing == SOUTH:
		for side: float in [-1.0, 1.0]:
			oval(Vector2(side * 1.35, -6.35 + bob), Vector2(0.42, 0.3), Color(0.86, 0.45, 0.36, 0.5), false)
	load_before(0.72 if gear in [PAILS, SACK, FIREWOOD] else 0.85, hands[1])
	return ink_round(0.50, 0.46, Vector2(3.0, 1.0))

# --- 2. Tall ----------------------------------------------------------------------------------------------------------
# As in an old woodcut: long and narrow, small heads with no face, quiet colours, a long stride.

func tall(tunic: Color) -> Array:
	var dye: Color = tunic.lerp(cloth, 0.25).darkened(0.06)
	hip = 5.5
	lean *= 0.75
	load_behind(1.22)
	var reach: float = 2.1
	for side: float in [-1.0, 1.0]:
		var foot: Vector2 = Vector2(side * swing * reach, 0.0) if side_on else Vector2(side * 0.7, -maxf(0.0, side * swing) * 1.1)
		var top: float = 0.0 if side_on else side * 0.5
		box([top - 0.48, -5.8, top + 0.48, -5.8, foot.x + 0.36, foot.y - 0.3, foot.x - 0.36, foot.y - 0.3], cloth.darkened(0.25 if side < 0.0 else 0.1), true)
		oval(foot + Vector2(0.35 if side_on else 0.0, -0.28), Vector2(0.75, 0.34), LEATHER, false)
	var hands: Array[Vector2] = get_hands(9.9, 1.75, 4.0)
	if side_on:
		stick(Vector2(0.0, -9.7), hands[0], dye.darkened(SHADE), 0.4)
	var wide: float = 0.95 if side_on else 1.35
	var low: float = -0.9 if in_skirt or winter else -5.0
	var hem: float = (2.0 if in_skirt else 1.75 if winter else 1.3) * (0.9 if side_on else 1.0)
	var coat: Color = dye.darkened(0.12) if winter else dye
	var drift: float = swing * 0.3 if side_on else 0.0
	box([-wide * 0.6, -10.4, wide * 0.6, -10.4, wide, -9.8, wide * 0.72, -7.0, hem + drift, low, -hem + drift, low, -wide * 0.72, -7.0, -wide, -9.8], coat, true)
	box([wide * 0.25, -10.3, wide * 0.6, -10.3, wide, -9.8, wide * 0.72, -7.0, hem + drift, low, hem * 0.3 + drift, low, wide * 0.1, -7.0], coat.darkened(0.24), false)
	box([-wide * 0.76, -7.2, wide * 0.76, -7.2, wide * 0.78, -6.8, -wide * 0.78, -6.8], LEATHER, false)
	# Folds, as a graver cuts them.
	if in_skirt or winter:
		for fold: float in [-0.5, 0.1]:
			stick(Vector2(wide * fold, -6.0), Vector2(hem * fold * 1.2 + drift, low - 0.4), coat.darkened(0.3), 0.1)
	if not side_on:
		stick(Vector2(-wide * 0.9, -9.7), hands[0], coat, 0.4)
		oval(hands[0], Vector2(0.38, 0.45), skin, false)
	stick(Vector2(0.0 if side_on else wide * 0.9, -9.7), hands[1], coat.darkened(0.08), 0.4)
	oval(hands[1], Vector2(0.38, 0.45), skin, false)
	set_head(Vector2(0.25 if side_on else 0.0, -11.5), 0.82, false)
	load_before(1.22, hands[1])
	return ink_round(0.43, 0.34, Vector2(3.6, 0.8))

# --- 3. Pegs ----------------------------------------------------------------------------------------------------------
# Playing pieces of turned wood, for a town that is a model on a table: no legs or faces, a painted body and a round head.

func pegs(tunic: Color) -> Array:
	var paint: Color = dye_of(tunic)
	var wood: Color = WOOD_PALE.darkened(0.05 * (luck % 3))
	# It hops along, tipping from side to side.
	var hop: float = -0.7 * absf(swing) if not working else 0.0
	hip = 0.0
	lean = (0.10 * swing if not working else 0.16 + 0.1 * swing) if side_on else 0.0
	load_behind(0.9)
	var wide: float = 2.45 if in_skirt else 2.05
	box([-0.85, -6.6 + hop, 0.85, -6.6 + hop, 1.35, -5.6 + hop, wide, -1.2 + hop, wide * 0.92, -0.35 + hop, -wide * 0.92, -0.35 + hop, -wide, -1.2 + hop, -1.35, -5.6 + hop], paint, true)
	box([0.35, -6.5 + hop, 0.85, -6.6 + hop, 1.35, -5.6 + hop, wide, -1.2 + hop, wide * 0.92, -0.35 + hop, wide * 0.4, -0.35 + hop, 0.75, -5.0 + hop], paint.darkened(0.24), false)
	stick(Vector2(-0.75, -5.6 + hop), Vector2(-wide * 0.66, -1.6 + hop), paint.lightened(0.3), 0.19)
	# The foot is bare wood, and a painted band tells women's pieces from men's.
	box([-wide * 0.99, -1.25 + hop, wide * 0.99, -1.25 + hop, wide * 0.92, -0.35 + hop, -wide * 0.92, -0.35 + hop], wood.darkened(0.12), false)
	if in_skirt:
		box([-1.5, -4.5 + hop, 1.5, -4.5 + hop, 1.66, -3.8 + hop, -1.66, -3.8 + hop], LINEN, false)
	var at: Vector2 = Vector2(0.0, -7.9 + hop)
	oval(at, Vector2(1.75, 1.7), wood, true)
	oval(at + Vector2(0.55, 0.3), Vector2(1.05, 1.2), wood.darkened(0.13), false)
	oval(at + Vector2(-0.6, -0.6), Vector2(0.45, 0.4), wood.lightened(0.35), false)
	if who >= OLD_MAN:
		oval(at + Vector2(0.0, -0.85), Vector2(1.5, 0.85), GREY, false)
	elif who == WOMAN:
		oval(at + Vector2(0.0, -0.75), Vector2(1.68, 1.0), KERCHIEFS[luck % 4], false)
	elif who == MAN:
		oval(at + Vector2(0.0, -1.0), Vector2(2.35 if luck % 3 == 0 else 1.7, 0.55), STRAW if luck % 3 == 0 else cloth, true)
		oval(at + Vector2(0.0, -1.5), Vector2(1.15, 0.75), STRAW if luck % 3 == 0 else cloth, true)
	if winter:
		oval(Vector2(0.0, -6.3 + hop), Vector2(1.5, 0.6), LINEN, true)
	var hand: Vector2 = Vector2(1.7 if side_on else 2.0, -4.2 + hop)
	if working:
		hand = Vector2(2.2, -4.2 - swing * 0.7)
	load_before(0.9, hand)
	return ink_round(0.50, 0.42, Vector2(3.0, 1.0))

# --- 4. From above ------------------------------------------------------------------------------------------------------
# Seen from straight overhead, like a plan: a hat and shoulders, hands out, feet striding, the tool or load lying across them.

func from_above(tunic: Color) -> Array:
	lean = 0.0
	# Laid out going east, then turned the way they go. WEST is turned over by ink_round.
	place = Transform2D([PI * 0.5, -PI * 0.5, 0.0, 0.0][facing], Vector2.ZERO)
	for side: float in [-1.0, 1.0]:
		oval(Vector2(side * swing * 1.9, side * 0.9), Vector2(1.15, 0.6), LEATHER, true)
	if is_cart:
		for side: float in [-1.0, 1.0]:
			stick(Vector2(-5.0, side * 1.7), Vector2(0.3, side * 2.2), WOOD.darkened(0.2), 0.3)
			box([-9.6, side * 2.9 - 0.4, -6.4, side * 2.9 - 0.4, -6.4, side * 2.9 + 0.4, -9.6, side * 2.9 + 0.4], WOOD.darkened(0.4), true)
		box([-10.6, -2.4, -4.8, -2.4, -4.8, 2.4, -10.6, 2.4], WOOD, true)
		for lot: int in 3:
			match gear:
				CART_LOGS: stick(Vector2(-10.9, -1.5 + lot * 1.5), Vector2(-4.6, -1.5 + lot * 1.5), WOOD_END.darkened(0.12 * lot), 0.6)
				CART_STONE: box([-10.2 + lot * 1.8, -1.5, -8.8 + lot * 1.8, -1.6, -8.8 + lot * 1.8, 1.4, -10.1 + lot * 1.8, 1.5], STONE.darkened(0.07 * lot), true)
				CART_SACKS: oval(Vector2(-9.5 + lot * 1.8, -0.5 + lot % 2), Vector2(1.2, 1.6), SACKING.darkened(0.07 * lot), true)
	var coat: Color = tunic.darkened(0.08) if winter else tunic.lightened(0.05)
	var hands: Array[Vector2] = [Vector2(0.6 + swing * 1.2, -2.5), Vector2(0.6 - swing * 1.2, 2.5)]
	if working:
		hands = [Vector2(2.9, -0.6), Vector2(2.5, 0.8)]
	elif holds or gear == BASKET:
		hands[1] = Vector2(2.2, 1.7)
	for side: int in 2:
		stick(Vector2(-0.1, -1.9 + side * 3.8), hands[side], coat.darkened(0.1 * side), 0.62)
		oval(hands[side], Vector2(0.6, 0.6), skin, true)
	if in_skirt:
		oval(Vector2(-0.5, 0.0), Vector2(2.3, 2.5), coat.darkened(0.14), true)
	oval(Vector2(-0.1, 0.0), Vector2(1.6, 2.75), coat, true)
	oval(Vector2(-0.35, -0.7), Vector2(0.9, 1.5), coat.lightened(0.14), false)
	match gear:
		SACK: oval(Vector2(-2.1, 0.2), Vector2(1.7, 2.0), SACKING, true)
		FIREWOOD:
			for log: int in 3:
				stick(Vector2(-1.5 - log * 0.9, -3.0), Vector2(-1.5 - log * 0.9, 3.0), WOOD.darkened(0.1 * log), 0.5)
		PAILS:
			stick(Vector2(-0.4, -4.2), Vector2(-0.4, 4.2), WOOD, 0.35)
			for side: float in [-1.0, 1.0]:
				oval(Vector2(-0.4, side * 4.4), Vector2(1.35, 1.35), WOOD.darkened(0.15), true)
				oval(Vector2(-0.4, side * 4.4), Vector2(0.95, 0.95), Color(0.45, 0.66, 0.76), false)
		BASKET:
			oval(Vector2(2.7, 0.6), Vector2(1.4, 1.5), STRAW.darkened(0.22), true)
			oval(Vector2(2.7, 0.6), Vector2(1.0, 1.1), Color(0.62, 0.68, 0.36), false)
		PLANK: stick(Vector2(-4.6, 2.0), Vector2(5.0, 2.0), WOOD_END, 0.55)
	# Hat, kerchief or bare head.
	var at: Vector2 = Vector2(0.25, 0.0)
	if who == MAN and not winter:
		var hat: Color = STRAW if luck % 3 != 1 else cloth
		oval(at, Vector2(2.05, 2.05), hat.darkened(0.08), true)
		oval(at + Vector2(-0.1, -0.1), Vector2(1.15, 1.15), hat.lightened(0.1), false)
	else:
		oval(at + Vector2(0.45, 0.0), Vector2(1.2, 1.15), skin, true)
		oval(at, Vector2(1.45, 1.45), (cloth if winter else KERCHIEFS[luck % 4] if in_skirt and who != CHILD else hair), true)
	if gear in [HOE, AXE, PICK, CROOK, ROD, HAMMER, BOW]:
		var from: Vector2 = Vector2(0.6, 1.4) if working else Vector2(-2.6, 2.7)
		var to: Vector2 = Vector2([5.0, 3.6, 5.0, 6.2][step], 0.2) if working else Vector2(4.4, 2.5)
		if gear == ROD:
			to = Vector2(7.5, 1.6)
		if gear == BOW:
			for part: Array in [[Vector2(1.6, -1.0), Vector2(2.8, 0.8)], [Vector2(2.8, 0.8), Vector2(2.8, 2.6)], [Vector2(2.8, 2.6), Vector2(1.6, 4.4)]]:
				stick(part[0], part[1], WOOD.darkened(0.2), 0.3)
		else:
			stick(from, to, WOOD, 0.3)
			match gear:
				HOE: box([to.x - 0.3, to.y - 1.1, to.x + 0.5, to.y - 1.1, to.x + 0.5, to.y + 1.1, to.x - 0.3, to.y + 1.1], IRON, true)
				AXE: box([to.x - 1.1, to.y, to.x, to.y, to.x + 0.3, to.y + 1.7, to.x - 1.4, to.y + 1.7], IRON, true)
				PICK: stick(to + Vector2(-0.4, -1.8), to + Vector2(-0.4, 1.8), IRON, 0.4)
				HAMMER: stick(to + Vector2(0.0, -0.9), to + Vector2(0.0, 0.9), IRON.darkened(0.15), 0.65)
	elif who >= OLD_MAN and gear == NOTHING:
		stick(hands[1], hands[1] + Vector2(1.8, 0.4), WOOD.darkened(0.2), 0.3)
	place = Transform2D.IDENTITY
	return ink_round(0.47, 0.42, Vector2(3.4, 2.9))

# --- 5. Pen strokes -------------------------------------------------------------------------------------------------------
# The little people at the edge of an old map: a few strokes of ink, and one dab of the family's colour.

func pen_strokes(tunic: Color) -> Array:
	var dab: Color = dye_of(tunic)
	hip = 4.5
	in_ink = not is_cart
	load_behind(1.05)
	in_ink = true
	var hands: Array[Vector2] = get_hands(8.2, 2.5, 3.1)
	var neck: Vector2 = Vector2(0.0, -8.4)
	if not in_skirt and not winter:
		for side: float in [-1.0, 1.0]:
			var foot: Vector2 = Vector2(side * (swing * 2.2 if swing != 0.0 else 0.45), 0.0) if side_on else Vector2(side * 0.95, -maxf(0.0, side * swing))
			stick(Vector2(side * 0.3, -4.6), foot, INK, 0.36)
			stick(foot + Vector2(-0.2, -0.15), foot + Vector2(0.9 if side_on else side * 0.6, -0.15), INK, 0.3)
	else:
		for side: float in [-1.0, 1.0]:
			stick(Vector2(side * 0.5, -1.2), Vector2(side * 0.6 + swing * 0.4, -0.1), INK, 0.3)
	stick(neck + Vector2(-0.2, 0.3), hands[0], INK, 0.3)
	in_ink = false
	var hem: float = 2.3 if in_skirt else 2.0 if winter else 1.35
	var low: float = -0.9 if in_skirt or winter else -3.9
	box([-0.8, -8.5, 0.8, -8.5, hem + swing * 0.2, low, -hem + swing * 0.2, low], dab, true)
	in_ink = true
	stick(neck + Vector2(0.2, 0.3), hands[1], INK, 0.3)
	oval(Vector2(0.25 if side_on else 0.0, -9.9), Vector2(1.15, 1.25), INK, false)
	if who == MAN and luck % 3 != 1:
		stick(Vector2(-1.9, -10.5), Vector2(2.1, -10.5), INK, 0.3)
	in_ink = false
	if facing != NORTH:
		oval(Vector2(0.7 if side_on else 0.0, -9.7), Vector2(0.62, 0.75), LINEN, false)
	in_ink = not is_cart
	load_before(1.05, hands[1])
	return ink_round(0.47, 0.16, Vector2(3.0, 0.7))

# --- 6. Stout -------------------------------------------------------------------------------------------------------------
# Sturdy settlers made to be read from far off: larger, broad shoulders, big hands, tools and hats, strong clean colour.

func stout(tunic: Color) -> Array:
	var dye: Color = dye_of(tunic)
	var bob: float = 0.0 if step % 2 == 1 else -0.3
	hip = 2.5
	lean *= 0.85
	load_behind(0.98)
	for side: float in [-1.0, 1.0]:
		var foot: Vector2 = Vector2(side * swing * 1.5, 0.0) if side_on else Vector2(side * 1.15, -maxf(0.0, side * swing) * 0.9)
		var top: float = 0.0 if side_on else side * 0.95
		box([top - 0.85, -3.0, top + 0.85, -3.0, foot.x + 0.75, foot.y - 0.5, foot.x - 0.75, foot.y - 0.5], cloth.darkened(0.15), true)
		oval(foot + Vector2(0.3 if side_on else side * 0.1, -0.5), Vector2(1.15, 0.65), LEATHER, true)
	var hands: Array[Vector2] = get_hands(6.0, 3.1, 2.7)
	if side_on:
		stick(Vector2(0.0, -5.8 + bob), hands[0], dye.darkened(0.25), 0.8)
		oval(hands[0], Vector2(0.85, 0.85), skin, true)
	var wide: float = (1.9 if side_on else 2.6) * (0.9 if in_skirt else 1.0)
	var low: float = -1.0 if in_skirt else -2.3
	var hem: float = (2.9 if in_skirt else 2.35) * (0.85 if side_on else 1.0)
	box([-wide * 0.7, -7.0 + bob, wide * 0.7, -7.0 + bob, wide, -6.1 + bob, wide * 0.9, -4.0 + bob, hem, low, -hem, low, -wide * 0.9, -4.0 + bob, -wide, -6.1 + bob], dye, true)
	box([wide * 0.35, -6.9 + bob, wide * 0.7, -7.0 + bob, wide, -6.1 + bob, wide * 0.9, -4.0 + bob, hem, low, hem * 0.45, low, wide * 0.4, -4.0 + bob], dye.darkened(0.22), false)
	stick(Vector2(-wide * 0.78, -6.1 + bob), Vector2(-wide * 0.72, -4.3 + bob), dye.lightened(0.3), 0.2)
	if in_skirt and facing != NORTH:
		var at: float = 0.9 if side_on else 0.0
		box([at - 1.0, -4.0 + bob, at + 1.0, -4.0 + bob, at + 1.4, low - 0.1, at - 1.4, low - 0.1], LINEN, false)
	else:
		box([-wide * 0.94, -4.1 + bob, wide * 0.94, -4.1 + bob, wide * 0.97, -3.3 + bob, -wide * 0.97, -3.3 + bob], LEATHER, false)
		if facing == SOUTH:
			box([-0.45, -4.05 + bob, 0.45, -4.05 + bob, 0.45, -3.35 + bob, -0.45, -3.35 + bob], STRAW, false)
	if winter:
		# A fleece over the shoulders.
		box([-wide * 0.8, -7.2 + bob, wide * 0.8, -7.2 + bob, wide * 1.15, -5.6 + bob, wide * 0.5, -5.0 + bob, -wide * 0.5, -5.0 + bob, -wide * 1.15, -5.6 + bob], LINEN.darkened(0.08), true)
	if not side_on:
		stick(Vector2(-wide * 0.9, -5.9 + bob), hands[0], dye, 0.8)
		oval(hands[0], Vector2(0.85, 0.85), skin, true)
	stick(Vector2(0.0 if side_on else wide * 0.9, -5.9 + bob), hands[1], dye.darkened(0.08), 0.8)
	oval(hands[1], Vector2(0.85, 0.85), skin, true)
	set_head(Vector2(0.4 if side_on else 0.0, -8.5 + bob), 1.32, true)
	load_before(0.98 if gear in [PAILS, SACK, FIREWOOD] else 1.2, hands[1])
	return ink_round(0.56, 0.5, Vector2(3.4, 1.1))
