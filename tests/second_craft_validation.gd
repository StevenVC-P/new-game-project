extends SceneTree

# A second craft at home (SecondCraft): only time to spare goes into it, it follows what the town lacks and can
# reach, it costs the main living nothing at its ease, and what it needs to go on the same is saved.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_the_crafts", "test_off", "test_time", "test_the_choice", "test_the_work", "test_a_day", "test_save"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Second craft validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Second craft validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

func town(on: bool = true) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.influence.self_sufficiency = true
	city.social.set_enabled(true)
	ProductLines.turn_on(city)
	if on:
		SecondCraft.turn_on(city)
	TownCompact.set_preset(city, "private")
	city.resources["food"] = 20000
	city.resources["wood"] = 5000
	city.resources["tallow"] = 200
	city.construction.day = 40
	for household: Household in city.households:
		household.values = {}
		household.value_strengths = {}
		household.larder = 500.0
		household.effort_stage = HouseholdEffort.LAZY
		TownLedger.set_share(household, "food", 500)
		TownLedger.set_share(household, "wood", 400)
	return city

func farmer(city: City) -> Household:
	var household: Household = city.households[0]
	if FamilyInitiative.get_holding(city, household) == null:
		var farm: Building = Building.new(-1, Building.BUILDING_FARM, Vector2i(30, 30))
		city.add_building(farm)
		farm.assigned_household_id = household.id
		farm.assigned_workers = 1
	return household

func test_the_crafts() -> bool:
	var crafts: Dictionary = SecondCraft.get_crafts()
	_check(crafts.has("baskets") and crafts.has("candles") and crafts.has("rope") and crafts.has("leather"), "homes can make the hand crafts: %s" % [crafts.keys()])
	for good: String in crafts:
		_check(not EconomyBalance.LINE_FOODS.has(good) and not (crafts[good]["recipes"] as Array).any(func(r: Dictionary) -> bool: return (r["inputs"] as Dictionary).has("food")), "no food made or worked at home: " + good)
	return true

func test_off() -> bool:
	_check(SecondCraft.get_activities(town(false)).is_empty(), "off, no craft is open")
	return true

func test_time() -> bool:
	var city: City = town()
	var household: Household = farmer(city)
	var farm: Building = FamilyInitiative.get_holding(city, household)
	_check(farm != null, "the family has a holding")
	_check(is_equal_approx(SecondCraft.get_free_share(city, household, farm), 1.0 - EconomyBalance.EFFORT_OUTPUT[HouseholdEffort.LAZY]), "a family at its ease has the rest of its day")
	household.effort_stage = HouseholdEffort.DEDICATED
	_check(SecondCraft.get_free_share(city, household, farm) == 0.0, "one hard at work has none")
	_check(not bool(SecondCraft.get_desire(city, household, farm, "craft:candles")["possible"]), "and takes up no craft")
	var shop: Building = Building.new(-1, Building.BUILDING_TOOLMAKER, Vector2i(34, 30))
	city.resources["tools"] = 100000
	_check(SecondCraft.get_slack(city, shop) > 0.0, "a workshop with all the town wants made has time")
	city.resources["tools"] = 0
	_check(SecondCraft.get_slack(city, shop) == 0.0, "one the town waits on has none")
	return true

func test_the_choice() -> bool:
	var city: City = town()
	var household: Household = farmer(city)
	var farm: Building = FamilyInitiative.get_holding(city, household)
	var alone: Dictionary = SecondCraft.get_desire(city, household, farm, "craft:candles")
	_check(bool(alone["possible"]) and float(alone["score"]) > 0.0, "a town without candles draws a family to them: %s" % [alone["terms"]])
	var other: Household = city.households[1]
	other.secondary_activity = "craft:candles"
	other.secondary_share = 0.5
	_check(float(SecondCraft.get_desire(city, household, farm, "craft:candles")["score"]) < float(alone["score"]), "less once another home makes them")
	other.secondary_activity = ""
	other.secondary_share = 0.0
	city.resources["tallow"] = 0
	_check(not bool(SecondCraft.get_desire(city, household, farm, "craft:candles")["possible"]), "none without tallow")
	city.resources["tallow"] = 200
	household.secondary_activity = ""
	household.secondary_share = 0.0
	for month: int in 3:
		HouseholdEconomy.decide_time(city, household, {})
	_check(SecondCraft.is_craft(household.secondary_activity), "a craft, with food and wood enough: " + household.secondary_activity)
	_check(household.secondary_share > 0.0, "the family takes up side work: " + household.economy_note)
	city.resources["food"] = 0
	household.larder = 0.0
	household.short_days_this_month = 30
	household.larder_target_days = 90
	TownLedger.set_share(household, "food", 0)
	for month: int in 6:
		HouseholdEconomy.decide_time(city, household, {})
	_check(not SecondCraft.is_craft(household.secondary_activity), "a hungry home leaves its craft: " + household.secondary_activity)
	return true

func test_the_work() -> bool:
	var city: City = town()
	var household: Household = farmer(city)
	household.secondary_activity = "craft:candles"
	household.secondary_share = 0.3
	var made: int = 0
	for day: int in 60:
		made += SecondCraft.work(city, household, 0.3)
	_check(made > 0 and TownLedger.get_share(household, "candles") == made, "what it makes is its own: %d" % made)
	_check(int(city.resources["tallow"]) == 200 - made / 2, "a tallow for two candles: %s left, %d made" % [city.resources["tallow"], made])
	_check(ProductLines.get_craft(city, household.id, "candles") > 0.0, "and it learns the craft")
	city.resources["candles"] = 100000
	_check(SecondCraft.work(city, household, 0.3) == 0, "it stops when the town has enough")
	return true

func test_a_day() -> bool:
	var city: City = town()
	var household: Household = farmer(city)
	var farm: Building = FamilyInitiative.get_holding(city, household)
	var before: float = city.get_work_time_factor(farm)
	household.secondary_activity = "craft:candles"
	household.secondary_share = 0.3
	HouseholdEconomy.plan_day(city)
	_check(is_equal_approx(city.get_work_time_factor(farm), before) and float(city.influence._craft_today.get(household.id, 0.0)) > 0.0, "a craft done in a family's ease takes nothing from its field")
	household.effort_stage = HouseholdEffort.DEDICATED
	HouseholdEconomy.plan_day(city)
	_check(float(city.influence._craft_today.get(household.id, 0.0)) == 0.0, "none on a day with no time to spare")
	HouseholdEconomy.work_day(city)
	_check(household.proficiency.has("farm"), "and it still learns its own work")
	return true

func test_save() -> bool:
	var city: City = town()
	var household: Household = farmer(city)
	household.secondary_activity = "craft:candles"
	household.secondary_share = 0.3
	for day: int in 7:
		SecondCraft.work(city, household, 0.3)
	var kept: Dictionary = SaveCodec.capture(city)
	_check(bool((kept["product_lines"] as Dictionary).get(SecondCraft.KEY, false)), "the switch is saved")
	_check((kept["product_lines"][ProductLines.CARRY] as Dictionary).has("home:%d:candles" % household.id), "and the work under way")
	return true
