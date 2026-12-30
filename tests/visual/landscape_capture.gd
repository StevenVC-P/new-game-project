extends "res://tests/visual/town_map_capture.gd"

# The land alone, at each kind of site town_map_capture.gd looks for: whole, near and close up; then saved towns
# (campaign.gd --keep) in the land they grew in, with [PERF] render times.
#   scripts/dev/godot_run.ps1 tests/visual/landscape_capture.gd -Windowed -ScriptArgs "<output_dir> [only=river,woods] [season=0..3] [save=<file> ...]"

func run() -> void:
	var only: PackedStringArray = []
	var saves: PackedStringArray = []
	var season: int = 1
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("only="):
			only = argument.trim_prefix("only=").split(",")
		elif argument.begins_with("season="):
			season = int(argument.trim_prefix("season="))
		elif argument.begins_with("save="):
			saves.append(argument.trim_prefix("save="))
		else:
			output_dir = argument
	DirAccess.make_dir_recursive_absolute(output_dir)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(WINDOW_SIZE)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	if only != PackedStringArray(["none"]):
		await show_sites(only, season)
	for path: String in saves:
		await show_saved(path, season)
	quit()

func show_sites(only: PackedStringArray, season: int) -> void:
	world = FixedWorldDefinition.build()
	terrain = RegionalTerrain.new(world)
	var layer: CanvasLayer = CanvasLayer.new()
	root.add_child(layer)
	view = TownMapView.new()
	layer.add_child(view)
	view.set_screen_rect(MAP_RECT)
	var showcases: Dictionary = find_showcase_sites()
	for label: String in showcases:
		if not only.is_empty() and not only.has(label):
			continue
		var town: City = make_town(showcases[label])
		town.construction.day = 1 + season * 3 * Calendar.DAYS_PER_MONTH
		await show_town(town)
		await shot("%s_fit" % label)
		await measure(label + " whole")
		# What drawing all its trees again costs: when some are felled, and when the season turns.
		var started: int = Time.get_ticks_usec()
		var worst: int = 0
		for strip: TownFeatureLayer.Canvas in view.feature_layer.strips:
			var before: int = Time.get_ticks_usec()
			strip.queue_redraw()
			await RenderingServer.frame_post_draw
			worst = maxi(worst, Time.get_ticks_usec() - before)
		print("[PERF] %s, trees drawn again: %.0f ms, %.0f ms the longest strip" % [label, (Time.get_ticks_usec() - started) / 1000.0, worst / 1000.0])
		var spot: Vector2 = busiest_land(town.local_map)
		view.focus_on(spot, 3.0)
		await shot("%s_near" % label)
		await measure(label + " near")
		view.focus_on(spot, 6.0)
		await shot("%s_close" % label)
	layer.queue_free()
	terrain.wait_for_tasks()

# Where most kinds of land meet, so that one picture shows them.
func busiest_land(tiles: Array) -> Vector2:
	var best: Vector2i = Vector2i(tiles[0].size(), tiles.size()) / 2
	var most: float = -1.0
	for y: int in range(10, tiles.size() - 10, 4):
		for x: int in range(16, tiles[0].size() - 16, 4):
			var kinds: Dictionary = {}
			for dy: int in range(-9, 10, 3):
				for dx: int in range(-15, 16, 3):
					var tile: Dictionary = tiles[y + dy][x + dx]
					var kind: String = "%s%s%s" % [tile["type"], tile.get("resource", ""), tile["has_trees"]]
					kinds[kind] = int(kinds.get(kind, 0)) + 1
			var score: float = 0.0
			for kind: String in kinds:
				score += sqrt(minf(kinds[kind], 20.0))
			if score > most:
				most = score
				best = Vector2i(x, y)
	return (Vector2(best) + Vector2(0.5, 0.5)) * TownMapStyle.TILE

func show_saved(path: String, season: int) -> void:
	var saved: Dictionary = SaveStore.new().read_state(path)
	var main: Node2D = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.use_authored_world = bool(saved.get("authored_world", false))
	main.world_seed = int(saved.get("world_seed", 0))
	main.pending_save_state = saved
	root.add_child(main)
	for _frame: int in 60:
		await process_frame
	main.simulation_clock.is_paused = true
	main.get_player_city().day_of_year = 1 + season * 3 * Calendar.DAYS_PER_MONTH
	main.current_view = main.VIEW_CITY
	main.selected_city_index = main.cities.find(main.get_player_city())
	var label: String = path.get_file().get_basename()
	for _frame: int in 90:
		await process_frame
	var map: TownMapView = main.find_children("*", "TownMapView", true, false).front()
	await shot(label + "_open")
	await measure(label)
	map.focus_on(map.map_extent() * 0.5, map.min_zoom())
	await shot(label + "_whole")
	var spot: Vector2 = busiest_land(main.get_player_city().local_map)
	map.focus_on(spot, 3.0)
	await shot(label + "_land")
	# Where the old town's land ends and its quarters' begins.
	map.focus_on(Vector2(map.map_size.x * 0.5, map.map_size.y) * TownMapStyle.TILE, 2.2)
	await shot(label + "_seam")
	main.regional_terrain.wait_for_tasks()
	main.queue_free()
	await process_frame
