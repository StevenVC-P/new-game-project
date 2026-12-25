extends SceneTree

# Screenshots of how a town lives in the real game: family names, ways of life, halls and what they're for,
# borrowing and the player's other towns. Needs a window:
#
#   .\scripts\dev\godot_run.ps1 tests/visual/town_life_capture.gd -Windowed -ScriptArgs "<output_dir>"

var output_dir: String = "user://town_life_capture"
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
	main.apply_region_action({"action": "toggle_whole_world"})
	main.apply_region_action({"action": "open_founding_dialog"})
	await shot("founding")
	main.apply_region_action({"action": "found_player_city"})
	main.simulation_clock.is_paused = true
	var town: City = main.cities[main.selected_city_index]
	# The goods lines, and stores as a grown town might hold them; its other town is made up.
	print("[LIFE] the whole world is on: %s" % WholeWorld.is_on(town))
	for good: String in ["books", "furniture", "candles", "buckets", "soap", "ale", "casks", "leather", "spears", "carved_goods"]:
		town.resources[good] = 60
	town.resources["food"] = int(town.resources["food"]) + 3000
	for day in range(62):
		main.run_simulation_day()
	if town.buildings.is_empty():
		push_error("Nothing was built")
		quit(1)
		return
	town.add_building(Building.new(-1, Building.BUILDING_MEETING_HALL, town.buildings[0].tile + Vector2i(6, 0)))
	town.trade.sisters["towns"] = [{"key": "1,1", "name": "Westerholt", "days": 9, "people": 41, "lacks": ["food", "tools"], "spares": ["food"], "buys": true}]
	print("[LIFE] families %s, nation %s" % [town.households.map(func(h: Household) -> String: return town.get_household_label(h.id)), town.nation.get("name", "none")])
	await pages("plain")
	town.defense.set_training({"hall": TownHalls.get_halls(town)[0].id, "for": "school"})
	town.defense.set_training({"lend": "merchants:food"})
	for day in range(31):
		main.run_simulation_day()
	print("[LIFE] halls %s" % [TownHalls.get_table(town)])
	await pages("school")
	# Two great families at feud, made of the founders.
	for index in range(town.households.size()):
		town.households[index].origin_household_id = town.households[index % 2].id
	for index in [0, 2]:
		HouseholdMemory.touch_tie(town, town.households[index], town.households[index + 1], -3, "a quarrel")
		HouseholdMemory.touch_tie(town, town.households[index + 1], town.households[index], -3, "a quarrel")
	for day in range(31):
		main.run_simulation_day()
	print("[LIFE] great %s" % [town.product_lines.get("great", {})])
	await pages("great")
	main.regional_terrain.wait_for_tasks()
	quit()

func pages(shot_name: String) -> void:
	for tab: String in ["overview", "families", "community", "trade"]:
		main.show_sidebar_tab(tab)
		for step in range(4):
			main.town_sidebar.scroll_to(700.0 * step)
			main.town_sidebar.dirty = true
			main.queue_redraw()
			await shot("%s_%s_%d" % [shot_name, tab, step])

func shot(file_name: String) -> void:
	main.queue_redraw()
	for _frame in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(output_dir.path_join(file_name + ".png"))
