class_name Heraldry
extends RefCounted

# The arms of a crown: its own colour, a metal, a way of dividing the shield and a charge on it, always the same for the same
# crown of the same world. Worked out from the seed, not saved, and only ever drawn; nothing in play reads it.

const GOLD: Color = Color(0.91, 0.76, 0.36)
const SILVER: Color = Color(0.94, 0.92, 0.85)
const EDGE: Color = Color(0.17, 0.12, 0.07)
const DIVISIONS: Array[String] = ["plain", "pale", "fess", "bend", "quarters", "chevron", "band", "chief", "cross", "saltire", "pile"]
const CHARGES: Array[String] = ["star", "crescent", "tower", "tree", "sun", "ring", "mountain", "lozenges", "wave"]
const SHIELD: Array[Vector2] = [Vector2(-0.88, -1.0), Vector2(0.88, -1.0), Vector2(0.88, 0.08), Vector2(0.80, 0.44), Vector2(0.56, 0.78), Vector2(0.0, 1.16), Vector2(-0.56, 0.78), Vector2(-0.80, 0.44), Vector2(-0.88, 0.08)]

# {key: [[polygon, color]]}, in a shield's own units.
static var _drawn: Dictionary = {}

static func get_arms(world_seed: int, kingdom: WorldMapData.Kingdom) -> Array:
	var key: Array = [world_seed, kingdom.id, kingdom.color]
	if not _drawn.has(key):
		_drawn[key] = make(hash([world_seed, kingdom.id, "arms"]), kingdom.color)
	return _drawn[key]

static func make(chance: int, field: Color) -> Array:
	var metal: Color = GOLD if posmod(chance, 5) < 2 else SILVER
	var division: String = DIVISIONS[posmod(chance / 7, DIVISIONS.size())]
	var charge: String = CHARGES[posmod(chance / 97, CHARGES.size())]
	var pieces: Array = [[PackedVector2Array(SHIELD), field]]
	var parts: Array = []
	# Where the charge stands, how large, and in which colour: metal on colour or colour on metal, as the heralds had it.
	var at: Vector2 = Vector2(0.0, -0.05)
	var size: float = 0.58
	var ink: Color = metal
	match division:
		"pale":
			parts.append(box(0.0, -1.2, 1.0, 2.6))
			at = Vector2(-0.44, -0.12)
			size = 0.36
		"fess":
			parts.append(box(-1.0, 0.05, 2.0, 1.2))
			at = Vector2(0.0, -0.48)
			size = 0.42
		"bend":
			parts.append(PackedVector2Array([Vector2(-0.9, -1.05), Vector2(0.95, -1.05), Vector2(0.95, 0.9)]))
			at = Vector2(-0.34, 0.30)
			size = 0.38
		"quarters":
			parts.append(box(0.0, -1.2, 1.0, 1.2))
			parts.append(box(-1.0, 0.0, 1.0, 1.3))
			size = 0.0
		"chevron":
			parts.append(PackedVector2Array([Vector2(-1.0, 0.62), Vector2(0.0, -0.32), Vector2(1.0, 0.62), Vector2(1.0, 1.06), Vector2(0.0, 0.12), Vector2(-1.0, 1.06)]))
			at = Vector2(0.0, -0.62)
			size = 0.30
		"band":
			parts.append(PackedVector2Array([Vector2(-1.1, -0.95), Vector2(-0.62, -1.15), Vector2(1.1, 0.68), Vector2(0.62, 1.05)]))
			size = 0.0
		"chief":
			parts.append(box(-1.0, -1.1, 2.0, 0.72))
			at = Vector2(0.0, 0.26)
			size = 0.46
		"cross":
			parts.append(box(-0.17, -1.2, 0.34, 2.6))
			parts.append(box(-1.0, -0.30, 2.0, 0.34))
			size = 0.0
		"saltire":
			parts.append(PackedVector2Array([Vector2(-1.05, -0.92), Vector2(-0.72, -1.15), Vector2(1.05, 0.80), Vector2(0.72, 1.05)]))
			parts.append(PackedVector2Array([Vector2(1.05, -0.92), Vector2(0.72, -1.15), Vector2(-1.05, 0.80), Vector2(-0.72, 1.05)]))
			size = 0.0
		"pile":
			parts.append(PackedVector2Array([Vector2(-0.74, -1.1), Vector2(0.74, -1.1), Vector2(0.0, 0.92)]))
			at = Vector2(0.0, -0.55)
			size = 0.32
			ink = field
	if division == "quarters" or division == "saltire" or division == "cross":
		charge = "none"
	for part: PackedVector2Array in parts:
		for piece: PackedVector2Array in Geometry2D.intersect_polygons(part, PackedVector2Array(SHIELD)):
			pieces.append([piece, metal])
	if size > 0.0:
		for part: PackedVector2Array in get_charge(charge):
			var moved: PackedVector2Array = PackedVector2Array()
			for point: Vector2 in part:
				moved.append(at + point * size)
			for piece: PackedVector2Array in Geometry2D.intersect_polygons(moved, PackedVector2Array(SHIELD)):
				pieces.append([piece, ink])
	return pieces

