extends SceneTree

# How far a town and its crown have come (TownAges, WorldAges), from a saved game (campaign.gd --keep): prints what every town of the
# player's reads, then pictures of Community and of the world map's panel.
#   scripts/dev/godot_run.ps1 tests/visual/ages_capture.gd -Windowed -ScriptArgs "<output_dir> save=<file>"

var folder: String = "user://ages"
var main: Node2D = null

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("save="):
			path = argument.trim_prefix("save=")
		else:
			folder = argument
	DirAccess.make_dir_recursive_absolute(folder)
	DisplayServer.window_set_size(Vector2i(1600, 1000))
	root.size = Vector2i(1600, 1000)
	var saved: Dictionary = SaveStore.new().read_state(path)
	main = load("res://scenes/main.tscn").instantiate()
	main.use_authored_world = bool(saved.get("authored_world", false))
	main.world_seed = int(saved.get("world_seed", 0))
	main.pending_save_state = saved
	root.add_child(main)
	await wait(60)
	main.simulation_clock.is_paused = true
	for city: City in main.cities:
		var state: Dictionary = TownAges.get_state(city)
		if state.is_empty():
			continue
		print("[AGES] %s, year %d, %d people, crown %s, rungs %s, knows %s" % [city.name, int(city.defense.front.get("year", -1)), TownQuarters.get_town_people(city), city.nation.get("name", "none"), state["rungs"], state["knows"]])
		for line: String in TownAges.get_card(city)["lines"]:
			print("[AGES]     %s" % line)
		for entry: Dictionary in city.settlement.chronicle:
			if str(entry["text"]).contains(" age of "):
				print("[AGES]     day %d: %s" % [entry["day"], entry["text"]])
	main.current_view = main.VIEW_CITY
	main.selected_city_index = main.cities.find(main.get_player_city())
	main.show_sidebar_tab("community")
	main.town_sidebar.expanded["community_How far the town has come"] = true
	main.town_sidebar.rebuild()
	for down: int in [1400]:
		main.town_sidebar.scroll_to(float(down))
		await wait(20)
		await picture("community_%d" % down)
	main.open_world_map()
	await wait(30)
	await picture("map_home")
	var shown: Dictionary = main.world_map_data.get_meta(WorldTowns.SHOWN, {})
	var crowns: Array = (shown.get("ages", {}) as Dictionary).keys()
	crowns.sort_custom(func(one: int, other: int) -> bool: return int(shown["ages"][one]["rung"]) > int(shown["ages"][other]["rung"]))
	for crown: int in crowns:
		print("[AGES] %s: %s" % [main.world_map_data.get_kingdom(crown).name, " ".join(WorldAges.get_lines(shown, crown))])
	if not crowns.is_empty():
		var capital: WorldMapData.Settlement = main.world_map_data.get_settlement(main.world_map_data.get_kingdom(crowns[0]).capital_settlement_id)
		main.world_map_view.select_region(capital.region_id)
		main.world_map_view.selected_settlement_id = capital.id
		main.world_map_view.focus_on(capital.position, 1.0)
		main.world_map_view.queue_redraw()
		await wait(30)
		await picture("map_capital")
	quit()

func wait(frames: int) -> void:
	for _frame: int in frames:
		await process_frame

func picture(name: String) -> void:
	await RenderingServer.frame_post_draw
	print("saved ", root.get_texture().get_image().save_png("%s/%s.png" % [folder, name]))
