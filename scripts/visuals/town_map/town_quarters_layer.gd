class_name TownQuartersLayer
extends TownMapLayer

# The town's quarters on the land around the core map (docs/CITY_QUARTERS.md, On the map).
# QuarterPlan works out where everything stands, on a worker thread; this layer reads the counts,
# asks for the land a slice at a time so no frame waits for it, and draws the result: one shader
# quad for the ground, and every home, field and tree as an instance of a picture painted once.
#
# This node draws the ground, under the core map. Its pictures, people and names are drawn by
# `above`, a node the view puts over the core's buildings, so a nearer tree covers a farther one.

const SPRITE_SHADER: Shader = preload("res://shaders/atlas_sprite.gdshader")
const WALKER_SHADER: Shader = preload("res://shaders/quarter_walker.gdshader")
const CELL_PX: int = 288
const ATLAS_SIDE: int = 8
# Land made in slices of the core map's height; 16 tiles across is 4 regional tiles.
const SLICE: int = 16
const SLICES: int = QuarterPlan.CHUNK.x / SLICE
# How long one frame may spend making land.
const FRAME_MSEC: int = 5
const NAME_SIZE: int = 15
const WALKER_UNITS: Vector2 = Vector2(5.4, 7.2)
const COLOR_SOOT: Color = Color(0.13, 0.10, 0.08)
const COLOR_ASH: Color = Color(0.34, 0.31, 0.28)
const COLOR_SMOKE: Color = Color(0.42, 0.40, 0.38)
const COLOR_FEVER: Color = Color(0.62, 0.12, 0.10)

# (city, regional tiles from the town's own site, size in town tiles) -> rows of tiles. The game
# gives the planet's land (main.gd); without it the ground is plain grass.
var land_source: Callable = Callable()
var above: Node2D = null
var names: TownFeatureLayer.Canvas = null
var great_works: TownFeatureLayer.Canvas = null
# What was last drawn that the plan doesn't carry: how far up each great work is, and which quarters are ill.
var shown_state: int = 0
static var _soft: GradientTexture2D = null
var sprites: MultiMeshInstance2D = null
var people: MultiMeshInstance2D = null
var walker_material: ShaderMaterial = null
var ground_material: ShaderMaterial = null
var shown_plan: QuarterPlan = null

var atlas: Texture2D = null
# The season now, the one the pictures show, and the one being painted.
var season: int = TownBuildingPainter.SUMMER
var atlas_season: int = -1
var land_season: int = -1
var baking_season: int = -1
var atlas_viewport: SubViewport = null
var atlas_age: int = 0
var atlas_style: int = 0

var land: Dictionary = {}
var land_town: Vector2i = Vector2i(-1, -1)
var missing: Array[Vector2i] = []
var next_slice: int = 0
var wanted: Array[Dictionary] = []
var wanted_signature: int = 0
var shown_signature: int = 0
var checked_day: int = -1
var plan: QuarterPlan = null
var plan_signature: int = 0
var task: int = -1

func setup(map_view: TownMapView) -> void:
	super.setup(map_view)
	ground_material = ShaderMaterial.new()
	ground_material.shader = TownGroundLayer.TERRAIN_SHADER
	ground_material.set_shader_parameter("tile_units", TownMapStyle.TILE)
	material = ground_material
	above = Node2D.new()
	above.name = "QuarterSprites"
	sprites = MultiMeshInstance2D.new()
	sprites.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var sprite_material: ShaderMaterial = ShaderMaterial.new()
	sprite_material.shader = SPRITE_SHADER
	sprite_material.set_shader_parameter("uv_size", 1.0 / ATLAS_SIDE)
	sprites.material = sprite_material
	above.add_child(sprites)
	people = MultiMeshInstance2D.new()
	walker_material = ShaderMaterial.new()
	walker_material.shader = WALKER_SHADER
	walker_material.set_shader_parameter("body", WALKER_UNITS)
	people.material = walker_material
	above.add_child(people)
	great_works = TownFeatureLayer.Canvas.new()
	great_works.name = "GreatWorks"
	great_works.painter = paint_works
	above.add_child(great_works)
	names = TownFeatureLayer.Canvas.new()
	names.name = "QuarterNames"
	names.painter = paint_names
	above.add_child(names)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and task >= 0:
		WorkerThreadPool.wait_for_task_completion(task)
		task = -1

