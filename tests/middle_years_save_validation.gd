extends SceneTree

# The middle years across a save (docs/MIDDLE_YEARS.md): a town saved with its wagons on the road, stools
# growing, a levy remembered and a year half counted plays on exactly as the town that was never saved.

const WoodsTest = preload("res://tests/common_woods_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	var city: City = WoodsTest.town()
	CommonWoods.set_rule(city, CommonWoods.PLANT)
	for _day in range(50):
		city.tick()
	city.resources["wood"] = 0
	for household: Household in city.households:
		TownLedger.set_share(household, "wood", 0)
		TownLedger.credit(city, household, "wood", 80, "made")
	check(CommonCall.answer(city, "wood", CommonCall.LEVY) > 0, "a levy is taken")
	city.add_resource("wood", 2500)
	for household: Household in city.households:
		household.housing_status = Household.RESIDENCE_HOUSED
	var leaders: Array[Household] = WagonTrain.get_candidates(city)
	check(not leaders.is_empty() and WagonTrain.send(city, "wood", "food", 1, leaders[0].id), "wagons leave")
	for _day in range(3):
		city.tick()
	check(WagonTrain.is_out(city) and not city.year_tale.is_empty() and str(var_to_str(GameState.capture_city(city))).contains("\"stool\""), "saved with wagons out, a year begun and stools growing")
	var restored: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	check(state(restored) == state(city), "the save holds all of it: " + describe(city, restored))
	for day in range(Calendar.DAYS_PER_YEAR + 30):
		city.tick()
		restored.tick()
		if state(restored) != state(city):
			check(false, "day %d after the save, the two part: %s" % [day + 1, describe(city, restored)])
			break
	check(not (city.year_tale.get("past", []) as Array).is_empty(), "and the year was told")
	check(not WagonTrain.is_out(city), "and the wagons came home")
	if failure_count > 0:
		push_error("Middle years save validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Middle years save validation passed.")
	quit()

func state(city: City) -> String:
	return var_to_str(GameState.capture_city(city))

# Where two towns' saves first differ, as a path.
func describe(a: City, b: City) -> String:
	return find_difference(GameState.capture_city(a), GameState.capture_city(b), "city")

static func find_difference(one: Variant, two: Variant, path: String) -> String:
	if var_to_str(one) == var_to_str(two):
		return ""
	if one is Dictionary and two is Dictionary:
		for key: Variant in one:
			if not (two as Dictionary).has(key):
				return "%s.%s is missing" % [path, key]
			var found: String = find_difference(one[key], two[key], "%s.%s" % [path, key])
			if found != "":
				return found
		return "%s: keys %s, %s" % [path, (one as Dictionary).keys().slice(0, 12), (two as Dictionary).keys().slice(0, 12)]
	if one is Array and two is Array and (one as Array).size() == (two as Array).size():
		for index in range((one as Array).size()):
			var found: String = find_difference(one[index], two[index], "%s[%d]" % [path, index])
			if found != "":
				return found
	return "%s: %s, %s" % [path, var_to_str(one).left(200), var_to_str(two).left(200)]

func check(ok: bool, what: String) -> void:
	if not ok:
		failure_count += 1
		push_error("Failed: " + what)
