extends SceneTree

# Weather (TownWeather): the first year is fair; over many years it takes about as much as it gives; near towns share
# it and far ones don't; the ground a field stands on matters; a failed season can be answered once, and families
# take the answer by what they hold; signs are mostly true; it is saved; and a bare City has none.

const YEARS: int = 400

var failure_count: int = 0

func _init() -> void:
	test_off()
	test_odds()
	test_shared()
	test_ground()
	test_answer()
	test_signs()
	test_seasons_and_save()
	if failure_count > 0:
		push_error("Weather validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Weather validation passed.")
	quit()

func make_town(site: Vector2i = Vector2i(500, 500)) -> City:
	var city: City = City.new("Test", Vector2(3, 4), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)
	city.global_site = site
	TownWeather.turn_on(city, 11)
	return city

func test_off() -> void:
	var bare: City = City.new("Bare", Vector2(3, 4), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)
	_check(not TownWeather.is_on(bare) and TownWeather.get_cards(bare).is_empty() and TownWeather.get_warmth_change(bare, 3) == 0.0, "a bare town has no weather")

func test_odds() -> void:
	var city: City = make_town()
	for count in range(3):
		_check(TownWeather.roll_season(city, count) == TownWeather.FAIR, "the first growing year is fair")
	var worth: Array[float] = [0.0, 0.0, 0.0]
	var bad: int = 0
	for year in range(1, YEARS + 1):
		for season in range(3):
			var kind: String = TownWeather.roll_season(city, year * 4 + season)
			worth[season] += float(EconomyBalance.WEATHER_CROPS.get(kind, 1.0)) / YEARS
			bad += 1 if TownWeather.FAILS_CROPS.has(kind) else 0
	for season in range(3):
		_check(absf(worth[season] - 1.0) < 0.04, "season %d gives about what it takes (%.3f)" % [season, worth[season]])
	_check(float(bad) / YEARS > 0.25 and float(bad) / YEARS < 0.7, "crops fail in some seasons, not most (%.2f a year)" % (float(bad) / YEARS))
	# The nation's own summers: two years in ten failed, two good, six ordinary.
	var mean: float = 0.2 * get_mean(EconomyBalance.WEATHER_FAILED_SUMMER) + 0.2 * float(EconomyBalance.WEATHER_CROPS[TownWeather.KIND_SUMMER]) + 0.6 * get_mean(EconomyBalance.WEATHER_ORDINARY_SUMMER)
	_check(absf(mean - 1.0) < 0.02, "a nation's summers even out (%.3f)" % mean)

func get_mean(odds: Dictionary) -> float:
	var mean: float = 1.0
	for kind: String in odds:
		mean += float(odds[kind]) / 100.0 * (float(EconomyBalance.WEATHER_CROPS[kind]) - 1.0)
	return mean

func test_shared() -> void:
	var town: City = make_town(Vector2i(500, 500))
	var neighbour: City = make_town(Vector2i(502, 501))
	var far: City = make_town(Vector2i(2500, 900))
	var same: int = 0
	for count in range(4, 204):
		_check(TownWeather.roll_season(town, count) == TownWeather.roll_season(neighbour, count), "neighbours share a season")
		same += 1 if TownWeather.roll_season(town, count) == TownWeather.roll_season(far, count) else 0
	_check(same < 150, "a far country has its own weather (%d of 200 alike)" % same)

func test_ground() -> void:
	var city: City = make_town()
	city.weather["now"] = TownWeather.DROUGHT
	_check(TownWeather.get_crop_factor(city, true) > TownWeather.get_crop_factor(city, false), "a field by the water stands a drought better")
	city.weather["now"] = TownWeather.WET_SUMMER
	_check(TownWeather.get_crop_factor(city, true) < TownWeather.get_crop_factor(city, false), "and a wet summer worse")
	city.site_profile = SettlementSiteProfile.new()
	city.site_profile.climate["moisture"] = 0.1
	_check(TownWeather.get_crop_factor(city, false) > 1.0, "on dry land a wet summer is a blessing")
	city.weather["now"] = TownWeather.FAIR
	_check(TownWeather.get_crop_factor(city, false) == 1.0, "a fair season changes nothing")

