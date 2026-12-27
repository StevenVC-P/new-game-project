extends SceneTree

# Whether the game runs smoothly (DEFINITION_OF_DONE, line 9): a grown town put into the running game, the clock at one
# speed for a while, and how long each frame took. With -Windowed drawing counts too.
#   .\scripts\dev\godot_run.ps1 tests/benchmarks/smooth_bench.gd -Windowed -ScriptArgs "--town=<file> --speed=2 --seconds=60" -Filter SMOOTH
# --town: a file under user://bench (town_bench.gd). --speed: 0 for 1x, 1 for 3x, 2 for 10x.

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var file: String = ""
	var speed: int = 2
	var seconds: float = 60.0
	var still_frames: int = 100
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--town="):
			file = argument.trim_prefix("--town=")
		elif argument.begins_with("--speed="):
			speed = int(argument.trim_prefix("--speed="))
		elif argument.begins_with("--still="):
			still_frames = int(argument.trim_prefix("--still="))
		elif argument.begins_with("--seconds="):
			seconds = float(argument.trim_prefix("--seconds="))
	var main: Node2D = await open_town(file)
	var still: Array[float] = []
	var view: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	var script_ms: Array[float] = []
	var draw_ms: Array[float] = []
	var card_ms: Array[float] = []
	for _frame in range(still_frames):
		var from: int = Time.get_ticks_usec()
		await process_frame
		still.append(float(Time.get_ticks_usec() - from) / 1000.0)
		script_ms.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		draw_ms.append(RenderingServer.viewport_get_measured_render_time_cpu(view))
		card_ms.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
	for list: Array[float] in [still, script_ms, draw_ms, card_ms]:
		list.sort()
	print("[SMOOTH] stopped: middle frame %.1f ms, worst %.1f; of the middle frame, scripts %.1f, drawing %.1f, the graphics card %.1f" % [still[still_frames / 2], still.back(), script_ms[still_frames / 2], draw_ms[still_frames / 2], card_ms[still_frames / 2]])
	main.simulation_clock.set_speed_by_index(speed)
	DayRunner.noting = true
	var began: int = Time.get_ticks_usec()
	var first_day: int = main.world_calendar.total_days_elapsed
	var frames: Array[float] = []
	# What the slowest frames were doing.
	var slow: Array = []
	var last: int = began
	while Time.get_ticks_usec() - began < int(seconds * 1000000.0):
		await process_frame
		var now: int = Time.get_ticks_usec()
		var ms: float = float(now - last) / 1000.0
		last = now
		frames.append(ms)
		if ms > 50.0:
			slow.append("%.0f ms on day %d" % [ms, main.world_calendar.total_days_elapsed - first_day])
	var due: float = seconds * float(main.simulation_clock.get_speed_multiplier()) / main.simulation_clock.day_seconds_at_1x
	var sorted: Array[float] = frames.duplicate()
	sorted.sort()
	print("[SMOOTH] speed %s, %d families: %d frames, middle %.1f ms, 99 in 100 under %.1f, worst %.1f; over 50 ms %d; days lived %d of %.0f" % [main.simulation_clock.get_speed_label(), main.cities[main.get_player_city_index()].households.size(), frames.size(), sorted[sorted.size() / 2], sorted[int(sorted.size() * 0.99)], sorted.back(), slow.size(), main.world_calendar.total_days_elapsed - first_day, due])
	print("[SMOOTH] slow frames: %s" % ", ".join(slow.slice(0, 40)))
	var names: Array = DayRunner.worst.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return DayRunner.worst[a] > DayRunner.worst[b])
	for named: String in names.slice(0, 16):
		print("[SMOOTH] part %-44s worst %.1f ms" % [named, DayRunner.worst[named]])
	# What the screen does once a day, each by itself.
	main.simulation_clock.is_paused = true
	var once: Dictionary = {}
	for _day in range(12):
		main.run_simulation_day()
		for work: Callable in [main.sync_town_map_view, main.town_map_view.refresh_development, main.town_map_view.quarters_layer.advance, main.town_map_view.lens_layer.refresh, main.town_map_view.overlay_layer.refresh]:
			var from: int = Time.get_ticks_usec()
			work.call()
			var named: String = DayRunner.get_part_name(work)
			once[named] = maxf(float(once.get(named, 0.0)), float(Time.get_ticks_usec() - from) / 1000.0)
		var from: int = Time.get_ticks_usec()
		await process_frame
		once["the frame after"] = maxf(float(once.get("the frame after", 0.0)), float(Time.get_ticks_usec() - from) / 1000.0)
		# And each sheet of the map drawn again alone.
		var map: TownMapView = main.town_map_view
		for sheet: Array in [["ground", map.ground_layer.rebuild], ["trees", map.feature_layer.queue_redraw], ["shrubs", map.feature_layer.shrub_canvas.queue_redraw], ["flowers", map.feature_layer.flower_canvas.queue_redraw], ["buildings", map.structure_layer.rebuild], ["marks", map.overlay_layer.rebuild]]:
			for _frame in range(12):
				await process_frame
			(sheet[1] as Callable).call()
			from = Time.get_ticks_usec()
			await process_frame
			await process_frame
			once[sheet[0]] = maxf(float(once.get(sheet[0], 0.0)), float(Time.get_ticks_usec() - from) / 1000.0)
	print("[SMOOTH] once a day, worst ms: %s" % JSON.stringify(once))
	main.regional_terrain.wait_for_tasks()
	quit()

# The running game with a founded town, its place taken by the town in `file` if there is one.
func open_town(file: String) -> Node2D:
	var main: Node2D = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.use_authored_world = true
	root.add_child(main)
	for _frame in range(5):
		await process_frame
	main.on_world_region_entry_requested(main.world_map_data.find_region_by_name("Meander Plains").id)
	main.wait_for_neighbourhood_job()
	for _frame in range(5):
		await process_frame
	main.set_pending_founding_tile(main.region_founding_sites[0])
	main.found_player_city_at_pending_site()
	if file != "":
		var state: Variant = FileAccess.open("user://bench/" + file, FileAccess.READ).get_var()
		var index: int = main.get_player_city_index()
		var founded: City = main.cities[index]
		var town: City = GameState.restore_city(state)
		for meta: String in state.get("bench_metas", []):
			town.set_meta(meta, true)
		town.tile = founded.tile
		town.global_site = founded.global_site
		main.cities[index] = town
	main.auto_pause_decisions = false
	for _frame in range(30):
		await process_frame
	return main
