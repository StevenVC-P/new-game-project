extends SceneTree

# Hungry families look for food (FoodSearch): only the hungry with other work go, it costs their own work half a day,
# what they find follows the season, the land and how many look, it wears the land down, and it stops when they have
# enough. Off, nothing changes.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_who_goes", "test_what_it_costs", "test_what_it_finds", "test_the_land", "test_save"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Food search validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Food search validation passed.")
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
		FoodSearch.turn_on(city)
	TownCompact.set_preset(city, "private")
	city.construction.day = 100
	for household: Household in city.households:
		household.larder = 500.0
		household.short_days_this_month = 0
		household.short_today = false
	return city

func worker(city: City, type: String) -> Household:
	var household: Household = city.households[0]
	var holding: Building = FamilyInitiative.get_holding(city, household)
	if holding != null:
		holding.assigned_household_id = -1
	var shop: Building = Building.new(-1, type, Vector2i(30, 30))
	city.add_building(shop)
	shop.assigned_household_id = household.id
	shop.assigned_workers = 1
	return household

func starve(household: Household) -> void:
	household.larder = 0.0
	household.short_today = true
	household.short_days_this_month = 1
	TownLedger.set_share(household, "food", 0)

func test_who_goes() -> bool:
	var city: City = town()
	var smith: Household = worker(city, Building.BUILDING_TOOLMAKER)
	_check(not FoodSearch.is_looking(city, smith), "a family that has eaten stays at its work")
	starve(smith)
	_check(FoodSearch.is_looking(city, smith), "a hungry toolmaker looks for food")
	smith.short_today = false
	_check(FoodSearch.is_looking(city, smith), "and goes on while it has little put by")
	smith.larder = EconomyBalance.FOOD_SEARCH_KEEP_DAYS * HouseholdEconomy.get_daily_need(smith)
	_check(not FoodSearch.is_looking(city, smith), "until it has enough")
	var farming: City = town()
	var farmer: Household = worker(farming, Building.BUILDING_FARM)
	starve(farmer)
	_check(not FoodSearch.is_looking(farming, farmer), "a farmer keeps to the field")
	return true

func test_what_it_costs() -> bool:
	var city: City = town()
	var smith: Household = worker(city, Building.BUILDING_TOOLMAKER)
	var shop: Building = FamilyInitiative.get_holding(city, smith)
	HouseholdEconomy.plan_day(city)
	var before: float = city.get_work_time_factor(shop)
	starve(smith)
	HouseholdEconomy.plan_day(city)
	_check(is_equal_approx(city.get_work_time_factor(shop), maxf(0.0, before - EconomyBalance.FOOD_SEARCH_SHARE)), "half a day of its own work is lost")
	_check(FoodSearch.describe(city, smith) != "", "its card says so")
	var off: City = town(false)
	var other: Household = worker(off, Building.BUILDING_TOOLMAKER)
	starve(other)
	HouseholdEconomy.plan_day(off)
	FoodSearch.work_day(off)
	_check(off.influence._search_today.is_empty() and other.larder == 0.0, "off, no one looks")
	return true

func test_what_it_finds() -> bool:
	var city: City = town()
	var smith: Household = worker(city, Building.BUILDING_TOOLMAKER)
	starve(smith)
	HouseholdEconomy.plan_day(city)
	FoodSearch.work_day(city)
	_check(smith.larder > 0.0, "it finds something: %.2f" % smith.larder)
	_check(smith.larder < 2.0, "and less than a day of work for food")
	var finds: Array[float] = []
	for day: int in [30, 120, 210, 300]:
		city.construction.day = day
		finds.append(EconomyBalance.FOOD_SEARCH_SEASON[city.get_season_index()])
	_check(finds.min() == EconomyBalance.FOOD_SEARCH_SEASON[3], "least in winter: %s" % [finds])
	return true

func test_the_land() -> bool:
	var city: City = town()
	if not city.land.has_map():
		_check(FoodSearch.get_land_factor(city, 50) == 1.0, "without a map the land isn't counted")
		return true
	_check(FoodSearch.get_land_factor(city, 1) >= FoodSearch.get_land_factor(city, 500), "the more who look, the less each finds")
	var fish: float = city.land.fish_stock
	var game: float = city.land.game_stock
	FoodSearch.take_from_the_land(city, 50.0)
	_check(city.land.fish_stock + city.land.game_stock < fish + game, "and it wears the land down")
	return true

func test_save() -> bool:
	var city: City = town()
	var again: City = GameState.restore_city(GameState.capture_city(city))
	_check(FoodSearch.is_on(again), "the choice is saved")
	return true
