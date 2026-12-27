extends "res://tests/benchmarks/smooth_bench.gd"

# What a frame costs when nothing moves, with parts of the screen taken away one at a time.
#   .\scripts\dev\godot_run.ps1 tests/benchmarks/still_frame_bench.gd -Windowed -ScriptArgs "--town=<file>" -Filter STILL

func run() -> void:
	var main: Node2D = await open_town(OS.get_cmdline_user_args()[0].trim_prefix("--town="))
	main.simulation_clock.is_paused = true
	await time_frames("all of it")
	main.town_sidebar.visible = false
	main.town_sidebar.set_script(null)
	main.town_sidebar = null
	await time_frames("no panel")
	for layer: Node in main.town_map_view.find_children("*", "", true, false):
		if layer is CanvasItem and layer.visible and layer.get_script() != null:
			layer.visible = false
			await time_frames("no " + layer.get_script().resource_path.get_file())
			layer.visible = true
	main.town_map_view.set_process(false)
	await time_frames("map not processing")
	main.town_map_view.visible = false
	await time_frames("no map")
	main.set_process(false)
	await time_frames("main not processing or drawing")
	main.regional_terrain.wait_for_tasks()
	quit()

func time_frames(label: String) -> void:
	for _frame in range(10):
		await process_frame
	var times: Array[float] = []
	for _frame in range(60):
		var from: int = Time.get_ticks_usec()
		await process_frame
		times.append(float(Time.get_ticks_usec() - from) / 1000.0)
	times.sort()
	print("[STILL] %-34s middle %.1f ms, worst %.1f" % [label, times[30], times[59]])
