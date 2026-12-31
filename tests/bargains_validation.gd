extends SceneTree

# Asking families for work and what they want for it (Bargains), and the spots they mark before they build (GroundMarks),
# docs/BARGAINS.md.

const StakesTest = preload("res://tests/founding_stakes_validation.gd")

var failures: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_bare_city()
	test_offers()
	test_prices()
	test_free()
	test_paid()
	test_promise_kept()
	test_promise_broken()
	test_share()
	test_leaving_work()
	test_limit()
	test_marked_spot_contested()
	test_mark()
	test_mark_help()
	test_mark_moves()
	test_marks_end()
	test_marked_work_counts()
	test_one_leaves()
	test_in_want()
	test_no_other_work()
	test_needed_for_food()
	test_settled_marks()
	test_never_asked_stays_so()
	test_saved()
	test_saved_marks()
	if failures > 0:
		push_error("Bargains validation failed: %d failure(s)" % failures)
		quit(1)
		return
	print("Bargains validation passed")
	quit()

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error(what)

func make_town(planner: String = WhoPlans.FAMILIES) -> City:
	var city: City = StakesTest.make_town(planner)
	city.construction.day = 12
	city.resources["food"] = 5000
	for household: Household in city.households:
		StakesTest.give_view(household, 0)
		TownLedger.set_share(household, "food", 200)
	return city

func live(city: City, days: int) -> void:
	for i in range(days):
		city.tick()

# A table with one family's answer on it.
func put_offer(city: City, household: Household, good: String, says: String, amount: int = 0) -> Dictionary:
	var occupation: String = {"wood": "woodcutter", "tools": "toolmaker", "food": "farm"}[good]
	var offer: Dictionary = {"household": household.id, "gap": 5.0, "occupation": occupation, "says": says, "amount": amount, "why": "it is not the family's calling"}
	city.bargains["table"] = {"good": good, "day": city.construction.day, "offers": [offer]}
	return offer

func test_bare_city() -> void:
	var city: City = City.new("Bare", Vector2(6, 6), City.ROLE_PLAYER, 4, 7)
	Bargains.ask(city, "wood")
	_check(city.bargains.is_empty() and Bargains.get_cards(city).is_empty(), "a bare city strikes no bargains")
	_check(not GroundMarks.is_on(make_town("")) and not GroundMarks.is_on(make_town(WhoPlans.PLAYER)), "and only where the families plan are spots marked")

func test_offers() -> void:
	var city: City = make_town()
	var before: Array = city.households.map(func(h: Household) -> String: return h.home_site_note + h.work_review_note)
	Bargains.ask(city, "wood")
	var offers: Array = Bargains.get_table(city)["offers"]
	_check(offers.size() > 0 and offers.size() <= EconomyBalance.BARGAIN_ANSWERS, "the nearest to yes answer by name")
	for i in range(1, offers.size()):
		_check(float(offers[i - 1]["gap"]) <= float(offers[i]["gap"]), "nearest first")
	_check(before == city.households.map(func(h: Household) -> String: return h.home_site_note + h.work_review_note) and Bargains.get_struck(city).is_empty(), "and asking changes nothing by itself")
	var card: Dictionary = Bargains.get_table_card(city)
	_check((card["lines"] as Array).size() + (card["buttons"] as Array).size() == offers.size() + 1, "the card has a line or a button for each, and one to leave it")
	city.construction.day += EconomyBalance.BARGAIN_TABLE_DAYS
	Bargains.advance_day(city)
	_check(not city.bargains.has("table"), "and is gone after some days")

func test_prices() -> void:
	var city: City = make_town()
	var household: Household = city.households[0]
	TownLedger.set_share(household, "food", 0)
	_check(Bargains.get_price(city, household, false) == {"says": Bargains.FOOD, "amount": EconomyBalance.BARGAIN_FOOD}, "a thin larder wants food")
	TownLedger.set_share(household, "food", 400)
	household.housing_status = Household.RESIDENCE_TEMPORARY
	_check(Bargains.get_price(city, household, true) == {"says": Bargains.WOOD, "amount": EconomyBalance.BARGAIN_WOOD * 2}, "one with no house wants wood, twice as much when it is far from yes")
	household.housing_status = Household.RESIDENCE_HOUSED
	household.value_strengths["private_holdings"] = 2
	_check(Bargains.get_price(city, household, false)["says"] == Bargains.SHARE, "one that holds with private holdings wants to keep what it makes")

