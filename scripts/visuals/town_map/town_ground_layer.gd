class_name TownGroundLayer
extends TownMapLayer

# The ground: one shader quad over the town map, fed by per-tile data textures built from the
# town's tiles and its site's climate (see shaders/town_terrain.gdshader).

const TERRAIN_SHADER: Shader = preload("res://shaders/town_terrain.gdshader")
# Water deeper than this many tiles from shore draws at full depth.
const DEPTH_TILES: float = 6.0

var shader_material: ShaderMaterial = null

func setup(map_view: TownMapView) -> void:
	super.setup(map_view)
	shader_material = ShaderMaterial.new()
	shader_material.shader = TERRAIN_SHADER
	material = shader_material
	shader_material.set_shader_parameter("tile_units", TownMapStyle.TILE)

# The road ground the tracks were last worked out for: paths wear every few days, roads seldom change.
var tracks_for: Array = []
# Where the roads from the town's quarters come onto this map, in tiles (TownQuartersLayer).
var entries: PackedVector2Array = PackedVector2Array()

func set_entries(points: PackedVector2Array) -> void:
	if points != entries:
		entries = points
		view.redraw_soon(rebuild)

# The way their people and carts go on from there, as the town's own routes run, to the first street feet have worn.
func find_ways_in(size: Vector2i) -> Array[PackedVector2Array]:
	var ways: Array[PackedVector2Array] = []
	var logistics: TownLogistics = view.city.logistics
	var heart: Vector2i = logistics.stockpile_tile if logistics.stockpile_tile.x >= 0 else size / 2
	for entry: Vector2 in entries:
		# It comes in over the edge, so that it meets the piece drawn on the quarters' own ground.
		var line: PackedVector2Array = PackedVector2Array([entry + (entry - entry.clamp(Vector2.ONE, Vector2(size) - Vector2.ONE)) * 3.0, entry])
		for cell: Vector2i in logistics.find_route(Vector2i(entry.floor()).clamp(Vector2i.ZERO, size - Vector2i.ONE), heart):
			line.append(TownLogistics.cell_position(cell))
			if line.size() > 5 and logistics.get_cell_path_level(cell) == TownLogistics.PATH_WORN:
				break
		if line.size() > 3:
			ways.append(TownRoadTracks.smooth(line, 8))
	return ways

static func make_track_mask(field: PackedByteArray, size: Vector2i) -> ImageTexture:
	return ImageTexture.create_from_image(Image.create_from_data(size.x * TownRoadTracks.FINE, size.y * TownRoadTracks.FINE, false, Image.FORMAT_RG8, field))

# The model's darkened edge, left out where a quarter's land carries on past the core map.
func set_rim(shown: bool) -> void:
	shader_material.set_shader_parameter("rim_shade", 1.0 if shown else 0.0)

func set_view_zoom(new_zoom: float) -> void:
	super.set_view_zoom(new_zoom)
	shader_material.set_shader_parameter("zoom", new_zoom)

func rebuild() -> void:
	var size: Vector2i = view.map_size
	if size == Vector2i.ZERO:
		return
	var count: int = size.x * size.y
	var masks_a: PackedByteArray = PackedByteArray()
	var masks_b: PackedByteArray = PackedByteArray()
	var masks_c: PackedByteArray = PackedByteArray()
	masks_a.resize(count * 4)
	masks_b.resize(count * 4)
	masks_c.resize(count * 4)
	var is_water: PackedByteArray = PackedByteArray()
	is_water.resize(count)
	var height: PackedFloat32Array = PackedFloat32Array()
	height.resize(count)
	var tiles: Array = local_map()
	for y in range(size.y):
		for x in range(size.x):
			var i: int = y * size.x + x
			var tile: Dictionary = tiles[y][x]
			var water: bool = tile["type"] == "water"
			var resource: String = tile.get("resource", "none")
			var rough: bool = tile["type"] == "rough"
			is_water[i] = 1 if water else 0
			masks_a[i * 4] = 255 if rough and resource == "none" else 0
			masks_a[i * 4 + 1] = 255 if water else 0
			masks_a[i * 4 + 2] = 255 if tile["is_fertile"] == true else 0
			masks_a[i * 4 + 3] = 255 if tile["has_trees"] == true else 0
			masks_b[i * 4] = 255 if resource == "stone" else 0
			masks_b[i * 4 + 1] = 255 if resource == "iron" else 0
			masks_b[i * 4 + 2] = 255 if tile.get("has_road", false) == true else 0
			masks_b[i * 4 + 3] = 255 if tile.get("water_kind", "") == "sea" else 0
			masks_c[i * 4] = 255 if tile.get("water_kind", "") == "lake" else 0
			# Ground height for the light: water low, open land, hill land rising, rock standing proud.
			height[i] = 0.0 if water else (0.85 if rough else (0.55 if tile.get("is_hill", false) == true else 0.3))
	var depth: PackedFloat32Array = RegionTerrainLayer.distance_to_land(is_water, size)
	height = RegionTerrainLayer.blur3(RegionTerrainLayer.blur3(height, size), size)
	for i in range(count):
		masks_c[i * 4 + 1] = int(clampf(depth[i] / DEPTH_TILES, 0.0, 1.0) * 255.0)
		masks_c[i * 4 + 2] = int(clampf(height[i], 0.0, 1.0) * 255.0)
		masks_c[i * 4 + 3] = 255 if tiles[i / size.x][i % size.x]["type"] == "rough" else 0

	var is_road: PackedByteArray = PackedByteArray()
	is_road.resize(count)
	for i: int in count:
		is_road[i] = TownRoadTracks.WATER if is_water[i] != 0 else (TownRoadTracks.ROAD if masks_b[i * 4 + 2] != 0 else 0)
	var drawn_for: Array = [is_road, entries, view.city.logistics.layout_version if not entries.is_empty() else 0]
	if drawn_for != tracks_for:
		tracks_for = drawn_for
		shader_material.set_shader_parameter("track_mask", make_track_mask(TownRoadTracks.bake(is_road, size, find_ways_in(size)), size))
	set_mask("masks_a", masks_a, size)
	set_mask("masks_b", masks_b, size)
	set_mask("masks_c", masks_c, size)
	shader_material.set_shader_parameter("map_tiles", Vector2(size))
	rebuild_ways()
	set_land(shader_material, view)
	shader_material.set_shader_parameter("noise_offset", view.noise_offset)
	queue_redraw()

