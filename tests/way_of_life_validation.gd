extends SceneTree

# Ways of life (WayOfLife): what each home need does, how families become what they live, what the town honours,
# and the name it earns.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_the_tables", "test_wants", "test_each_need_does_something", "test_fever", "test_becoming", "test_plain_living", "test_honour", "test_a_name", "test_saves", "test_off"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Way of life validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Way of life validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

# A town with the lines on, its homes empty of goods and its families of no particular mind.
func town(lines: bool = true) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.social.set_enabled(true)
	if lines:
		ProductLines.turn_on(city)
	for good: String in EconomyBalance.LINE_HOME_GOODS:
		city.resources[good] = 0
	for household: Household in city.households:
		household.housing_status = Household.RESIDENCE_HOUSED
		household.stores_share = {}
		household.values = {}
		household.value_strengths = {}
		household.contentment = 1
	return city

func hold(household: Household, value: String, strength: int = 2) -> void:
	HouseholdCharacter.set_strength(household, value, strength)

func furnish(city: City, household: Household, needs: Array, days: int = 100000) -> void:
	for need: String in needs:
		household.ladder_supplied[HomeNeeds.PREFIX + need] = city.construction.day + days

func month(city: City) -> void:
	city.resources["migration_month_index"] = int(city.resources.get("migration_month_index", 0)) + 1
	city.construction.day += 30
	WayOfLife.advance_month(city)

func test_the_tables() -> bool:
	for table: Dictionary in [EconomyBalance.WAY_WANTS, EconomyBalance.WAY_SPURNS, EconomyBalance.WAY_TEACHES]:
		for key: String in table:
			for value: String in table[key]:
				_check(CultureValues.get_category_of(value) != "" and not HouseholdCharacter.MIGRATED_VALUES.has(value), "%s is a value families hold" % value)
	for what: String in WayOfLife.get_choices():
		_check(EconomyBalance.WAY_PHRASES.has(what) and EconomyBalance.WAY_TITLES.has(what) and EconomyBalance.WAY_TEACHES.has(what), "%s has its words" % what)
	return true

func test_wants() -> bool:
	var city: City = town()
	var household: Household = city.households[0]
	_check(WayOfLife.get_wants(household).is_empty(), "no values, no wants")
	hold(household, "festive", 3)
	hold(household, "lettered", 1)
	_check(WayOfLife.get_wants(household) == ["treats", "learning"], "it wants what its values call for: %s" % [WayOfLife.get_wants(household)])
	_check(WayOfLife.get_spending(city, household, "treats") > WayOfLife.get_spending(city, household, "washing"), "and spends more on it")
	var plain: Household = city.households[1]
	hold(plain, "austere")
	city.resources["ale"] = 50
	city.resources["candles"] = 50
	HomeNeeds.resolve_day(city)
	_check(HomeNeeds.has(city, household, "treats") and not HomeNeeds.has(city, plain, "treats") and HomeNeeds.has(city, plain, "light"), "the austere take no ale, but a candle")
	return true

func test_each_need_does_something() -> bool:
	var city: City = town()
	var with: Household = city.households[0]
	var without: Household = city.households[1]
	furnish(city, with, ["light", "comfort", "beauty", "table"])
	for household: Household in [with, without]:
		household.proficiency = {}
		HouseholdEconomy.learn(household, {Building.BUILDING_CARVER: 1.0}, city)
	_check(float(with.proficiency[Building.BUILDING_CARVER]) > float(without.proficiency[Building.BUILDING_CARVER]), "light: more is learnt")
	_check(WayOfLife.get_birth_bonus(city, with) > 0 and WayOfLife.get_birth_bonus(city, without) == 0, "comfort: children")
	var standing: float = with.standing_progress
	city.social.ensure_grid()
	var guests: Array[Household] = city.social.get_known_households(with)
	WayOfLife.advance_month(city)
	_check(with.standing_progress > standing, "beauty: standing")
	_check(guests.is_empty() or with.ties.any(func(tie: Dictionary) -> bool: return (tie["reasons"] as Array).has("Ate at one table")), "a table: friends")
	if not guests.is_empty():
		HouseholdMemory.touch_tie(city, with, guests[0], -5, "A quarrel", 0, "the field")
		furnish(city, with, ["treats"])
		WayOfLife.host(city, with, 1)
		_check(HouseholdMemory.get_tie(with, guests[0].id)["grievance"] == "" and HouseholdMemory.get_disposition(with, guests[0].id) > -3, "treats: a grudge dropped")
	var child: Household = Household.new(900, -1, Household.WORK_PREF_NEUTRAL, 2, Household.RESIDENCE_HOUSED)
	var other: Household = Household.new(901, -1, Household.WORK_PREF_NEUTRAL, 2, Household.RESIDENCE_HOUSED)
	for pair: Array in [[child, with], [other, without]]:
		pair[1].proficiency = {Building.BUILDING_CARVER: 0.8}
		pair[1].proficiency_seeded = true
		pair[0].parent_household_id = pair[1].id
	WayOfLife.get_homes_table(city)[str(with.id)]["lived"]["learning"] = EconomyBalance.WAY_LIVED
	HouseholdEconomy.ensure_seeded(city, child)
	HouseholdEconomy.ensure_seeded(city, other)
	_check(float(child.proficiency[Building.BUILDING_CARVER]) > float(other.proficiency[Building.BUILDING_CARVER]), "learning: children who know more")
	return true

