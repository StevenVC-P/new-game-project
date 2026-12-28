class_name WorldArtLayer
extends WorldMapLayer

# The atlas's engraved ornament (owner's playtest, 2026-12-28): peaks along the ranges, hills on broken ground, trees
# in the forests, strokes and a ship or two on the open sea. Peaks and trees stand only where the world's own relief and
# forest are, so the map never shows a range that isn't there; the sea's marks say nothing. They keep a steady size on
# the screen, thin out as the view closes, and are gone before the regional map takes over.

# Cells round the planet at the widest view; doubled once nearer in.
const COLUMNS: int = 80
const SEA_COLUMNS: int = 26
const PEAK_RELIEF: float = 0.42
const HILL_RELIEF: float = 0.16
const FOREST: float = 0.46
const INK_ROCK: Color = Color(0.21, 0.16, 0.11, 0.85)
const INK_TREES: Color = Color(0.05, 0.15, 0.08, 0.80)
const INK_SEA: Color = Color(0.80, 0.87, 0.88, 0.42)

# Where the towns shown at this zoom are, by square of the screen: {square: [positions]}.
var town_squares: Dictionary = {}
const SQUARE: float = 32.0

# The stamps of the whole planet at each density: [{"at", "art", "ink"}], in world units, north to south.
var stamps: Dictionary = {}

static func get_visibility(at_zoom: float) -> float:
	return 1.0 - smoothstep(0.85, 1.5, at_zoom)

func setup(world_data: WorldMapData) -> void:
	stamps.clear()
	super.setup(world_data)

static func hash_of(x: int, y: int, salt: int) -> float:
	return float(posmod(hash(Vector3i(x, y, salt)), 9973)) / 9973.0

func get_stamps(columns: int) -> Array:
	if stamps.has(columns):
		return stamps[columns]
	var made: Array = []
	var cell: float = data.world_size.x / columns
	for row: int in range(int(data.world_size.y / cell)):
		var latitude: float = absf(data.latitude_at((row + 0.5) * cell))
		if latitude > 74.0:
			continue
		for column: int in range(columns):
			var at: Vector2 = Vector2(column + 0.5 + (hash_of(column, row, 1) - 0.5) * 0.7, row + 0.5 + (hash_of(column, row, 2) - 0.5) * 0.6) * cell
			var ground: Color = data.terrain_at(at)
			if ground.r < 0.012:
				continue
			var pick: float = hash_of(column, row, 3)
			var art: String = ""
			if ground.a > PEAK_RELIEF:
				art = "peaks" if pick < 0.45 else "peak"
			elif ground.a > HILL_RELIEF:
				art = "hill" if pick < 0.75 else ""
			elif ground.b > FOREST and pick < 0.62:
				art = "pines" if latitude > 44.0 or ground.r > 0.35 else "oaks"
			if art != "":
				made.append({"at": at, "art": art, "ink": INK_TREES if art in ["pines", "oaks"] else INK_ROCK})
	stamps[columns] = made
	return made

# Clear of the coast on every side, so a mark never touches land.
func is_open_sea(at: Vector2, reach: float) -> bool:
	for step: int in range(8):
		if data.elevation_at(at + Vector2.from_angle(TAU * step / 8.0) * reach) > -0.01:
			return false
	return data.elevation_at(at) < -0.01

func get_sea_marks() -> Array:
	if stamps.has("sea"):
		return stamps["sea"]
	var made: Array = []
	var cell: float = data.world_size.x / SEA_COLUMNS
	for row: int in range(1, int(data.world_size.y / cell) - 1):
		for column: int in range(SEA_COLUMNS):
			var at: Vector2 = Vector2(column + 0.2 + hash_of(column, row, 4) * 0.6, row + 0.2 + hash_of(column, row, 5) * 0.6) * cell
			if absf(data.latitude_at(at.y)) < 66.0 and hash_of(column, row, 6) < 0.45 and is_open_sea(at, 130.0) and not is_by_a_name(at):
				made.append(at)
	stamps["sea"] = made
	return made

