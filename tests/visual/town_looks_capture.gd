extends SceneTree

# Pictures of how a town looks, for before-and-after review by eye: a saved town whole, at its homes and close up, and a sheet
# of every building drawing at its own size. Needs a saved game, as campaign.gd --keep makes.
#   scripts/dev/godot_run.ps1 tests/visual/town_looks_capture.gd -Windowed -ScriptArgs "<output_dir> save=<file>"

var main: Node2D
var folder: String = "user://town_looks"
var path: String = ""

# Every kind on the plot it has in play: three of each side by side.
class Sheet extends Node2D:
	const WIDE: float = 444.0
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 2000, 2000), Color(0.36, 0.52, 0.26))
		var at: Vector2 = Vector2(6.0, 6.0)
		var tallest: float = 0.0
		for type: String in BuildingVisuals.TIER0_DRAWINGS.keys() + BuildingVisuals.PROFILES.keys():
			var size: Vector2 = Vector2(BuildingPlacement.new().get_building_size(type)) * TownMapStyle.TILE
			for variant: int in (3 if type in ["house", "hut", "farm"] else 1):
				if at.x + size.x > WIDE:
					at = Vector2(6.0, at.y + tallest + 5.0)
					tallest = 0.0
				TownBuildingPainter.draw(self, Rect2(at, size), BuildingVisuals.get_profile(type), {"variant": 0.15 + variant * 0.33, "lod": 2, "weathered": 0.0, "idle": false})
				at.x += size.x + 5.0
				tallest = maxf(tallest, size.y)

# Homes at each rung through the year, storehouses, fields by season, and what a new town starts with.
class Young extends Node2D:
	var spent_usec: int = 0
	func _draw() -> void:
		var began: int = Time.get_ticks_usec()
		draw_rect(Rect2(0, 0, 2000, 2000), Color(0.36, 0.52, 0.26))
		var tile: float = TownMapStyle.TILE
		var state: Dictionary = {"lod": 2, "weathered": 0.0, "idle": false, "lit": true}
		for season: int in 4:
			for index: int in 9:
				TownBuildingPainter.draw(self, Rect2(Vector2(8.0 + index * 16.0, 10.0 + season * 18.0), Vector2.ONE * tile), BuildingVisuals.get_profile("house"), state.merged({"season": season, "rung": index / 3, "variant": 0.2 + 0.3 * (index % 3)}))
			for index: int in 3:
				TownBuildingPainter.draw(self, Rect2(Vector2(160.0 + index * 40.0, 8.0 + season * 40.0), Vector2.ONE * tile * 3.0), BuildingVisuals.get_profile("farm"), state.merged({"season": season, "variant": 0.15 + index * 0.33}))
			TownBuildingPainter.draw(self, Rect2(Vector2(8.0 + season * 30.0, 92.0), Vector2.ONE * tile * 2.0), BuildingVisuals.get_profile("storehouse"), state.merged({"season": 1, "variant": 0.12 + season * 0.25}))
		for index: int in 5:
			TownBuildingPainter.tent(self, Vector2(16.0 + index * 15.0, 134.0), tile * 0.95, index)
			TownConstructionPainter.site(self, Rect2(Vector2(8.0 + index * 28.0, 146.0), Vector2.ONE * tile * 2.0), 0.4 + index * 0.2, index * 0.24, 2)
			TownConstructionPainter.site(self, Rect2(Vector2(8.0 + index * 16.0, 178.0), Vector2.ONE * tile), 1.0, 0.1 + index * 0.22, 2)
		TownBuildingPainter.bedroll(self, Vector2(94.0, 134.0), tile * 0.8)
		TownConstructionPainter.stockpile(self, Rect2(Vector2(110.0, 120.0), Vector2.ONE * tile * 2.0), 2)
		spent_usec = Time.get_ticks_usec() - began

