extends SceneTree

# Pictures of what the player sees of a far trade undone by theirs (TradeWake): the makers' plea, the town's card on the
# Trade page, the newcomer's petition and the world map. Needs a saved game, as campaign.gd --keep makes.
#   scripts/dev/godot_run.ps1 tests/visual/trade_wake_capture.gd -Windowed -ScriptArgs "<output_dir> save=<file>"

var main: Node2D
var folder: String = "user://trade_wake"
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
	main.selected_city_index = main.cities.find(main.get_player_city())
	var city: City = main.get_player_city()
	# The smallest place it trades with whose people hand their trades down.
	var town: Dictionary = {}
	for one: Dictionary in NationTrade.get_towns(city):
		if town.is_empty() or (int(one["people"]) < int(town["people"]) and one.get("ways", "") == TradeWake.LEFT):
			town = one
	NationTrade.change_stock(city, town, "tools", 45)
	live_to_new_year()
	await shot("overview", "plea", 0.0)
	NationTrade.change_stock(city, town, "tools", 110)
	await shot("trade", "town", 900.0)
	live_to_new_year()
	print("[WAKE] coming %s" % [city.defense.front.get(TradeWake.COMING, [])])
	main.current_view = main.VIEW_WORLD
	main.queue_redraw()
	await wait(30)
	root.get_texture().get_image().save_png("%s/world.png" % folder)
	quit()

func live_to_new_year() -> void:
	var year: int = main.world_calendar.get_elapsed_years()
	while main.world_calendar.get_elapsed_years() == year:
		main.run_simulation_day()

func shot(tab: String, label: String, down: float) -> void:
	main.show_sidebar_tab(tab)
	main.town_sidebar.rebuild()
	main.town_sidebar.scroll_to(down)
	main.town_sidebar.queue_redraw()
	await wait(12)
	root.get_texture().get_image().save_png("%s/%s.png" % [folder, label])

func wait(frames: int) -> void:
	for _frame: int in frames:
		await process_frame