func set_view_zoom(new_zoom: float) -> void:
	super.set_view_zoom(new_zoom)
	ground_material.set_shader_parameter("zoom", new_zoom)
	names.queue_redraw()

# A different town, or its land changed: start again from its counts.
func rebuild() -> void:
	checked_day = -1
	wanted = []
	wanted_signature = 0
	missing = []
	if view.city == null or land_town != view.hash_origin:
		land = {}
		land_town = view.hash_origin
	show_plan(null)
	shown_signature = 0

# --- Keeping up with the town ----------------------------------------------------------------------------

# Called every frame the town is on screen. At most one part of the work is done in each.
func advance() -> void:
	if view.city == null or view.map_size != QuarterPlan.CHUNK:
		return
	walker_material.set_shader_parameter("clime", TownFolkDress.get_clime(view.climate))
	if people.multimesh != null:
		walker_material.set_shader_parameter("clock", view.walker_time / maxf(view.walker_cycle_seconds, 0.1))
	var day: int = view.city.construction.day
	if day != checked_day:
		checked_day = day
		season = view.city.get_season_index()
		if land_season != view.get_land_season():
			land_season = view.get_land_season()
			TownGroundLayer.set_land(ground_material, view)
		read_town()
	if task >= 0:
		if WorkerThreadPool.is_task_completed(task):
			WorkerThreadPool.wait_for_task_completion(task)
			task = -1
			if plan_signature == wanted_signature:
				show_plan(plan)
				shown_signature = plan_signature
			plan = null
		return
	# The fields and thatch turn with the season, under a plan that stays as it is.
	if (wanted_signature == shown_signature and (shown_plan == null or season == atlas_season)) or not bake_atlas():
		return
	sprites.texture = atlas
	if wanted_signature == shown_signature:
		return
	var until: int = Time.get_ticks_msec() + FRAME_MSEC
	while not missing.is_empty():
		make_slice()
		if Time.get_ticks_msec() >= until:
			return
	start_plan()

func read_town() -> void:
	if not TownQuarters.is_open(view.city):
		if shown_plan != null:
			show_plan(null)
		return
	var state: int = hash([GreatWorks.get_list(view.city).map(get_built), QuarterTroubles.get_ill(view.city).map(func(quarter: Dictionary) -> Array: return [quarter["id"], QuarterTroubles.is_shut(view.city, quarter)]), TownQuarters.get_list(view.city).map(func(quarter: Dictionary) -> Array: return [ceili(QuarterTroubles.get_scar(view.city, quarter) * 6.0), QuarterTroubles.is_smoking(view.city, quarter)])])
	if state != shown_state:
		shown_state = state
		great_works.queue_redraw()
		names.queue_redraw()
	var found: Array[Dictionary] = QuarterPlan.read(view.city)
	var signature: int = hash(found)
	if signature == wanted_signature:
		return
	wanted = found
	wanted_signature = signature
	missing = []
	next_slice = 0
	var chunks: Rect2i = QuarterPlan.get_chunks(found)
	for y: int in range(chunks.position.y, chunks.end.y):
		for x: int in range(chunks.position.x, chunks.end.x):
			if not land.has(Vector2i(x, y)):
				missing.append(Vector2i(x, y))

func make_slice() -> void:
	var chunk: Vector2i = missing[0]
	if chunk == Vector2i.ZERO:
		var core: Dictionary = {}
		QuarterPlan.pack(core, view.city.local_map, 0)
		land[chunk] = core
		missing.remove_at(0)
		return
	var part: Dictionary = {} if next_slice == 0 else land["part"]
	var tiles: Array = []
	if land_source.is_valid():
		var regional: int = LocalCityMapGenerator.TOWN_TILES_PER_REGIONAL_TILE
		var offset: Vector2i = Vector2i(chunk.x * QuarterPlan.CHUNK.x + next_slice * SLICE - (QuarterPlan.CHUNK.x - SLICE) / 2, chunk.y * QuarterPlan.CHUNK.y) / regional
		tiles = land_source.call(view.city, offset, Vector2i(SLICE, QuarterPlan.CHUNK.y))
	QuarterPlan.pack(part, tiles, next_slice * SLICE)
	land["part"] = part
	next_slice += 1
	if next_slice >= SLICES:
		next_slice = 0
		land.erase("part")
		land[chunk] = part
		missing.remove_at(0)

