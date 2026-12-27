extends SceneTree

# What a new player meets in a town's first years: the charter to swear, the town a year on, its charter kept or not,
# who owns the workshops, hungry families at work for others. Needs a window:
#
#   .\scripts\dev\godot_run.ps1 tests/visual/first_years_capture.gd -Windowed -ScriptArgs "<output_dir>"

var output_dir: String = "user://first_years_capture"
var main: Node2D = null

func _init() -> void:
	call_deferred("run")
	create_timer(400.0).timeout.connect(func() -> void: quit(1))

func run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		output_dir = args[0]
	DirAccess.make_dir_recursive_absolute(output_dir)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1600, 900))
	root.size = Vector2i(1600, 900)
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
	main.apply_region_action({"action": "open_founding_dialog"})
	await shoot("00_founding")
	main.founding_dialog.close()
	main.set_pending_founding_tile(main.region_founding_sites[0])
	await shoot("00_region")
	main.apply_region_action({"action": "open_founding_dialog"})
	main.apply_region_action({"action": "found_player_city"})
	main.simulation_clock.is_paused = true
	var town: City = main.cities[main.selected_city_index]
	for day in range(3):
		main.run_simulation_day()
	await show("0_arrive", "overview", 1)
	main.apply_city_action({"action": "guide", "do": "next", "step": "arrive"})
	await show("1_charter", "overview", 2)
	for id: String in TownCharter.get_offers(town).slice(0, 2):
		main.apply_city_action({"action": "charter", "do": "choose", "aim": id})
	await show("2_chosen", "overview", 1)
	main.apply_city_action({"action": "charter", "do": "swear"})
	for day in range(5):
		main.run_simulation_day()
	await show("2_families", "overview", 1)
	for day in range(145):
		main.run_simulation_day()
	await show("3_summer", "overview", 2)
	for day in range(300):
		main.run_simulation_day()
	await show("4_second_year", "overview", 2)
	main.town_map_view.focus_on(Vector2(town.buildings[0].tile) * TownMapStyle.TILE, main.town_map_view.min_zoom() * 5.0)
	main.simulation_clock.set_speed_by_index(0)
	for _frame in range(20):
		await process_frame
	main.simulation_clock.pause()
	await shoot("4_close")
	main.town_map_view.reset_camera()
	main.town_sidebar.expanded["overview_charts"] = true
	await show("4_charts", "overview", 6)
	await show("5_community", "community", 4)
	await show("6_families", "families", 2)
	main.regional_terrain.wait_for_tasks()
	quit()

func shoot(file_name: String) -> void:
	for _frame in range(8):
		main.queue_redraw()
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(output_dir.path_join(file_name + ".png"))

func show(file_name: String, tab: String, screens: int) -> void:
	main.show_sidebar_tab(tab)
	if tab == "overview":
		for card: Dictionary in SidebarOverviewPage.get_attention(main.cities[main.selected_city_index], main.town_sidebar.context):
			print("[CARD] %s | %d | %s | %d answers" % [file_name, int(card["priority"]), card["title"], (card["buttons"] as Array).size()])
	for _frame in range(6):
		await process_frame
	for step in range(screens):
		main.town_sidebar.scroll_to(600.0 * step)
		main.town_sidebar.dirty = true
		main.queue_redraw()
		for _frame in range(4):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png(output_dir.path_join("%s_%d.png" % [file_name, step]))