func test_answer() -> void:
	var city: City = make_town()
	city.weather["now"] = TownWeather.STORMS
	var lost: float = 1.0 - TownWeather.get_crop_factor(city, false)
	_check((TownWeather.get_cards(city)[0]["buttons"] as Array).size() == 3, "failing crops ask for an answer")
	TownWeather.act(city, {"do": TownWeather.SAVE_CROPS})
	_check(1.0 - TownWeather.get_crop_factor(city, false) < lost, "turning out saves some of the crop")
	TownWeather.act(city, {"do": TownWeather.RITES})
	_check(str(city.weather["answer"]) == TownWeather.SAVE_CROPS, "a season is answered once")
	var pious: City = make_town()
	pious.weather["now"] = TownWeather.STORMS
	FoundingCompany.give(pious.households[0], "devout", [])
	FoundingCompany.give(pious.households[1], "worldly", [])
	var food: int = int(pious.resources["food"])
	var cost: int = TownWeather.get_rites_cost(pious)
	var devout: float = TownWeather.get_feeling(pious.households[0], EconomyBalance.WEATHER_FELT[TownWeather.RITES])
	_check(devout > TownWeather.get_feeling(pious.households[1], EconomyBalance.WEATHER_FELT[TownWeather.RITES]), "the devout take the rites better than the worldly")
	TownWeather.act(pious, {"do": TownWeather.RITES})
	_check(food - int(pious.resources["food"]) == cost, "the rites cost the food the card says")
	for answer: String in EconomyBalance.WEATHER_FELT:
		for value: String in EconomyBalance.WEATHER_FELT[answer]:
			_check(CultureValues.get_category_of(value) != "", "%s is a value families hold" % value)

func test_signs() -> void:
	var told: int = 0
	var truths: int = 0
	var false_ones: int = 0
	var city: City = make_town()
	for count in range(8, 408):
		city.weather["season"] = count
		city.weather["next"] = TownWeather.roll_season(city, count + 1)
		var sign: Dictionary = TownWeather.read_signs(city)
		if city.weather["next"] != TownWeather.FAIR:
			told += 1
			truths += 1 if not sign.is_empty() and sign["kind"] == city.weather["next"] else 0
		elif not sign.is_empty():
			false_ones += 1
	_check(truths > told / 2 and truths < told, "signs are mostly seen, not always (%d of %d)" % [truths, told])
	_check(false_ones > 0 and false_ones < truths, "some are false (%d)" % false_ones)

func test_seasons_and_save() -> void:
	var city: City = make_town()
	for day in range(1, 2 * Calendar.DAYS_PER_YEAR + 1):
		city.day_of_year = posmod(day - 1, Calendar.DAYS_PER_YEAR) + 1
		TownWeather.advance_day(city)
	_check(int(city.weather["season"]) == 7, "eight seasons in two years (%d)" % int(city.weather["season"]))
	_check(city.weather["now"] == TownWeather.roll_season(city, 7) and city.weather["next"] == TownWeather.roll_season(city, 8), "a season is the one that was settled for it")
	# A town ticked as the game does, from before its first day.
	var ticked: City = City.new("Ticked", Vector2(3, 4), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)
	TownWeather.turn_on(ticked, 11)
	ticked.tick()
	_check(int(ticked.weather["season"]) == 0, "its first day is in the first spring (%d)" % int(ticked.weather["season"]))
	city.weather["now"] = TownWeather.HARD_WINTER
	_check(TownFuel.get_coldness(city, 3) > TownFuel.get_coldness(City.new("Bare", Vector2(3, 4), City.ROLE_PLAYER, 1, 7), 3), "a hard winter burns more wood")
	var restored: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	_check(restored.weather == city.weather, "the weather is saved")
	var daughter: City = City.new("Daughter", Vector2(5, 4), City.ROLE_PLAYER, 2, 8)
	TownWeather.carry_on(city, daughter)
	_check(daughter.weather["now"] == city.weather["now"] and int(daughter.weather["season"]) == 7, "a town founded from another goes on with its years")

func _check(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error("FAILED: " + message)
