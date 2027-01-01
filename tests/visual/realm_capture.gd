extends SceneTree

# Screenshots of sending settlers, choosing where they go, the new town and the realm's page, in the real game
# (docs/REALM.md, R2 and R3), of its people asking for another keeper and of fighters sent to it (R5 and R6), through the actions the buttons send; and that a realm of two saves and loads. Needs a
# window:
#
#   .\scripts\dev\godot_run.ps1 tests/visual/realm_capture.gd -Windowed -ScriptArgs "<output_dir>"

const GameState = preload("res://scripts/persistence/game_state.gd")

var output_dir: String = "user://realm_capture"
var main: Node2D = null
var failed: bool = false

func _init() -> void:
	call_deferred("run")
	# A script error would otherwise leave the window open.
	create_timer(300.0).timeout.connect(func() -> void: quit(1))

func check(ok: bool, message: String) -> void:
	print("[REALM] ", "ok    " if ok else "FAILED ", message)
	failed = failed or not ok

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
	main.set_pending_founding_tile(main.region_founding_sites[main.region_founding_sites.size() / 2])
	main.pending_founding_compact = EconomyBalance.DEFAULT_COMPACT_PRESET
	main.apply_region_action({"action": "found_player_city"})
	main.simulation_clock.is_paused = true
	var town: City = main.cities[main.selected_city_index]
	WholeWorld.turn_on(town)
	# A town of sixteen, some with nothing to keep them.
	while town.households.size() < 16:
		var household: Household = Household.new(town.get_next_household_id(), -1, Household.WORK_PREF_NEUTRAL, 4)
		household.working_adults = 2
		household.young_children = 2
		household.origin_household_id = household.id
		household.set_values(town.households[household.id % 6].values.duplicate(true))
		HouseholdCharacter.ensure(town, household)
		town.households.append(household)
	town.add_resource("food", 9000)
	town.add_resource("wood", 600)
	town.add_resource("tools", 60)
	for day in range(30):
		main.run_simulation_day()
	await page("settlers", "community")
	var leaders: Array[Household] = DaughterTown.get_leaders(town)
	check(not leaders.is_empty(), "someone would lead settlers")
	if leaders.is_empty():
		quit(1)
		return
	print("[REALM] ", DaughterTown.get_why_not(town, leaders[0]), DaughterTown.describe_party(town, leaders[0]))
	var before: int = town.households.size()
	main.apply_city_action({"action": "send_settlers", "id": leaders[0].id})
	check(main.is_choosing_site() and not main.region_founding_sites.is_empty(), "the map offers %d sites" % main.region_founding_sites.size())
	await shot("choosing")
	# The nearest site to the first town.
	var sites: Array = main.region_founding_sites.duplicate()
	sites.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return Vector2(a).distance_to(town.tile) < Vector2(b).distance_to(town.tile))
	check(main.set_pending_founding_tile(sites[0]), "a site can be chosen")
	main.founding_dialog.open()
	await shot("dialog")
	main.apply_region_action({"action": "found_player_city"})
	check(main.cities.size() > 1 and main.pending_settlers.is_empty(), "the second town is founded")
	var made: City = main.cities[main.selected_city_index]
	check(made != town and town.households.size() == before - made.households.size(), "%s: %d families, %d left behind" % [made.name, made.households.size(), town.households.size()])
	for day in range(95):
		main.run_simulation_day()
	check(not made.households.is_empty() and not made.buildings.is_empty(), "it lives: %d people, %d buildings" % [made.get_total_population(), made.buildings.size()])
	main.apply_city_action({"action": "realm", "do": "dues", "dues": "light"})
	check(made.realm["dues"] == "light", "its dues can be set")
	await page("new_town", "community")
	await page("new_town_trade", "trade")
	# Its families ask for another keeper, and a band is on the road to it (R5 and R6), as if both had come about.
	var other: Household = TownSteward.get_candidates(made).front()
	made.steward["claim"] = {"id": other.id, "until": made.construction.day + EconomyBalance.CLAIM_WAITS}
	made.steward["claims"] = 1
	made.defense.raid_day = made.construction.day + 8
	made.defense.raid_strength = 3
	made.defense.raid_kind = "outlaws"
	main.auto_pause_decisions = true
	main.simulation_clock.is_paused = false
	main.run_simulation_day()
	check(main.simulation_clock.is_paused, "a town in danger stops the clock")
	await page("asked_and_threatened", "overview")
	main.selected_city_index = main.cities.find(town)
	await page("old_town", "overview")
	var calls: Array[Dictionary] = RealmGuard.get_warnings(town)
	check(not calls.is_empty() and not (calls[0]["buttons"] as Array).is_empty(), "the first town can send fighters: %s" % [calls])
	if not calls.is_empty() and not (calls[0]["buttons"] as Array).is_empty():
		main.apply_city_action(calls[0]["buttons"][0]["action"])
	check(not RealmGuard.get_guests(made).is_empty(), "they have gone")
	main.selected_city_index = main.cities.find(made)
	main.apply_city_action({"action": "town_steward", "do": "claim_yes"})
	check(TownSteward.get_keeper(made) == other, "the town has the keeper it asked for")
	await page("answered", "overview")
	for day in range(12):
		main.run_simulation_day()
	check(RealmGuard.get_guests(made).is_empty() and (town.realm.get("lent", []) as Array).is_empty(), "and the fighters are home: %s" % [town.realm.get("tale", {})])
	main.apply_city_action({"action": "town_steward", "do": "grant_town"})
	check(KeeperClaims.get_grant(made) == KeeperClaims.TOWN, "the town names its own keeper now")
	await page("granted", "community")
	main.selected_city_index = main.cities.find(town)
	await page("home_again", "overview")
	main.try_return_to_region(Vector2.ZERO)
	await shot("realm_map")
	var state: Dictionary = bytes_to_var(var_to_bytes(GameState.capture(main)))
	var held: Array = main.cities.filter(func(city: City) -> bool: return city.is_player_city()).map(tell)
	check(GameState.restore(main, state) == "", "a realm of two loads")
	check(held == main.cities.filter(func(city: City) -> bool: return city.is_player_city()).map(tell), "as it was saved: %s" % [held])
	main.regional_terrain.wait_for_tasks()
	quit(1 if failed else 0)

func tell(city: City) -> String:
	return "%s, %d people, %s, %s" % [city.name, city.get_total_population(), Realm.describe_bond(city), Realm.describe_reach(city)]

func page(file_name: String, tab: String) -> void:
	main.show_sidebar_tab(tab)
	for _frame in range(6):
		await process_frame
	for step in range(5):
		main.town_sidebar.scroll_to(600.0 * step)
		main.town_sidebar.dirty = true
		await shot("%s_%d" % [file_name, step])

func shot(file_name: String) -> void:
	main.queue_redraw()
	for _frame in range(5):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(output_dir.path_join(file_name + ".png"))
