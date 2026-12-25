extends SceneTree

# Halls given over to a purpose (TownHalls): opening, keeping, what each does, what it teaches, its day and its age.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_the_tables", "test_giving_over", "test_the_keeper", "test_upkeep", "test_what_each_does", "test_bringing_together", "test_teaching", "test_its_day", "test_age_and_closing", "test_cards", "test_saves", "test_off"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Town halls validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Town halls validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

# A town with the lines on, a hall standing, a full store and families of no particular mind.
func town(lines: bool = true) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.social.set_enabled(true)
	if lines:
		ProductLines.turn_on(city)
	for household: Household in city.households:
		household.stores_share = {}
		household.values = {}
		household.value_strengths = {}
		household.contentment = 1
		household.working_adults = 2
	for purpose: String in EconomyBalance.HALLS:
		for part: String in ["opens", "takes"]:
			for good: String in EconomyBalance.HALLS[purpose][part]:
				city.resources[good] = 1000
	add_hall(city, 900)
	return city

func add_hall(city: City, id: int) -> Building:
	var building: Building = Building.new(id, Building.BUILDING_MEETING_HALL, Vector2i(30, 30))
	city.buildings.append(building)
	return building

func hall(city: City) -> Building:
	return TownHalls.get_halls(city)[0]

func record(city: City) -> Dictionary:
	return TownHalls.get_record(city, hall(city))

func hold(household: Household, value: String, strength: int = 2) -> void:
	HouseholdCharacter.set_strength(household, value, strength)

func month(city: City) -> void:
	city.construction.day += 30
	TownHalls.advance_month(city)

func test_the_tables() -> bool:
	for purpose: String in EconomyBalance.HALLS:
		var entry: Dictionary = EconomyBalance.HALLS[purpose]
		for part: String in ["teaches", "against"]:
			for value: String in entry[part]:
				_check(CultureValues.get_category_of(value) != "" and not HouseholdCharacter.MIGRATED_VALUES.has(value), "%s: %s is a value families hold" % [purpose, value])
		for part: String in ["opens", "takes"]:
			for good: String in entry[part]:
				_check(good == "tools" or ProductLines.get_held_goods(town()).has(good) or TownMarket.get_base_price(good) > 0.0, "%s: %s is a good" % [purpose, good])
	return true

func test_giving_over() -> bool:
	var city: City = town()
	hold(city.households[0], "lettered")
	hold(city.households[1], "old_ways")
	var candles: int = int(city.resources["candles"])
	_check(TownPolicies.has_meeting_hall(city), "a plain hall keeps the by-laws")
	city.defense.set_training({"hall": 900, "for": "school"})
	_check(record(city).get("for", "") == "school" and int(city.resources["candles"]) < candles, "a hall is given over and furnished")
	_check(record(city)["name"] == FamilyNames.get_lineage(city, city.households[0]), "the family that lives by it keeps it, and it takes their name")
	_check(city.households[0].contentment == 2 and city.households[1].contentment == 0, "some are glad, some are not")
	_check(not TownPolicies.has_meeting_hall(city), "it keeps no by-laws now")
	add_hall(city, 901)
	_check(not TownHalls.give_over(city, TownHalls.get_halls(city)[1], "school"), "one school to a town")
	_check(not TownHalls.give_over(city, TownHalls.get_halls(city)[1], "shrine") or city.households.size() >= EconomyBalance.HALL_FAMILIES * 2, "a small town keeps one")
	var poor: City = town()
	poor.resources["furniture"] = 0
	_check(TownHalls.give_over(poor, hall(poor), "school") and not record(poor)["open"] and record(poor)["lacks"] == {"furniture": 1}, "without the furnishings it waits, with what there was given")
	_check(TownHalls.get_wanted(poor, "furniture") >= 1.0 and TownHalls.get_strength(poor, "school") == 0.0 and poor.households.all(func(h: Household) -> bool: return not TownHalls.is_keeping(h)), "the town sets out to make them; it does nothing yet and has no keeper")
	_check(str(TownHalls.get_blocks(poor)).contains("still wants 1 furniture"), "and the page says what it wants")
	month(poor)
	_check(not record(poor)["open"], "it goes on waiting")
	poor.resources["furniture"] = 1
	month(poor)
	_check(record(poor)["open"] and record(poor)["name"] != "" and not record(poor).has("lacks") and int(poor.resources["furniture"]) == 0, "and opens when they come")
	var waiting: City = town()
	waiting.resources["furniture"] = 0
	TownHalls.give_over(waiting, hall(waiting), "school")
	TownHalls.take_back(waiting, hall(waiting))
	_check(TownHalls.is_plain(waiting, hall(waiting)), "a plan can be dropped")
	return true

