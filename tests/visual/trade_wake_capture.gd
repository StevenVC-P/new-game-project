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
	sell(city, town, 0.35)
	live_to_new_year()
	print("[WAKE] pleas %s" % [TradeWake.get_cards(city)])
	for part: int in 4:
		await shot("overview", "plea_%d" % part, 850.0 * part)
	sell(city, town, 2.0)
	NationTrade.get_draft(city).merge({"town": NationTrade.get_towns(city).find(town), "give": "planks", "give_amount": 20}, true)
	await shot("trade", "town", 1350.0)
	live_to_new_year()
	print("[WAKE] coming %s" % [city.defense.front.get(TradeWake.COMING, [])])
	main.open_world_map()
	await wait(40)
	root.get_texture().get_image().save_png("%s/world.png" % folder)
	quit()

# So many livings' worth of the first good that place has makers of.
func sell(city: City, town: Dictionary, livings: float) -> void:
	for good: String in ["planks", "charcoal", "stone_blocks", "tools"]:
		if NationTrade.get_lean(town, good) != NationTrade.SCARCE:
			print("[WAKE] %s sold to %s" % [good, town["name"]])
			NationTrade.change_stock(city, town, good, roundi(livings * TradeWake.get_living() / TownMarket.get_base_price(good)))
			return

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
