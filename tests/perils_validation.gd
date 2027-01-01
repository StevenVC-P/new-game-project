extends SceneTree

# When trouble comes and why (TroubledCountry, Perils), docs/PERILS.md: the land decides the weather, hunger makes robbers, they
# go where there is most to take for the least risk (Robbery), everything has a cause, it is the same after a load, and nothing in the town
# feels any of it yet.

const FaultFit = preload("res://tests/sim/fault_fit.gd")

var failures: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_land_tells()
	test_years_run_together()
	test_first_year_is_kind()
	test_a_nation_answers()
	test_law()
	test_hunger_makes_bands()
	test_risk_and_reward()
	test_causes_come_first()
	test_only_watches()
	test_saved()
	test_faults_lie_under_their_ranges()
	if failures > 0:
		push_error("Perils validation failed: %d failure(s)" % failures)
		quit(1)
		return
	print("Perils validation passed")
	quit()

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error(what)

func make_land(more: Dictionary = {}) -> Dictionary:
	return {"wet": 0.5, "warm": 0.5, "river": 0.0, "coast": 0.0, "woods": 0.2, "hills": 0.0, "country": [1, 1], "lawless": 0.5, "law": ["no crown holds this land"], "hides": "", "others": 0}.merged(more, true)

# How often a season comes to a land, over many countries and years.
func count(kind: String, more: Dictionary) -> int:
	var found: int = 0
	for country in range(60):
		var land: Dictionary = make_land(more.merged({"country": [country, 3]}))
		for season in range(4, 164):
			found += 1 if TroubledCountry.get_season(5, land, season)["kind"] == kind else 0
	return found

func make_town(land: Dictionary = make_land(), world_seed: int = 5) -> City:
	var city: City = City.new("Test", Vector2(3, 4), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)
	Perils.turn_on(city, world_seed, land)
	return city

# The town's days, for Perils alone.
func watch(city: City, days: int, each_day: Callable = Callable()) -> void:
	for _i in range(days):
		city.construction.day += 1
		city.day_of_year = posmod(city.construction.day - 1, Calendar.DAYS_PER_YEAR) + 1
		if each_day.is_valid():
			each_day.call()
		Perils.advance_day(city)

func get_all(city: City, what: String) -> Array:
	return (city.perils["log"] as Array).filter(func(entry: Dictionary) -> bool: return entry["what"] == what)

func test_land_tells() -> void:
	_check(count("drought", {"wet": 0.2}) > 2 * count("drought", {"wet": 0.8}), "dry country has the droughts")
	_check(count("wet_summer", {"wet": 0.8}) > 2 * count("wet_summer", {"wet": 0.2}), "and wet country the drowned summers")
	_check(count("flood", {}) == 0 and count("flood", {"river": 1.0, "hills": 1.0}) > count("flood", {"river": 1.0}), "a river floods, and more under high ground")
	_check(count("storms", {"coast": 1.0}) > 2 * count("storms", {}), "the coast takes the storms")
	_check(count("hard_winter", {"warm": 0.2}) > 2 * count("hard_winter", {"warm": 0.8}) and count("late_frost", {"warm": 0.2}) > 2 * count("late_frost", {"warm": 0.8}), "cold country has the hard winters and the frosts")
	var burnt: int = 0
	for season in range(5, 1200, 4):
		_check(not TroubledCountry.get_season(5, make_land(), season).has("fire") or not bool(TroubledCountry.get_season(5, make_land(), season)["fire"]), "open country doesn't burn")
		burnt += 1 if bool(TroubledCountry.get_season(5, make_land({"woods": 1.0}), season).get("fire", false)) else 0
	_check(burnt > 0, "woods burn in some droughts")

func test_years_run_together() -> void:
	var same: int = 0
	for country in range(40):
		for year in range(1, 60):
			var land: Dictionary = make_land({"country": [country, 9]})
			same += 1 if TroubledCountry.get_run(5, land, "rain", year) * TroubledCountry.get_run(5, land, "rain", year + 1) > 0.0 else 0
	_check(float(same) / (40.0 * 59.0) > 0.55, "a dry year follows a dry one oftener than not: %d of %d" % [same, 40 * 59])
	_check(TroubledCountry.get_run(5, make_land(), "rain", 4) == TroubledCountry.get_run(5, make_land({"wet": 0.1}), "rain", 4), "and neighbours share it, whatever their ground")

