extends SceneTree

# Taxing and giving back (TownRelease, docs/TAX_AND_RELEASE.md; owner, 2026-11-19): families draw on
# the community's goods by their values (hoarders first, proud families last and humbled by it,
# everyone else their own first); the player's release holds back a share for families in danger;
# pooled towns and the comparison meta keep the game before it.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_stances_follow_values()
	test_hoarders_eat_at_the_table_first()
	test_proud_families_take_last()
	test_taking_humbles_the_proud()
	test_the_release_holds_back_for_danger()
	test_the_release_holds_back_from_projects()
	test_hearths()
	if failure_count > 0:
		push_error("Town release validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Town release validation passed.")
	quit()

func town() -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.social.set_enabled(true)
	city.resources["wood"] = 500
	TownCompact.set_preset(city, "shared")
	for household: Household in city.households:
		household.larder = 0.0
		household.severe_hunger_months = 0
		household.severe_cold_months = 0
		household.values = {}
		household.value_strengths = {}
	return city

func with_values(household: Household, strengths: Dictionary) -> Household:
	household.values = {}
	household.value_strengths = strengths
	return household

func need_of(city: City) -> float:
	var total: float = 0.0
	for household: Household in city.households:
		total += HouseholdEconomy.get_daily_need(household)
	return total

func test_stances_follow_values() -> void:
	var city: City = town()
	_check(TownRelease.get_stance(city, with_values(city.households[0], {"proud": 3})) == TownRelease.PROUD, "a proud family is proud")
	_check(TownRelease.get_stance(city, with_values(city.households[1], {"acquisitive": 1, "private_holdings": 1})) == TownRelease.HOARDS, "a grasping family hoards")
	_check(TownRelease.get_stance(city, with_values(city.households[2], {"proud": 1})) == TownRelease.ORDINARY, "a mild lean is ordinary")
	_check(TownRelease.get_stance(city, with_values(city.households[2], {"proud": 3, "adaptable": 2})) == TownRelease.ORDINARY, "adaptability tempers pride")
	city.set_meta("no_draw_stances", true)
	_check(TownRelease.get_stance(city, city.households[0]) == TownRelease.ORDINARY, "the comparison meta makes every family ordinary")
	var pooled: City = ConstructionTest.make_city()
	with_values(pooled.households[0], {"proud": 3})
	_check(TownRelease.get_stance(pooled, pooled.households[0]) == TownRelease.ORDINARY, "a pooled town has no stances")

func test_hoarders_eat_at_the_table_first() -> void:
	var city: City = town()
	var hoarder: Household = with_values(city.households[0], {"acquisitive": 3})
	var ordinary: Household = city.households[1]
	city.resources["food"] = 1000
	TownLedger.credit(city, hoarder, "food", 100, "made")
	TownLedger.credit(city, ordinary, "food", 100, "made")
	for i in range(5):
		city.consume_food()
	_check(TownLedger.get_share(hoarder, "food") == 100, "a hoarder keeps its own while the table feeds it: %d" % TownLedger.get_share(hoarder, "food"))
	_check(TownLedger.get_share(ordinary, "food") < 100, "an ordinary family eats its own first: %d" % TownLedger.get_share(ordinary, "food"))
	# The table empty: the hoarder eats its own rather than go short.
	city.resources["food"] = TownLedger.get_shares_total(city, "food")
	city.consume_food()
	_check(not hoarder.short_today and TownLedger.get_share(hoarder, "food") <= 100, "with the table bare a hoarder eats its own")

func test_proud_families_take_last() -> void:
	var city: City = town()
	var proud: Household = with_values(city.households[0], {"proud": 3})
	proud.larder = HouseholdEconomy.get_daily_need(proud) * 3.0
	city.resources["food"] = 1000
	var larder: float = proud.larder
	city.consume_food()
	_check(proud.larder < larder and not proud.short_today, "a proud family eats its larder before the table")
	_check(proud.stores_taken_days_this_month == 0, "and has taken nothing")
	proud.larder = 0.0
	city.consume_food()
	_check(not proud.short_today, "survival first: with nothing of its own it eats at the table")
	_check(proud.stores_taken_days_this_month == 1, "and the day is counted: %d" % proud.stores_taken_days_this_month)