# A trade at each step: hand work, the workshop, and everything it can become.
class Steps extends Node2D:
	var trades: Array = []
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 2000, 2000), Color(0.36, 0.52, 0.26))
		var state: Dictionary = {"variant": 0.3, "lod": 2, "weathered": 0.0, "idle": false, "season": 1}
		var y: float = 8.0
		for trade: String in trades:
			var size: Vector2 = Vector2.ONE * TownMapStyle.TILE * 2.0
			var x: float = 6.0
			for hand: String in BuildingTiers.TIER0_TO_TIER1:
				if BuildingTiers.TIER0_TO_TIER1[hand] == trade:
					show_one(Vector2(x, y), size, BuildingVisuals.get_profile(hand), hand, state)
			x += 31.0
			show_one(Vector2(x, y), size, BuildingVisuals.get_profile(trade), trade, state)
			x += 34.0
			for specialty: String in LineSpecialties.get_all(trade):
				if x > 400.0:
					x = 71.0
					y += 38.0
				var profile: Dictionary = BuildingVisuals.get_profile(trade)
				profile.merge(LineSpecialties.get_entry(trade, specialty)["look"], true)
				profile["specialty"] = specialty
				show_one(Vector2(x, y), size, profile, specialty, state)
				x += 30.0
			y += 38.0

	func show_one(at: Vector2, size: Vector2, profile: Dictionary, label: String, state: Dictionary) -> void:
		TownBuildingPainter.draw(self, Rect2(at, size), profile, state)
		draw_set_transform(at + Vector2(0.0, size.y + 5.0), 0.0, Vector2.ONE * 0.25)
		draw_string(ThemeDB.fallback_font, Vector2.ZERO, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
		draw_set_transform(Vector2.ZERO)

func _init() -> void:
	call_deferred("run")

func run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("save="):
			path = argument.trim_prefix("save=")
		else:
			folder = argument
	DirAccess.make_dir_recursive_absolute(folder)
	DisplayServer.window_set_size(Vector2i(1600, 1000))
	var state: Dictionary = SaveStore.new().read_state(path)
	main = load("res://scenes/main.tscn").instantiate()
	main.use_authored_world = bool(state.get("authored_world", false))
	main.world_seed = int(state.get("world_seed", 0))
	main.pending_save_state = state
	root.add_child(main)
	await wait(60)
	main.simulation_clock.is_paused = true
	main.current_view = main.VIEW_CITY
	main.selected_city_index = main.cities.find(main.get_player_city())
	await wait(30)
	var view: TownMapView = find_view(main)
	view.reset_camera()
	await shot("whole")
	view.look_at_homes()
	await shot("homes")
	var homes: Vector2 = view.camera_center
	view.focus_on(homes, 3.4)
	await shot("near")
	view.focus_on(homes, 6.0)
	await shot("close")
	for season: int in [0, 2, 3]:
		main.get_player_city().day_of_year = season * 3 * Calendar.DAYS_PER_MONTH + 45
		await shot("season_%d" % season)
	await measure(view)
	main.visible = false
	for layer: Node in main.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	var above: CanvasLayer = CanvasLayer.new()
	above.layer = 100
	root.add_child(above)
	var sheet: Sheet = Sheet.new()
	sheet.scale = Vector2(3.6, 3.6)
	above.add_child(sheet)
	await shot("sheet")
	sheet.queue_free()
	var young: Young = Young.new()
	young.scale = Vector2(5.0, 5.0)
	above.add_child(young)
	await shot("young")
	young.queue_free()
	var trades: Array = LineSpecialties.BY_TRADE.keys()
	for page: int in ceili(trades.size() / 4.0):
		var steps: Steps = Steps.new()
		steps.trades = trades.slice(page * 4, page * 4 + 4)
		steps.scale = Vector2(4.6, 4.6)
		above.add_child(steps)
		await shot("steps_%d" % page)
		steps.queue_free()
	quit()

# What the look costs: the work of drawing every building again, and what the card then has to draw each frame.
func measure(view: TownMapView) -> void:
	var city: City = view.city
	for lod: int in 3:
		var canvas: Timed = Timed.new()
		canvas.city = city
		canvas.lod = lod
		view.add_child(canvas)
		canvas.queue_redraw()
		await wait(3)
		print("LOOKS lod %d: %d buildings drawn in %.1f ms, the longest of each kind %s" % [lod, city.buildings.size(), canvas.spent_usec / 1000.0, canvas.by_type])
		canvas.queue_free()
	# Coming nearer and going back, the longest frame of each: everything is drawn again at another level of detail.
	var homes: Vector2 = view.camera_center
	for pair: Array in [[1.5, 2.5], [2.5, 3.6], [3.6, 2.5], [2.5, 1.5]]:
		view.focus_on(homes, pair[0])
		await wait(60)
		view.focus_on(homes, pair[1])
		var worst: int = 0
		for _frame: int in 60:
			var from: int = Time.get_ticks_usec()
			await process_frame
			worst = maxi(worst, Time.get_ticks_usec() - from)
		print("LOOKS zoom %.1f to %.1f: longest frame %.1f ms" % [pair[0], pair[1], worst / 1000.0])
	print("LOOKS frame: %d draw calls, %d primitives, %.0f fps" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), Engine.get_frames_per_second()])

class Timed extends Node2D:
	var city: City
	var lod: int = 0
	var spent_usec: int = 0
	var by_type: Dictionary = {}
	func _draw() -> void:
		var began: int = Time.get_ticks_usec()
		for building: Building in city.buildings:
			var from: int = Time.get_ticks_usec()
			TownBuildingPainter.draw(self, TownMapStyle.tile_rect(building.tile, building.size), LineSpecialties.get_profile(city, building), {"variant": 0.4, "lod": lod, "weathered": 0.0, "idle": false})
			var took: float = (Time.get_ticks_usec() - from) / 1000.0
			by_type[building.type] = maxf(float(by_type.get(building.type, 0.0)), snappedf(took, 0.01))
		spent_usec = Time.get_ticks_usec() - began

func find_view(node: Node) -> TownMapView:
	if node is TownMapView:
		return node
	for child: Node in node.get_children():
		var found: TownMapView = find_view(child)
		if found != null:
			return found
	return null

func shot(label: String) -> void:
	await wait(40)
	root.get_texture().get_image().save_png("%s/%s.png" % [folder, label])

func wait(frames: int) -> void:
	for _frame: int in frames:
		await process_frame
