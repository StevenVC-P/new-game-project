class_name SpikeCityView
extends Node2D

# Map scale proving test 2: a city view of its own, drawn from SpikeSettlement. The ground is the
# game's own town shader over the whole city; buildings and trees are drawn once by the game's own
# painters into an atlas and placed by GPU instancing, one instance list per sector, so a sector off
# screen costs nothing. Walkers move in the vertex shader, with no work per walker on the CPU.

const SECTOR_TILES: int = 64
const CELL_PX: int = 288
const ATLAS_CELLS: int = 7
const FLOATS_PER_INSTANCE: int = 12
const TERRAIN_SHADER: Shader = preload("res://shaders/town_terrain.gdshader")
const SPRITE_SHADER: Shader = preload("res://tests/spike/spike_sprite.gdshader")
const WALKER_SHADER: Shader = preload("res://tests/spike/spike_walker.gdshader")
const TREE_VARIANTS: int = 6
# Tiles a baked picture spans; the footprint sits inside with a margin for roofs and shadows.
const TREE_SPAN: float = 2.5

class Baker:
	extends Node2D
	var cells: Array[Dictionary] = []
	var cell_px: float = 1.0

	func _draw() -> void:
		for cell: Dictionary in cells:
			var span: float = float(cell["span"]) * TownMapStyle.TILE
			var factor: float = cell_px / span
			draw_set_transform(Vector2(cell["at"]), 0.0, Vector2(factor, factor))
			(cell["paint"] as Callable).call(self, span)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

var state: SpikeSettlement = null
var map_root: Node2D = null
var ground: Node2D = null
var sprites_root: Node2D = null
var walkers: MultiMeshInstance2D = null
var ground_material: ShaderMaterial = null
var sprite_material: ShaderMaterial = null
var masks: Dictionary = {}
# Kind and variant -> [u, v, cell size in map units] of its atlas cell.
var atlas_lookup: Dictionary = {}
var quad: ArrayMesh = null
var view_size: Vector2 = Vector2(1920.0, 1080.0)
var timings: Dictionary = {}
var instances: int = 0
var developed: bool = true

class Ground:
	extends Node2D
	var extent: Vector2 = Vector2.ZERO

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, extent), Color.WHITE)

func _init() -> void:
	map_root = Node2D.new()
	add_child(map_root)
	ground = Ground.new()
	map_root.add_child(ground)
	sprites_root = Node2D.new()
	map_root.add_child(sprites_root)
	quad = make_quad()

static func make_quad() -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

# --- Opening a city ------------------------------------------------------------------------------

func open_settlement(settlement: SpikeSettlement, atlas: Texture2D, show_development: bool = true) -> void:
	state = settlement
	developed = show_development
	var started: int = Time.get_ticks_usec()
	build_ground()
	timings["ground_ms"] = (Time.get_ticks_usec() - started) / 1000.0
	started = Time.get_ticks_usec()
	build_sprites(atlas)
	timings["sprites_ms"] = (Time.get_ticks_usec() - started) / 1000.0

func tile_flags(i: int) -> int:
	return state.flags[i]

