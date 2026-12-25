extends SceneTree

# Great families (GreatFamilies): lines of several homes, their feuds and how those end, and the right to a trade.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_the_tables", "test_becoming_great", "test_character", "test_a_feud", "test_a_wedding", "test_judging", "test_a_feast", "test_a_right", "test_dues", "test_cards", "test_saves", "test_off"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Great families validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Great families validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

# A town of two lines, three homes each: the founders with even places are of the first's line, the odd the second's.
func town(lines: bool = true) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.social.set_enabled(true)
	if lines:
		ProductLines.turn_on(city)
	for index in range(city.households.size()):
		var household: Household = city.households[index]
		household.origin_household_id = city.households[index % 2].id
		household.stores_share = {}
		household.values = {}
		household.value_strengths = {}
		household.ties = []
		household.contentment = 1
	return city

func lines_of(city: City) -> Array:
	return [city.households[0].id, city.households[1].id]

func key(city: City) -> String:
	return "%d,%d" % lines_of(city)

func hold(household: Household, value: String, strength: int = 2) -> void:
	HouseholdCharacter.set_strength(household, value, strength)

func quarrel(city: City, first: int, second: int, depth: int = -1) -> void:
	HouseholdMemory.touch_tie(city, city.households[first], city.households[second], depth, "a quarrel")
	HouseholdMemory.touch_tie(city, city.households[second], city.households[first], depth, "a quarrel")

func month(city: City) -> void:
	city.resources["migration_month_index"] = int(city.resources.get("migration_month_index", 0)) + 1
	city.construction.day += 30
	GreatFamilies.advance_month(city)

func feuding() -> City:
	var city: City = town()
	quarrel(city, 0, 1)
	quarrel(city, 2, 3)
	month(city)
	return city

func at_feud(city: City) -> bool:
	return GreatFamilies.get_table(city, "feuds").has(key(city))

func give_trade(city: City, household: Household, trade: String) -> Building:
	var building: Building = Building.new(-1, trade, Vector2i(30, 30))
	city.add_building(building)
	building.assigned_household_id = household.id
	return building

func test_the_tables() -> bool:
	for value: String in EconomyBalance.RIGHTS_LIKED + EconomyBalance.RIGHTS_DISLIKED:
		_check(CultureValues.get_category_of(value) != "" and not HouseholdCharacter.MIGRATED_VALUES.has(value), "%s is a value families hold" % value)
	return true

func test_becoming_great() -> bool:
	var city: City = town()
	_check(GreatFamilies.get_known(city).is_empty(), "no one is great at first")
	month(city)
	_check(GreatFamilies.get_known(city) == lines_of(city), "three homes of a name are reckoned with: %s" % [GreatFamilies.get_known(city)])
	_check(not at_feud(city), "with no quarrel, no feud")
	var gone: Array = GreatFamilies.get_homes(city, lines_of(city)[1])
	city.households.erase(gone[1])
	month(city)
	_check(GreatFamilies.get_known(city).size() == 2, "two homes still carry the name")
	city.households.erase(gone[2])
	month(city)
	_check(GreatFamilies.get_known(city).size() == 1, "one does not")
	return true

func test_character() -> bool:
	var city: City = town()
	var homes: Array = GreatFamilies.get_homes(city, lines_of(city)[0])
	homes[0].values = {"wealth": ["thrifty"], "faith": ["devout"]}
	homes[1].values = {"wealth": ["thrifty"], "faith": []}
	homes[2].values = {"wealth": ["lavish"], "faith": []}
	for home: Household in homes:
		for category: String in home.values:
			for value: String in home.values[category]:
				hold(home, value)
	var character: Dictionary = GreatFamilies.get_character(city, lines_of(city)[0])
	_check(character["holds"] == ["thrifty"] and character["divides"] == [["thrifty", "lavish"]], "what most hold, and what divides them: %s" % character)
	return true

func test_a_feud() -> bool:
	var city: City = feuding()
	_check(at_feud(city), "bad blood between two homes of each is a feud")
	var before: int = int(GreatFamilies.get_between(city, lines_of(city)[0], lines_of(city)[1])["sore"])
	for _month in range(48):
		month(city)
	_check(at_feud(city) and int(GreatFamilies.get_between(city, lines_of(city)[0], lines_of(city)[1])["sore"]) > before, "left alone it draws in others")
	_check(city.households.all(func(h: Household) -> bool: return h.ties.all(func(tie: Dictionary) -> bool: return int(tie["disposition"]) >= EconomyBalance.FEUD_WORST)), "but no further than bad blood")
	var calm: City = feuding()
	for household: Household in calm.households:
		hold(household, "peaceable")
	before = int(GreatFamilies.get_between(calm, lines_of(calm)[0], lines_of(calm)[1])["sore"])
	for _month in range(24):
		month(calm)
	_check(int(GreatFamilies.get_between(calm, lines_of(calm)[0], lines_of(calm)[1])["sore"]) == before, "the peaceable aren't drawn in")
	return true

