extends "res://tests/visual/realm_capture.gd"

# A town the player doesn't rule, looked round from the world map (TownVisit), left in peace, after a sack one year on and five,
# and after hungry years (docs/FAMILY_TO_WORLD.md, FW3). Needs a window:
#
#   .\scripts\dev\godot_run.ps1 tests/visual/visit_capture.gd -Windowed -ScriptArgs "<output_dir>"

func run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	output_dir = args[0] if args.size() > 0 else "user://visit_capture"
	DirAccess.make_dir_recursive_absolute(output_dir)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1600, 1000))
	root.size = Vector2i(1600, 1000)
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.use_authored_world = false
	main.world_seed = 61
	root.add_child(main)
	for _frame in range(10):
		await process_frame
	# Any place a town can stand: the player needs one of their own to look out from.
	for region: WorldMapData.Region in main.world_map_data.regions:
		if region.cell_count == 0 or main.world_map_data.is_frozen_region(region):
			continue
		main.on_world_region_entry_requested(region.id)
		var deadline: int = Time.get_ticks_msec() + 20000
		while (main.region_founding_sites.is_empty() or main.is_neighbourhood_pending()) and Time.get_ticks_msec() < deadline:
			await process_frame
		if not main.region_founding_sites.is_empty() and main.set_pending_founding_tile(main.region_founding_sites[main.region_founding_sites.size() / 2]) and main.found_player_city_at_pending_site():
			break
	if not main.has_player_city():
		push_error("no town could be founded to look out from")
		quit(1)
		return
	main.simulation_clock.is_paused = true
	var world: WorldMapData = main.world_map_data
	var state: Dictionary = WorldWars.replay(world, 0, 12, {"living": true})
	WorldTowns.draw(world, state)
	main.world_calendar.total_days_elapsed = 12 * Calendar.DAYS_PER_YEAR
	var towns: Dictionary = (world.get_meta(WorldTowns.SHOWN) as Dictionary)["towns"]
	var near: Callable = func(people: float) -> int:
		var best: int = -1
		for id: int in towns:
			if int(towns[id]["empty"]) < 0 and world.get_settlement(id) != null and (best < 0 or absf(log(float(towns[id]["people"]) / people)) < absf(log(float(towns[best]["people"]) / people))):
				best = id
		return best
	var village: int = near.call(900.0)
	var city: int = near.call(10000.0)
	check(village >= 0 and city != village, "there is a village and a city to look at, of %d towns" % towns.size())
	if failed:
		quit(1)
		return
	print("  the village has %d people, the city %d" % [towns[village]["people"], towns[city]["people"]])
	main.open_world_map()
	var was: String = var_to_str(GameState.capture(main)["cities"]) if GameState.capture(main).has("cities") else ""
	var past: Array = (world.get_meta(WorldTowns.SHOWN) as Dictionary)["town_log"]
	for place: Array in [["village", village], ["city", city]]:
		var id: int = place[1]
		if id < 0:
			continue
		main.world_map_view.select_region(world.get_settlement(id).region_id)
		main.world_map_view.selected_settlement_id = id
		main.world_map_view.panel.queue_redraw()
		await shot("%s_on_the_map" % place[0])
		var kept: Array = past.duplicate(true)
		for look: Array in [["peace", "", 0], ["sacked_1", WorldTowns.SACK, 1], ["sacked_5", WorldTowns.SACK, 5], ["sacked_10", WorldTowns.SACK, 10], ["hungry_1", WorldTowns.HUNGER, 1]]:
			past.clear()
			past.append_array(kept.filter(func(entry: Dictionary) -> bool: return int(entry["town"]) != id))
			if look[1] != "":
				past.append({"year": 12 - int(look[2]), "town": id, "kind": look[1], "people": roundi(float(towns[id]["people"]) * 0.13), "to": -1, "name": towns[id]["name"], "to_name": ""})
			var began: int = Time.get_ticks_msec()
			main.visit_town(id)
			check(main.town_visit != null, "%s can be visited (%d ms)" % [look[0], Time.get_ticks_msec() - began])
			if main.town_visit == null:
				continue
			for _frame: int in 12:
				await process_frame
			main.town_visit.view.quarters_layer.finish_now()
			for _frame: int in 12:
				await process_frame
			await shot("%s_%s" % [place[0], look[0]])
			var plan: QuarterPlan = main.town_visit.view.quarters_layer.shown_plan
			if plan != null and not plan.centers.is_empty():
				main.town_visit.view.focus_on(plan.centers[0] * TownMapStyle.TILE, 3.8)
				await shot("%s_%s_near" % [place[0], look[0]])
			main.town_visit.closed.emit()
			await process_frame
		past.clear()
		past.append_array(kept)
	check(was == "" or was == var_to_str(GameState.capture(main)["cities"]), "the player's towns are as they were")
	main.regional_terrain.wait_for_tasks()
	quit(1 if failed else 0)
