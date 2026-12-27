extends SceneTree

# What a town calls its years (YearNames): by what happened in them, by what its families hold dear, never the same name
# twice; a year like others has none; it is told on the year's card, kept, saved, and has a picture.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func check(ok: bool, what: String) -> void:
	if not ok:
		failure_count += 1
		push_error("Failed: " + what)

func town(value: String = "") -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	TownCompact.set_preset(city, "shared")
	for household: Household in city.households:
		household.values = {"way": [value]} if value != "" else {}
	YearTale.advance_day(city)
	return city

func end_year(city: City) -> Dictionary:
	city.construction.day = (city.construction.day / Calendar.DAYS_PER_YEAR + 1) * Calendar.DAYS_PER_YEAR
	YearTale.advance_day(city)
	return (city.year_tale["past"][-1] as Dictionary).get("called", {})

func run_all() -> void:
	var city: City = town()
	check(not city.households.is_empty(), "there are families to remember")
	city.construction.day = 100
	city.settlement.record("fire_1_100", "Longfield took 6 homes")
	city.settlement.record("feast_3", "A harvest feast: 5 of 6 homes brought something to it")
	var first: Dictionary = end_year(city)
	check(first.get("name", "") == "the year of the fire" and first["event"] == "Longfield took 6 homes.", "a year is called by the most that happened in it: %s" % first)
	var card: Dictionary = YearTale.get_card(city)
	check(str(card["lines"][0]).begins_with("They will call it the year of the fire."), "the year's card says so")
	var past: Array = YearTale.get_past(city)
	check(past[0]["kind"] == "picture" and str(past[1]["title"]) == "Year 1, the year of the fire", "and the years past, with its picture")
	check(end_year(city).is_empty(), "a year like others has no name, and last year's fire isn't told again")
	city.settlement.record("fire_1_800", "Longfield took 2 homes")
	check(end_year(city).get("name", "") == "the year it burned again", "a second fire has a name of its own")
	city.settlement.record("fire_1_1200", "Longfield took 3 homes")
	check(end_year(city).is_empty(), "a third is only a fire")
	var saved: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	check(saved.year_tale == city.year_tale, "the names are saved")
	check(str(YearNames.get_remembered(city, 8)[0]).contains("the year of the fire, the year it burned again"), "the telling lists them in their order")

	check(YearNames.tell_when(city, 200) == "in the year of the fire" and YearNames.tell_when(city, 500) == "", "a day is told by its year's name, where it has one")

	# The same year in two towns.
	var called: Dictionary = {}
	for value: String in ["martial", "coin_minded"]:
		var one: City = town(value)
		one.settlement.record("raid_driven_off", "Bandits driven off")
		one.settlement.record("first_wagon_train", "The Ashdowns led the first wagons to Corran")
		called[value] = end_year(one)["name"]
	check(called == {"martial": "the year the raiders ran", "coin_minded": "the year of the first wagons"}, "soldiers remember the raid and merchants the wagons: %s" % called)

	var dry: City = town()
	dry.settlement.record("weather_1", TownWeather.NAMES[TownWeather.KIND_SUMMER])
	dry.settlement.record("weather_2", TownWeather.NAMES[TownWeather.DROUGHT])
	check(end_year(dry)["name"] == "the dry year", "weather is known by its own name, and a kind summer names nothing")
	dry.hardship_deaths["hunger"] = int(dry.hardship_deaths.get("hunger", 0)) + 3
	var hungry: Dictionary = end_year(dry)
	check(hungry.get("name", "") == "the hungry year" and str(hungry["event"]).contains("3"), "hunger needs no other event")

	for kind: Array in YearNames.KINDS.values() + YearNames.WEATHER.values() + [YearNames.HUNGER]:
		if str(kind[1]) != "":
			check(ScenePictures.get_picture(YearNames.get_scene({"scene": kind[1]})) != null, "there is a picture for %s" % kind[3])
		for value: String in kind[2]:
			check(CultureValues.DISPLAY_NAMES.has(value), "%s is a value" % value)

	if failure_count > 0:
		push_error("Year names validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Year names validation passed.")
	quit()