func build_ground() -> void:
	var size: Vector2i = state.size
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
	var cells: Vector2i = size * 2 + Vector2i.ONE
	var trodden: PackedByteArray = PackedByteArray()
	trodden.resize(cells.x * cells.y * 4)
	for i in range(count):
		var value: int = state.flags[i]
		var resource: int = state.resources[i]
		var water: bool = value & SpikeSettlement.WATER != 0
		var rough: bool = value & SpikeSettlement.ROUGH != 0
		is_water[i] = 1 if water else 0
		masks_a[i * 4] = 255 if rough and resource == 0 else 0
		masks_a[i * 4 + 1] = 255 if water else 0
		masks_a[i * 4 + 2] = 255 if value & SpikeSettlement.FERTILE != 0 else 0
		masks_a[i * 4 + 3] = 255 if value & SpikeSettlement.TREES != 0 else 0
		masks_b[i * 4] = 255 if resource == 1 else 0
		masks_b[i * 4 + 1] = 255 if resource == 2 else 0
		masks_b[i * 4 + 2] = 255 if developed_road(i, value) else 0
		masks_b[i * 4 + 3] = 255 if value & SpikeSettlement.SEA != 0 else 0
		masks_c[i * 4] = 255 if value & SpikeSettlement.LAKE != 0 else 0
		height[i] = 0.0 if water else (0.85 if rough else (0.55 if value & SpikeSettlement.HILL != 0 else 0.3))
		if developed and state.occupied[i] == SpikeSettlement.STREET:
			var cell: int = (2 * (i / size.x) + 1) * cells.x + 2 * (i % size.x) + 1
			trodden[cell * 4] = 255
			trodden[cell * 4 + 3] = 255
	var depth: PackedFloat32Array = RegionTerrainLayer.distance_to_land(is_water, size)
	height = RegionTerrainLayer.blur3(height, size)
	for i in range(count):
		masks_c[i * 4 + 1] = int(clampf(depth[i] / TownGroundLayer.DEPTH_TILES, 0.0, 1.0) * 255.0)
		masks_c[i * 4 + 2] = int(clampf(height[i], 0.0, 1.0) * 255.0)
		masks_c[i * 4 + 3] = 255
	ground_material = ShaderMaterial.new()
	ground_material.shader = TERRAIN_SHADER
	ground.material = ground_material
	ground_material.set_shader_parameter("masks_a", make_texture("masks_a", masks_a, size))
	ground_material.set_shader_parameter("masks_b", make_texture("masks_b", masks_b, size))
	ground_material.set_shader_parameter("masks_c", make_texture("masks_c", masks_c, size))
	ground_material.set_shader_parameter("path_mask", make_texture("path_mask", trodden, cells))
	ground_material.set_shader_parameter("map_tiles", Vector2(size))
	ground_material.set_shader_parameter("path_cells", Vector2(cells))
	ground_material.set_shader_parameter("tile_units", TownMapStyle.TILE)
	ground_material.set_shader_parameter("site_temperature", float(state.climate.get("temperature", 0.55)))
	ground_material.set_shader_parameter("site_moisture", float(state.climate.get("moisture", 0.6)))
	var floor_color: Color = RegionMapStyle.forest_floor_color(float(state.climate.get("tree_temperature", 0.55)), str(state.climate.get("family", RegionalTerrain.CLIMATE_TEMPERATE)))
	ground_material.set_shader_parameter("forest_floor", Vector3(floor_color.r, floor_color.g, floor_color.b))
	(ground as Ground).extent = Vector2(size) * TownMapStyle.TILE
	ground.queue_redraw()

func developed_road(_i: int, value: int) -> bool:
	return value & SpikeSettlement.ROAD != 0

func make_texture(key: String, bytes: PackedByteArray, size: Vector2i) -> ImageTexture:
	var image: Image = Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, bytes)
	var texture: ImageTexture = ImageTexture.create_from_image(image)
	masks[key] = image
	return texture

# Rewrites one ground texture, as a change to the land would; timed by the driver.
func update_one_mask() -> void:
	var image: Image = masks["masks_b"]
	(ground_material.get_shader_parameter("masks_b") as ImageTexture).update(image)

# --- Instances -----------------------------------------------------------------------------------

