extends SceneTree

# Screenshots of other nations in the real game (ForeignAffairs): the crowns met, an offer being put together, the
# envoy away, home with a treaty and an ask waiting, and a word broken. Needs a window:
#
#   .\scripts\dev\godot_run.ps1 tests/visual/foreign_capture.gd -Windowed -ScriptArgs "<output_dir>"

var output_dir: String = "user://foreign_capture"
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
	WholeWorld.turn_on(town)
	for day in range(40):
		main.run_simulation_day()
	print("[OWN] families %d, bar '%s', nation %s" % [town.households.size(), OwnNation.get_bar(town), town.nation.get("name", "none")])
	# A town this young has too few families: neighbours are copied in to stand for a grown one.
	town.realm["people"] = EconomyBalance.OWN_NATION_PEOPLE
	while town.households.size() < 8:
		var more: Household = GameState.restore_city(str_to_var(var_to_str(GameState.capture_city(town)))).households[0]
		more.id = 9000 + town.households.size()
		town.households.append(more)
	town.defense.set_training({"declare": "bronze"})
	print("[OWN] besieged %s" % TownFront.is_besieged(town))
	if TownFront.is_besieged(town):
		TownFront.end_siege(town, true, true)
		town.defense.end_raid()
	for day in range(31):
		main.run_simulation_day()
	if not OwnNation.is_seat(town):
		push_error("No nation was founded")
		quit(1)
		return
	print("[ABROAD] crowns %s" % str(ForeignAffairs.get_crowns(town).values().map(func(crown: Dictionary) -> String: return "%s %s %d" % [crown["name"], crown["character"], roundi(ForeignAffairs.get_regard(crown))])))
	await pages("met")
	town.resources[NationCoin.COIN] = 900
	town.resources["food"] = 4000
	# The one that thinks best of it, through the page's own buttons.
	var crowns: Array = ForeignAffairs.get_crowns(town).values()
	crowns.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return ForeignAffairs.get_regard(a) > ForeignAffairs.get_regard(b))
	var crown: Dictionary = crowns[0]
	crown["regard"] = maxf(60.0, ForeignAffairs.get_regard(crown))
	press({"do": "draft", "to": int(crown["id"]), "what": "trade"})
	await pages("offer")
	press({"do": "gift", "size": 1})
	press({"do": "send"})
	await pages("away")
	var waited: int = 0
	while not (town.defense.front["abroad"] as Dictionary).is_empty() and waited < 200:
		main.run_simulation_day()
		waited += 1
	for day in range(31):
		main.run_simulation_day()
	print("[ABROAD] home after %d days: %s" % [waited, town.defense.front["foreign_news"]])
	crown = ForeignAffairs.get_crown(town, int(crown["id"]))
	crown["ask"] = {"kind": "food", "amount": 300, "day": town.construction.day + 30}
	await pages("home")
	press({"do": "ask", "to": int(crown["id"]), "yes": true})
	press({"do": "break", "to": int(crown["id"])})
	crown["regard"] = 8.0
	await pages("broken")
	main.regional_terrain.wait_for_tasks()
	quit()

func press(option: Dictionary) -> void:
	option["action"] = "foreign"
	main.apply_city_action(option)

func pages(shot_name: String) -> void:
	for tab: String in ["overview", "community", "trade"]:
		main.show_sidebar_tab(tab)
		for step in range(4):
			main.town_sidebar.scroll_to(700.0 * step)
			main.town_sidebar.dirty = true
			main.queue_redraw()
			for _frame in range(4):
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_viewport().get_texture().get_image().save_png(output_dir.path_join("%s_%s_%d.png" % [shot_name, tab, step]))