func test_a_wedding() -> bool:
	var city: City = feuding()
	GreatFamilies.on_wedding(city, city.households[4], city.households[5])
	month(city)
	_check(not at_feud(city), "a wedding between them mends shallow quarrels, and the feud ends")
	return true

func test_judging() -> bool:
	var city: City = feuding()
	hold(city.households[3], "lawful")
	city.defense.set_training({"feud": key(city), "judge": lines_of(city)[0]})
	_check(not at_feud(city), "a judgement ends it")
	_check(city.households[0].contentment == 2 and city.households[1].contentment == 0 and city.households[3].contentment == 1, "one side is glad, the other sore but for the lawful")
	_check(HouseholdMemory.get_disposition(city.households[0], city.households[1].id) == 0 and HouseholdMemory.get_disposition(city.households[1], city.households[0].id) == -1, "and the losers keep their grudge")
	return true

func test_a_feast() -> bool:
	var city: City = feuding()
	var food: int = int(city.resources["food"])
	city.defense.set_training({"feud": key(city), "feast": true})
	_check(int(city.resources["food"]) < food and not GreatFamilies.feast(city, key(city)), "a feast is paid for, once a season")
	month(city)
	_check(not at_feud(city), "and mends what is shallow")
	return true

func test_a_right() -> bool:
	var city: City = town()
	month(city)
	var line: int = lines_of(city)[0]
	_check(not GreatFamilies.give_right(city, line), "no trade, no right to it")
	give_trade(city, city.households[2], "farm")
	give_trade(city, city.households[4], "woodcutter")
	_check(not GreatFamilies.give_right(city, line), "nor to what everyone eats and burns")
	give_trade(city, city.households[0], "carpenter")
	hold(city.households[1], "egalitarian")
	hold(city.households[3], "hierarchical")
	city.defense.set_training({"give_right": line})
	_check(GreatFamilies.get_right(city, line) == "carpenter", "the right to the trade most of it works")
	_check(FamilyInitiative.is_vetoed(city, city.households[1], "carpenter") and not FamilyInitiative.is_vetoed(city, city.households[2], "carpenter") and not FamilyInitiative.is_vetoed(city, city.households[1], "farm"), "others may not take it up; its own may")
	_check(city.households[2].contentment == 2 and city.households[1].contentment == 0 and city.households[3].contentment == 1, "the family is glad, and those who value equality are not")
	city.defense.set_training({"take_right": line})
	_check(GreatFamilies.get_right(city, line) == "" and not FamilyInitiative.is_vetoed(city, city.households[1], "carpenter") and city.households[2].contentment == 1, "it can be taken back")
	return true

func test_dues() -> bool:
	var city: City = town()
	month(city)
	give_trade(city, city.households[0], "carpenter")
	GreatFamilies.give_right(city, lines_of(city)[0])
	city.resources["furniture"] = 10
	city.households[0].stores_share = {"furniture": 10, "food": 50}
	var before: int = TownLedger.get_community(city, "furniture")
	month(city)
	_check(TownLedger.get_community(city, "furniture") > before and int(city.resources["furniture"]) == 10 and TownLedger.get_share(city.households[0], "food") == 50, "it pays from its own goods, not its food")
	return true

func test_cards() -> bool:
	var city: City = feuding()
	give_trade(city, city.households[0], "carpenter")
	var text: String = str(GreatFamilies.get_blocks(city))
	_check(text.contains("at feud") and text.contains("Judge for") and text.contains("feast of peace") and text.contains("Right to the"), "the page offers what can be done")
	_check(GreatFamilies.get_blocks(town()).is_empty(), "and says nothing before there are any")
	return true

func test_saves() -> bool:
	var city: City = feuding()
	give_trade(city, city.households[0], "carpenter")
	GreatFamilies.give_right(city, lines_of(city)[0])
	var copy: City = GameState.restore_city(str_to_var(var_to_str(GameState.capture_city(city))))
	for _month in range(12):
		month(city)
		month(copy)
	_check(var_to_str(GameState.capture_city(city)) == var_to_str(GameState.capture_city(copy)), "a loaded town goes on the same")
	return true

func test_off() -> bool:
	var city: City = town(false)
	quarrel(city, 0, 1)
	quarrel(city, 2, 3)
	month(city)
	GreatFamilies.on_wedding(city, city.households[4], city.households[5])
	_check(GreatFamilies.get_blocks(city).is_empty() and city.product_lines.is_empty() and HouseholdMemory.get_disposition(city.households[0], city.households[1].id) == -1, "nothing without the product lines")
	return true
