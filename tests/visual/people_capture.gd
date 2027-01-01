extends SceneTree

# Pictures of the people and roads of a town, for before-and-after review by eye: a saved town at four distances, by day and
# in winter, and (where the painter has them) every kind of figure on a sheet. Prints what the walkers cost to draw.
#   scripts/dev/godot_run.ps1 tests/visual/people_capture.gd -Windowed -ScriptArgs "<output_dir> save=<file>" -Filter PEOPLE
# With climates=yes it takes the same town to each climate in turn instead, to see how people dress there.

var main: Node2D
var folder: String = "user://people"
var path: String = ""
var in_climates: bool = false
# [family, temperature, moisture] for each of TownFolkDress.CLIMES.
const CLIMATES: Array = [["temperate", 0.55, 0.6], ["cold", 0.22, 0.55], ["temperate", 0.72, 0.5], ["arid", 0.45, 0.25], ["arid", 0.8, 0.12], ["tropical", 0.88, 0.8]]

# Everyone there can be: each of a family facing each way, then each thing carried, at its step, and work in the open.
class Sheet extends Node2D:
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 2000, 2000), Color(0.42, 0.55, 0.30))
		var tunics: Array[Color] = [Color(0.40, 0.55, 0.32), Color(0.62, 0.38, 0.26), Color(0.42, 0.44, 0.62)]
		for who: int in 5:
			for facing: int in 4:
				for winter: int in 2:
					put(TownFolkPainter.get_look(who, facing, (who + facing) % 4, 0, who * 13 + facing * 7, winter == 1, false, true), tunics[who % 3], Vector2(6.0 + (facing + winter * 4) * 8.0, 9.0 + who * 9.0))
		for gear: int in range(1, 17):
			for facing: int in 4:
				put(TownFolkPainter.get_look(gear % 2, facing, facing, gear, gear * 11, false, false, true), tunics[gear % 3], Vector2(86.0 + facing * 15.0 + (gear - 1) / 8 * 66.0, 12.0 + (gear - 1) % 8 * 14.0))
		for step: int in 4:
			for row: int in 3:
				put(TownFolkPainter.get_look(row % 2, 2, step, [TownFolkPainter.HOE, TownFolkPainter.PICK, TownFolkPainter.HAMMER][row], row * 9, false, true, true), tunics[row], Vector2(8.0 + step * 12.0, 62.0 + row * 12.0))
			put(TownFolkPainter.get_look(0, 2, step, 0, 2, false, false, true), tunics[0], Vector2(8.0 + step * 12.0, 102.0))

	func put(look: int, tunic: Color, at: Vector2) -> void:
		var figure: Array = TownFolkPainter.get_figure(look, tunic)
		var points: PackedVector2Array = Transform2D(0.0, at) * (figure[0] as PackedVector2Array)
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), TownFolkPainter.get_corners(points.size()), points, figure[1])

func _init() -> void:
	call_deferred("run")
	create_timer(280.0).timeout.connect(func() -> void: quit(1))