func test_taking_humbles_the_proud() -> void:
	var city: City = town()
	var proud: Household = with_values(city.households[0], {"proud": 3})
	proud.contentment = 2
	var threshold: int = HouseholdMigration.get_departure_threshold(proud)
	proud.stores_taken_days_this_month = 4
	TownRelease.advance_month(city)
	_check(proud.humbled_months == EconomyBalance.HUMBLED_MONTHS and proud.stores_taken_days == 4 and proud.stores_taken_days_this_month == 0, "taking humbles it for a while")
	_check(proud.contentment == 1, "it is less content: %d" % proud.contentment)
	_check(HouseholdMigration.get_departure_threshold(proud) == threshold - 1 - EconomyBalance.HUMBLED_DEPARTURE_STRAIN, "and endures less before leaving: %d from %d" % [HouseholdMigration.get_departure_threshold(proud), threshold])
	_check(proud.memories.any(func(m: Dictionary) -> bool: return str(m["kind"]) == "took_from_stores"), "it remembers")
	TownRelease.advance_month(city)
	_check(proud.humbled_months == EconomyBalance.HUMBLED_MONTHS - 1, "it fades when it takes no more")

func test_the_release_holds_back_for_danger() -> void:
	var city: City = town()
	city.release = 1.0
	city.resources["food"] = 400
	_check(TownRelease.get_held_back(city, "food") == 0 and TownCommons.get_reserve(city) == 0, "everything made available holds nothing back")
	TownRelease.change_release(city, -5)
	_check(is_equal_approx(city.release, 0.5), "the release moves in steps: %.2f" % city.release)
	_check(TownRelease.get_held_back(city, "food") == 200 and TownCommons.get_reserve(city) == 200, "half made available holds half back")
	city.release = 0.0
	city.resources["food"] = int(ceil(need_of(city)))
	var danger: Household = city.households[0]
	danger.severe_hunger_months = 1
	city.consume_food()
	_check(not danger.short_today, "what is held back feeds a family in danger")
	_check(city.households.slice(1).all(func(h: Household) -> bool: return h.short_today), "and no one else")

func test_the_release_holds_back_from_projects() -> void:
	var city: City = town()
	city.resources["wood"] = 400
	city.release = 0.25
	var reserve: Dictionary = city.influence.get_protected_reserve()
	_check(int(reserve.get("wood", 0)) == 300, "three quarters of the wood is kept from families' projects: %d" % int(reserve.get("wood", 0)))
	city.release = 1.0
	_check(int(city.influence.get_protected_reserve().get("wood", 0)) == EconomyBalance.INFLUENCE_WOOD_RESERVE, "everything made available keeps only the old reserve")

func test_hearths() -> void:
	var city: City = town()
	city.day_of_year = Calendar.DAYS_PER_YEAR - 10
	var hoarder: Household = with_values(city.households[0], {"acquisitive": 3})
	var proud: Household = with_values(city.households[1], {"proud": 3})
	if TownFuel.get_household_need(city, hoarder, city.get_season_index()) <= 0.0:
		print("[RELEASE] the test site needs no winter fuel; hearth test skipped")
		return
	city.resources["wood"] = 500
	TownLedger.credit(city, hoarder, "wood", 40, "made")
	for i in range(5):
		TownFuel.burn(city)
	_check(TownLedger.get_share(hoarder, "wood") == 40 and not hoarder.cold_today, "a hoarder warms itself from the community's wood and keeps its own")
	_check(proud.stores_taken_days_this_month > 0 and not proud.cold_today, "a proud family with no wood of its own takes rather than go cold, and it counts")
	# The community's wood gone: the hoarder burns its own.
	city.resources["wood"] = TownLedger.get_shares_total(city, "wood")
	TownFuel.burn(city)
	_check(not hoarder.cold_today and TownLedger.get_share(hoarder, "wood") <= 40, "with none left a hoarder burns its own")

func _check(condition: bool, message: String) -> void:
	if condition:
		print("[RELEASE] PASS ", message)
	else:
		failure_count += 1
		push_error("[RELEASE] FAIL " + message)