# The worn ways as they are drawn, for this layer and for whoever walks on them (TownOverlayLayer).
var ways: TownFootWays = TownFootWays.new()

# Trodden ground alone, along the curves the worn ways are drawn on: feet wear it weekly, and what is built bends it.
func rebuild_ways() -> void:
	if view.map_size == Vector2i.ZERO:
		return
	update_ways()
	set_mask("path_mask", ways.bake(), ways.get_mask_size())
	shader_material.set_shader_parameter("path_cells", Vector2(ways.get_mask_size()))
	shader_material.set_shader_parameter("path_fine", float(TownFootWays.FINE))

func update_ways() -> void:
	if ways.is_current(view.city):
		return
	var levels: Dictionary = view.city.logistics.cell_levels.duplicate()
	extend_paths_to_roads(levels, view.map_size, view.map_size * 2 + Vector2i.ONE)
	ways.update(view.city, levels)

# The colours of the site's climate and season, for the town's own ground and its quarters'.
static func set_land(to: ShaderMaterial, map_view: TownMapView) -> void:
	var climate: Dictionary = map_view.climate
	to.set_shader_parameter("site_temperature", float(climate.get("temperature", 0.55)))
	to.set_shader_parameter("site_moisture", float(climate.get("moisture", 0.6)))
	var floor_color: Color = RegionMapStyle.forest_floor_color(float(climate.get("tree_temperature", 0.55)), str(climate.get("family", RegionalTerrain.CLIMATE_TEMPERATE)))
	# The country's own rock in its ledges (LocalMaterials).
	var rock: Color = BuildingLook.STONES.get(LocalMaterials.get_rock(map_view.city) if map_view.city != null else "", Color(0.595, 0.58, 0.545))
	to.set_shader_parameter("rock_color", Vector3(rock.r, rock.g, rock.b))
	to.set_shader_parameter("forest_floor", Vector3(floor_color.r, floor_color.g, floor_color.b))
	var season: int = map_view.get_land_season()
	to.set_shader_parameter("autumn", 1.0 if season == TownBuildingPainter.AUTUMN else 0.0)
	var is_winter: bool = season == TownBuildingPainter.WINTER
	to.set_shader_parameter("winter", 1.0 if is_winter else 0.0)
	to.set_shader_parameter("snow_cover", clampf(remap(float(climate.get("temperature", 0.55)), TownNaturePainter.EVERGREEN_FROM, 0.25, 0.25, 1.0), 0.0, 1.0) if is_winter else 0.0)

# Cells beside a road never wear (the road is the quick ground there), so a path that runs into
# a road would stop half a tile short of it, with grass between. For drawing only, a worn path is
# carried on through the road-side cells it meets (two half-tile steps), so its earth reaches the
# road and the road's soft edge blends over it.
func extend_paths_to_roads(levels: Dictionary, size: Vector2i, cells: Vector2i) -> void:
	var road_side: Dictionary = {}
	for y in range(size.y):
		for x in range(size.x):
			if (view.city.local_map[y][x] as Dictionary).get("has_road", false) == true:
				for dy in range(3):
					for dx in range(3):
						road_side[Vector2i(x * 2 + dx, y * 2 + dy)] = true
	if road_side.is_empty():
		return
	var frontier: Array[Vector2i] = []
	for cell: Vector2i in levels.keys():
		if not road_side.has(cell):
			frontier.append(cell)
	for _step in range(2):
		var next: Array[Vector2i] = []
		for cell: Vector2i in frontier:
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var beside: Vector2i = cell + Vector2i(dx, dy)
					if road_side.has(beside) and not levels.has(beside) and beside.x < cells.x and beside.y < cells.y:
						levels[beside] = levels[cell]
						next.append(beside)
		frontier = next

func set_mask(parameter: String, bytes: PackedByteArray, size: Vector2i) -> void:
	var image: Image = Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, bytes)
	shader_material.set_shader_parameter(parameter, ImageTexture.create_from_image(image))

func _draw() -> void:
	if view == null or view.map_size == Vector2i.ZERO:
		return
	draw_rect(Rect2(Vector2.ZERO, map_extent()), Color.WHITE)
