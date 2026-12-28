extends SceneTree

# The opening as a new player meets it, for comparing with the owner's playtest of 2026-12-28 (docs/OPENING_PLAYTEST.md):
# the atlas, the regional map with the pointer on good, plain and bad ground, the founding window and its folded parts,
# the founding families, the first morning and the charter. Needs a window:
#
#   .\scripts\dev\godot_run.ps1 tests/visual/opening_capture.gd -Windowed -ScriptArgs "<output_dir> --world-seed=290568"
#   more arguments: size=1920x1080, region=<name>, only=atlas|region|founding|town

var output_dir: String = "user://opening_capture"
var region_name: String = "Heycliff Valley"
var window: Vector2i = Vector2i(1600, 900)
var only: String = ""
var main: Node2D = null

func _init() -> void:
	call_deferred("run")
	create_timer(300.0).timeout.connect(func() -> void: quit(1))

func run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("size="):
			window = Vector2i(int(arg.get_slice("=", 1).get_slice("x", 0)), int(arg.get_slice("x", 1)))
		elif arg.begins_with("region="):
			region_name = arg.trim_prefix("region=").replace("_", " ")
		elif arg.begins_with("only="):
			only = arg.trim_prefix("only=")
		elif not arg.begins_with("--"):
			output_dir = arg
	DirAccess.make_dir_recursive_absolute(output_dir)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(window)
	root.size = window
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for _frame in range(20):
		await process_frame
	var region: WorldMapData.Region = main.world_map_data.find_region_by_name(region_name)
	if region == null:
		for other: WorldMapData.Region in main.world_map_data.regions:
			if other.owner_kingdom_id < 0:
				region = other
				break
	print("Region: ", region.name)
	if wants("atlas"):
		await shoot("01_atlas")
		var view: WorldMapView = main.world_map_view
		view.select_region(region.id)
		await shoot("01_atlas_selected")
	main.on_world_region_entry_requested(region.id)
	var deadline: int = Time.get_ticks_msec() + 60000
	while (main.region_founding_sites.is_empty() or main.is_neighbourhood_pending() or main.first_sites.is_looking()) and Time.get_ticks_msec() < deadline:
		await process_frame
	var places: Array = main.first_sites.found
	print("Places: ", places.size())
	if wants("region"):
		await shoot("02_region")
		await point_at_tile(best_place())
		await shoot("02_region_recommended")
		await point_at_tile(main.region_founding_sites[main.region_founding_sites.size() / 2])
		await shoot("02_region_plain")
		var bad: Vector2i = find_bad(best_place())
		await point_at_tile(bad)
		await shoot("02_region_bad")
	# Looking at bad ground far off starts the search over; back to the first place, and wait for it.
	await point_at_tile(best_place())
	deadline = Time.get_ticks_msec() + 60000
	while main.first_sites.is_looking() and Time.get_ticks_msec() < deadline:
		await process_frame
	main.apply_region_action({"action": "choose_good_place", "tile": best_place()})
	for _frame in range(20):
		await process_frame
	print("Chosen: %s; %d water tiles, %d near the heart" % [main.first_sites.found[0]["kind"] if not main.first_sites.found.is_empty() else "ordinary ground", int(main.last_surveyed_site["water_tiles"]), int(main.last_surveyed_site["water_near"])])
	if wants("region"):
		await shoot("02_region_chosen")
	main.pointed_at = Vector2.INF
	main.apply_region_action({"action": "open_founding_dialog"})
	if wants("founding"):
		await shoot("03_founding")
		main.apply_region_action({"action": "founding_window", "unfold": "ways"})
		await shoot("03_founding_ways")
		main.apply_region_action({"action": "founding_window", "unfold": "survey"})
		await shoot("03_founding_survey")
		main.apply_region_action({"action": "founding_window", "unfold": "survey"})
		main.apply_region_action({"action": "choose_families_carefully"})
		await shoot("04_families")
		main.apply_region_action({"action": "choose_founding_trade", "household": main.pending_founders[0].id, "trade": "farm"})
		main.apply_region_action({"action": "choose_founding_trade", "household": main.pending_founders[1].id, "trade": "woodcutter"})
		main.apply_region_action({"action": "choose_founding_trade", "household": main.pending_founders[2].id, "trade": "toolmaker"})
		await shoot("04_families_chosen")
		main.apply_region_action({"action": "reset_founding_trades"})
	main.apply_region_action({"action": "found_player_city"})
	if wants("town"):
		for _frame in range(30):
			await process_frame
		await shoot("05_first_morning")
		main.apply_city_action({"action": "toggle_expand", "id": "first_food"})
		main.town_sidebar.expanded["first_food"] = true
		main.town_sidebar.dirty = true
		await shoot("05_first_morning_food")
		main.town_sidebar.scroll_to_heading("Settlement")
		await shoot("05_first_morning_down")
		main.apply_city_action({"action": "open_charter"})
		await shoot("06_charter")
		var town: City = main.cities[main.selected_city_index]
		for aim: String in TownCharter.get_offers(town).slice(0, 2):
			main.apply_city_action({"action": "charter", "do": "choose", "aim": aim})
		await shoot("06_charter_chosen")
		main.apply_city_action({"action": "charter", "do": "swear"})
		await shoot("06_charter_sealed")
		main.apply_city_action({"action": "close_charter"})
		for tab: String in ["families", "community"]:
			main.show_sidebar_tab(tab)
			await shoot("07_" + tab)
	main.regional_terrain.wait_for_tasks()
	quit()

# Asked again each time: the tiles are counted from the neighbourhood's corner, which moves with the camera.
func best_place() -> Vector2i:
	var found: Array = main.first_sites.found
	return found[0]["tile"] if not found.is_empty() else main.region_founding_sites[0]

func wants(part: String) -> bool:
	return only == "" or only == part

func point_at_tile(tile: Vector2i) -> void:
	main.region_map_view.focus_on_global_tile(Vector2(main.local_to_global_tile(tile)) + Vector2(0.5, 0.5), main.region_map_view.zoom)
	await process_frame
	main.pointed_at = main.region_map_to_screen((Vector2(tile) + Vector2(0.5, 0.5)) * main.TILE_SIZE)
	var until: int = Time.get_ticks_msec() + 500
	while Time.get_ticks_msec() < until:
		await process_frame

func find_bad(near: Vector2i) -> Vector2i:
	for reach: int in range(1, 40):
		for tile: Vector2i in [near + Vector2i(reach, 0), near + Vector2i(0, reach), near - Vector2i(reach, 0), near - Vector2i(0, reach)]:
			if main.is_known_land(tile) and not main.is_valid_founding_tile(tile):
				return tile
	return near

func shoot(file_name: String) -> void:
	for _frame in range(8):
		main.queue_redraw()
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(output_dir.path_join(file_name + ".png"))