func build_sprites(atlas: Texture2D) -> void:
	for child: Node in sprites_root.get_children():
		child.queue_free()
	sprite_material = ShaderMaterial.new()
	sprite_material.shader = SPRITE_SHADER
	var sectors: Vector2i = state.size / SECTOR_TILES + Vector2i.ONE
	var lists: Array = []
	lists.resize(sectors.x * sectors.y)
	for i in range(lists.size()):
		lists[i] = []
	var unit: float = TownMapStyle.TILE
	if developed:
		for b in range(state.building_count()):
			var at: int = b * 6
			var x: int = state.buildings[at]
			var y: int = state.buildings[at + 1]
			var w: int = state.buildings[at + 2]
			var h: int = state.buildings[at + 3]
			var key: String = "%s:%d" % [state.kinds[state.buildings[at + 4]], state.buildings[at + 5]]
			var cell: Array = atlas_lookup[key]
			var middle: Vector2 = (Vector2(x, y) + Vector2(w, h) * 0.5) * unit
			lists[(y / SECTOR_TILES) * sectors.x + x / SECTOR_TILES].append([middle.y + h * unit * 0.5, middle.x, middle.y, cell])
	var style: Dictionary = RegionMapStyle.tree_style_for(float(state.climate.get("tree_temperature", 0.55)), str(state.climate.get("family", RegionalTerrain.CLIMATE_TEMPERATE)))
	var tree_cells: Array = []
	for k in range(TREE_VARIANTS):
		tree_cells.append(atlas_lookup["tree:%d" % k])
	for y in range(state.size.y):
		for x in range(state.size.x):
			var value: int = state.flags[y * state.size.x + x]
			if value & SpikeSettlement.TREES == 0 or (developed and state.occupied[y * state.size.x + x] != SpikeSettlement.FREE):
				continue
			var gx: int = state.origin.x + x
			var gy: int = state.origin.y + y
			var count: int = 1 + (1 if LandscapePainter.hash01(gx, gy, 1) > 0.4 else 0)
			for k in range(count):
				var px: float = (x + 0.2 + LandscapePainter.hash01(gx, gy, 10 + k) * 0.6) * unit
				var py: float = (y + 0.2 + LandscapePainter.hash01(gx, gy, 20 + k) * 0.6) * unit
				var variant: int = int(LandscapePainter.hash01(gx, gy, 30 + k) * 0.9999 * TREE_VARIANTS)
				lists[(y / SECTOR_TILES) * sectors.x + x / SECTOR_TILES].append([py, px, py, tree_cells[variant]])
	instances = 0
	var uv_size: float = 1.0 / ATLAS_CELLS
	sprite_material.set_shader_parameter("uv_size", uv_size)
	for i in range(lists.size()):
		var list: Array = lists[i]
		if list.is_empty():
			continue
		list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var buffer: PackedFloat32Array = PackedFloat32Array()
		buffer.resize(list.size() * FLOATS_PER_INSTANCE)
		var n: int = 0
		for item: Array in list:
			var cell: Array = item[3]
			var scale_units: float = cell[2]
			buffer[n] = scale_units
			buffer[n + 3] = item[1]
			buffer[n + 5] = scale_units
			buffer[n + 7] = item[2]
			buffer[n + 8] = cell[0]
			buffer[n + 9] = cell[1]
			n += FLOATS_PER_INSTANCE
		var multimesh: MultiMesh = MultiMesh.new()
		multimesh.mesh = quad
		multimesh.transform_format = MultiMesh.TRANSFORM_2D
		multimesh.use_custom_data = true
		multimesh.instance_count = list.size()
		multimesh.buffer = buffer
		var node: MultiMeshInstance2D = MultiMeshInstance2D.new()
		node.multimesh = multimesh
		node.texture = atlas
		node.material = sprite_material
		node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sprites_root.add_child(node)
		instances += list.size()

# People on the streets: count dots walking back and forth along street tiles.
func build_walkers(count: int) -> void:
	if walkers != null:
		walkers.queue_free()
		walkers = null
	if count <= 0:
		return
	var streets: PackedInt32Array = PackedInt32Array()
	for i in range(state.occupied.size()):
		if state.occupied[i] == SpikeSettlement.STREET:
			streets.append(i)
	if streets.is_empty():
		return
	var buffer: PackedFloat32Array = PackedFloat32Array()
	buffer.resize(count * FLOATS_PER_INSTANCE)
	var unit: float = TownMapStyle.TILE
	for w in range(count):
		var street: int = streets[(w * 7919) % streets.size()]
		var x: float = (street % state.size.x + 0.5) * unit
		var y: float = (street / state.size.x + 0.5) * unit
		var n: int = w * FLOATS_PER_INSTANCE
		var angle: float = (w % 4) * PI * 0.5
		buffer[n] = 3.0
		buffer[n + 3] = x
		buffer[n + 5] = 3.0
		buffer[n + 7] = y
		buffer[n + 8] = cos(angle) * unit * 8.0
		buffer[n + 9] = sin(angle) * unit * 8.0
		buffer[n + 10] = float(w % 97) / 97.0
		buffer[n + 11] = 8.0 + float(w % 13)
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.mesh = quad
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.use_custom_data = true
	multimesh.instance_count = count
	multimesh.buffer = buffer
	walkers = MultiMeshInstance2D.new()
	walkers.multimesh = multimesh
	var walker_material: ShaderMaterial = ShaderMaterial.new()
	walker_material.shader = WALKER_SHADER
	walkers.material = walker_material
	map_root.add_child(walkers)

# --- Camera --------------------------------------------------------------------------------------

