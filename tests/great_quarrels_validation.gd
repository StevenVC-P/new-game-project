extends SceneTree

# What two great families fall out over (GreatQuarrels): the causes and the bonds between them, the quarrel when it comes,
# the feud after it, and what the player and a keeper can do.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_the_tables", "test_one_trade", "test_beliefs", "test_debts", "test_weddings", "test_a_quarrel", "test_the_peaceable", "test_it_comes_in_time", "test_the_player_is_asked", "test_a_feast_puts_it_off", "test_rulers_answer", "test_saves_and_off"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Great quarrels validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Great quarrels validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

# Two lines of three homes each, already reckoned with, holding nothing against each other.
func town() -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.social.set_enabled(true)
	ProductLines.turn_on(city)
	city.set_meta(GreatQuarrels.PART, true)
	for index in range(city.households.size()):
		var household: Household = city.households[index]
		household.origin_household_id = city.households[index % 2].id
		household.stores_share = {}
		household.values = {}
		household.value_strengths = {}
		household.ties = []
	GreatFamilies.watch_lines(city, GreatFamilies.get_lines(city))
	return city

func hold(city: City, line: int, value: String) -> void:
	for household: Household in GreatFamilies.get_homes(city, line):
		HouseholdCharacter.set_strength(household, value, 2)
		household.values.get_or_add(CultureValues.get_category_of(value), []).append(value)

func give_trade(city: City, household: Household, trade: String) -> void:
	var building: Building = Building.new(-1, trade, Vector2i(30, 30))
	city.add_building(building)
	building.assigned_household_id = household.id

func lines_of(city: City) -> Array:
	return [city.households[0].id, city.households[1].id]

func key_of(city: City) -> String:
	return "%d,%d" % lines_of(city)

func weigh(city: City) -> Dictionary:
	return GreatQuarrels.weigh(city, lines_of(city)[0], lines_of(city)[1])

func at_odds() -> City:
	var city: City = town()
	for household: Household in city.households:
		give_trade(city, household, "toolmaker")
	return city

func month(city: City) -> void:
	city.resources["migration_month_index"] = int(city.resources.get("migration_month_index", 0)) + 1
	city.construction.day += 30
	GreatFamilies.advance_month(city)

func test_the_tables() -> bool:
	var firsts: Array = CultureValues.EXCLUSIVE_GROUPS.map(func(group: Array) -> String: return group[0])
	for value: String in GreatQuarrels.SUBJECTS:
		_check(firsts.has(value), "%s is the first of a pair of opposites" % value)
	return true

func test_one_trade() -> bool:
	_check(is_zero_approx(float(weigh(town())["strain"])), "two families with nothing between them aren't at odds")
	var city: City = at_odds()
	_check(is_equal_approx(float(weigh(city)["strain"]), EconomyBalance.QUARREL_TRADE) and GreatQuarrels.get_at_odds(city).has(key_of(city)), "two families in one trade are: %s" % weigh(city))
	return true

func test_beliefs() -> bool:
	var city: City = town()
	hold(city, lines_of(city)[0], "sharing")
	hold(city, lines_of(city)[1], "acquisitive")
	_check((weigh(city)["causes"] as Array).size() == 1 and str(weigh(city)["causes"][0]["over"]) == "what a family owes its neighbours", "opposite beliefs set them apart: %s" % weigh(city))
	var before: float = float(weigh(city)["strain"])
	for line: int in lines_of(city):
		hold(city, line, "devout")
	_check(float(weigh(city)["strain"]) < before, "and one they share brings them nearer")
	var taste: City = town()
	hold(taste, lines_of(taste)[0], "rooted")
	hold(taste, lines_of(taste)[1], "wanderlust")
	_check((weigh(taste)["causes"] as Array).is_empty(), "no one quarrels over a taste for the road")
	return true

func test_debts() -> bool:
	var city: City = town()
	city.hired["debts"] = [{"lender": city.households[0].id, "borrower": city.households[3].id, "owed": 25.0, "due": 0, "late": 0, "claim": -1, "shop": -1}]
	_check((weigh(city)["causes"] as Array).size() == 1 and str(weigh(city)["causes"][0]["text"]).contains("25 food"), "food owed between them counts: %s" % weigh(city))
	return true

func test_weddings() -> bool:
	var city: City = at_odds()
	var before: float = float(weigh(city)["strain"])
	city.households[2].parent_household_id = city.households[0].id
	city.households[2].second_parent_household_id = city.households[1].id
	_check(GreatQuarrels.count_weddings(city, lines_of(city)[0], lines_of(city)[1]) == 1 and float(weigh(city)["strain"]) < before, "a home with a parent on each side binds them")
	return true