func make_plan() -> QuarterPlan:
	var next: QuarterPlan = QuarterPlan.new()
	next.town_seed = view.city.founding_seed
	next.hash_origin = view.hash_origin
	next.quarters = wanted.duplicate(true)
	next.chunks = QuarterPlan.get_chunks(wanted)
	next.land = land.duplicate()
	next.clime = TownFolkDress.get_clime(view.climate)
	return next

func start_plan() -> void:
	plan = make_plan()
	plan_signature = wanted_signature
	task = WorkerThreadPool.add_task(plan.build, false, "Laying out the town's quarters")

# Everything at once, for tests and pictures; the game never waits like this.
func finish_now() -> void:
	checked_day = view.city.construction.day
	read_town()
	while not missing.is_empty():
		make_slice()
	var next: QuarterPlan = make_plan()
	next.build()
	show_plan(next)
	shown_signature = wanted_signature

# --- Showing it ----------------------------------------------------------------------------------------------

func show_plan(next: QuarterPlan) -> void:
	shown_plan = next
	visible = next != null
	above.visible = next != null
	view.ground_layer.set_entries(next.entries if next != null else PackedVector2Array())
	if next == null:
		sprites.multimesh = null
		people.multimesh = null
		view.set_board(Rect2(Vector2.ZERO, map_extent()))
		return
	var unit: float = TownMapStyle.TILE
	for mask: String in next.masks:
		var mask_size: Vector2i = next.size * 2 + Vector2i.ONE if mask == "path_mask" else next.size
		ground_material.set_shader_parameter(mask, ImageTexture.create_from_image(Image.create_from_data(mask_size.x, mask_size.y, false, Image.FORMAT_RGBA8, next.masks[mask])))
	next.masks = {}
	ground_material.set_shader_parameter("track_mask", TownGroundLayer.make_track_mask(next.tracks, next.size))
	ground_material.set_shader_parameter("map_tiles", Vector2(next.size))
	ground_material.set_shader_parameter("path_cells", Vector2(next.size * 2 + Vector2i.ONE))
	TownGroundLayer.set_land(ground_material, view)
	# The same noise as the core's ground, carried on past its edge.
	ground_material.set_shader_parameter("noise_offset", view.noise_offset + Vector2(next.origin))
	position = Vector2(next.origin) * unit
	sprites.texture = atlas
	sprites.multimesh = make_multimesh(next.make_buffer(ATLAS_SIDE, unit), next.sprite_count)
	var count: int = next.walkers.size() / 6
	var buffer: PackedFloat32Array = PackedFloat32Array()
	buffer.resize(count * 12)
	for walker: int in count:
		buffer[walker * 12] = WALKER_UNITS.x
		buffer[walker * 12 + 3] = next.walkers[walker * 6] * unit
		buffer[walker * 12 + 5] = WALKER_UNITS.y
		buffer[walker * 12 + 7] = next.walkers[walker * 6 + 1] * unit
		buffer[walker * 12 + 8] = next.walkers[walker * 6 + 2] * unit
		buffer[walker * 12 + 9] = next.walkers[walker * 6 + 3] * unit
		buffer[walker * 12 + 10] = next.walkers[walker * 6 + 4]
		buffer[walker * 12 + 11] = next.walkers[walker * 6 + 5]
	people.multimesh = make_multimesh(buffer, count)
	queue_redraw()
	great_works.queue_redraw()
	names.queue_redraw()
	view.set_board(Rect2(position, Vector2(next.size) * unit))

static func make_multimesh(buffer: PackedFloat32Array, count: int) -> MultiMesh:
	if count == 0:
		return null
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var quad: ArrayMesh = ArrayMesh.new()
	quad.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.mesh = quad
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.use_custom_data = true
	multimesh.instance_count = count
	multimesh.buffer = buffer
	return multimesh

func _draw() -> void:
	if shown_plan != null:
		draw_rect(Rect2(Vector2.ZERO, Vector2(shown_plan.size) * TownMapStyle.TILE), Color.WHITE)

