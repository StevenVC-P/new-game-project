extends SceneTree

# The whole world in one choice (WholeWorld): every system built so far lives together in a town for two years,
# saves in the middle, and goes on the same.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_the_switch", "test_a_new_game", "test_living_with_it"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Whole world validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Whole world validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

func town() -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.set_hand_method_fallback(true)
	city.social.set_enabled(true)
	HomeSites.ensure_starting_land(city)
	TownCompact.set_preset(city, EconomyBalance.DEFAULT_COMPACT_PRESET)
	return city

func test_the_switch() -> bool:
	var city: City = town()
	_check(not WholeWorld.is_on(city) and not ProductLines.is_on(city) and not TownBattle.is_on(city), "off until chosen")
	WholeWorld.turn_on(city)
	_check(WholeWorld.is_on(city) and TownBattle.is_on(city) and TownCommissions.is_on(city) and TownPolicies.is_on(city) and WayOfLife.is_on(city) and TownHalls.is_on(city) and FamilyMarket.is_community_on(city) and FamilyMarket.has_part(city, FamilyMarket.META_REVIEW) and not FamilyMarket.is_inputs_paid_on(city), "one choice turns on every part")
	return true

func test_a_new_game() -> bool:
	var main: Node2D = load("res://scripts/main.gd").new()
	_check(main.whole_world, "every town a player founds has it")
	main.free()
	return true

func test_living_with_it() -> bool:
	var city: City = town()
	WholeWorld.turn_on(city)
	for _day in range(200):
		city.tick()
	var copy: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	_check(WholeWorld.is_on(copy), "a save keeps it")
	for _day in range(200):
		city.tick()
		copy.tick()
	_check(var_to_str(GameState.capture_city(city)) == var_to_str(GameState.capture_city(copy)), "a loaded town goes on the same")
	_check(not SidebarCommunityPage.build({"city": city}).is_empty() and not city.households.is_empty(), "the town lives and its page builds")
	return true
