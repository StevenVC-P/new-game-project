extends SceneTree

# What is said of a town (GoodName): earned slowly and lost at once, more families for a better name and none for a bad
# one, several arriving in a month where there is room, told to the player, kept in saves, and off as it was before.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_off", "test_slow_up_fast_down", "test_news", "test_who_sets_out", "test_told", "test_saved"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Good name validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Good name validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

func make_town(trust: int = 0) -> City:
	var city: City = ConstructionTest.make_city()
	TownRecord.turn_on(city)
	GoodName.turn_on(city)
	city.resources["regional_migrant_families"] = 0
	for household: Household in city.households:
		household.trust = trust
	return city

func pass_months(city: City, months: int) -> void:
	for month: int in range(months):
		GoodName.advance_month(city)

func test_off() -> bool:
	var city: City = ConstructionTest.make_city()
	GoodName.turn_on(city)
	_check(not GoodName.is_on(city), "a town that keeps no record has no name")
	_check(GoodName.get_factor(city) == 1.0, "and its quarters draw as before")
	_check(GoodName.get_blocks(city).is_empty() and GoodName.get_warnings(city).is_empty(), "and the player is told nothing of it")
	return true

func test_slow_up_fast_down() -> bool:
	var good: City = make_town(3)
	var bad: City = make_town(-3)
	pass_months(good, 1)
	pass_months(bad, 1)
	var up: float = GoodName.get_said(good) - EconomyBalance.NAME_AT_FIRST
	var down: float = EconomyBalance.NAME_AT_FIRST - GoodName.get_said(bad)
	_check(up > 0.0 and down > up, "a name goes down faster than up: %.1f up, %.1f down" % [up, down])
	pass_months(good, 36)
	pass_months(bad, 36)
	_check(GoodName.get_said(good) > GoodName.get_said(bad) + 25.0, "trust tells over the years: %.0f against %.0f" % [GoodName.get_said(good), GoodName.get_said(bad)])
	return true

func test_news() -> bool:
	var city: City = make_town(2)
	pass_months(city, 12)
	var before: float = GoodName.get_said(city)
	city.resources["departed_households"] = int(city.resources.get("departed_households", 0)) + 1
	pass_months(city, 1)
	var after: float = GoodName.get_said(city)
	_check(after < before, "a family leaving is told of the same month: %.1f, then %.1f" % [before, after])
	pass_months(city, 1)
	_check(GoodName.get_said(city) > after, "and is told of once")
	return true

func test_who_sets_out() -> bool:
	var city: City = make_town()
	city.record[GoodName.KEY]["said"] = 20.0
	_check(GoodName.get_a_year(city) == 0.0, "nobody sets out for a town people are warned off")
	city.record[GoodName.KEY]["said"] = 50.0
	var middling: float = GoodName.get_a_year(city)
	city.record[GoodName.KEY]["said"] = 80.0
	_check(middling > 0.0 and GoodName.get_a_year(city) > middling * 2.0, "a good name draws more than twice a middling one")
	var alone: float = GoodName.get_a_year(city)
	city.realm["towns"] = 16
	_check(GoodName.get_a_year(city) < alone * 0.25 and GoodName.get_a_year(city) * 16.0 > alone * 2.0, "sixteen towns share those who come, and are heard of farther off than one")
	var daughter: City = make_town()
	daughter.resources["regional_migrant_families"] = 5
	GoodName.begin_from(daughter, city)
	_check(GoodName.get_said(daughter) > EconomyBalance.NAME_AT_FIRST and int(daughter.resources["regional_migrant_families"]) == 0, "a daughter town is half known by its mother's name, and draws nobody yet")
	var good: City = make_town(3)
	pass_months(good, 24)
	_check(int(good.resources["regional_migrant_families"]) >= 5, "and in two years families are on the road: %d" % int(good.resources["regional_migrant_families"]))
	return true

func test_told() -> bool:
	var city: City = make_town(3)
	pass_months(city, 24)
	var block: Dictionary = GoodName.get_blocks(city)[0]
	_check("Most for it: what its families say" in str(block["detail"]), "the player is told what makes the name: %s" % block["detail"])
	_check(GoodName.get_warnings(city).is_empty(), "and isn't warned of a good one")
	_check("trusted" in GoodName.get_heard(city, 0), "a newcomer says what it was told: %s" % GoodName.get_heard(city, 0))
	city.record[GoodName.KEY]["said"] = 10.0
	_check("nowhere better" in GoodName.get_heard(city, 0), "or that it had nowhere better")
	_check(GoodName.get_warnings(city).size() == 1, "but is warned when nobody would come")
	return true

func test_saved() -> bool:
	var city: City = make_town(1)
	pass_months(city, 7)
	var kept: Dictionary = bytes_to_var(var_to_bytes(city.record))
	_check(kept[GoodName.KEY] == city.record[GoodName.KEY], "the name is plain data in the town's record")
	return true
