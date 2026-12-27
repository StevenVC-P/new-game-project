extends SceneTree

# A call on the families' stores (CommonCall, a sprint default; docs/MIDDLE_YEARS.md): raised when the
# common store lacks what families hold; what each answer brings and costs is what its forecast said;
# trust decides how far the leaders' word goes; goods only change hands; saves keep it.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_raised_only_when_families_hold_it()
	test_asking()
	test_buying()
	test_levying()
	test_leaving()
	test_trust_is_the_offices_strength()
	test_saved()
	test_a_leader_reads_what_it_would_bring()
	if failure_count > 0:
		push_error("Common call validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Common call validation passed.")
	quit()

func check(ok: bool, what: String) -> void:
	if not ok:
		failure_count += 1
		push_error("Failed: " + what)

# A town whose one toolmaker has no wood to work, while every family holds `wood`.
func town(wood: int = 200, food: int = 0) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	TownCompact.set_preset(city, "shared")
	for household: Household in city.households:
		household.values = {}
		household.value_strengths = {}
		household.trust = 0
		household.trust_progress = 0.0
		for good: String in ["wood", "food", "tools"]:
			TownLedger.set_share(household, good, 0)
		TownLedger.set_share(household, "wood", wood)
	city.resources["wood"] = wood * city.households.size()
	city.resources["food"] = food
	city.resources["tools"] = 500
	var shop: Building = Building.new(-1, Building.BUILDING_TOOLMAKER, Vector2i(12, 12), city.construction.get_size(Building.BUILDING_TOOLMAKER))
	city.add_building(shop, city.households[0])
	shop.assigned_workers = 1
	return city

func test_raised_only_when_families_hold_it() -> void:
	var city: City = town()
	check(CommonCall.get_want(city, "wood") > 0, "the toolmaker's wood is wanted")
	check(CommonCall.find(city) == "wood", "a call is raised for the wood families hold")
	check(CommonCall.get_cards(city).size() == 1, "and shown")
	check(CommonCall.find(town(0)) == "", "none is raised when no family holds any")
	city.resources["wood"] = int(city.resources["wood"]) + 5000
	check(CommonCall.find(city) == "", "none is raised when the common store has enough")
	var off: City = town()
	off.set_meta("no_common_call", true)
	check(CommonCall.find(off) == "" and CommonCall.answer(off, "wood", CommonCall.LEVY) == 0, "off, there is no call")

func test_asking() -> void:
	var city: City = town()
	var total: int = int(city.resources["wood"])
	var plan: Dictionary = CommonCall.get_forecast(city, "wood", CommonCall.ASK)
	check(int(plan["units"]) > 0, "families give when asked")
	check(CommonCall.answer(city, "wood", CommonCall.ASK) == int(plan["units"]), "as much as the forecast said")
	check(TownLedger.get_community(city, "wood") == int(plan["units"]), "it is in the common store")
	check(int(city.resources["wood"]) == total, "and nothing was made or lost")
	check(city.households.all(func(h: Household) -> bool: return h.trust_progress == 0.0), "asking costs no trust")
	check(CommonCall.find(city) == "" and CommonCall.answer(city, "wood", CommonCall.ASK) == 0, "it can't be asked again at once")
	var before: float = CommonCall.get_giving(town(), city.households[1])
	check(CommonCall.get_giving(city, city.households[1]) < before, "asked before, families give less")

func test_buying() -> void:
	check(int(CommonCall.get_forecast(town(), "wood", CommonCall.BUY)["units"]) == 0, "a community with no food buys nothing")
	var city: City = town(200, 5000)
	var plan: Dictionary = CommonCall.get_forecast(city, "wood", CommonCall.BUY)
	check(CommonCall.answer(city, "wood", CommonCall.BUY) == int(plan["units"]) and int(plan["units"]) > 0, "with food it buys")
	check(TownLedger.get_community(city, "food") == 5000 - int(plan["food"]) and int(plan["food"]) > 0, "and pays what it said")
	check(city.households.any(func(h: Household) -> bool: return h.trust_progress > 0.0), "a fair price earns a little trust")

