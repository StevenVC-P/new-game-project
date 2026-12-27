extends SceneTree

# Screenshots of a town the nation holds becoming one the player lives in (TakenTown): the card that offers it, its own
# map and pages, and the regional map around it on the far side of the world. Needs a window:
#
#   .\scripts\dev\godot_run.ps1 tests/visual/taken_town_capture.gd -Windowed -ScriptArgs "<output_dir>"

var output_dir: String = "user://taken_town_capture"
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
	await frames(10)
	main.on_world_region_entry_requested(main.world_map_data.find_region_by_name("Highmoor").id)
	var deadline: int = Time.get_ticks_msec() + 20000
	while (main.region_founding_sites.is_empty() or main.is_neighbourhood_pending()) and Time.get_ticks_msec() < deadline:
		await process_frame
	main.set_pending_founding_tile(main.region_founding_sites[0])
	main.pending_founding_compact = EconomyBalance.DEFAULT_COMPACT_PRESET
	main.found_player_city_at_pending_site()
	main.simulation_clock.is_paused = true
	for day in range(35):
		main.run_simulation_day()
	var seat: City = main.get_player_city()
	var world: WorldMapData = main.world_map_data
	var far: Array = world.settlements.duplicate()
	far.sort_custom(func(a: WorldMapData.Settlement, b: WorldMapData.Settlement) -> bool: return Vector2(main.regional_terrain.settlement_tile(a)).distance_to(Vector2(seat.global_site)) < Vector2(main.regional_terrain.settlement_tile(b)).distance_to(Vector2(seat.global_site)))
	var held: Array = []
	for pick: Array in [[far.back(), 14200], [far[1], 910]]:
		var settlement: WorldMapData.Settlement = pick[0]
		var folk: Dictionary = {WorldPeoples.get_of_region(world, settlement.region_id): 0.8, WorldPeoples.get_of_region(world, far[0].region_id): 0.2}
		held.append({"id": settlement.id, "name": settlement.name, "people": pick[1], "food": 1.0, "craft": 0.35, "folk": folk, "counts": WorldPeoples.mix(world, folk), "port": settlement.is_port, "how": TakenTown.WON if held.is_empty() else TakenTown.PEACEFUL})
	seat.defense.front[TakenTown.HELD] = held
	TakenTown.offer_one(seat)
	main.show_sidebar_tab("overview")
	await shoot("offer")
	main.take_town(int(held[0]["id"]))
	await frames(150)
	await shoot("town_map")
	await pages("taken", ["overview", "families"], 2)
	for day in range(60):
		main.run_simulation_day()
	await pages("later", ["overview"], 2)
	var town: City = main.cities[main.selected_city_index]
	await ask_the_city(town)
	main.enter_regional_map_at(main.regional_terrain.tile_center_to_world(town.global_site), 1.0, Vector2(-1.0, -1.0))
	await frames(90)
	await shoot("region")
	main.regional_terrain.wait_for_tasks()
	quit()

# What a city asks (CitySay, CityBread): its first card, a quarter that barred its gates, and the pages after.
func ask_the_city(town: City) -> void:
	print("[CAPTURE] %s: stage %d, %d people, asked %s" % [town.name, town.settlement.stage, TownQuarters.get_town_people(town), str(CitySay.get_state(town).get("asked", "never"))])
	CitySay.act(town, {"do": "say", "way": "old_town"})
	for quarter: Dictionary in TownQuarters.get_list(town).slice(0, 1):
		for cohort: Dictionary in quarter["cohorts"].values():
			cohort["trust"] = -2.4 * TownQuarters.count_families(cohort)
		CitySay.own_state(town)["sour"][str(quarter["id"])] = EconomyBalance.SAY_SOUR_MONTHS
	CitySay.watch(town, CitySay.own_state(town))
	await pages("risen", ["overview", "community"], 3)
	town.settlement.stage = SettlementStage.GREAT_CITY
	CitySay.act(town, {"do": "grant"})
	await pages("great", ["overview"], 1)
	CityBread.act(town, {"way": "merchants"})
	for day in range(31):
		main.run_simulation_day()
	await pages("fed", ["community"], 2)

func frames(count: int) -> void:
	for _frame in range(count):
		await process_frame

func shoot(shot_name: String) -> void:
	main.queue_redraw()
	await frames(8)
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(output_dir.path_join("%s.png" % shot_name))

func pages(shot_name: String, tabs: Array, steps: int) -> void:
	for tab: String in tabs:
		main.show_sidebar_tab(tab)
		for step in range(steps):
			main.town_sidebar.scroll_to(700.0 * step)
			main.town_sidebar.dirty = true
			await shoot("%s_%s_%d" % [shot_name, tab, step])