# Redrawn as each twentieth of a work goes up.
static func get_built(work: Dictionary) -> float:
	return snappedf(GreatWorks.get_progress(work), 0.05)

func paint_works(canvas: CanvasItem) -> void:
	if shown_plan == null:
		return
	paint_fires(canvas)
	for crossing: Dictionary in shown_plan.crossings:
		GreatWorkPainter.timber_bridge(canvas, crossing["at"] * TownMapStyle.TILE, crossing["to"] * TownMapStyle.TILE)
	for work: Dictionary in GreatWorks.get_list(view.city):
		if work["id"] == "walls":
			GreatWorkPainter.walls(canvas, shown_plan, get_built(work))
	for site: Dictionary in shown_plan.works:
		for work: Dictionary in GreatWorks.get_list(view.city):
			if work["id"] == site["id"] and int(work["quarter"]) == int(shown_plan.quarters[site["quarter"]]["id"]):
				GreatWorkPainter.paint(canvas, site, get_built(work))

# Where a quarter last burned: black ground with the posts still standing, greening over the seasons, and smoke at first.
# As large as the part of the quarter that went.
func paint_fires(canvas: CanvasItem) -> void:
	var unit: float = TownMapStyle.TILE
	for index: int in shown_plan.centers.size():
		var quarter: Dictionary = TownQuarters.get_quarter(view.city, int(shown_plan.quarters[index]["id"]))
		var scar: float = QuarterTroubles.get_scar(view.city, quarter)
		if scar <= 0.0:
			continue
		var burnt: Dictionary = quarter["burnt"]
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = hash([int(quarter["id"]), int(burnt["day"])])
		var reach: float = maxf(2.0, float(shown_plan.edges[index]) * sqrt(float(burnt["share"])))
		var middle: Vector2 = shown_plan.centers[index] + Vector2.from_angle(rng.randf() * TAU) * maxf(0.0, float(shown_plan.edges[index]) * 0.55 - reach * 0.5)
		for _patch: int in 26:
			var at: Vector2 = middle + Vector2.from_angle(rng.randf() * TAU) * reach * sqrt(rng.randf()) * 0.75
			blot(canvas, at * unit, reach * unit * rng.randf_range(0.35, 0.65), Color(COLOR_SOOT, 0.2 * scar))
		for _home: int in clampi(int(burnt["homes"]) / 2, 3, 60):
			var plot: Vector2 = (middle + Vector2.from_angle(rng.randf() * TAU) * reach * sqrt(rng.randf()) * 0.85) * unit
			canvas.draw_set_transform(plot, rng.randf_range(-0.2, 0.2))
			canvas.draw_rect(Rect2(Vector2(-0.34, -0.2) * unit, Vector2(0.68, 0.4) * unit), Color(COLOR_SOOT, 0.35 + 0.5 * scar))
			canvas.draw_rect(Rect2(Vector2(-0.26, -0.13) * unit, Vector2(0.52, 0.26) * unit), Color(COLOR_ASH, 0.5 * scar))
			canvas.draw_line(Vector2(-0.2, 0.14) * unit, Vector2(0.24, -0.1) * unit, Color(COLOR_SOOT, 0.9), unit * 0.06)
			canvas.draw_set_transform(Vector2.ZERO)
		if QuarterTroubles.is_smoking(view.city, quarter):
			for _plume: int in 4:
				var from: Vector2 = middle + Vector2.from_angle(rng.randf() * TAU) * reach * 0.6 * rng.randf()
				for puff: int in 16:
					var up: float = float(puff) / 15.0
					blot(canvas, (from + Vector2(up * up * reach * 0.9 + sin(up * 7.0 + from.x) * 0.3, -up * reach * 1.5)) * unit, unit * lerpf(0.6, reach * 0.55, up), Color(COLOR_SMOKE, 0.42 * (1.0 - up * 0.85)))