func focus_on_tile(tile: Vector2, zoom: float) -> void:
	map_root.scale = Vector2(zoom, zoom)
	map_root.position = (view_size * 0.5 - tile * TownMapStyle.TILE * zoom).round()
	ground_material.set_shader_parameter("zoom", zoom)

# --- The atlas -------------------------------------------------------------------------------------

# Draws every kind of building and tree once, with the game's own painters, into one texture.
# Pictures are premultiplied, which is what transparent drawing leaves behind. Returns the viewport
# holding them, for the caller to read after two frames.
static func start_atlas(owner_node: Node, kinds: PackedStringArray, climate: Dictionary, lookup: Dictionary) -> SubViewport:
	var side: int = CELL_PX * ATLAS_CELLS
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(side, side)
	viewport.transparent_bg = true
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	var baker: Baker = Baker.new()
	baker.cell_px = CELL_PX
	var placement: BuildingPlacement = BuildingPlacement.new()
	var add_cell: Callable = func(key: String, span: float, paint: Callable) -> void:
		var slot: int = baker.cells.size()
		var at: Vector2i = Vector2i(slot % ATLAS_CELLS, slot / ATLAS_CELLS)
		baker.cells.append({"at": Vector2(at * CELL_PX), "span": span, "paint": paint})
		lookup[key] = [float(at.x) / ATLAS_CELLS, float(at.y) / ATLAS_CELLS, span * TownMapStyle.TILE]
	for kind: String in kinds:
		var profile: Dictionary = BuildingVisuals.get_profile(kind)
		var tiles: Vector2i = Vector2i.ONE if kind == "house" else (Vector2i(3, 3) if kind == "farm" else Vector2i(2, 2))
		var variants: int = 12 if kind == "house" else 3
		for variant in range(variants):
			var span: float = float(maxi(tiles.x, tiles.y)) + 0.6
			var paint: Callable = func(c: CanvasItem, units: float) -> void:
				var foot: Vector2 = Vector2(tiles) * TownMapStyle.TILE
				var rect: Rect2 = Rect2((Vector2(units, units) - foot) * 0.5, foot)
				var kept: Dictionary = profile.duplicate()
				if kind == "house":
					kept["roof"] = [RegionMapStyle.COLOR_ROOF_THATCH, RegionMapStyle.COLOR_ROOF_TIMBER, RegionMapStyle.COLOR_ROOF_TILE, RegionMapStyle.COLOR_ROOF_SLATE][variant % 4]
				TownBuildingPainter.draw(c, rect, kept, {"variant": (variant + 0.5) / variants, "lod": 2, "weathered": 0.0, "idle": false})
			add_cell.call("%s:%d" % [kind, variant], span, paint)
	var style: Dictionary = RegionMapStyle.tree_style_for(float(climate.get("tree_temperature", 0.55)), str(climate.get("family", RegionalTerrain.CLIMATE_TEMPERATE)))
	var radius: Vector2 = style["radius"] * TownMapStyle.TREE_SCALE
	for k in range(TREE_VARIANTS):
		var paint_tree: Callable = func(c: CanvasItem, units: float) -> void:
			var batch: RegionMapLayer.TriangleBatch = RegionMapLayer.TriangleBatch.new()
			var at: Vector2 = Vector2(units, units) * 0.5 + Vector2(0.0, units * 0.15)
			var size: float = lerpf(radius.x, radius.y, float(k) / TREE_VARIANTS)
			if style["kind"] == "scrub":
				LandscapePainter.add_scrub(batch, style, at, size, float(k) / TREE_VARIANTS)
			elif k % 3 == 2 or float(style["conifer_share"]) > 0.5:
				LandscapePainter.add_conifer(batch, style, at, size, float(k) / TREE_VARIANTS)
			else:
				LandscapePainter.add_broadleaf(batch, style, at, size, float(k) / TREE_VARIANTS)
			batch.flush(c)
		add_cell.call("tree:%d" % k, TREE_SPAN, paint_tree)
	viewport.add_child(baker)
	owner_node.add_child(viewport)
	return viewport

static func finish_atlas(viewport: SubViewport) -> Texture2D:
	var image: Image = viewport.get_texture().get_image()
	image.generate_mipmaps()
	var texture: ImageTexture = ImageTexture.create_from_image(image)
	viewport.queue_free()
	return texture