func test_levying() -> void:
	var city: City = town()
	var asked: int = int(CommonCall.get_forecast(city, "wood", CommonCall.ASK)["units"])
	var plan: Dictionary = CommonCall.get_forecast(city, "wood", CommonCall.LEVY)
	check(int(plan["units"]) >= asked, "a levy brings at least what asking does")
	var grudge: float = CommonCall.get_grudge(city, city.households[1])
	CommonCall.answer(city, "wood", CommonCall.LEVY)
	check(city.households.any(func(h: Household) -> bool: return h.trust_progress < 0.0 or h.trust < 0), "and costs trust")
	check(CommonCall.get_grudge(city, city.households[1]) > grudge, "the next costs more")

func test_leaving() -> void:
	var city: City = town()
	check(CommonCall.answer(city, "wood", CommonCall.LEAVE) == 0 and TownLedger.get_community(city, "wood") == 0, "left alone, nothing moves")
	check(CommonCall.find(city) == "" and not city.common_calls.has("log"), "and it isn't raised again for a while")

func test_trust_is_the_offices_strength() -> void:
	var trusted: City = town(60)
	var hated: City = town(60)
	for household: Household in trusted.households:
		household.trust = 3
	for household: Household in hated.households:
		household.trust = -3
	for how: String in [CommonCall.ASK, CommonCall.LEVY]:
		check(int(CommonCall.get_forecast(trusted, "wood", how)["units"]) > int(CommonCall.get_forecast(hated, "wood", how)["units"]), "leaders families trust get more (%s)" % how)
	check(not (CommonCall.get_forecast(hated, "wood", CommonCall.LEVY)["hide"] as Dictionary).is_empty(), "distrusting families hide what they have")
	hated.resources["food"] = 5000
	check(int(CommonCall.get_forecast(hated, "wood", CommonCall.BUY)["units"]) == 0, "and won't sell to them")

func test_saved() -> void:
	var city: City = town()
	CommonCall.answer(city, "wood", CommonCall.LEVY)
	var saved: Dictionary = bytes_to_var(var_to_bytes(GameState.capture_city(city)))
	check(saved["fields"]["common_calls"] == city.common_calls and not city.common_calls.is_empty(), "calls are saved")
	check(CommonCall.get_cards(city).size() == 1 and not bool(CommonCall.get_cards(city)[0]["alert"]), "what it brought is shown")
	print("\n".join(CommonCall.get_cards(city)[0]["lines"]))
	print("\n".join(CommonCall.get_cards(town(200, 3000))[0]["lines"]))

# A keeper of the town's word (TownRule) asks first; it takes food only when some starve and those who have it won't give.
func test_a_leader_reads_what_it_would_bring() -> void:
	var style: Dictionary = TownRule.build_style({})
	var city: City = town(0)
	var full: Household = city.households[0]
	TownLedger.set_share(full, "food", 800)
	city.resources["food"] = 800
	var hungry: Household = city.households[1]
	hungry.short_days_this_month = 2
	full.trust = 3
	check(CommonCall.find(city) == "food" and TownRule.get_call(city, style, "food") == CommonCall.ASK, "a leader asks first")
	full.trust = 0
	full.values = {"community": ["each_to_their_own", "clannish"], "wealth": ["private_holdings"], "authority": ["self_governing"], "craft_learning": ["self_reliant"]}
	full.value_strengths = {"each_to_their_own": 3, "clannish": 3, "private_holdings": 3, "self_governing": 3, "self_reliant": 3}
	check(int(CommonCall.get_forecast(city, "food", CommonCall.ASK)["units"]) == 0, "one who keeps to itself gives nothing")
	check(TownRule.get_call(city, style, "food") == "", "asking it is no use, and nobody starves yet")
	hungry.short_days_this_month = EconomyBalance.LEADER_STARVING_DAYS
	check(TownRule.get_call(city, style, "food") == CommonCall.LEVY, "then it is taken")
	check(TownRule.get_call(city, TownRule.build_style({"decide": "families"}), "food") == "", "one who leaves it to the families leaves this too")