func test_free() -> void:
	var city: City = make_town()
	var household: Household = city.households[0]
	put_offer(city, household, "wood", Bargains.FREE)
	var held: int = TownLedger.get_community(city, "food")
	_check(Bargains.strike(city, household.id), "it takes the work up when asked")
	_check(not GroundMarks.get_mark(city, household.id, false).is_empty() or city.construction.is_promised_to_workplace(household.id), "there and then")
	_check(TownLedger.get_community(city, "food") == held and not Bargains.get_bound(city, household).is_empty(), "for nothing, and keeps to it")

func test_paid() -> void:
	var city: City = make_town()
	var household: Household = city.households[1]
	put_offer(city, household, "wood", Bargains.FOOD, 15)
	var held: int = TownLedger.get_community(city, "food")
	_check(Bargains.strike(city, household.id) and TownLedger.get_share(household, "food") == 215 and TownLedger.get_community(city, "food") == held - 15, "food goes from the store to the family")
	_check(int(Bargains.get_bound(city, household)["due"]) < 0 and not city.bargains.has("table"), "and nothing is owed")
	_check(not Bargains.can_be_asked(city, household, "tools"), "a bound family isn't asked again")

func strike_on_promise(city: City) -> Household:
	var household: Household = city.households[1]
	put_offer(city, household, "wood", Bargains.WOOD, 5000)
	_check(Bargains.get_button(city, household, Bargains.get_table(city)["offers"][0])["text"].begins_with("Promise"), "with too little in store it can be promised")
	_check(Bargains.strike(city, household.id), "and the family takes your word")
	return household

func test_promise_kept() -> void:
	var city: City = make_town()
	var household: Household = strike_on_promise(city)
	_check(not Bargains.keep_word(city, household.id) and Bargains.get_promise_card(city, Bargains.get_bound(city, household))["buttons"].is_empty(), "nothing can be paid while the store lacks it")
	city.resources["wood"] = 6000
	var trust: float = StakesTest.get_trust(household)
	_check(Bargains.keep_word(city, household.id) and TownLedger.get_share(household, "wood") >= 5000 and StakesTest.get_trust(household) > trust, "a promise kept is paid and thanked")
	city.construction.day += EconomyBalance.BARGAIN_PROMISE_DAYS + 1
	Bargains.advance_day(city)
	_check(not Bargains.is_word_doubted(city) and not Bargains.get_bound(city, household).is_empty(), "and can't be broken after")

func test_promise_broken() -> void:
	var city: City = make_town()
	var household: Household = strike_on_promise(city)
	var trust: float = StakesTest.get_trust(household)
	var other: float = StakesTest.get_trust(city.households[3])
	city.construction.day += EconomyBalance.BARGAIN_PROMISE_DAYS
	Bargains.advance_day(city)
	_check(Bargains.get_bound(city, household).is_empty() and StakesTest.get_trust(household) <= trust - 1.0 and StakesTest.get_trust(city.households[3]) < other, "a promise broken frees it, and everyone hears")
	put_offer(city, city.households[2], "wood", Bargains.WOOD, 5000)
	_check(not Bargains.can_strike(city, Bargains.get_table(city)["offers"][0]), "and nobody takes the next one")
	city.construction.day += EconomyBalance.BARGAIN_BROKEN_DAYS
	_check(not Bargains.is_word_doubted(city), "for a year")

func test_share() -> void:
	var city: City = make_town()
	var household: Household = city.households[0]
	put_offer(city, household, "wood", Bargains.SHARE)
	Bargains.strike(city, household.id)
	_check(is_zero_approx(Bargains.get_rate_factor(city, household)) and is_equal_approx(Bargains.get_rate_factor(city, city.households[1]), 1.0), "it keeps all it makes, and only it")
	city.construction.day += EconomyBalance.BARGAIN_BOUND_DAYS
	Bargains.advance_day(city)
	_check(is_equal_approx(Bargains.get_rate_factor(city, household), 1.0) and Bargains.get_struck(city).is_empty(), "for a year")

