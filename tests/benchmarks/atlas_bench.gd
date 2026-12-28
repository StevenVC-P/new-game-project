extends SceneTree

# How long the world atlas takes to make, to open and to move about in, on real frames. Needs a window:
#   & (Get-Content .godot-exe).Trim() --path . --script res://tests/benchmarks/atlas_bench.gd -- seed=7

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var world_seed: int = 7
	var generation: int = WorldMaker.CURRENT
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("seed="):
			world_seed = int(arg.trim_prefix("seed="))
		elif arg.begins_with("generation="):
			generation = int(arg.trim_prefix("generation="))
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1600, 900))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var clock: int = Time.get_ticks_usec()
	var world: WorldMapData = WorldMaker.build(world_seed, generation)
	print("[ATLAS] world built in %d ms" % ((Time.get_ticks_usec() - clock) / 1000))
	clock = Time.get_ticks_usec()
	var view: WorldMapView = WorldMapView.new()
	root.add_child(view)
	view.setup(world)
	await process_frame
	print("[ATLAS] map up in %d ms" % ((Time.get_ticks_usec() - clock) / 1000))
	view.finish_plan()
	print("[ATLAS] symbols and coast ready after %d ms; symbols per set %s" % [(Time.get_ticks_usec() - clock) / 1000, view.plan.stamps.map(func(buffer: PackedFloat32Array) -> int: return buffer.size() / AtlasPlan.FLOATS_PER_STAMP)])
	for _frame: int in range(20):
		await process_frame
	var capital: Vector2 = world.get_settlement(world.kingdoms[0].capital_settlement_id).position
	for zoom: float in [0.0, 0.3, 0.6, 1.0, 2.5]:
		view.focus_on(capital, maxf(zoom, view.min_zoom()))
		await measure("still at %.2f" % view.zoom, 60, func(_frame: int) -> void: pass)
		await measure("dragged at %.2f" % view.zoom, 120, func(_frame: int) -> void:
			view.camera_center.x += 12.0 / view.zoom
			view.apply_camera())
	view.reset_camera()
	view.fly_to(capital, 1.0)
	await measure("flight in, first time", 90, func(_frame: int) -> void: view.panel.queue_redraw())
	view.fly_to(world.world_size * 0.5, view.min_zoom())
	await measure("flight out again", 90, func(_frame: int) -> void: view.panel.queue_redraw())
	quit()

func measure(what: String, frames: int, each: Callable) -> void:
	var took: PackedFloat32Array = PackedFloat32Array()
	for frame: int in range(frames):
		var start: int = Time.get_ticks_usec()
		each.call(frame)
		await process_frame
		took.append((Time.get_ticks_usec() - start) / 1000.0)
	took.sort()
	print("[ATLAS] %-24s median %5.1f ms, 95%% %5.1f, worst %5.1f" % [what, took[frames / 2], took[int(frames * 0.95)], took[-1]])