func test_the_keeper() -> bool:
	var city: City = town()
	TownHalls.give_over(city, hall(city), "shrine")
	var keeper: Household = city.get_household_by_id(int(record(city)["keeper"]))
	_check(keeper.get_fit_adults() == 1 and not keeper.is_laid_up(), "its hand is off the family's work")
	_check(not WayOfLife.is_ill(keeper) and not WarWounds.is_away(keeper), "but it is neither ill nor away")
	for _day in range(29):
		WarWounds.advance_day(city)
	month(city)
	for _day in range(29):
		WarWounds.advance_day(city)
	_check(TownHalls.is_keeping(keeper), "it stays on from month to month")
	var name: String = record(city)["name"]
	keeper.working_adults = 1
	month(city)
	_check(int(record(city)["keeper"]) != keeper.id and not TownHalls.is_keeping(keeper) and keeper.get_fit_adults() == 1, "with one hand left it goes home, and another takes over")
	_check(record(city)["name"] == name and record(city)["open"], "the name stays")
	for household: Household in city.households:
		household.working_adults = 1
	month(city)
	_check(not record(city)["open"], "with no one to keep it, it shuts")
	return true

func test_upkeep() -> bool:
	var city: City = town()
	TownHalls.give_over(city, hall(city), "bathhouse")
	var soap: int = int(city.resources["soap"])
	month(city)
	_check(int(city.resources["soap"]) == soap - TownHalls.get_upkeep(city, "bathhouse", "soap") and int(record(city)["months"]) == 1, "it takes its soap")
	_check(TownHalls.get_wanted(city, "soap") > 0.0 and TownHalls.get_wanted(city, "casks") == 0.0, "and the town sets out to make more")
	city.resources["soap"] = 0
	month(city)
	_check(not record(city)["open"] and TownHalls.get_strength(city, "bathhouse") == 0.0, "without soap it shuts and does nothing")
	city.resources["soap"] = 100
	month(city)
	_check(record(city)["open"], "and opens again")
	return true

func test_what_each_does() -> bool:
	for purpose: String in EconomyBalance.HALLS:
		var city: City = town()
		var plain: Array = [TownHalls.get_teaching(city), TownHalls.get_practice(city), TownHalls.get_fever(city), TownHalls.get_drill(city)]
		_check(plain == [0.0, 1.0, 1.0, 1.0], "a plain hall changes nothing")
		TownHalls.give_over(city, hall(city), purpose)
		var now: Array = [TownHalls.get_teaching(city), TownHalls.get_practice(city), TownHalls.get_fever(city), TownHalls.get_drill(city)]
		_check((now[0] > 0.0) == (purpose == "school") and (now[1] > 1.0) == (purpose == "guildhall") and (now[2] < 1.0) == (purpose == "bathhouse") and (now[3] > 1.0) == (purpose == "drill_hall"), "%s does its own thing: %s" % [purpose, now])
	return true

func test_bringing_together() -> bool:
	var city: City = town()
	var a: Household = city.households[0]
	var b: Household = city.households[1]
	HouseholdMemory.touch_tie(city, a, b, -2, "a quarrel", 0, "the field")
	HouseholdMemory.touch_tie(city, b, a, -2, "a quarrel", 0, "the field")
	month(city)
	_check(HouseholdMemory.get_disposition(a, b.id) == -2, "nothing mends it by itself here")
	TownHalls.give_over(city, hall(city), "shrine")
	month(city)
	_check(HouseholdMemory.get_disposition(a, b.id) == -1 and HouseholdMemory.get_disposition(b, a.id) == -1, "the shrine brings them nearer")
	var other: City = town()
	HouseholdMemory.touch_tie(other, other.households[0], other.households[1], 0, "")
	HouseholdMemory.touch_tie(other, other.households[1], other.households[0], 0, "")
	TownHalls.give_over(other, hall(other), "alehouse")
	for _month in range(4):
		month(other)
	_check(other.households.any(func(h: Household) -> bool: return h.ties.any(func(tie: Dictionary) -> bool: return int(tie["disposition"]) > 0)), "the alehouse makes friends")
	return true