func test_leaving_work() -> void:
	var city: City = make_town()
	live(city, 40)
	for household: Household in city.households:
		var holding: Building = FamilyInitiative.get_holding(city, household)
		if holding == null or not Bargains.can_be_asked(city, household, "tools"):
			continue
		put_offer(city, household, "tools", Bargains.FREE)
		_check(Bargains.strike(city, household.id) and household.work_change_from == holding.id, "a family at work leaves it for what was agreed")
		_check(FamilyInitiative.get_work_desire(city, household, "toolmaker")["terms"].any(func(term: Dictionary) -> bool: return term["reason"] == "it gave you its word"), "and its word holds it there")
		return
	_check(false, "someone was at work to be asked")

func test_limit() -> void:
	var city: City = make_town()
	for i in range(EconomyBalance.BARGAINS_A_SEASON):
		(city.bargains.get_or_add("struck", []) as Array).append({"household": city.households[i].id, "good": "wood", "says": Bargains.FREE, "amount": 0, "day": 12, "until": 372, "due": -1})
	put_offer(city, city.households[4], "wood", Bargains.FREE)
	_check(not Bargains.can_strike(city, Bargains.get_table(city)["offers"][0]), "so many a season and no more")

func test_marked_spot_contested() -> void:
	var city: City = make_town()
	var first: Household = city.households[0]
	var second: Household = city.households[1]
	for household: Household in [first, second]:
		household.housing_status = Household.RESIDENCE_TEMPORARY
	first.total_population = 2
	second.total_population = 6
	HouseholdMemory.touch_tie(city, first, second, -3, "the road here")
	HouseholdMemory.touch_tie(city, second, first, -3, "the road here")
	var tile: Vector2i = HomeSites.choose(city, second, "hut")["tile"]
	GroundMarks.put(city, first, "hut", tile, true, true, "near the stores")
	_check(GroundQuarrels.contest_mark(city, second, "hut") and GroundQuarrels.get_open(city)["tile"] == tile and GroundMarks.get_marks(city).is_empty(), "a larger family that wants a marked spot brings it to you")
	GroundQuarrels.answer(city, "first")
	_check(city.construction.get_home_project_for(first.id).tile == tile, "and the first there can have it")

# --- Marks --------------------------------------------------------------------------------------------------------

func mark_home(city: City, household: Household) -> Dictionary:
	household.housing_status = Household.RESIDENCE_TEMPORARY
	_check(FamilyDevelopment.claim_plot(city, household) == null, "it doesn't build at once")
	return GroundMarks.get_mark(city, household.id, true)

func test_mark() -> void:
	var city: City = make_town()
	var household: Household = city.households[0]
	var mark: Dictionary = mark_home(city, household)
	_check(not mark.is_empty() and city.local_map[mark["tile"].y][mark["tile"].x]["occupied"], "it marks its spot, and holds the ground")
	var said: Dictionary = GroundMarks.speak(city, mark)
	_check(str(said["text"]).begins_with("They like it here: ") and not str(said["text"]).contains("Household chose"), "and says why: " + str(said["text"]))
	var way: float = WhoPlans.get_way(city)
	city.construction.day += EconomyBalance.MARK_DAYS
	GroundMarks.advance_day(city)
	var project: ConstructionProject = city.construction.get_home_project_for(household.id)
	_check(project != null and project.tile == mark["tile"] and GroundMarks.get_marks(city).is_empty() and WhoPlans.get_way(city) < way, "then builds there, as it chose")

func test_mark_help() -> void:
	var city: City = make_town()
	var household: Household = city.households[0]
	var mark: Dictionary = mark_home(city, household)
	var held: int = TownLedger.get_community(city, "food")
	GroundMarks.act(city, {"do": "mark_help", "household": household.id, "home": true})
	GroundMarks.act(city, {"do": "mark_help", "household": household.id, "home": true})
	_check(mark["helped"] and TownLedger.get_community(city, "food") == held - EconomyBalance.MARK_HELP_FOOD, "neighbours are fed to help, once")
	var project: ConstructionProject = GroundMarks.build(city, mark)
	_check(is_equal_approx(project.work_required, EconomyBalance.get_build_work_days(project.building_type, project.material) * EconomyBalance.MARK_HELP_WORK), "and it is half the work")

