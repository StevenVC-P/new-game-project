extends SceneTree

# What a player's frame costs in a real founded town, by part: the day itself, the side panel, the map's refresh.
#   .\scripts\dev\godot_run.ps1 tests/benchmarks/play_frame_bench.gd -ScriptArgs "--days=30" -Filter '\[FRAME\]'
# --before=N plays N days first. Runs headless: drawing itself is measured by scripts/self_check.gd in the build.

var days: int = 30
var before: int = 0

func _init() -> void:
	call_deferred("run")

func run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--days="):
			days = int(argument.trim_prefix("--days="))
		elif argument.begins_with("--before="):
			before = int(argument.trim_prefix("--before="))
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
	main.simulation_clock.is_paused = true
	for _day in range(before):
		main.run_simulation_day()
	for day in range(days):
		var costs: Dictionary = {}
		costs["day"] = time(main.run_simulation_day)
		costs["panel"] = time(main.town_sidebar.rebuild)
		costs["map"] = time(main.town_map_view.refresh_development)
		var began: int = Time.get_ticks_usec()
		await process_frame
		costs["rest_of_frame"] = snappedf((Time.get_ticks_usec() - began) / 1000.0, 0.1)
		began = Time.get_ticks_usec()
		await process_frame
		costs["idle_frame"] = snappedf((Time.get_ticks_usec() - began) / 1000.0, 0.1)
		print("[FRAME] %d %s" % [before + day + 1, JSON.stringify(costs)])
	main.regional_terrain.wait_for_tasks()
	quit()

func time(call: Callable) -> float:
	var began: int = Time.get_ticks_usec()
	call.call()
	return snappedf((Time.get_ticks_usec() - began) / 1000.0, 0.1)