# A soft-edged round of colour.
static func blot(canvas: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	if _soft == null:
		_soft = GradientTexture2D.new()
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.gradient = Gradient.new()
		_soft.gradient.set_color(0, Color.WHITE)
		_soft.gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	canvas.draw_texture_rect(_soft, Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, color)

# Each quarter's name at one size on screen, until the player is close enough to be inside it.
func paint_names(canvas: CanvasItem) -> void:
	if shown_plan == null or zoom >= TownMapStyle.NEAR_ZOOM:
		return
	var font: Font = RegionMapStyle.serif_font()
	var scale_down: float = 1.0 / maxf(zoom, 0.01)
	for index: int in shown_plan.centers.size():
		var text: String = shown_plan.quarters[index]["name"]
		var top: Vector2 = shown_plan.centers[index] - Vector2(0.0, minf(shown_plan.edges[index] * 0.4, 8.0))
		canvas.draw_set_transform(top * TownMapStyle.TILE, 0.0, Vector2(scale_down, scale_down))
		var baseline: Vector2 = Vector2(-font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE).x * 0.5, 0.0)
		canvas.draw_string_outline(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, 4, RegionMapStyle.COLOR_LABEL_HALO)
		canvas.draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, RegionMapStyle.COLOR_LABEL)
		var quarter: Dictionary = TownQuarters.get_quarter(view.city, int(shown_plan.quarters[index]["id"]))
		if QuarterTroubles.has_fever(quarter) or QuarterTroubles.is_smoking(view.city, quarter):
			var trouble: String = "%d homes burnt" % int(quarter["burnt"]["homes"]) if QuarterTroubles.is_smoking(view.city, quarter) else ("fever, gates shut" if QuarterTroubles.is_shut(view.city, quarter) else "fever")
			var below: Vector2 = Vector2(-font.get_string_size(trouble, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE - 2).x * 0.5, NAME_SIZE)
			canvas.draw_string_outline(font, below, trouble, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE - 2, 4, RegionMapStyle.COLOR_LABEL_HALO)
			canvas.draw_string(font, below, trouble, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE - 2, COLOR_FEVER)
	canvas.draw_set_transform(Vector2.ZERO)

# The id of the quarter whose ground is at a map position, or 0.
func quarter_at(map_position: Vector2) -> int:
	if shown_plan == null or Rect2(Vector2.ZERO, map_extent()).has_point(map_position):
		return 0
	var tile: Vector2 = map_position / TownMapStyle.TILE
	for index: int in shown_plan.centers.size():
		if tile.distance_to(shown_plan.centers[index]) <= shown_plan.edges[index] + 2.0:
			return int(shown_plan.quarters[index]["id"])
	return 0

# --- The pictures ---------------------------------------------------------------------------------------------

# One picture of the atlas. It is clipped to its own square: smoke and sails reach past the plot, and would show in the next.
class Cell:
	extends Control
	var span: float = 1.0
	var paint: Callable

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * CELL_PX / span)
		paint.call(self, span)

static func make_cell(index: int, given: Dictionary) -> Cell:
	var cell: Cell = Cell.new()
	cell.span = float(given["span"]) * TownMapStyle.TILE
	cell.paint = given["paint"]
	cell.position = Vector2(index % ATLAS_SIDE, index / ATLAS_SIDE) * CELL_PX
	cell.size = Vector2.ONE * CELL_PX
	cell.clip_contents = true
	return cell

func get_tree_style() -> Dictionary:
	return RegionMapStyle.tree_style_for(float(view.climate.get("tree_temperature", 0.55)), str(view.climate.get("family", RegionalTerrain.CLIMATE_TEMPERATE)))

# Every building and tree painted once with the game's own painters, in this climate's colours.
# Takes two frames, and is kept until a town in another climate is opened. True when it is ready.
func bake_atlas() -> bool:
	var style: int = get_style(season)
	if atlas != null and style == atlas_style:
		return true
	if DisplayServer.get_name() == "headless":
		atlas_season = season
		return true
	if atlas_viewport == null:
		atlas_viewport = SubViewport.new()
		atlas_viewport.msaa_2d = Viewport.MSAA_4X
		atlas_viewport.size = Vector2i(CELL_PX, CELL_PX) * ATLAS_SIDE
		atlas_viewport.transparent_bg = true
		atlas_viewport.disable_3d = true
		atlas_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		baking_season = season
		var cells: Array[Dictionary] = list_cells()
		for index: int in cells.size():
			atlas_viewport.add_child(make_cell(index, cells[index]))
		view.add_child(atlas_viewport)
		atlas_age = 0
		return false
	atlas_age += 1
	if atlas_age < 3:
		return false
	# Painting on a clear ground leaves colours already multiplied by their cover, as the shader expects.
	var image: Image = atlas_viewport.get_texture().get_image()
	image.generate_mipmaps()
	atlas = ImageTexture.create_from_image(image)
	atlas_viewport.queue_free()
	atlas_viewport = null
	atlas_season = baking_season
	atlas_style = get_style(baking_season)
	return true