func test_teaching() -> bool:
	var city: City = town()
	var counts: Dictionary = {"lettered": 1}
	_check(TownHalls.lean(city, counts) == counts, "no hall, no leaning")
	TownHalls.give_over(city, hall(city), "school")
	_check(int(TownHalls.lean(city, counts)["lettered"]) > 1 and int(TownHalls.lean(city, counts)["curious"]) > 0 and counts["lettered"] == 1, "those who found a home lean to its values")
	hold(city.households[2], "hands_on")
	for _month in range(72):
		month(city)
	_check(HouseholdCharacter.get_strength(city.households[0], ["lettered", "curious", "teachers"][city.households[0].id % 3]) > 0, "over years families take them up")
	_check(HouseholdCharacter.get_strength(city.households[2], "hands_on") == 2, "those against it aren't moved")
	return true

func test_its_day() -> bool:
	var city: City = town()
	TownHalls.give_over(city, hall(city), "alehouse")
	hold(city.households[1], "austere")
	for household: Household in city.households:
		household.contentment = 1
	var food: int = int(city.resources["food"])
	city.defense.set_training({"hall": 900, "day": true})
	_check(int(city.resources["food"]) == food - TownHalls.get_day_cost(city) and food > int(city.resources["food"]), "the town eats together")
	_check(city.households[0].contentment == 2 and city.households[1].contentment == 1, "and is the gladder, but for those against it")
	_check(not TownHalls.hold_day(city, hall(city)), "once a year")
	city.construction.day += 360
	city.resources["food"] = 0
	_check(not TownHalls.hold_day(city, hall(city)), "not from an empty store")
	return true

func test_age_and_closing() -> bool:
	var city: City = town()
	TownHalls.give_over(city, hall(city), "guildhall")
	var new: float = TownHalls.get_practice(city)
	record(city)["months"] = EconomyBalance.HALL_AGES[1] * 12
	_check(TownHalls.get_practice(city) > new and TownHalls.name_hall(record(city)).begins_with("the old "), "an old hall does more, and is called so")
	hold(city.households[0], "keepers_of_craft")
	city.households[0].contentment = 3
	var keeper: Household = city.get_household_by_id(int(record(city)["keeper"]))
	city.defense.set_training({"hall": 900, "close": true})
	_check(TownHalls.is_plain(city, hall(city)) and not TownHalls.is_keeping(keeper), "a hall can be made plain again, and its keeper goes home")
	_check(city.households[0].contentment == 2, "those who held with it take it hard")
	TownHalls.give_over(city, hall(city), "school")
	city.buildings.erase(hall(city))
	month(city)
	_check(TownHalls.get_table(city).is_empty() and city.households.all(func(h: Household) -> bool: return not TownHalls.is_keeping(h)), "a hall pulled down is gone")
	return true

func test_cards() -> bool:
	var city: City = town()
	var card: Dictionary = TownHalls.get_plain_card(city, hall(city))
	_check((card["buttons"] as Array).size() == EconomyBalance.HALLS.size(), "a plain hall offers every purpose the town can meet")
	TownHalls.give_over(city, hall(city), "shrine")
	_check(str(TownHalls.get_blocks(city)).contains("Keep the day of remembrance"), "a shrine offers its day")
	_check(str(TownHalls.get_building_lines(city, hall(city))).contains("kept by"), "the building says who keeps it")
	city.buildings.erase(hall(city))
	_check(str(TownHalls.get_blocks(city)).contains("No hall yet"), "a town with none is told of them")
	return true

func test_saves() -> bool:
	var city: City = town()
	TownHalls.give_over(city, hall(city), "school")
	month(city)
	var copy: City = GameState.restore_city(str_to_var(var_to_str(GameState.capture_city(city))))
	_check(TownHalls.get_strength(copy, "school") == TownHalls.get_strength(city, "school") and TownHalls.is_keeping(copy.get_household_by_id(int(record(city)["keeper"]))), "a save keeps the hall and its keeper")
	for _month in range(12):
		month(city)
		month(copy)
	_check(var_to_str(GameState.capture_city(city)) == var_to_str(GameState.capture_city(copy)), "and goes on the same")
	_check(str(SidebarCommunityPage.build({"city": copy})).contains("Halls and what they"), "and the page has its cards")
	return true

func test_off() -> bool:
	var city: City = town(false)
	_check(not TownHalls.is_on(city) and TownHalls.get_blocks(city).is_empty() and not TownHalls.give_over(city, hall(city), "school"), "nothing without the product lines")
	_check(TownPolicies.has_meeting_hall(city) and TownHalls.get_practice(city) == 1.0, "and the hall is a hall")
	return true
