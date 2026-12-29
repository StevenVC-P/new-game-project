extends SceneTree

# Pictures of the Trade page of a town of no nation (FreeCoin; docs/COINS_AND_NATIONS.md): with a neighbour's coin, and
# then striking its own. Needs a save with such a town, as campaign.gd --keep makes on a world like 276.
#   scripts/dev/godot_run.ps1 tests/visual/free_coin_capture.gd -Windowed -ScriptArgs "<output_dir> save=<file>"

var main: Node2D
var folder: String = "user://free_coin"
var path: String = ""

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
	main.selected_city_index = range(main.cities.size()).filter(func(index: int) -> bool: return main.cities[index].is_player_city() and FreeCoin.is_on(main.cities[index]))[0]
	var city: City = main.cities[main.selected_city_index]
	await shots("neighbours")
	city.add_resource("copper", 120, "found")
	FreeCoin.act(city, {"part": "coin", "value": FreeCoin.OWN + "copper"})
	city.trade.trader_until_day = -1
	for day: int in 2 * Calendar.DAYS_PER_MONTH:
		main.begin_day()
		main.finish_day()
	print("[COIN] %s, smith %s, coin %d" % [city.nation["many"], FreeCoin.get_smith(city), int(city.resources.get("coin", 0))])
	await shots("own")
	quit()

func shots(label: String) -> void:
	main.show_sidebar_tab("trade")
	main.town_sidebar.rebuild()
	for index: int in 3:
		main.town_sidebar.scroll_to(float(index) * 780.0)
		main.town_sidebar.queue_redraw()
		await wait(12)
		root.get_texture().get_image().save_png("%s/%s_%d.png" % [folder, label, index])

func wait(frames: int) -> void:
	for _frame: int in frames:
		await process_frame
