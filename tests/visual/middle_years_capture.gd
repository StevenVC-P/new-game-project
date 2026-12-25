extends SceneTree

# Screenshots of a call on the families' stores and the wagon train in the real game (docs/MIDDLE_YEARS.md),
# answered through the same actions the buttons send. Needs a window:
#
#   .\scripts\dev\godot_run.ps1 tests/visual/middle_years_capture.gd -Windowed -ScriptArgs "<output_dir>"

var output_dir: String = "user://middle_years_capture"
var main: Node2D = null

func _init() -> void:
	call_deferred("run")
	# A script error would otherwise leave the window open.
	create_timer(240.0).timeout.connect(func() -> void: quit(1))

func run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		output_dir = args[0]
	DirAccess.make_dir_recursive_absolute(output_dir)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1600, 1000))
	root.size = Vector2i(1600, 1000)
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.use_authored_world = true
	root.add_child(main)
	for _frame in range(10):
		await process_frame
	main.on_world_region_entry_requested(main.world_map_data.find_region_by_name("Highmoor").id)
	var deadline: int = Time.get_ticks_msec() + 20000
	while (main.region_founding_sites.is_empty() or main.is_neighbourhood_pending()) and Time.get_ticks_msec() < deadline:
		await process_frame
	main.set_pending_founding_tile(main.region_founding_sites[0])
	main.pending_founding_compact = EconomyBalance.DEFAULT_COMPACT_PRESET
	main.apply_region_action({"action": "found_player_city"})
	main.simulation_clock.is_paused = true
	var town: City = main.cities[main.selected_city_index]
	for day in range(40):
		main.run_simulation_day()
	# Sheds full of wood and none in the common store, with food to buy it.
	var common: int = TownLedger.get_community(town, "wood")
	town.remove_resource("wood", common)
	for index in range(town.households.size()):
		TownLedger.credit(town, town.households[index], "wood", 60 + 30 * index, "made")
	town.households[1].trust = -2
	town.add_resource("food", 1500)
	print("[MIDDLE] call for '%s', wants %d; trains %s" % [CommonCall.find(town), CommonCall.get_want(town, "wood"), WagonTrain.is_on(town)])
	await show("call")
	main.apply_city_action({"action": "common_call", "good": "wood", "how": "levy"})
	await show("levied")
	town.remove_resource("food", TownLedger.get_community(town, "food"))
	town.add_resource("wood", 2500)
	await show("plenty")
	await show("trade", "trade")
	main.apply_city_action({"action": "wagon_train", "do": "send_suggested", "leader": WagonTrain.get_candidates(town)[0].id})
	print("[MIDDLE] on the road: %s" % [town.wagon_train.get("road", {})])
	await show("on_the_road", "trade")
	for day in range(70):
		if WagonTrain.is_out(town):
			main.run_simulation_day()
	print("[MIDDLE] home: %s" % [town.wagon_train.get("news", {})])
	await show("home")
	# The woods' rule, one cutter who distrusts the leaders, and a caught one.
	var cutter: Household = town.households[1]
	cutter.trust = -2
	main.apply_city_action({"action": "common_woods", "do": "rule", "rule": CommonWoods.COPPICE})
	town.common_woods["caught"] = {"family": cutter.id, "day": town.construction.day}
	await show("woods_caught")
	await show("woods_rule", "planning")
	# The rest of the year, and what it came to.
	for day in range(Calendar.DAYS_PER_YEAR):
		if YearTale.get_card(town).is_empty():
			main.run_simulation_day()
	print("[MIDDLE] the year: %s" % ["\n".join(YearTale.get_card(town).get("lines", []))])
	await show("year")
	main.regional_terrain.wait_for_tasks()
	quit()

func show(file_name: String, tab: String = "overview") -> void:
	main.show_sidebar_tab(tab)
	for step in range(2):
		main.town_sidebar.scroll_to(600.0 * step)
		main.town_sidebar.dirty = true
		main.queue_redraw()
		for _frame in range(4):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png(output_dir.path_join("%s_%d.png" % [file_name, step]))