func test_mark_moves() -> void:
	var moved: int = 0
	var city: City = make_town()
	live(city, 120)
	for household: Household in city.households:
		if not GroundMarks.get_mark(city, household.id, true).is_empty() or city.construction.get_home_project_for(household.id) != null:
			continue
		household.housing_status = Household.RESIDENCE_TEMPORARY
		# As far from the others as the homes' land goes.
		var tiles: Array = HomeSites.get_candidates(city, "hut").filter(func(tile: Vector2i) -> bool: return city.construction.validate("hut", tile)["is_valid"] == true)
		if tiles.is_empty() or not GroundMarks.put(city, household, "hut", tiles[-1], true, true, "with room around it"):
			continue
		var mark: Dictionary = GroundMarks.get_mark(city, household.id, true)
		var move: Dictionary = GroundMarks.get_move(city, mark)
		if move.is_empty():
			continue
		moved += 1
		var from: Vector2i = mark["tile"]
		TownLedger.set_share(household, "food", 0)
		city.resources["food"] = 5000
		if int(move["price"]) < 0:
			_check(not GroundMarks.ask_to_move(city, mark) and mark["tile"] == from, "one that won't, won't")
			continue
		_check(GroundMarks.ask_to_move(city, mark) and mark["tile"] == move["tile"] and TownLedger.get_share(household, "food") == int(move["price"]), "it goes where it was asked, for its price")
		_check(not city.local_map[from.y][from.x]["occupied"] and city.local_map[mark["tile"].y][mark["tile"].x]["occupied"], "and holds the new ground instead")
		_check(GroundMarks.get_move(city, mark).is_empty(), "it is asked once")
	_check(moved > 0, "some mark could be moved")

func test_marks_end() -> void:
	var city: City = make_town()
	var tile: Vector2i = mark_home(city, city.households[0])["tile"]
	WhoPlans.hand_over(city)
	GroundMarks.advance_day(city)
	_check(GroundMarks.get_marks(city).is_empty() and not city.local_map[tile.y][tile.x]["occupied"], "a town handed to the player lets the marks go")
	var other: City = make_town()
	var household: Household = other.households[0]
	tile = mark_home(other, household)["tile"]
	other.households.erase(household)
	GroundMarks.advance_day(other)
	_check(GroundMarks.get_marks(other).is_empty() and not other.local_map[tile.y][tile.x]["occupied"], "and so does a family that leaves")

func test_marked_work_counts() -> void:
	var city: City = make_town()
	var before: int = FamilyInitiative.count_producers(city, "wood")
	var household: Household = city.households[0]
	_check(GroundMarks.put(city, household, BuildingTiers.get_hand_work_type("woodcutter"), Vector2i(20, 12), false, true, "good land for it"), "work is marked too")
	_check(FamilyInitiative.count_producers(city, "wood") == before + 1, "and the next family counts it as taken")
	_check(not GroundMarks.put(city, city.households[1], "farm", Vector2i(26, 12), false, true, ""), "but a field never waits")

func test_saved() -> void:
	var city: City = make_town()
	mark_home(city, city.households[0])
	strike_on_promise(city)
	var copy: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	_check(copy.bargains == city.bargains and copy.founding == city.founding, "bargains and marks are saved")
	for each: City in [city, copy]:
		live(each, EconomyBalance.BARGAIN_PROMISE_DAYS + 5)
	_check(GameState.capture_city(copy) == GameState.capture_city(city), "and the town lives on the same")

# --- What the save check found ------------------------------------------------------------------------------------

# A family that leaves takes its bargain and mark along: the next to come may be given its number.
func test_one_leaves() -> void:
	var city: City = make_town()
	var household: Household = strike_on_promise(city)
	household.housing_status = Household.RESIDENCE_TEMPORARY
	GroundMarks.put(city, household, "hut", Vector2i(20, 20), true, true, "")
	HouseholdMigration.release_departing_household_work(city, household, 0)
	_check(Bargains.get_struck(city).is_empty() and GroundMarks.get_marks(city).is_empty() and not city.local_map[20][20]["occupied"], "nothing is left for whoever comes next")

func test_in_want() -> void:
	var city: City = make_town()
	var household: Household = city.households[0]
	household.short_days_this_month = EconomyBalance.DANGER_SHORT_DAYS
	_check(not Bargains.can_be_asked(city, household, "wood") and Bargains.can_be_asked(city, household, "food"), "a family in want is asked for nothing but food")

