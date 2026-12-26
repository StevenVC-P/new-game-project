extends SceneTree

# Screenshots of sending for a master, its choice of pupil, and another town's bid, in the real game
# (docs/MASTERS_AND_WAYS.md), answered through the actions the buttons send. Needs a window:
#
#   .\scripts\dev\godot_run.ps1 tests/visual/masters_capture.gd -Windowed -ScriptArgs "<output_dir>"

var output_dir: String = "user://masters_capture"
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
	WholeWorld.turn_on(town)
	for day in range(60):
		main.run_simulation_day()
	town.add_resource("food", 9000)
	# The first page shown after founding is always the Overview.
	await show("overview", "overview")
	await show("draft", "trade")
	main.apply_city_action({"action": "town_master", "do": "send"})
	await show("offer", "trade")
	var master: Household = TownMasters.arrive(town)
	TownMasters.get_part(town, "master")["came"] = town.construction.day - EconomyBalance.MASTER_WARN_DAYS
	await show("no_home", "overview")
	for i in range(20):
		if town.get_empty_house_building_ids().is_empty():
			town.add_building(Building.new(-1, Building.BUILDING_HOUSE, Vector2i(4 + 3 * i, 4)))
	if TownMasters.is_homeless(master):
		master.move_to_house(town.get_empty_house_building_ids()[0])
	await show("whom_to_teach", "overview")
	main.apply_city_action({"action": "town_master", "do": "pupil", "id": TownMasters.get_candidates(town)[0]["household"].id})
	await show("master", "trade")
	ProductLines.get_table(town, TownMasters.KEY).erase("master")
	ProductLines.get_table(town, TownMasters.KEY)["bid"] = {"id": master.id, "craft": CraftWays.get_held(town, master)[0], "town": "Highmarket", "until": town.construction.day + EconomyBalance.BID_DAYS}
	await show("bid", "overview")
	main.apply_city_action({"action": "town_master", "do": "bid", "answer": "forbid"})
	await show("way", "trade")
	main.regional_terrain.wait_for_tasks()
	quit()

func show(file_name: String, tab: String) -> void:
	main.show_sidebar_tab(tab)
	for _frame in range(6):
		await process_frame
	for step in range(4):
		main.town_sidebar.scroll_to(600.0 * step)
		main.town_sidebar.dirty = true
		main.queue_redraw()
		for _frame in range(4):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png(output_dir.path_join("%s_%d.png" % [file_name, step]))
