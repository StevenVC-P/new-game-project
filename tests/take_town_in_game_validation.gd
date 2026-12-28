extends SceneTree

# A town taken in the real game (main.take_town): one near by and one on the far side of the world. Each is opened on
# its own ground, lives beside the seat, and a saved game with them in it plays on as the first would have.

const MainScript: GDScript = preload("res://scripts/main.gd")
const DAYS_BEFORE: int = 40
const DAYS_AFTER: int = 40

var failures: int = 0

func _init() -> void:
	call_deferred("run")

func check(passed: bool, what: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", what])
	if not passed:
		failures += 1
		push_error("FAILED: " + what)

func run() -> void:
	root.size = Vector2i(1600, 900)
	var main: Node2D = await make_main({"world_seed": 61, "pending_founding_compact": EconomyBalance.DEFAULT_COMPACT_PRESET})
	await found(main)
	var seat: City = main.get_player_city()
	for _day in range(DAYS_BEFORE):
		main.run_simulation_day()
	check(not seat.nation.is_empty() and not seat.defense.front.is_empty(), "the seat has a crown and a front")

	var home: Vector2i = seat.global_site
	var lands: Array = main.world_map_data.settlements.duplicate()
	var how_far: Callable = func(settlement: WorldMapData.Settlement) -> float: return Vector2(main.regional_terrain.settlement_tile(settlement)).distance_to(Vector2(home))
	lands.sort_custom(func(a: WorldMapData.Settlement, b: WorldMapData.Settlement) -> bool: return how_far.call(a) < how_far.call(b))
	var taken: Array[City] = []
	for settlement: WorldMapData.Settlement in [lands[0], lands.back()]:
		var people: int = 640 if taken.is_empty() else 5200
		hold(main, seat, settlement, people)
		main.current_view = MainScript.VIEW_CITY
		main.selected_city_index = main.cities.find(seat)
		main.take_town(settlement.id)
		await settle()
		var town: City = main.cities.back()
		var label: String = "%s, %d tiles off" % [settlement.name, roundi(how_far.call(settlement))]
		check(town != seat and TakenTown.get_id(town) == settlement.id, label + ": it is one of the player's towns")
		check(TownQuarters.get_town_people(town) == people, label + ": everyone is there (%d)" % TownQuarters.get_town_people(town))
		check(main.current_view == MainScript.VIEW_CITY and main.cities[main.selected_city_index] == town, label + ": and it is on the screen")
		check(town.global_site == main.regional_terrain.settlement_tile(settlement) and town.local_map != null, label + ": on its own ground")
		check(TownSteward.is_kept(town), label + ": with a keeper of its own")
		check(int(town.nation.get("id", -1)) == int(seat.nation["id"]), label + ": under the seat's crown")
		check(TakenTown.get_place(seat, settlement.id).is_empty(), label + ": and no longer among the towns to take")
		taken.append(town)
	var before: int = main.cities.size()
	main.selected_city_index = main.cities.find(seat)
	main.take_town(lands[0].id)
	check(main.cities.size() == before, "a town can't be taken twice")

	for _day in range(5):
		main.run_simulation_day()
	main.selected_city_index = main.cities.find(taken[1])
	var state: Dictionary = GameState.capture(main).duplicate(true)
	var loaded: Node2D = await make_main({"world_seed": 61, "pending_save_state": state})
	check(loaded.cities.size() == main.cities.size() and loaded.selected_city_index == main.selected_city_index, "a loaded game has all its towns, and the same one on the screen")
	compare(main, loaded, "loaded")
	for _day in range(DAYS_AFTER):
		main.run_simulation_day()
		loaded.run_simulation_day()
	compare(main, loaded, "%d days on" % DAYS_AFTER)
	for town: City in taken:
		check(TownQuarters.get_town_people(town) > 0 and main.cities.has(town), "%s is still lived in (%d people)" % [town.name, TownQuarters.get_town_people(town)])
	loaded.queue_free()

	# One is let go and one breaks away: both are gone from the list, and everything that knew towns by their place in it
	# still points at the right one.
	var near: City = taken[0]
	var far: City = taken[1]
	var far_id: int = TakenTown.get_id(far)
	var near_id: int = TakenTown.get_id(near)
	main.trade_routes.append(TradeRoute.new(0, main.cities.find(seat), main.cities.find(near)))
	main.trade_routes.append(TradeRoute.new(1, main.cities.find(seat), main.cities.find(far)))
	main.selected_city_index = main.cities.find(far)
	main.current_view = MainScript.VIEW_CITY
	main.apply_city_action({"action": "let_town_go"})
	check(main.cities.has(far) and str(TakenTown.get_own_blocks(far)).contains("Let it go"), "the game asks twice before a town is let go")
	main.apply_city_action({"action": "let_town_go", "keep": true})
	check(not str(TakenTown.get_own_blocks(far)).contains("Let it go"), "and takes no for an answer")
	main.apply_city_action({"action": "let_town_go", "sure": true})
	check(not main.cities.has(far) and main.current_view != MainScript.VIEW_CITY, "a town let go leaves the player's list and the screen")
	check(main.trade_routes.size() == 1 and main.cities[main.trade_routes[0].destination_city_id] == near, "its trade route goes, and the other still ends where it did")
	Realm.go(near, seat, "")
	main.hear_from_the_realm([near] as Array[City])
	check(not main.cities.has(near) and main.trade_routes.is_empty(), "one that breaks away leaves it too")
	var facts: Dictionary = TownFront.gather(main.get_town_places())
	check((facts["lived"] as Dictionary).has(near_id) and (facts["lived"] as Dictionary).has(far_id) and (facts["let_go"] as Dictionary).size() == 2, "what happened in both is still remembered")
	hold(main, seat, main.world_map_data.get_settlement(near_id), 640)
	check(TakenTown.get_why_not(seat, near_id, 1) != "", "one that broke away won't be had back yet")
	hold(main, seat, main.world_map_data.get_settlement(far_id), 5000)
	check(TakenTown.get_why_not(seat, far_id, 1) == "", "one let go may be taken again")
	var again: Node2D = await make_main({"world_seed": 61, "pending_save_state": GameState.capture(main).duplicate(true)})
	# Past the year's turn, when the world's record first takes them up again.
	for _day in range(Calendar.DAYS_PER_YEAR):
		main.run_simulation_day()
		again.run_simulation_day()
	compare(main, again, "a year after both had gone")
	check(WorldWars.replay(main.world_map_data, 0, 1, TownFront.gather(main.get_town_places()))["owners"] == WorldWars.replay(again.world_map_data, 0, 1, TownFront.gather(again.get_town_places()))["owners"], "and the world is the same")
	again.queue_free()
	main.queue_free()
	await settle()
	print("take_town_in_game_validation: %s" % ("ok" if failures == 0 else "%d failures" % failures))
	quit(1 if failures > 0 else 0)

# As TakenTown.note_held writes it when the year turns, without the war that would win the land.
func hold(main: Node2D, seat: City, settlement: WorldMapData.Settlement, people: int) -> void:
	var folk: Dictionary = {WorldPeoples.get_of_region(main.world_map_data, settlement.region_id): 1.0}
	seat.defense.front[TakenTown.HELD] = [{"id": settlement.id, "name": settlement.name, "people": people, "food": 1.0, "craft": 0.3, "folk": folk, "counts": WorldPeoples.mix(main.world_map_data, folk), "port": settlement.is_port, "how": TakenTown.WON}]

func compare(first: Node2D, second: Node2D, when: String) -> void:
	for index: int in first.cities.size():
		if not first.cities[index].is_player_city():
			continue
		var a: Dictionary = GameState.capture_city(first.cities[index])
		var b: Dictionary = GameState.capture_city(second.cities[index])
		check(a == b, "%s, %s: the same town%s" % [first.cities[index].name, when, "" if a == b else ", but for " + ", ".join(a.keys().filter(func(key: Variant) -> bool: return not b.has(key) or a[key] != b[key]).map(func(key: Variant) -> String: return str(key)))])

func make_main(settings: Dictionary) -> Node2D:
	var main: Node2D = MainScript.new()
	for key: String in settings:
		main.set(key, settings[key])
	root.add_child(main)
	main.rng.seed = 42
	await settle()
	return main

# On a crown's land: only a town with a nation can take another in hand.
func found(main: Node2D) -> void:
	for region: WorldMapData.Region in main.world_map_data.regions:
		if region.owner_kingdom_id < 0 or main.world_map_data.is_frozen_region(region):
			continue
		main.world_map_view.request_region_entry(region.id)
		main.wait_for_neighbourhood_job()
		await settle()
		if not main.region_founding_sites.is_empty():
			break
		main.open_world_map()
	main.set_pending_founding_tile(main.region_founding_sites[main.region_founding_sites.size() / 2])
	check(main.found_player_city_at_pending_site(), "a town is founded")
	await settle()

func settle() -> void:
	for _frame in range(4):
		await process_frame