# Hungry towns came of paying food's hands to leave it (docs/BARGAINS.md, What the measure said).
func test_needed_for_food() -> void:
	var city: City = make_town()
	var farm: Building = Building.new(900, "farm", Vector2i(26, 12), Vector2i(3, 3))
	var short: float = FamilyInitiative.get_food_ratio(city)
	_check(short < 1.0 and Bargains.get_needed(city, farm, "", "wood") != "" and Bargains.get_needed(city, null, "farm", "wood") != "", "while the town grows less than it eats, no one leaves the food or turns from it")
	_check(Bargains.get_needed(city, farm, "", "food") == "" and Bargains.get_needed(city, null, "toolmaker", "wood") == "", "others may be asked, and anyone may be asked to grow food")
	var household: Household = city.households[0]
	put_offer(city, household, "wood", Bargains.FREE)
	Bargains.strike(city, household.id)
	_check(not Bargains.is_freed(city, household), "a full store holds it to its word")
	city.resources["food"] = 0
	_check(Bargains.is_freed(city, household), "and an empty one frees it")

func test_no_other_work() -> void:
	var city: City = make_town()
	var household: Household = city.households[0]
	put_offer(city, household, "wood", Bargains.FOOD, 15)
	Bargains.strike(city, household.id)
	_check(Bargains.is_at(city, household, "wood") and not Bargains.is_at(city, household, "tools"), "it is paid for the work it was asked for")
	_check(city.find_auto_assignment_household(Building.new(-1, "farm", Vector2i(26, 12), Vector2i(3, 3))) != household, "and isn't given another while its place is marked")
	# Its promise outlives the smallness of the town.
	city = make_town()
	strike_on_promise(city)
	city.set_meta("no_bargains", true)
	_check(Bargains.get_cards(city).size() == 1, "a promise is shown for as long as it binds")

func test_settled_marks() -> void:
	var city: City = make_town()
	var first: Household = city.households[0]
	var second: Household = city.households[1]
	first.housing_status = Household.RESIDENCE_TEMPORARY
	second.housing_status = Household.RESIDENCE_TEMPORARY
	first.total_population = 2
	second.total_population = 6
	HouseholdMemory.touch_tie(city, first, second, -3, "the road here")
	HouseholdMemory.touch_tie(city, second, first, -3, "the road here")
	GroundMarks.put(city, first, "hut", HomeSites.choose(city, second, "hut")["tile"], true, true, "near the stores")
	GroundMarks.help(city, GroundMarks.get_mark(city, first.id, true))
	_check(not GroundQuarrels.contest_mark(city, second, "hut"), "where you lent a hand, no one contests it")
	GroundMarks.put(city, second, BuildingTiers.get_hand_work_type("woodcutter"), Vector2i(28, 20), false, true, "")
	HomeSites.mark(city, Vector2i(27, 19), Vector2i(30, 22), HomeSites.LAND_NONE)
	HomeSites.mark(city, Vector2i(27, 19), Vector2i(30, 22), HomeSites.LAND_PERMITTED)
	_check(HomeSites.get_land(city, Vector2i(28, 20)) == HomeSites.LAND_NONE and HomeSites.get_land(city, Vector2i(27, 19)) == HomeSites.LAND_PERMITTED, "land for homes goes round ground marked for work")

# Looking at a town must not count as asking it who plans.
func test_never_asked_stays_so() -> void:
	var city: City = make_town("")
	FoundingStakes.get_asking(city)
	FoundingStakes.get_list(city, "stakes")
	GroundMarks.get_spoken(city)
	_check(city.founding.is_empty() and not WhoPlans.is_on(city), "a town never asked stays so, however often it is looked at")

func test_saved_marks() -> void:
	var city: City = make_town()
	mark_home(city, city.households[0])
	GroundMarks.help(city, GroundMarks.get_mark(city, city.households[0].id, true))
	put_offer(city, city.households[2], "wood", Bargains.SHARE)
	Bargains.strike(city, city.households[2].id)
	put_offer(city, city.households[3], "tools", Bargains.FREE)
	var copy: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	for each: City in [city, copy]:
		Bargains.strike(each, each.households[3].id)
		live(each, 40)
	_check(GameState.capture_city(copy) == GameState.capture_city(city), "a helped mark, a marked workplace, open answers and a year's keep live on the same")