static func box(x: float, y: float, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)])

static func ring_of(points: int, inner: float, turn: float = -PI / 2.0, at: Vector2 = Vector2.ZERO, size: float = 1.0) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for index: int in range(points * 2):
		out.append(at + Vector2.from_angle(turn + PI * index / points) * (size if index % 2 == 0 else size * inner))
	return out

static func get_charge(charge: String) -> Array[PackedVector2Array]:
	match charge:
		"star":
			return [ring_of(5, 0.42)]
		"sun":
			return [ring_of(12, 0.66)]
		"crescent":
			var moon: PackedVector2Array = PackedVector2Array()
			for index: int in range(17):
				moon.append(Vector2.from_angle(-0.35 + (PI + 0.70) * index / 16.0) * 0.95)
			for index: int in range(17):
				moon.append(Vector2(0.0, -0.36) + Vector2.from_angle(PI + 0.28 - (PI + 0.56) * index / 16.0) * 0.82)
			return [moon]
		"tower":
			return [PackedVector2Array([Vector2(-0.62, 0.95), Vector2(-0.52, -0.42), Vector2(-0.72, -0.42), Vector2(-0.72, -0.95), Vector2(-0.38, -0.95), Vector2(-0.38, -0.68), Vector2(-0.17, -0.68), Vector2(-0.17, -0.95), Vector2(0.17, -0.95), Vector2(0.17, -0.68), Vector2(0.38, -0.68), Vector2(0.38, -0.95), Vector2(0.72, -0.95), Vector2(0.72, -0.42), Vector2(0.52, -0.42), Vector2(0.62, 0.95), Vector2(0.20, 0.95), Vector2(0.20, 0.42), Vector2(0.0, 0.24), Vector2(-0.20, 0.42), Vector2(-0.20, 0.95)])]
		"tree":
			return [ring_of(7, 0.80, -PI / 2.0, Vector2(0.0, -0.30), 0.70), box(-0.13, 0.25, 0.26, 0.75)]
		"ring":
			var band: PackedVector2Array = PackedVector2Array()
			for index: int in range(25):
				band.append(Vector2.from_angle(TAU * index / 24.0 + 0.01) * 0.90)
			for index: int in range(25):
				band.append(Vector2.from_angle(-TAU * index / 24.0) * 0.52)
			return [band]
		"mountain":
			return [PackedVector2Array([Vector2(-1.0, 0.75), Vector2(-0.38, -0.35), Vector2(-0.14, 0.02), Vector2(0.24, -0.80), Vector2(1.0, 0.75)])]
		"lozenges":
			return [ring_of(2, 0.99, -PI / 2.0, Vector2(0.0, -0.48), 0.46), ring_of(2, 0.99, -PI / 2.0, Vector2(-0.52, 0.40), 0.46), ring_of(2, 0.99, -PI / 2.0, Vector2(0.52, 0.40), 0.46)]
		"wave":
			var waves: Array[PackedVector2Array] = []
			for row: int in range(3):
				var wave: PackedVector2Array = PackedVector2Array()
				for index: int in range(13):
					wave.append(Vector2(index / 6.0 - 1.0, sin(index * PI / 3.0) * 0.14 - 0.62 + row * 0.56))
				for index: int in range(12, -1, -1):
					wave.append(Vector2(index / 6.0 - 1.0, sin(index * PI / 3.0) * 0.14 - 0.38 + row * 0.56))
				waves.append(wave)
			return waves
	return []

# Drawn round `middle`, `half` pixels from its middle to its side.
static func draw(canvas: CanvasItem, arms: Array, middle: Vector2, half: float, alpha: float = 1.0) -> void:
	var rim: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in SHIELD:
		rim.append(middle + point * half)
	var shadow: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in rim:
		shadow.append(point + Vector2(half, half) * 0.10)
	canvas.draw_colored_polygon(shadow, Color(0.0, 0.0, 0.0, 0.28 * alpha))
	for piece: Array in arms:
		var points: PackedVector2Array = PackedVector2Array()
		for point: Vector2 in piece[0]:
			points.append(middle + point * half)
		canvas.draw_colored_polygon(points, Color(piece[1], alpha))
	rim.append(rim[0])
	canvas.draw_polyline(rim, Color(EDGE, alpha), maxf(1.0, half * 0.16), true)