func test_fever() -> bool:
	var city: City = town()
	_check(WayOfLife.get_fever_chance(city, city.households[0], 0) == 0.0, "a small place has none")
	var copy: Dictionary = GameState.capture_city(city)
	while city.households.size() < EconomyBalance.WAY_FEVER_FAMILIES * 2:
		var more: Household = GameState.restore_city(str_to_var(var_to_str(copy))).households[0]
		more.id = 900 + city.households.size()
		city.households.append(more)
	furnish(city, city.households[0], ["washing"])
	var clean: float = WayOfLife.get_fever_chance(city, city.households[0], 0)
	var dirty: float = WayOfLife.get_fever_chance(city, city.households[1], 0)
	_check(clean > 0.0 and clean < dirty and dirty < WayOfLife.get_fever_chance(city, city.households[1], 5), "washing guards, and it spreads: %.3f, %.3f" % [clean, dirty])
	var struck: int = 0
	for index in range(60):
		WayOfLife.spread_fever(city, index)
		struck = maxi(struck, WayOfLife.count_ill(city))
		for household: Household in city.households:
			household.wounds = []
	_check(struck > 0, "homes fall ill")
	city.households[0].wounds = [{"days": 1, "severe": false, "grown_child": false, "ill": true}]
	_check(WarWounds.describe(city.households[0]).contains("ill"), "and it says so")
	WarWounds.advance_day(city)
	_check(not WayOfLife.is_ill(city.households[0]), "and get well")
	return true

func test_becoming() -> bool:
	var city: City = town()
	var reader: Household = city.households[0]
	furnish(city, reader, ["learning"])
	for index in range(EconomyBalance.WAY_LIVED - 1):
		month(city)
	_check(WayOfLife.get_way(city, reader) == "", "not in a few months")
	for index in range(48):
		month(city)
	_check(WayOfLife.get_way(city, reader) == "learning", "in time it is how they live")
	var taught: Array = EconomyBalance.WAY_TEACHES["learning"].filter(func(value: String) -> bool: return HouseholdCharacter.get_strength(reader, value) > 0)
	_check(taught.size() == 1 and HouseholdCharacter.get_strength(reader, taught[0]) <= EconomyBalance.WAY_TEACHES_MOST, "and one of its values is theirs: %s" % [taught])
	_check(WayOfLife.describe_home(city, reader).contains("books"), "their card says so")
	return true

func test_plain_living() -> bool:
	var city: City = town()
	var hungry: Household = city.households[1]
	for index in range(40):
		hungry.short_days_this_month = 5
		month(city)
	_check(WayOfLife.get_way(city, city.households[0]) == WayOfLife.PLAIN, "an empty shelf becomes a virtue")
	_check(WayOfLife.get_way(city, hungry) == "", "an empty larder does not")
	return true

func test_honour() -> bool:
	var city: City = town()
	hold(city.households[0], "festive")
	hold(city.households[1], "austere")
	var before: float = ProductLines.get_target(city, "ale")
	city.defense.set_training({"honour": "treats"})
	_check(WayOfLife.get_honoured(city) == "treats" and city.households[0].contentment == 2 and city.households[1].contentment == 0, "some are glad and some are not")
	_check(ProductLines.get_target(city, "ale") > before, "more ale is wanted")
	_check(not WayOfLife.honour(city, WayOfLife.PLAIN), "it can't turn again at once")
	city.construction.day += EconomyBalance.WAY_HONOUR_DAYS
	_check(WayOfLife.honour(city, WayOfLife.PLAIN) and ProductLines.get_target(city, "ale") < before, "plain living makes less")
	return true

func test_a_name() -> bool:
	var city: City = town()
	for household: Household in city.households:
		furnish(city, household, ["light"])
	for index in range(12 * (EconomyBalance.WAY_NAMED + 1)):
		month(city)
	_check(WayOfLife.get_known_as(city) == "light" and WayOfLife.get_title(city).ends_with("the Lamplit"), "years of it earn a name: %s" % WayOfLife.get_title(city))
	_check(WayOfLife.get_renown(city, "candles") > 1.0 and WayOfLife.get_renown(city, "ale") == 1.0, "its candles are known elsewhere")
	_check(int(WayOfLife.get_drawn(city, {})["keepers_of_craft"]) > 0, "and people who live so set out for it")
	for household: Household in city.households:
		household.ladder_supplied = {}
	for index in range(12 * (EconomyBalance.WAY_NAME_MOST + 4)):
		month(city)
	_check(WayOfLife.get_known_as(city) != "light", "and lose it")
	return true

func test_saves() -> bool:
	var city: City = town()
	WayOfLife.honour(city, "light")
	for household: Household in city.households:
		furnish(city, household, ["light", "table"])
	for index in range(20):
		month(city)
	var restored: City = GameState.restore_city(str_to_var(var_to_str(GameState.capture_city(city))))
	for index in range(30):
		month(city)
		month(restored)
	_check(var_to_str(GameState.capture_city(city)) == var_to_str(GameState.capture_city(restored)), "a loaded town lives on the same")
	_check(str(SidebarCommunityPage.build({"city": restored})).contains("How this town lives"), "and the page has its card")
	return true

func test_off() -> bool:
	var city: City = town(false)
	month(city)
	_check(city.product_lines.is_empty() and not WayOfLife.honour(city, "light") and WayOfLife.get_card(city).is_empty(), "without the lines there is nothing of it")
	return true