# What the pictures are painted from: the climate's trees and dress, the town's stone, and the season.
func get_style(of_season: int) -> int:
	return hash([get_tree_style(), of_season, TownStructureLayer.get_stuff(view.city, view.climate)])

func list_cells() -> Array[Dictionary]:
	var cells: Array[Dictionary] = []
	var paint_building: Callable = func(kind: String, foot_tiles: float, state: Dictionary, roof: Variant) -> Callable:
		return func(canvas: CanvasItem, span: float) -> void:
			var foot: Vector2 = Vector2.ONE * foot_tiles * TownMapStyle.TILE
			var profile: Dictionary = BuildingVisuals.get_profile(kind).duplicate()
			if roof != null:
				profile["roof"] = roof
			state["season"] = baking_season
			TownBuildingPainter.draw(canvas, Rect2((Vector2.ONE * span - foot) * 0.5, foot), profile, state)
	# From the poorest street to the best: what is cheapest here, then wood, brick and the town's own stone.
	var stuff: Dictionary = TownStructureLayer.get_stuff(view.city, view.climate)
	var cheapest: String = EconomyBalance.MATERIAL_EARTH if get_tree_style()["kind"] == "scrub" else EconomyBalance.MATERIAL_TIMBER
	for standing: int in QuarterPlan.HOUSE_ROOFS:
		for variant: int in QuarterPlan.HOUSE_VARIANTS:
			var state: Dictionary = make_state(variant, QuarterPlan.HOUSE_VARIANTS).merged(stuff)
			state["material"] = [cheapest, EconomyBalance.MATERIAL_TIMBER, EconomyBalance.MATERIAL_BRICK, EconomyBalance.MATERIAL_STONE][standing]
			state["rung"] = [variant % 2, 1, 2, 2][standing]
			cells.append({"span": QuarterPlan.SPAN_HOUSE, "paint": paint_building.call("house", 1.0, state, null)})
	for variant: int in QuarterPlan.FARM_VARIANTS:
		cells.append({"span": QuarterPlan.SPAN_FARM, "paint": paint_building.call("farm", 3.0, make_state(variant, QuarterPlan.FARM_VARIANTS), null)})
	for shop: String in QuarterPlan.SHOPS:
		cells.append({"span": QuarterPlan.SPAN_SHOP, "paint": paint_building.call(shop, 2.0, make_state(1, 3).merged(stuff), null)})
	var style: Dictionary = get_tree_style()
	var woods: Array = LocalMaterials.WOODS_OF[int(stuff["clime"])]
	var radius: Vector2 = style["radius"] * TownMapStyle.TREE_SCALE
	for variant: int in QuarterPlan.TREE_VARIANTS:
		cells.append({"span": QuarterPlan.SPAN_TREE, "paint": func(canvas: CanvasItem, span: float) -> void:
			var batch: RegionMapLayer.TriangleBatch = RegionMapLayer.TriangleBatch.new()
			var part: float = float(variant % 3) / 2.0
			var size: float = lerpf(radius.x, radius.y, 0.4 + part * 0.3)
			# The foot, low in the cell: the tree stands up from it.
			var at: Vector2 = Vector2(0.45, 0.8) * span
			var leaves: int = TownNaturePainter.season_of(baking_season, view.climate)
			# Three of the hardwood, three of the softwood; in dry country one of each is thorn.
			var wood: String = woods[variant / 3]
			if style["kind"] == "scrub" and variant % 3 == 2:
				TownNaturePainter.add_scrub(batch, style, at, size, part, leaves)
			else:
				TownNaturePainter.add_tree(batch, wood, TownNaturePainter.style_of(wood, style), at, size, part, leaves)
			batch.flush(canvas)})
	for variant: int in QuarterPlan.BOULDER_VARIANTS:
		cells.append({"span": QuarterPlan.SPAN_BOULDER, "paint": func(canvas: CanvasItem, span: float) -> void:
			var batch: RegionMapLayer.TriangleBatch = RegionMapLayer.TriangleBatch.new()
			TownNaturePainter.add_boulder(batch, Vector2(0.5, 0.62) * span, 2.6, 0.25 + variant * 0.5, false, BuildingLook.STONES.get(LocalMaterials.get_rock(view.city), TownNaturePainter.STONE))
			batch.flush(canvas)})
	add_city_cells(cells)
	# What befell it (TownScars), in the order of QuarterPlan's cells.
	var plot: Callable = func(span: float) -> Rect2: return Rect2((Vector2.ONE * span - Vector2.ONE * TownMapStyle.TILE) * 0.5, Vector2.ONE * TownMapStyle.TILE)
	for variant: int in 2:
		cells.append({"span": QuarterPlan.SPAN_SHELL, "paint": func(canvas: CanvasItem, span: float) -> void: ScarPainter.shell(canvas, plot.call(span), variant)})
	cells.append({"span": QuarterPlan.SPAN_HOUSE, "paint": func(canvas: CanvasItem, span: float) -> void: ScarPainter.bare(canvas, plot.call(span))})
	for variant: int in 2:
		cells.append({"span": QuarterPlan.SPAN_HOUSE, "paint": func(canvas: CanvasItem, span: float) -> void: ScarPainter.raw(canvas, plot.call(span), variant)})
	var left: Dictionary = {"weathered": 1.0, "idle": true}
	cells.append({"span": QuarterPlan.SPAN_HOUSE, "paint": paint_building.call("house", 1.0, make_state(1, 4).merged(stuff).merged(left, true).merged({"material": cheapest, "rung": 0}, true), null)})
	cells.append({"span": QuarterPlan.SPAN_FARM, "paint": paint_building.call("farm", 3.0, make_state(1, 3).merged(left, true), null)})
	cells.append({"span": QuarterPlan.SPAN_GRAVES, "paint": func(canvas: CanvasItem, span: float) -> void: ScarPainter.graves(canvas, plot.call(span).grow(span * 0.12))})
	return cells

