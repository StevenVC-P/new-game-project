extends SceneTree

# Who comes because of someone already here (WordHome): only families glad to be there call others, those who live best
# most; whoever follows holds much of what they hold, knows them, and says so; quarters fill with their own sort; off, a
# town draws as it did.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_off", "test_who_calls", "test_who_follows", "test_quarters", "test_told", "test_the_first_month"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Word home validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Word home validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

func make_town(trust: int) -> City:
	var city: City = ConstructionTest.make_city()
	city.set_meta(WordHome.PART, true)
	TownRecord.turn_on(city)
	GoodName.turn_on(city)
	for household: Household in city.households:
		household.trust = trust
		household.contentment = 0
		household.hardship_points = 0
	return city

func count_calls(city: City) -> Dictionary:
	var calls: Dictionary = {}
	for month: int in range(600):
		var caller: Household = WordHome.choose_caller(city, month, 0)
		var id: int = caller.id if caller != null else -1
		calls[id] = int(calls.get(id, 0)) + 1
	return calls

func test_off() -> bool:
	var city: City = make_town(3)
	city.remove_meta(WordHome.PART)
	_check(count_calls(city) == {-1: 600}, "off, nobody comes on anyone's word")
	var region: Dictionary = HouseholdMigration.get_regional_value_counts(city)
	var chances: Dictionary = WordHome.get_chances(city, {"cohorts": {}}, region)
	_check(chances.keys() == region.keys() and region.keys().all(func(value: String) -> bool: return is_equal_approx(chances[value], float(region[value]) / HouseholdMigration.REGIONAL_CULTURE_SAMPLE)), "and quarters draw the region's people")
	_check(WordHome.describe(city) == "", "and the page says nothing of it")
	return true

# A family may come before the town has its place in the world's wars (TownFront); greeting it mustn't half make that.
func test_the_first_month() -> bool:
	var city: City = make_town(3)
	city.defense.front = {}
	WordHome.greet(city, city.households[1], city.households[0])
	_check(city.defense.front.is_empty(), "a town without its place in the world is left without: %s" % [city.defense.front])
	return true

func test_who_calls() -> bool:
	_check(count_calls(make_town(-1)) == {-1: 600}, "families who don't trust their leader call no one")
	var city: City = make_town(1)
	var alone: int = int(count_calls(city).get(-1, 0))
	_check(absf(1.0 - alone / 600.0 - EconomyBalance.WORD_FOLLOWED) < 0.06, "where all are glad, about six in ten follow someone: %d of 600 don't" % alone)
	var first: Household = city.households[0]
	var second: Household = city.households[1]
	first.contentment = 3
	first.ladder_rung = 2
	second.hardship_points = 1
	var calls: Dictionary = count_calls(city)
	_check(int(calls.get(first.id, 0)) > 2 * int(calls.get(city.households[2].id, 0)), "one that lives well calls more than its neighbours: %s" % calls)
	_check(not calls.has(second.id), "and one in want calls none")
	return true

# Families that come one after another to a town with one house to spare, each gone before the next: [[family, what it said of
# where it came from]].
func bring(city: City, months: int) -> Array:
	var came: Array = []
	city.resources["regional_migrant_families"] = 1000
	city.buildings.append(Building.new(city.buildings.size(), Building.BUILDING_HOUSE))
	city.set_meta(HouseholdMigration.ARRIVALS_READ_HUNGER, true)
	for month: int in range(months):
		var before: int = city.households.size()
		HouseholdMigration.resolve_arrival(city, 0, month)
		if city.households.size() > before:
			came.append([city.households[-1], WorldTowns.get_origin(city, city.households[-1])])
			city.households.pop_back()
	return came

static func count_shared(one: Household, other: Household) -> int:
	var shared: int = 0
	for category: String in one.values:
		for value: String in one.values[category]:
			shared += 1 if HouseholdCharacter.get_strength(other, value) > 0 else 0
	return shared

func test_who_follows() -> bool:
	var city: City = make_town(2)
	city.resources["food"] = 20000
	# Its place in the world, where newcomers' origins are kept.
	city.defense.front = {"since": 1}
	var caller: Household = city.households[0]
	# One glad family in a town of three: it is the only one anyone comes after.
	while city.households.size() > 4:
		city.households.pop_back()
	for household: Household in city.households.slice(1):
		household.trust = -1
	var like: Array[int] = [0, 0]
	var many: Array[int] = [0, 0]
	for one: Array in bring(city, 500):
		var household: Household = one[0]
		var follows: bool = str(one[1]).contains("on the word of %s" % FamilyNames.get_full(city, caller))
		_check(follows == (HouseholdMemory.get_disposition(household, caller.id) > 0), "who comes on its word knows it, and no one else")
		like[int(follows)] += count_shared(caller, household)
		many[int(follows)] += 1
	_check(many[1] >= 10 and many[0] >= 10, "some follow it, and more come of themselves: %s" % [many])
	_check(float(like[1]) / maxf(1.0, many[1]) > 2.0 * float(like[0]) / maxf(1.0, many[0]), "those who follow hold much more of what it holds: %.1f values against %.1f" % [float(like[1]) / maxf(1.0, many[1]), float(like[0]) / maxf(1.0, many[0])])
	return true

func test_quarters() -> bool:
	var city: City = make_town(2)
	var cohort: Dictionary = TownQuarters.make_cohort()
	cohort["stages"][1][TownQuarters.FAMILIES] = 90
	cohort["values"] = {"devout": 90}
	var quarter: Dictionary = {"cohorts": {"fields": cohort}}
	var region: Dictionary = HouseholdMigration.get_regional_value_counts(city)
	var plain: float = float(region.get("devout", 0)) / HouseholdMigration.REGIONAL_CULTURE_SAMPLE
	var glad: float = WordHome.get_chances(city, quarter, region)["devout"]
	_check(glad > plain + 0.25 and glad <= 1.0, "a devout quarter draws the devout: %.2f against %.2f" % [glad, plain])
	cohort["trust"] = -90.0
	for household: Household in city.households:
		household.trust = -1
	_check(is_equal_approx(WordHome.get_chances(city, quarter, region).get("devout", 0.0), plain), "but not when nobody there is glad to be")
	return true

func test_told() -> bool:
	var city: City = make_town(1)
	GoodName.advance_month(city)
	_check(str(GoodName.get_blocks(city)).contains("would tell others to come"), "the page says how many would call others")
	return true