func test_a_quarrel() -> bool:
	var city: City = at_odds()
	for pair: Array in [[0, 1], [1, 0], [2, 3], [3, 2]]:
		HouseholdMemory.touch_tie(city, city.households[pair[0]], city.households[pair[1]], 3, "old friends")
	_check(GreatQuarrels.break_out(city, key_of(city), weigh(city)), "it comes to a quarrel")
	_check(HouseholdMemory.get_disposition(city.households[0], city.households[1].id) == 3 - EconomyBalance.QUARREL_DEPTH, "friends think less of each other")
	_check(HouseholdMemory.get_disposition(city.households[0], city.households[3].id) == -EconomyBalance.QUARREL_DEPTH, "strangers think ill")
	month(city)
	_check(GreatFamilies.get_table(city, "feuds").has(key_of(city)), "and between families who were mostly strangers it is a feud")
	return true

func test_the_peaceable() -> bool:
	var city: City = at_odds()
	hold(city, lines_of(city)[1], "peaceable")
	_check(not GreatQuarrels.break_out(city, key_of(city), weigh(city)), "it takes two to quarrel")
	return true

func test_it_comes_in_time() -> bool:
	var months: Array = []
	for seed_value in range(12):
		var city: City = at_odds()
		city.founding_seed = 100 + seed_value
		var count: int = 0
		while count < 480 and GreatFamilies.get_table(city, "quarrels").is_empty():
			month(city)
			count += 1
		months.append(count)
	months.sort()
	_check(months[0] < months[-1] and months[6] >= 6 and months[6] <= 200, "in years, not weeks, and not to a day anyone knows: %s" % [months])
	return true

func feuding() -> City:
	var city: City = at_odds()
	GreatQuarrels.break_out(city, key_of(city), weigh(city))
	GreatFamilies.watch_feuds(city)
	return city

func test_the_player_is_asked() -> bool:
	var city: City = at_odds()
	_check(GreatQuarrels.get_blocks(city).size() == 1 and str(GreatQuarrels.get_blocks(city)[0]["title"]).contains("at odds"), "the player sees it coming")
	var asked: int = city.decisions_opened
	city = feuding()
	_check(city.decisions_opened == asked + 1 and GreatFamilies.get_cards(city).size() == 1, "and is asked when it is a feud")
	_check(GreatQuarrels.get_blocks(city).is_empty(), "a feud isn't told of twice")
	city.defense.set_training({"feud": key_of(city), "leave": true})
	_check(GreatFamilies.get_cards(city).is_empty() and GreatFamilies.get_table(city, "feuds").has(key_of(city)), "left to it, they feud on")
	return true

func test_a_feast_puts_it_off() -> bool:
	var city: City = at_odds()
	city.resources["food"] = 5000
	var food: int = int(city.resources["food"])
	city.defense.set_training({"feud": key_of(city), "feast": true})
	_check(int(city.resources["food"]) < food and int(GreatFamilies.get_table(city, "quarrels")[key_of(city)]) == city.construction.day, "a feast for two at odds is paid for")
	_check(not GreatFamilies.can_feast(city, key_of(city)), "and not again the next day")
	for _month in range(11):
		month(city)
	_check(GreatFamilies.get_table(city, "feuds").is_empty(), "no quarrel comes within the year")
	return true

func test_rulers_answer() -> bool:
	for case: Array in [[{"hierarchical": 2}, "feud_judged"], [{"sharing": 2}, "feud_feast"], [{"self_governing": 2}, "feud_left"]]:
		var city: City = feuding()
		city.resources["food"] = 5000
		var done: Array = []
		TownRule.settle_feuds(city, {"beliefs": case[0], "food_days": 10.0}, func(what: String) -> void: done.append(what))
		_check(done == [case[1]] and GreatFamilies.get_cards(city).is_empty(), "%s: %s" % [case, done])
	return true

func test_saves_and_off() -> bool:
	var city: City = feuding()
	var again: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	_check(var_to_str(again.product_lines) == var_to_str(city.product_lines), "it saves whole")
	var bare: City = at_odds()
	bare.remove_meta(GreatQuarrels.PART)
	for _month in range(120):
		month(bare)
	_check(GreatFamilies.get_table(bare, "quarrels").is_empty() and GreatQuarrels.get_blocks(bare).is_empty() and GreatFamilies.get_cards(bare).is_empty(), "without the part nothing changes")
	return true
