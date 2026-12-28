class_name WorldArtLayer
extends WorldMapLayer

# The atlas's engraved ornament: ranges, hills, woods, dunes and reeds where the world's own relief, forest and drought are,
# so the map never shows a range that isn't there, and strokes and a ship or two on the open sea, which say nothing.
#
# The land's symbols are placed for the whole planet beforehand (AtlasPlan.place_stamps), a set for each doubling of the
# zoom. Within a set they are part of the land and grow with it; the next, finer set fades in as they get large. All are
# gone before the regional map takes over.

const STAMPS: Texture2D = preload("res://assets/ui/atlas_stamps.png")
const STAMP_SHADER: Shader = preload("res://shaders/atlas_stamps.gdshader")
const SEA_COLUMNS: int = 26
const INK_SEA: Color = Color(0.80, 0.87, 0.88, 0.42)

# One drawing of each set for each copy of the planet: bands[band][copy + 1].
var bands: Array[Array] = []
# The sea's marks, worked out at first use.
var stamps: Dictionary = {}

# How much ornament a zoom shows at all.
static func get_visibility(at_zoom: float) -> float:
	return 1.0 - smoothstep(1.25, 2.1, at_zoom)

# How much of one set: whole until the zoom has nearly doubled, then giving way to the next.
static func get_band_visibility(band: int, at_zoom: float) -> float:
	var step: float = log(maxf(at_zoom, 0.001) / AtlasPlan.BAND_ZOOMS[0]) / log(2.0) - band
	var into: float = 1.0 if band == 0 else smoothstep(-0.12, 0.10, step)
	var out: float = 1.0 if band == AtlasPlan.BAND_ZOOMS.size() - 1 else 1.0 - smoothstep(0.95, 1.12, step)
	return into * out * get_visibility(at_zoom)

func setup(world_data: WorldMapData) -> void:
	stamps.clear()
	super.setup(world_data)

# The middle of the widest open water, where the wind rose is drawn, and how far it is from land; none on a planet with
# too little room for one.
var rose_at: Vector2 = Vector2.INF
var rose_reach: float = 0.0
const ROSE_ROOM: float = 420.0

func find_rose(coast: Image) -> void:
	rose_at = Vector2.INF
	rose_reach = 0.0
	var cell: float = data.world_size.x / coast.get_width()
	for y: int in range(0, coast.get_height(), 4):
		for x: int in range(0, coast.get_width(), 4):
			var at: Vector2 = Vector2(x + 0.5, y + 0.5) * cell
			# Clear of the sheet's edges and of the seas' names too.
			var reach: float = minf(-coast.get_pixel(x, y).r * cell, minf(minf(at.y, data.world_size.y - at.y), minf(at.x, data.world_size.x - at.x)))
			if reach <= rose_reach:
				continue
			for label: WorldMapData.GeoLabel in data.geo_labels:
				if label.kind == WorldMapData.LABEL_OCEAN:
					reach = minf(reach, maxf(absf(label.position.y - at.y) - 90.0, absf(data.wrapped_delta_x(label.position.x, at.x)) - 1500.0))
			if reach > rose_reach:
				rose_reach = reach
				rose_at = at
	if rose_reach < ROSE_ROOM:
		rose_at = Vector2.INF
	stamps.clear()
	queue_redraw()

# A wind rose with its lines, faint, as wide as the water allows.
func draw_rose(seen: float) -> void:
	if rose_at == Vector2.INF:
		return
	var ink: Color = faded(Color(0.80, 0.80, 0.68, 0.20), seen)
	var reach: float = minf(rose_reach * 0.96, 900.0)
	for wind: int in range(32):
		var way: Vector2 = Vector2.from_angle(TAU * wind / 32.0)
		draw_line(rose_at + way * reach * 0.30, rose_at + way * reach * (1.0 if wind % 4 == 0 else 0.86 if wind % 2 == 0 else 0.62), ink, 1.0 / zoom, true)
	draw_arc(rose_at, reach * 0.30, 0.0, TAU, 64, ink, 1.2 / zoom, true)
	var size: float = reach * 0.56
	UiKit.draw_icon(self, "compass", Rect2(rose_at - Vector2(size, size) * 0.5, Vector2(size, size)), faded(Color(0.87, 0.78, 0.54, 0.80), seen))