func test_first_year_is_kind() -> void:
	for season in range(3):
		_check(TroubledCountry.get_season(5, make_land(), season)["kind"] == "fair", "the first growing year is kind")

func test_a_nation_answers() -> void:
	for season in range(5, 60, 4):
		_check(["drought", "wet_summer"].has(TroubledCountry.get_season(5, make_land(), season, NationPolicy.POOR_HARVEST)["kind"]), "where the nation's harvest failed the summer did")
		_check(TroubledCountry.get_season(5, make_land(), season, NationPolicy.GOOD_YEARS)["kind"] == "kind_summer", "and its good years are good")

func test_law() -> void:
	var world: WorldMapData = WorldMaker.build(61)
	var held: float = 0.0
	var open: float = 0.0
	var holders: int = 0
	var opens: int = 0
	for region: WorldMapData.Region in world.regions:
		var land: Dictionary = TroubledCountry.read(world, region.centroid, {}, Vector2i(region.centroid))
		_check(float(land["lawless"]) >= 0.0 and float(land["lawless"]) <= 1.0, "between law and none")
		if region.owner_kingdom_id >= 0:
			held += float(land["lawless"])
			holders += 1
		else:
			open += float(land["lawless"])
			opens += 1
	_check(holders > 0 and opens > 0 and open / opens > held / holders + 0.2, "there is less law where no crown holds the land")
	var region: WorldMapData.Region = world.regions[3]
	_check(TroubledCountry.read(world, region.centroid, {}, Vector2i.ONE) == TroubledCountry.read(WorldMaker.build(61), region.centroid, {}, Vector2i.ONE), "and the same world reads the same")

func draws(city: City, food: int, want: float = 0.0) -> float:
	city.resources["food"] = food
	city.perils["want"] = want
	Perils.reckon(city)
	return city.perils["draws"]

func test_hunger_makes_bands() -> void:
	var city: City = make_town()
	_check(draws(city, 25000, 1.5) > draws(city, 25000) + 1.0, "hunger makes robbers")
	var gathered: Dictionary = {}
	for want: float in [0.0, 1.5]:
		var town: City = make_town()
		watch(town, 1080, func() -> void:
			town.perils["want"] = want
			town.resources["food"] = 20000)
		gathered[want] = get_all(town, "gathers")
	_check((gathered[1.5] as Array).size() >= (gathered[0.0] as Array).size() and not (gathered[1.5] as Array).is_empty(), "and bands of them: %s" % gathered)
	_check(gathered[1.5].all(func(entry: Dictionary) -> bool: return entry["kind"] == Perils.HUNGRY) and gathered[0.0].all(func(entry: Dictionary) -> bool: return entry["kind"] == Perils.OUTLAWS), "hungry folk in hungry years, outlaws in good ones")

