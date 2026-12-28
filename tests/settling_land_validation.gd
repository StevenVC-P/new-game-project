extends SceneTree

# Settlers found a town beyond the first town's own country (SettlingLand, main.look_farther): the land there is offered
# and read as it is near home; how far they can go is the food the town can send; the food is gone; the town lives, is
# saved, and its land is what was surveyed; nothing of the far land is left behind. A game saved while they wait has them at
# home again; one saved with a far town, and with a meeting of the towns unanswered (RealmTies), plays on as it would have.

const MainScript = preload("res://scripts/main.gd")
const GameState = preload("res://scripts/persistence/game_state.gd")

var failures: int = 0

func _init() -> void:
	call_deferred("run")

func check(passed: bool, what: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", what])
	if not passed:
		push_error("FAILED: " + what)
	failures += 0 if passed else 1

func load_game(state: Dictionary) -> Node:
	var game: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	game.use_authored_world = true
	game.world_seed = int(state["world_seed"])
	game.pending_save_state = bytes_to_var(var_to_bytes(state))
	root.add_child(game)
	for _frame in range(10):
		await process_frame
	game.wait_for_neighbourhood_job()
	return game

func run() -> void:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.use_authored_world = true
	root.add_child(main)
	for _frame in range(10):
		await process_frame
	main.on_world_region_entry_requested(main.world_map_data.find_region_by_name("Highmoor").id)
	main.wait_for_neighbourhood_job()
	main.set_pending_founding_tile(main.region_founding_sites[main.region_founding_sites.size() / 2])
	main.pending_founding_compact = EconomyBalance.DEFAULT_COMPACT_PRESET
	main.apply_region_action({"action": "found_player_city"})
	var town: City = main.cities[main.selected_city_index]
	while town.households.size() < 16:
		var household: Household = Household.new(town.get_next_household_id(), -1, Household.WORK_PREF_NEUTRAL, 4)
		household.working_adults = 2
		household.young_children = 2
		household.origin_household_id = household.id
		household.set_values(town.households[household.id % 6].values.duplicate(true))
		town.households.append(household)
	for household: Household in town.households.slice(0, 5):
		household.house_building_id = -1
		household.value_strengths = {"daring": 1}
	town.add_resource("food", 400)
	town.add_resource("wood", 600)
	town.add_resource("tools", 60)
	var leader: Household = DaughterTown.get_leaders(town)[0]
	check(DaughterTown.get_why_not(town, leader) == "", "a town of sixteen can send settlers: " + DaughterTown.get_why_not(town, leader))
	var short_way: float = DaughterTown.get_reach(town, leader)
	town.add_resource("food", 9000)
	check(DaughterTown.get_reach(town, leader) > short_way, "a town with more put by can send them farther: %.0f tiles, then %.0f" % [short_way, DaughterTown.get_reach(town, leader)])

	main.send_settlers(leader.id)
	check(main.far_land == null and main.region_founding_sites.all(func(site: Vector2i) -> bool: return main.is_inside_map(site.x, site.y)), "they look at their own country first")
	var far: Array = []
	for step: int in 8:
		main.look_farther(main.regional_terrain.wrap_tile(town.global_site + Vector2i(Vector2.RIGHT.rotated(step * PI / 4.0) * Vector2(MainScript.NEIGHBOURHOOD_SIZE) * 0.9)))
		far = main.region_founding_sites.filter(func(site: Vector2i) -> bool: return main.is_far_land(site))
		if not far.is_empty():
			break
	check(not far.is_empty(), "and then beyond it: %d places" % far.size())
	if far.is_empty():
		quit(1)
		return
	check(far.all(func(site: Vector2i) -> bool: return main.cities.all(func(city: City) -> bool: return city.tile.distance_to(Vector2(site)) >= MainScript.MIN_CITY_DISTANCE)), "none by another town")
	far.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return Vector2(a).distance_to(town.tile) > Vector2(b).distance_to(town.tile))
	var site: Vector2i = far[0]
	var days: int = DaughterTown.get_days_out(Vector2(site).distance_to(town.tile))
	main.settlers_reach = 50.0
	check(main.get_founding_tile_invalid_reason(site).contains("days on the road") and not main.set_pending_founding_tile(site), "too far without food: " + main.get_founding_tile_invalid_reason(site))
	main.refresh_founding_sites()
	check(main.set_pending_founding_tile(site) and main.has_pending_founding_tile(), "the farthest can be chosen, %d days off" % days)
	var surveyed: Array = main.pending_local_map
	check(surveyed.size() > 0 and main.pending_site_profile != null and main.pending_site_survey.size() >= 4, "and is surveyed")
	var waiting: Node = await load_game(GameState.capture(main))
	check(waiting.pending_settlers.is_empty() and waiting.far_land == null and GameState.capture_city(waiting.cities[main.selected_city_index]) == GameState.capture_city(town), "saved while they wait, they are at home and nothing is spent")
	waiting.free()
	var needed: int = DaughterTown.get_road_food(town, DaughterTown.get_party(town, leader), days)
	var before: int = int(town.resources["food"])
	var given: int = int(DaughterTown.get_from_stores(town, DaughterTown.get_party(town, leader))["food"])
	var roads: int = main.roads.size()
	check(main.found_daughter_town(), "they found it")
	var made: City = main.cities[main.selected_city_index]
	check(needed > 0 and before - int(town.resources["food"]) >= needed + given, "%d food was eaten on the way" % needed)
	check(made.global_site == main.local_to_global_tile(site) and made.local_map.size() == surveyed.size(), "it stands where they chose")
	check(main.far_land == null and main.roads.size() == roads and not main.is_choosing_site(), "the map lets the far land go")
	check(made.trade.partner_name != "", "it knows a town to trade with: " + made.trade.partner_name)
	for _day in range(70):
		main.run_simulation_day()
	check(made.households.size() >= 3 and made.buildings.size() + made.construction.projects.size() > 0, "it lives and builds: %d families" % made.households.size())
	var again: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(made))))
	check(again.global_site == made.global_site and again.tile == made.tile, "it is saved where it is")
	town.realm["ties"] = {"way": RealmTies.MEETING, "since": town.construction.day, "met": town.construction.day, "free_until": town.construction.day + 60,
		"ask": {"what": RealmTies.DUES, "key": SisterTowns.get_key(made), "town": made.name, "day": town.construction.day, "answer": ""}}
	made.realm["dues"] = Realm.HEAVY
	var loaded: Node = await load_game(GameState.capture(main))
	for day in range(100):
		if day == 40:
			for game: Node in [main, loaded]:
				Realm.act(game.cities[main.cities.find(town)], {"do": "ties_answer", "answer": RealmTies.GRANT})
		main.run_simulation_day()
		loaded.run_simulation_day()
	check(not RealmTies.get_state(town).has("ask") and made.realm.get("dues_free", false), "the towns had their answer")
	var apart: Array = range(main.cities.size()).filter(func(index: int) -> bool: return GameState.capture_city(main.cities[index]) != GameState.capture_city(loaded.cities[index]))
	check(apart.is_empty(), "a hundred days on, the loaded game is the same in every town: apart in %s" % [apart])
	loaded.free()
	print("settling_land_validation: %s" % ("ok" if failures == 0 else "%d failures" % failures))
	quit(1 if failures > 0 else 0)