# What only a city has, each on its plot low in the cell (CityPainter).
func add_city_cells(cells: Array[Dictionary]) -> void:
	var tile: float = TownMapStyle.TILE
	var now: int = baking_season
	for fine: bool in [false, true]:
		for variant: int in QuarterPlan.ROW_VARIANTS:
			cells.append({"span": QuarterPlan.SPAN_ROW, "paint": func(canvas: CanvasItem, span: float) -> void:
				CityPainter.row_house(canvas, Rect2(Vector2(0.5, 0.5 + QuarterPlan.LIFT_ROW) * span - Vector2(0.5, 0.5) * tile, Vector2.ONE * tile), variant, fine, now)})
	for variant: int in QuarterPlan.GREAT_HOUSES:
		cells.append({"span": QuarterPlan.SPAN_GREAT_HOUSE, "paint": func(canvas: CanvasItem, span: float) -> void:
			CityPainter.great_house(canvas, Rect2(Vector2(0.5, 0.5 + QuarterPlan.LIFT_GREAT_HOUSE) * span - Vector2.ONE * tile * 1.1, Vector2.ONE * tile * 2.2), variant, now)})
	for variant: int in QuarterPlan.GARDENS:
		cells.append({"span": 1.1, "paint": func(canvas: CanvasItem, span: float) -> void: CityPainter.garden(canvas, Rect2(Vector2.ONE * span * 0.06, Vector2.ONE * span * 0.88), variant, now)})
	for variant: int in QuarterPlan.STALLS:
		cells.append({"span": 1.25, "paint": func(canvas: CanvasItem, span: float) -> void: CityPainter.stalls(canvas, Rect2(Vector2.ONE * span * 0.1, Vector2.ONE * span * 0.8), variant, now)})
	for kind: String in QuarterPlan.MARKS:
		cells.append({"span": QuarterPlan.SPAN_MARK, "paint": func(canvas: CanvasItem, span: float) -> void: CityPainter.mark(canvas, kind, Vector2(0.5, 0.5 + QuarterPlan.LIFT_MARK) * span, tile, now)})

static func make_state(variant: int, of: int) -> Dictionary:
	return {"variant": (variant + 0.5) / of, "lod": 2, "weathered": 0.0, "idle": false}
