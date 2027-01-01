extends SceneTree

# Town trades across a save (docs/MASTERS_AND_WAYS.md): a town with an order standing, second crafts at home, a master
# part way through teaching and another town's bid unanswered plays on exactly as the town that was never saved.

const WoodsTest = preload("res://tests/common_woods_validation.gd")
const CRAFT: String = "joiner"

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	var city: City = WoodsTest.town()
	WholeWorld.turn_on(city)
	check(TownMasters.is_on(city) and TownOrders.is_on(city) and SecondCraft.is_on(city), "the whole world turns all three on")
	city.resources["food"] = 60000
	ProductLines.get_table(city, TownMasters.KEY)["draft"] = {"craft": CRAFT, "teach": TownMasters.PUPIL, "keep": TownMasters.PLAIN}
	check(TownMasters.send(city), "a master is sent for")
	for i in range(20):
		if city.get_empty_house_building_ids().is_empty():
			city.add_building(Building.new(-1, Building.BUILDING_HOUSE, Vector2i(6 + 3 * i, 6)))
	var master: Household = TownMasters.arrive(city)
	TownMasters.choose_pupil(city, TownMasters.get_candidates(city)[0]["household"].id)
	city.town_orders["draft"] = {"good": "baskets", "amount": 5, "pays": "food", "term": 360}
	check(TownOrders.place(city), "an order is placed")
	for day in range(1, 121):
		pass_day(city, day)
	check(city.get_household_by_id(master.id) != null, "the master is still here")
	var other: Household = city.households[0]
	other.proficiency[CRAFT] = 1.0
	CraftWays.give(city, other, CRAFT, master.id)
	ProductLines.get_table(city, TownMasters.KEY)["bid"] = {"id": other.id, "craft": CRAFT, "town": "Highmarket", "until": city.construction.day + 40}
	ProductLines.get_table(city, TownMasters.KEY)["last_bid"] = city.construction.day
	# What life is like, what was sold and who has gone (TownLife, TownExports, City.let_go_of), each close to its next step.
	check(not TownLife.get_state(city).is_empty(), "families have answers about life here")
	TownLife.get_state(city)["homes"][str(other.id)] = [0.4, 0.3, EconomyBalance.LIFE_LEAVES_MONTHS - 1]
	city.add_resource("baskets", 30, "made")
	city.remove_resource("baskets", 30, "traded")
	check(not TownExports.get_card(city).is_empty(), "the town has sold something")
	var pupil: int = int(TownMasters.get_part(city, "master").get("pupil", -1))
	city.let_go_of(city.households.filter(func(one: Household) -> bool: return not one.id in [master.id, other.id, pupil]).back())
	# Through a save file, as the game writes them.
	var store: SaveStore = SaveStore.new("user://test_town_trades")
	check(store.write("trades", {}, GameState.capture_city(city)) == OK, "the save is written")
	var restored: City = GameState.restore_city(store.read_state(store.slot_path("trades")))
	store.delete(store.slot_path("trades"))
	check(state(restored) == state(city), "the save holds all of it: " + describe(city, restored))
	for day in range(Calendar.DAYS_PER_YEAR + 30):
		pass_day(city, 121 + day)
		pass_day(restored, 121 + day)
		if state(restored) != state(city):
			check(false, "day %d after the save, the two part: %s" % [day + 1, describe(city, restored)])
			break
	check(not (city.product_lines[TownExports.KEY]["last"] as Dictionary).is_empty(), "a year of sales was closed in that time")
	check(TownMasters.get_part(city, "bid").is_empty(), "the bid was answered in that time")
	check(not (TownMasters.get_part(city, "master").get("taught", {}) as Dictionary).is_empty(), "and the master taught")
	print("[TRADES] master %s; ways %s" % [TownMasters.get_part(city, "master"), CraftWays.get_ways(city)])
	if failure_count > 0:
		push_error("Town trades save validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Town trades save validation passed.")
	quit()

func pass_day(city: City, day: int) -> void:
	city.tick()
	if day % Calendar.DAYS_PER_MONTH == 0:
		city.advance_household_lifecycle_month()

func state(city: City) -> String:
	return var_to_str(GameState.capture_city(city))

func describe(a: City, b: City) -> String:
	return find_difference(GameState.capture_city(a), GameState.capture_city(b), "city")

func find_difference(one: Variant, two: Variant, path: String) -> String:
	if var_to_str(one) == var_to_str(two):
		return ""
	if one is Dictionary and two is Dictionary:
		for key: Variant in one:
			if not (two as Dictionary).has(key):
				return "%s.%s is missing" % [path, key]
			var found: String = find_difference(one[key], two[key], "%s.%s" % [path, key])
			if found != "":
				return found
		return "%s: the keys' order" % path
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