func is_by_a_name(at: Vector2) -> bool:
	return data.geo_labels.any(func(label: WorldMapData.GeoLabel) -> bool: return absf(label.position.y - at.y) < 100.0 and absf(data.wrapped_delta_x(label.position.x, at.x)) < 520.0)

# Beside an ocean's name, where there is room for it: at most three on a planet.
func get_ships() -> Array:
	if stamps.has("ships"):
		return stamps["ships"]
	var made: Array = []
	for label: WorldMapData.GeoLabel in data.geo_labels:
		if label.kind != WorldMapData.LABEL_OCEAN or made.size() >= 3:
			continue
		for offset: Vector2 in [Vector2(120.0, 270.0), Vector2(-160.0, 270.0), Vector2(60.0, -270.0)]:
			if absf(data.latitude_at(label.position.y + offset.y)) < 62.0 and is_open_sea(label.position + offset, 190.0):
				made.append(label.position + offset)
				break
	stamps["ships"] = made
	return made

func draw_world() -> void:
	var seen: float = get_visibility(zoom)
	if seen <= 0.02:
		return
	var columns: int = COLUMNS if zoom * data.world_size.x / COLUMNS < 38.0 else COLUMNS * 2
	var side: float = clampf(zoom * data.world_size.x / columns * 1.15, 18.0, 36.0) / zoom
	for stamp: Dictionary in get_stamps(columns):
		var at: Vector2 = stamp["at"]
		var size: float = side * (1.25 if stamp["art"] == "peaks" else 1.0 if stamp["art"] == "peak" else 0.82)
		var place: Rect2 = Rect2(at - Vector2(size * 0.5, size * 0.72), Vector2(size, size))
		if not is_in_view(place) or is_by_a_town(at):
			continue
		var art: Texture2D = UiKit.get_art("map_" + str(stamp["art"]))
		if art != null:
			draw_texture_rect(art, place, false, faded(stamp["ink"], seen))
	var stroke: float = 1.0 / zoom
	for at: Vector2 in get_sea_marks():
		if is_in_view(Rect2(at, Vector2.ZERO).grow(30.0 / zoom)):
			for line: Vector3 in [Vector3(-14.0, 0.0, 17.0), Vector3(0.0, -5.0, 14.0), Vector3(6.0, 5.0, 12.0)]:
				draw_wave(at + Vector2(line.x, line.y) / zoom, line.z / zoom, stroke, faded(INK_SEA, seen))
	var ship: Texture2D = UiKit.get_art("map_ship")
	if ship != null:
		for at: Vector2 in get_ships():
			var size: float = 58.0 / zoom
			draw_texture_rect(ship, Rect2(at - Vector2(size, size) * 0.5, Vector2(size, size)), false, faded(Color(0.90, 0.90, 0.82, 0.62), seen))

# Room is left for a town's own symbol.
func before_draw() -> void:
	town_squares.clear()
	for settlement: WorldMapData.Settlement in data.settlements:
		if WorldMapStyle.settlement_visibility(settlement, zoom) > 0.3:
			var square: Vector2i = Vector2i((settlement.position * zoom / SQUARE).floor())
			if not town_squares.has(square):
				town_squares[square] = []
			town_squares[square].append(settlement.position)

func is_by_a_town(at: Vector2) -> bool:
	var square: Vector2i = Vector2i((at * zoom / SQUARE).floor())
	for y: int in range(-1, 2):
		for x: int in range(-1, 2):
			for town: Vector2 in town_squares.get(square + Vector2i(x, y), []):
				if absf(town.y - at.y) * zoom < 20.0 and absf(town.x - at.x) * zoom < 26.0:
					return true
	return false

func draw_wave(at: Vector2, width: float, stroke: float, color: Color) -> void:
	var points: PackedVector2Array = []
	for step: int in range(7):
		var part: float = step / 6.0
		points.append(at + Vector2((part - 0.5) * width, -sin(part * PI) * width * 0.16))
	draw_polyline(points, color, stroke, true)
