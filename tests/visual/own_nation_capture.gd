extends SceneTree

# Screenshots of battles, the crown and a nation of the player's own in the real game (OwnNation, TownFront):
# the offer, the garrison marching, and the nation's cards and laws once it is won. Needs a window:
#
#   .\scripts\dev\godot_run.ps1 tests/visual/own_nation_capture.gd -Windowed -ScriptArgs "<output_dir>"

var output_dir: String = "user://own_nation_capture"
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
	var middle: Vector2 = Vector2(main.region_map_size) * 0.5
	var sites: Array = main.region_founding_sites.filter(func(tile: Vector2i) -> bool: return main.get_kingdom_holding_tile(tile) != null)
	sites.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return Vector2(a).distance_to(middle) < Vector2(b).distance_to(middle))
	main.set_pending_founding_tile(sites[0])
	main.pending_founding_compact = EconomyBalance.DEFAULT_COMPACT_PRESET
	main.found_player_city_at_pending_site()
	main.simulation_clock.is_paused = true
	var town: City = main.cities[main.selected_city_index]
	town.defense.battles = true
	for day in range(40):
		main.run_simulation_day()
	print("[OWN] families %d, bar '%s', nation %s" % [town.households.size(), OwnNation.get_bar(town), town.nation.get("name", "none")])
	# A town this young has too few families: neighbours are copied in to stand for a grown one.
	town.realm["people"] = EconomyBalance.OWN_NATION_PEOPLE
	while town.households.size() < 8:
		var more: Household = GameState.restore_city(str_to_var(var_to_str(GameState.capture_city(town)))).households[0]
		more.id = 9000 + town.households.size()
		town.households.append(more)
	await pages("offer")
	town.defense.set_training({"declare": "bronze"})
	print("[OWN] besieged %s" % TownFront.is_besieged(town))
	await pages("garrison")
	if TownFront.is_besieged(town):
		TownFront.end_siege(town, true, true)
		town.defense.end_raid()
	for day in range(31):
		main.run_simulation_day()
	print("[OWN] ruled %s, seat %s, %s, neighbours %s" % [OwnNation.is_ruled(town), OwnNation.is_seat(town), town.nation.get("name", ""), town.defense.front.get("neighbours", [])])
	if not OwnNation.is_ruled(town):
		push_error("No nation was founded")
		quit(1)
		return
	await pages("nation")
	town.defense.set_training({"law": "duty"})
	while OwnNation.is_new(town):
		main.run_simulation_day()
	town.defense.set_training({"plan": "war:%d" % int((town.defense.front["neighbours"] as Array).back()["id"])})
	town.defense.set_training({"plan": "fighters"})
	await pages("war")
	for day in range(400):
		main.run_simulation_day()
	print("[OWN] a year on: ruled %s, %s, lands %s, news %s" % [OwnNation.is_ruled(town), town.nation.get("name", ""), town.defense.front.get("lands", 0), town.defense.front["news"]])
	await pages("year_on")
	main.regional_terrain.wait_for_tasks()
	quit()

func pages(shot_name: String) -> void:
	for tab: String in ["overview", "community", "trade"]:
		main.show_sidebar_tab(tab)
		for step in range(3):
			main.town_sidebar.scroll_to(700.0 * step)
			main.town_sidebar.dirty = true
			main.queue_redraw()
			for _frame in range(4):
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_viewport().get_texture().get_image().save_png(output_dir.path_join("%s_%s_%d.png" % [shot_name, tab, step]))
