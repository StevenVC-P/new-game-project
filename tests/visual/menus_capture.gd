extends SceneTree

# Every page of the town's panel as a player meets it, for the menu review (docs/MENU_REVIEW.md): a new camp some days in,
# its families' pages, then the same town grown. Needs a window:
#
#   .\scripts\dev\godot_run.ps1 tests/visual/menus_capture.gd -Windowed -ScriptArgs "<output_dir> --world-seed=290568"
#   more arguments: size=1920x1080, days=5, grown=720, only=evening

var output_dir: String = "user://menus_capture"
var window: Vector2i = Vector2i(1920, 1080)
var days: int = 5
var grown: int = 720
var only: String = ""
var main: Node2D = null

func _init() -> void:
	call_deferred("run")
	create_timer(900.0).timeout.connect(func() -> void: quit(1))

func run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("size="):
			window = Vector2i(int(arg.get_slice("=", 1).get_slice("x", 0)), int(arg.get_slice("x", 1)))
		elif arg.begins_with("days="):
			days = int(arg.trim_prefix("days="))
		elif arg.begins_with("grown="):
			grown = int(arg.trim_prefix("grown="))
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
	var region: WorldMapData.Region = null
	for other: WorldMapData.Region in main.world_map_data.regions:
		if region == null and other.owner_kingdom_id < 0:
			region = other
	main.on_world_region_entry_requested(region.id)
	var deadline: int = Time.get_ticks_msec() + 60000
	while (main.region_founding_sites.is_empty() or main.is_neighbourhood_pending() or main.first_sites.is_looking()) and Time.get_ticks_msec() < deadline:
		await process_frame
	main.set_pending_founding_tile(main.first_sites.found[0]["tile"] if not main.first_sites.found.is_empty() else main.region_founding_sites[0])
	main.apply_region_action({"action": "found_player_city"})
	main.simulation_clock.is_paused = true
	for _frame in range(30):
		await process_frame
	var town: City = main.cities[main.selected_city_index]
	main.open_evening()
	for act: Dictionary in [{}, {"do": "send", "household": town.households[0].id}, {"do": "next"}, {"do": "priority", "priority": "housing"}, {"do": "priority", "priority": "cooperation"},
			{"do": "next"}, {"do": "how", "how": "ask"}, {"do": "how", "how": "buy"}, {"do": "how", "how": "levy"}, {"do": "next"}]:
		main.evening_window.act(act)
		await shoot("00_evening_%s_%s" % [main.evening_window.get_scene(), act.get("priority", act.get("how", act.get("do", "")))])
	main.evening_window.close()
	if only == "evening":
		main.regional_terrain.wait_for_tasks()
		quit()
		return
	await shoot("00_first_morning")
	live(days)
	await pages("camp", town)
	live(grown)
	print("Grown: %d families" % town.households.size())
	await pages("grown", town)
	main.regional_terrain.wait_for_tasks()
	quit()

# Days as the game lives them, so the calendar and the town agree.
func live(count: int) -> void:
	for _day in range(count):
		main.begin_day()
		main.finish_day()

func pages(stage: String, town: City) -> void:
	var sidebar: TownSidebar = main.town_sidebar
	for entry: Dictionary in sidebar.get_tabs():
		sidebar.close_household()
		main.show_sidebar_tab(entry["id"])
		sidebar.scroll_to(0.0)
		await shoot("%s_%s" % [stage, entry["id"]])
		sidebar.rebuild()
		if sidebar.get_max_scroll() > 60.0:
			sidebar.scroll_to(sidebar.get_view_bottom() - TownSidebar.HEADER_HEIGHT - 40.0)
			await shoot("%s_%s_down" % [stage, entry["id"]])
	for home: bool in [false, true]:
		for building: Building in town.buildings:
			if building.is_house() == home and not building.is_store():
				main.city_building_overlay.inspected_building_index = building.id
				await shoot("%s_card_%s" % [stage, "home" if home else "work"])
				break
	main.city_building_overlay.clear()
	main.show_sidebar_tab(TownSidebar.TAB_FAMILIES)
	for family: Household in town.households:
		if family.initiative_note.contains("(") or family == town.households.back():
			sidebar.focus_household(family.id)
			break
	await shoot(stage + "_family")
	for section: String in ["skills", "beliefs", "neighbours", "stores", "history"]:
		sidebar.expanded["family_" + section] = true
	sidebar.expanded["family_why_0"] = true
	sidebar.rebuild()
	sidebar.scroll_to(430.0)
	await shoot(stage + "_family_open")
	sidebar.expanded.clear()
	sidebar.close_household()

func shoot(shot_name: String) -> void:
	main.town_sidebar.dirty = true
	main.queue_redraw()
	for _frame in range(5):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(output_dir.path_join(shot_name + ".png"))
	print("[CAPTURE] ", shot_name)