func set_plan(plan: AtlasPlan) -> void:
	find_rose(plan.coast)
	for band: Array in bands:
		for copy: Node in band:
			copy.queue_free()
	bands.clear()
	var quad: ArrayMesh = make_quad()
	var ink: ShaderMaterial = ShaderMaterial.new()
	ink.shader = STAMP_SHADER
	for buffer: PackedFloat32Array in plan.stamps:
		var mesh: MultiMesh = MultiMesh.new()
		mesh.transform_format = MultiMesh.TRANSFORM_2D
		mesh.use_colors = true
		mesh.use_custom_data = true
		mesh.mesh = quad
		mesh.instance_count = buffer.size() / AtlasPlan.FLOATS_PER_STAMP
		if mesh.instance_count > 0:
			mesh.buffer = buffer
		var copies: Array = []
		for copy: int in [-1, 0, 1]:
			var drawn: MultiMeshInstance2D = MultiMeshInstance2D.new()
			drawn.multimesh = mesh
			drawn.texture = STAMPS
			drawn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			drawn.material = ink
			drawn.position.x = copy * data.world_size.x
			add_child(drawn)
			copies.append(drawn)
		bands.append(copies)
	show_bands()

# A square a unit wide, standing on its foot.
static func make_quad() -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2(-0.5, -0.85), Vector2(0.5, -0.85), Vector2(0.5, 0.15), Vector2(-0.5, 0.15)])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func show_bands() -> void:
	for band: int in range(bands.size()):
		var seen: float = get_band_visibility(band, zoom)
		for copy: int in range(3):
			var drawn: MultiMeshInstance2D = bands[band][copy]
			drawn.visible = seen > 0.01 and visible_copies.has(copy - 1)
			drawn.modulate.a = seen

func set_view_zoom(new_zoom: float) -> void:
	super.set_view_zoom(new_zoom)
	show_bands()

func set_visible_copies(copies: Array[int]) -> void:
	super.set_visible_copies(copies)
	show_bands()

static func hash_of(x: int, y: int, salt: int) -> float:
	return AtlasPlan.hash_of(x, y, salt)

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
			if absf(data.latitude_at(at.y)) < 66.0 and hash_of(column, row, 6) < 0.45 and is_open_sea(at, 130.0) and not is_by_a_name(at) and not is_by_the_rose(at, 60.0):
				made.append(at)
	stamps["sea"] = made
	return made

func is_by_the_rose(at: Vector2, room: float) -> bool:
	return rose_at != Vector2.INF and data.wrapped_distance(rose_at, at) < minf(rose_reach, 900.0) + room

func is_by_a_name(at: Vector2) -> bool:
	return data.geo_labels.any(func(label: WorldMapData.GeoLabel) -> bool: return label.kind in [WorldMapData.LABEL_OCEAN, WorldMapData.LABEL_SEA] and absf(label.position.y - at.y) < 300.0 and absf(data.wrapped_delta_x(label.position.x, at.x)) < (1500.0 if label.kind == WorldMapData.LABEL_OCEAN else 620.0))

# Beside an ocean's name, where there is room for it: at most three on a planet.
func get_ships() -> Array:
	if stamps.has("ships"):
		return stamps["ships"]
	var made: Array = []
	for label: WorldMapData.GeoLabel in data.geo_labels:
		if label.kind != WorldMapData.LABEL_OCEAN or made.size() >= 3:
			continue
		for offset: Vector2 in [Vector2(120.0, 330.0), Vector2(-160.0, 330.0), Vector2(60.0, -330.0), Vector2(120.0, 520.0), Vector2(-160.0, -520.0), Vector2(900.0, 330.0), Vector2(-900.0, -330.0)]:
			if absf(data.latitude_at(label.position.y + offset.y)) < 62.0 and is_open_sea(label.position + offset, 190.0) and not is_by_a_name(label.position + offset) and not is_by_the_rose(label.position + offset, 200.0) and not made.any(func(other: Vector2) -> bool: return data.wrapped_distance(other, label.position + offset) < 1200.0):
				made.append(label.position + offset)
				break
	stamps["ships"] = made
	return made

func draw_world() -> void:
	var seen: float = get_visibility(zoom)
	if seen <= 0.02:
		return
	draw_rose(seen)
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

func draw_wave(at: Vector2, width: float, stroke: float, color: Color) -> void:
	var points: PackedVector2Array = []
	for step: int in range(7):
		var part: float = step / 6.0
		points.append(at + Vector2((part - 0.5) * width, -sin(part * PI) * width * 0.16))
	draw_polyline(points, color, stroke, true)