func test_risk_and_reward() -> void:
	var city: City = make_town()
	_check(draws(city, 30000) > draws(city, 15000) and draws(city, 15000) > draws(city, 3000), "the richer the town the more robbers it holds")
	var open: float = draws(city, 30000)
	city.perils["land"]["guard"] = 2
	var guarded: float = draws(city, 30000)
	city.perils["land"]["guard"] = 8
	_check(open > guarded and guarded > draws(city, 30000), "and the better guarded the fewer: %.1f, %.1f, %.1f" % [open, guarded, draws(city, 30000)])
	_check(draws(make_town(make_land({"lawless": 1.0})), 30000) > draws(make_town(make_land({"lawless": 0.0})), 30000), "and fewer where there is law")
	var came: Dictionary = {}
	for food: int in [100, 30000]:
		came[food] = 0
		for world_seed: int in range(12):
			var town: City = make_town(make_land(), world_seed)
			watch(town, 1080, func() -> void: town.resources["food"] = food)
			came[food] += get_all(town, "comes").size()
			_check(get_all(town, "comes").all(func(entry: Dictionary) -> bool: return int(entry["men"]) >= EconomyBalance.PERIL_BAND_LEAST and int(entry["men"]) <= EconomyBalance.PERIL_BAND_MOST), "a band is a band")
	_check(came[100] == 0 and came[30000] >= 12, "a poor town is passed by, and a rich one with no guard is not: %s" % came)
	# A guard set once a band has gathered sends it off, and it says why.
	var warned: City = make_town()
	watch(warned, 1080, func() -> void:
		warned.resources["food"] = 20000
		if not (warned.perils["band"] as Dictionary).is_empty():
			warned.perils["land"]["guard"] = 10)
	_check(get_all(warned, "gathers").size() == 1 and get_all(warned, "comes").is_empty() and get_all(warned, "scatters").size() == 1 and str(get_all(warned, "scatters")[0]["why"][0]).contains("well guarded"), "a guard set in time sends a band away: %s" % [warned.perils["log"]])

# Nothing comes that hadn't gathered and been heard of first, and nothing without a reason.
func test_causes_come_first() -> void:
	var city: City = make_town(make_land({"lawless": 0.9}))
	watch(city, 3600, func() -> void: city.resources["food"] = 25000)
	var gathered: int = -1
	var chosen: int = -1
	for entry: Dictionary in city.perils["log"]:
		_check(not (entry["why"] as Array).is_empty() and Perils.tell(entry) != "", "every trouble has a cause: %s" % entry)
		match str(entry["what"]):
			"gathers": gathered = int(entry["day"])
			"chooses":
				_check(gathered >= 0 and int(entry["day"]) - gathered >= EconomyBalance.PERIL_HEARD_DAYS, "a band is heard of before it chooses")
				chosen = int(entry["day"])
			"comes":
				_check(chosen >= 0 and int(entry["day"]) - chosen == EconomyBalance.BANDIT_WARNING_DAYS, "and seen before it comes")
				_check(int(entry["season"]) % 4 != TownWeather.WINTER or int(entry["day"]) % Calendar.DAYS_PER_YEAR < 280 + EconomyBalance.BANDIT_WARNING_DAYS, "none sets out in winter")
	_check(chosen >= 0, "in ten years a rich town in lawless country is chosen")
	print("  " + Perils.tell(city.perils["log"][-1]))

# A town with it on lives exactly as one without.
func test_only_watches() -> void:
	var lived: Array = []
	for on: bool in [false, true]:
		var city: City = City.new("Test", Vector2(3, 4), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)
		if on:
			Perils.turn_on(city, 5, make_land({"lawless": 1.0}))
		for _day in range(400):
			city.tick()
		if on:
			_check(int(city.perils["season"]) >= 4, "it has watched the seasons go by")
			city.perils = {}
		lived.append(GameState.capture_city(city))
	_check(lived[0] == lived[1], "the town is the same with it as without")
	_check(City.new("Bare", Vector2(3, 4), City.ROLE_PLAYER, 1, 7).perils.is_empty(), "and it is off unless it is turned on")

# The plates' edges are found before the sheet is turned to put its seam at sea: turned with it, or quakes come nowhere near the ranges.
func test_faults_lie_under_their_ranges() -> void:
	for world_seed: int in [61, 64]:
		var fit: Dictionary = FaultFit.get_fit(WorldMaker.build(world_seed))
		_check(float(fit[RestlessGround.COLLIDES]) > 2.5, "where two lands meet the country is mountains, world %d: %s" % [world_seed, fit])

func test_saved() -> void:
	var city: City = make_town(make_land({"lawless": 0.9}))
	var fill: Callable = func(town: City) -> void: town.resources["food"] = 25000
	watch(city, 700, fill.bind(city))
	var copy: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	_check(copy.perils == city.perils, "it is saved")
	watch(city, 900, fill.bind(city))
	watch(copy, 900, fill.bind(copy))
	_check(copy.perils == city.perils, "and goes on the same after a load")