func run() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("save="):
			path = argument.trim_prefix("save=")
		elif argument == "climates=yes":
			in_climates = true
		else:
			folder = argument
	DirAccess.make_dir_recursive_absolute(folder)
	DisplayServer.window_set_size(Vector2i(1600, 1000))
	# As app.gd sets it in the game.
	root.msaa_2d = Viewport.MSAA_4X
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
	# A moment when most are out of doors.
	main.city_walker_time = 3.4
	await wait(30)
	var city: City = main.get_player_city()
	print("PEOPLE %d families, %d buildings, day %d" % [city.households.size(), city.buildings.size(), city.day_of_year])
	var view: TownMapView = main.town_map_view
	view.reset_camera()
	await shot("whole")
	view.look_at_homes()
	var homes: Vector2 = view.camera_center
	if in_climates:
		for index: int in CLIMATES.size():
			city.site_profile.climate = {"family": CLIMATES[index][0], "temperature": CLIMATES[index][1], "tree_temperature": CLIMATES[index][1], "moisture": CLIMATES[index][2]}
			view.set_city(null)
			view.set_city(city)
			view.focus_on(homes + Vector2(0, -60), 5.0)
			await wait(60)
			await shot("climate_%s" % TownFolkDress.CLIMES[index])
			view.reset_camera()
			await wait(40)
			await shot("whole_%s" % TownFolkDress.CLIMES[index])
		quit()
		return
	for zoom: float in [1.5, 2.4, 3.4, 6.0]:
		view.focus_on(homes, zoom)
		await shot("homes_%.1f" % zoom)
	# Where most feet have trodden, and where a road of the region comes through.
	var busiest: Vector2 = find_busiest(city)
	for zoom: float in [2.4, 5.0]:
		view.focus_on(busiest, zoom)
		await shot("paths_%.1f" % zoom)
	var road: Vector2 = find_road(city)
	if road.is_finite():
		for zoom: float in [1.5, 4.0]:
			view.focus_on(road, zoom)
			await shot("road_%.1f" % zoom)
	city.day_of_year = 9 * Calendar.DAYS_PER_MONTH + 45
	view.quarters_layer.checked_day = -1
	view.focus_on(homes, 4.0)
	await wait(60)
	var quarters: TownQuartersLayer = view.quarters_layer
	print("PEOPLE winter: season %d, atlas %d, shown %s" % [quarters.season, quarters.atlas_season, quarters.shown_plan != null])
	await shot("winter")
	city.day_of_year = 3 * Calendar.DAYS_PER_MONTH + 45
	quarters.checked_day = -1
	await wait(60)
	if quarters.shown_plan != null and not quarters.shown_plan.centers.is_empty():
		view.focus_on(quarters.shown_plan.centers[0] * TownMapStyle.TILE, 3.4)
		await shot("quarter")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	# What a frame of walkers costs.
	for zoom: float in [1.5, 4.0]:
		view.focus_on(homes, zoom)
		await wait(60)
		# Twice round first: each look is made once, the first time it is seen.
		for frame: int in 240:
			main.city_walker_time = frame * 0.1
			await process_frame
		var from: int = Time.get_ticks_usec()
		for frame: int in 120:
			main.city_walker_time = frame * 0.1
			await process_frame
		var walking: float = (Time.get_ticks_usec() - from) / 120000.0
		from = Time.get_ticks_usec()
		for _frame: int in 120:
			await process_frame
		print("PEOPLE zoom %.1f: %.2f ms a frame with everyone walking, %.2f standing still" % [zoom, walking, (Time.get_ticks_usec() - from) / 120000.0])
	main.visible = false
	for layer: Node in main.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	var above: CanvasLayer = CanvasLayer.new()
	above.layer = 100
	root.add_child(above)
	var sheet: Sheet = Sheet.new()
	sheet.scale = Vector2(7.6, 7.6)
	above.add_child(sheet)
	await shot("sheet")
	quit()

func find_busiest(city: City) -> Vector2:
	var near: Dictionary = {}
	for cell: Vector2i in city.logistics.cell_levels:
		var block: Vector2i = cell / 16
		near[block] = int(near.get(block, 0)) + int(city.logistics.cell_levels[cell])
	var best: Vector2i = Vector2i(2, 1)
	for block: Vector2i in near:
		if near[block] > int(near.get(best, 0)):
			best = block
	return (Vector2(best) + Vector2(0.5, 0.5)) * 8.0 * TownMapStyle.TILE

func find_road(city: City) -> Vector2:
	var tiles: Array[Vector2] = []
	for y: int in city.local_map.size():
		for x: int in city.local_map[y].size():
			if city.local_map[y][x].get("has_road", false):
				tiles.append(Vector2(x, y))
	print("PEOPLE %d road tiles, %d trodden cells" % [tiles.size(), city.logistics.cell_levels.size()])
	return Vector2.INF if tiles.is_empty() else tiles[tiles.size() / 2] * TownMapStyle.TILE

func shot(label: String) -> void:
	await wait(30)
	root.get_texture().get_image().save_png("%s/%s.png" % [folder, label])

func wait(frames: int) -> void:
	for _frame: int in frames:
		await process_frame
