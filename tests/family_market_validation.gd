extends SceneTree

# Families reckon every good at market from their own needs over their planning horizon, and every
# price comes from supply and demand with no cap (FamilyMarket, city meta "family_market", off by
# default; docs/MARKET_MODEL.md). Constructed cases: each good's keep follows the family's horizon, a
# maker offers beyond what its own making covers, prices have no cap or floor for any good, nothing
# trades for nothing, the meta off keeps the old market, and a played town is deterministic. With the
# meta off the pinned reference towns (TOOLR's, FUEL1's) prove play is unchanged field for field.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const Reference = preload("res://tests/tool_reserve_reference_town.gd")

const META: String = "family_market"
const HOME: Vector2i = Vector2i(10, 5)

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_off_keeps_the_old_market()
	test_food_keep_follows_the_horizon()
	test_tools_keep_is_the_upkeep_over_the_horizon()
	test_a_toolmaker_offers_beyond_its_own_making()
	test_tools_price_has_no_cap()
	test_tools_price_has_no_floor()
	test_the_price_reads_paying_demand()
	test_nothing_trades_for_nothing()
	test_work_reads_the_price()
	test_prices_prompt_a_review()
	test_work_weighs_its_inputs()
	test_the_market_card()
	test_no_one_works_at_a_glut()
	test_a_played_town()
	if failure_count > 0:
		push_error("Family market validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Family market validation passed.")
	quit()

# An autumn town under the shared compact, every family blank of values with a home and nothing of its
# own, and the meta on or off.
func town(on: bool = true) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.influence.self_sufficiency = true
	city.day_of_year = 200
	city.resources["food"] = 5000
	TownCompact.set_preset(city, "shared")
	for household: Household in city.households:
		blank(household)
		city.add_building(Building.new(-1, Building.BUILDING_HOUSE, HOME, Vector2i(2, 2)), household)
	if on:
		city.set_meta(META, true)
	return city

func blank(household: Household, strengths: Dictionary = {}) -> void:
	household.values = {}
	household.value_strengths.clear()
	for axis: String in HouseholdCharacter.AXES:
		household.personality[axis] = 0
	for value_id: String in strengths.keys():
		household.value_strengths[value_id] = int(strengths[value_id])

# A proper workplace the family works and paid for itself, so it keeps the holding up.
func holding(city: City, household: Household, type: String, tile: Vector2i) -> Building:
	var building: Building = Building.new(-1, type, tile, city.construction.get_size(type))
	building.funded = {"wood": {household.id: 10}}
	city.add_building(building, household)
	return building

func give(city: City, household: Household, good: String, amount: int) -> void:
	TownLedger.credit(city, household, good, amount, "made")

func test_off_keeps_the_old_market() -> void:
	var city: City = town(false)
	var family: Household = city.households[0]
	_check(not FamilyMarket.is_on(city), "the meta off, the family market is off")
	var old_food: int = int(ceil(HouseholdEconomy.get_daily_need(family) * float(EconomyBalance.MARKET_KEEPS_FOOD_DAYS)))
	_check(TownMarket.get_keep(city, family, "food") == old_food, "off, a family keeps the old 60 days of food (%d, got %d)" % [old_food, TownMarket.get_keep(city, family, "food")])
	# Off, tools stay clamped: five want 10 each, one offers 1.
	clamp_case(city)
	var price: float = TownMarket.get_price(city, "tools")
	_check(price <= EconomyBalance.MARKET_PRICE_MAX * TownMarket.get_base_price("tools") + 0.001, "off, the tools price stops at twice its worth: %.2f" % price)

func test_food_keep_follows_the_horizon() -> void:
	var city: City = town()
	var season: Household = city.households[0]
	var year: Household = city.households[1]
	var month: Household = city.households[2]
	blank(year, {"thrifty": 1, "cautious": 1})
	blank(month, {"lavish": 1, "daring": 1})
	for pair: Array in [[season, 3], [year, 12], [month, 1]]:
		var household: Household = pair[0]
		var expected: int = int(ceil(HouseholdEconomy.get_daily_need(household) * float(int(pair[1]) * Calendar.DAYS_PER_MONTH)))
		_check(TownMarket.get_keep(city, household, "food") == expected, "a %d-month planner keeps its eating over %d months (%d, got %d)" % [pair[1], pair[1], expected, TownMarket.get_keep(city, household, "food")])
	# What it keeps sets what it can pay with: the same food buys more for a one-month planner.
	give(city, year, "food", 400)
	give(city, month, "food", 400)
	_check(TownMarket.get_food_budget(city, month) > TownMarket.get_food_budget(city, year), "a short planner spends more of the same food (%.0f against %.0f)" % [TownMarket.get_food_budget(city, month), TownMarket.get_food_budget(city, year)])
	_check(int(TownMarket.get_wants(city, season).get("food", 0)) == 0, "food is what goods are paid in, never wanted at market")

func test_tools_keep_is_the_upkeep_over_the_horizon() -> void:
	var city: City = town()
	var farmer: Household = city.households[0]
	var farm: Building = holding(city, farmer, Building.BUILDING_FARM, Vector2i(28, 4))
	_check(city.get_upkeep_payer(farm) == farmer, "setup: the farmer keeps its farm up")
	var upkeep: float = float(farm.get_maintenance_tool_cost()) * float(3 * Calendar.DAYS_PER_MONTH) / float(farm.get_maintenance_interval())
	_check(TownMarket.get_keep(city, farmer, "tools") == int(ceil(upkeep)), "a season's planner keeps a season of upkeep in tools (%d, got %d)" % [int(ceil(upkeep)), TownMarket.get_keep(city, farmer, "tools")])
	_check(TownMarket.get_want(city, farmer, "tools") == int(ceil(upkeep)), "with none of its own it wants all of it")
	give(city, farmer, "tools", int(ceil(upkeep)) + 4)
	_check(int(TownMarket.get_offers(city, farmer).get("tools", 0)) == 4, "beyond its keep it offers the rest")
	blank(farmer, {"thrifty": 1, "cautious": 1})
	_check(TownMarket.get_want(city, farmer, "tools") > 0, "a year's planner wants more than it holds")
	# A family that doesn't keep its holding up has no upkeep to plan.
	var renter: Household = city.households[1]
	var shared: Building = Building.new(-1, Building.BUILDING_FARM, Vector2i(34, 4), city.construction.get_size(Building.BUILDING_FARM))
	city.add_building(shared, renter)
	_check(city.get_upkeep_payer(shared) == null and FamilyMarket.get_upkeep_tools_over(city, renter, 90) == 0.0, "the community keeps a holding it paid for up, so its family plans no upkeep")

func test_a_toolmaker_offers_beyond_its_own_making() -> void:
	var city: City = town()
	var maker: Household = city.households[0]
	var shop: Building = holding(city, maker, Building.BUILDING_TOOLMAKER, Vector2i(28, 4))
	var making: float = FamilyMarket.get_making_over(city, maker, "tools", 3 * Calendar.DAYS_PER_MONTH)
	_check(not shop.can_produce() or making > 0.0, "a working toolmaker makes tools over its horizon (%.1f)" % making)
	if making > 0.0:
		_check(TownMarket.get_keep(city, maker, "tools") < int(ceil(FamilyMarket.get_upkeep_tools_over(city, maker, 3 * Calendar.DAYS_PER_MONTH))), "its own making covers part of its upkeep, so it keeps less")
		give(city, maker, "tools", 20)
		_check(int(TownMarket.get_offers(city, maker).get("tools", 0)) >= 20 - TownMarket.get_keep(city, maker, "tools"), "and offers the rest of what it holds")

# Five farmers who keep their farms up want tools; the sixth family offers `spare` beyond its keep.
func clamp_case(city: City, spare: int = 1) -> void:
	for i in range(5):
		var household: Household = city.households[i]
		holding(city, household, Building.BUILDING_FARM, Vector2i(28 + 6 * i, 4))
		give(city, household, "food", 3000)
	var seller: Household = city.households[5]
	give(city, seller, "tools", TownMarket.get_keep(city, seller, "tools") + spare)
	TownMarket.hold(city)

func test_tools_price_has_no_cap() -> void:
	var city: City = town()
	clamp_case(city)
	var base: float = TownMarket.get_base_price("tools")
	var demand: int = 0
	for i in range(5):
		demand += int(floor(float(TownMarket.get_want(city, city.households[i], "tools")) * TownMarket.get_market_share(city.households[i])))
	var price: float = TownMarket.get_price(city, "tools")
	_check(price > EconomyBalance.MARKET_PRICE_MAX * base, "tools rise above twice their worth when many want them and one is offered: %.2f against base %.2f" % [price, base])
	_check(city.market_last.has("tools") and float(city.market_last["tools"]["price"]) == price, "and it is the price the market day traded at")

func test_tools_price_has_no_floor() -> void:
	var city: City = town()
	var buyer: Household = city.households[0]
	holding(city, buyer, Building.BUILDING_FARM, Vector2i(28, 4))
	give(city, buyer, "food", 3000)
	# The buyer holds all but one tool of its keep, so it wants one; another offers 400.
	give(city, buyer, "tools", maxi(0, TownMarket.get_keep(city, buyer, "tools") - 1))
	var seller: Household = city.households[5]
	give(city, seller, "tools", TownMarket.get_keep(city, seller, "tools") + 400)
	TownMarket.hold(city)
	var price: float = TownMarket.get_price(city, "tools")
	_check(price < EconomyBalance.MARKET_PRICE_MIN * TownMarket.get_base_price("tools") and price > 0.0, "a glut of tools falls below half their worth, and never to nothing: %.2f" % price)

# C1c: a want no food pays for is a want, not demand. Five farmers want tools; one spare is offered.
# C1d: the price moves only on demand that can pay.
func test_the_price_reads_paying_demand() -> void:
	var base: float = TownMarket.get_base_price("tools")
	var prices: Dictionary = {}
	for food: String in ["none", "some", "plenty"]:
		var city: City = town()
		for i in range(5):
			var household: Household = city.households[i]
			holding(city, household, Building.BUILDING_FARM, Vector2i(28 + 6 * i, 4))
			if food == "plenty":
				give(city, household, "food", 3000)
		if food == "some":
			# One farmer of the five can pay.
			give(city, city.households[0], "food", 3000)
		var seller: Household = city.households[5]
		give(city, seller, "tools", TownMarket.get_keep(city, seller, "tools") + 1)
		TownMarket.hold(city)
		prices[food] = TownMarket.get_price(city, "tools")
	_check(is_equal_approx(float(prices["none"]), base), "one spare tool against wants no one can pay for moves nothing: the last price (its worth) stands, %.2f" % prices["none"])
	_check(float(prices["some"]) >= float(prices["none"]) and float(prices["some"]) < float(prices["plenty"]), "one buyer who can pay prices it under five who can (%.2f <= %.2f < %.2f)" % [prices["none"], prices["some"], prices["plenty"]])
	_check(float(prices["plenty"]) > EconomyBalance.MARKET_PRICE_MAX * base, "buyers who can pay set the price as before: %.2f" % prices["plenty"])
	# C1d: supply no one wants leaves the last price: no trade, nothing learnt (under C1c it fell to 0.01).
	var glut: City = town()
	glut.market_prices["tools"] = 7.0
	var seller: Household = glut.households[5]
	give(glut, seller, "tools", TownMarket.get_keep(glut, seller, "tools") + 10)
	TownMarket.hold(glut)
	_check(is_equal_approx(TownMarket.get_price(glut, "tools"), 7.0), "tools offered and wanted by no one keep the last price: %.2f" % TownMarket.get_price(glut, "tools"))
	# C1d: paying wants with none offered raise the price, against a nominal supply of one; wants no one
	# can pay for leave it.
	for pays: bool in [true, false]:
		var short: City = town()
		short.market_prices["tools"] = 1.0
		holding(short, short.households[0], Building.BUILDING_FARM, Vector2i(28, 4))
		if pays:
			give(short, short.households[0], "food", 3000)
		var want: int = TownMarket.get_want(short, short.households[0], "tools")
		TownMarket.hold(short)
		var price: float = TownMarket.get_price(short, "tools")
		if pays:
			_check(want > 0 and price > base, "a farmer who can pay for %d tools with none offered raises the price above worth: %.2f" % [want, price])
			_check(not short.market_last.has("tools"), "and nothing trades")
		else:
			_check(is_equal_approx(price, 1.0), "wants no one can pay for with none offered leave the last price: %.2f" % price)

func test_nothing_trades_for_nothing() -> void:
	var city: City = town()
	var buyer: Household = city.households[0]
	holding(city, buyer, Building.BUILDING_FARM, Vector2i(28, 4))
	give(city, buyer, "food", 3000)
	give(city, buyer, "tools", maxi(0, TownMarket.get_keep(city, buyer, "tools") - 1))
	var seller: Household = city.households[5]
	give(city, seller, "tools", TownMarket.get_keep(city, seller, "tools") + 100000)
	var before: int = TownLedger.get_share(buyer, "tools")
	TownMarket.hold(city)
	var price: float = TownMarket.get_price(city, "tools")
	if int(round(price)) <= 0:
		_check(TownLedger.get_share(buyer, "tools") == before, "a tool whose price rounds to no food is not handed over (price %.2f)" % price)

# M2: once the market has priced tools, a family weighing the toolmaker's trade reads the price, and the
# head count of other toolmakers gives way to it.
func test_work_reads_the_price() -> void:
	var city: City = town()
	city.set_meta(FamilyMarket.META_WORK, true)
	var family: Household = city.households[0]
	# Two other families already make tools.
	holding(city, city.households[1], Building.BUILDING_TOOLMAKER, Vector2i(28, 4))
	holding(city, city.households[2], Building.BUILDING_TOOLMAKER, Vector2i(34, 4))
	var unpriced: Array = reasons(FamilyInitiative.get_work_desire(city, family, Building.BUILDING_TOOLMAKER))
	_check(not FamilyMarket.reads_price(city, "tools") and unpriced.has("others already make tools"), "before any market day priced tools, families count the other toolmakers: %s" % [unpriced])
	var base: float = TownMarket.get_base_price("tools")
	city.market_prices["tools"] = 4.0 * base
	var dear: Dictionary = FamilyInitiative.get_work_desire(city, family, Building.BUILDING_TOOLMAKER)
	var dear_reasons: Array = reasons(dear)
	_check(not dear_reasons.has("others already make tools"), "once tools are priced, the head count gives way to the price")
	_check(str(dear_reasons).contains("fetch") and term(dear, "fetch") > 3.9 and term(dear, "fetch") < 4.1, "tools at four times their worth pull with twice the weight: %.2f" % term(dear, "fetch"))
	city.market_prices["tools"] = 0.5 * base
	var cheap: Dictionary = FamilyInitiative.get_work_desire(city, family, Building.BUILDING_TOOLMAKER)
	_check(term(cheap, "fetch") < -1.9 and term(cheap, "fetch") > -2.1, "at half their worth they push away as hard: %.2f" % term(cheap, "fetch"))
	_check(float(dear["score"]) > float(cheap["score"]), "dear tools draw a family to toolmaking more than cheap ones")
	# family_market alone (M1) leaves work choice as it was.
	var m1: City = town()
	m1.market_prices["tools"] = 4.0 * base
	_check(not str(reasons(FamilyInitiative.get_work_desire(m1, m1.households[0], Building.BUILDING_TOOLMAKER))).contains("fetch"), "family_market alone never reads prices in work choice")
	var off: City = town(false)
	off.set_meta(FamilyMarket.META_WORK, true)
	off.market_prices["tools"] = 4.0 * base
	_check(not str(reasons(FamilyInitiative.get_work_desire(off, off.households[0], Building.BUILDING_TOOLMAKER))).contains("fetch"), "market_work without family_market does nothing")

# C1f (market_review): a live price far from worth has a family look at its work again; a stale one, or
# one some family is already setting up to answer, does not.
func test_prices_prompt_a_review() -> void:
	var city: City = town()
	city.set_meta(FamilyMarket.META_WORK, true)
	var farmer: Household = city.households[0]
	var farm: Building = holding(city, farmer, Building.BUILDING_FARM, HOME)
	city.resources["food"] = 100000
	_check(FamilyInitiative.get_food_insecurity(city) <= 0.0, "setup: the town's food is secure")
	city.market_prices["tools"] = 4.0 * TownMarket.get_base_price("tools")
	_check(not OccupationReview.get_triggers(city, farmer, farm).has(OccupationReview.PRICE) and FamilyMarket.reads_price(city, "tools"), "off, dear tools weigh in a choice but prompt no one to look")
	city.set_meta(FamilyMarket.META_REVIEW, true)
	_check(not FamilyMarket.reads_price(city, "tools") and not FamilyMarket.gets_price_news(city, "food"), "on, a price paying demand never set tells nothing")
	FamilyMarket.note_priced(city, "tools")
	var triggers: Array[String] = OccupationReview.get_triggers(city, farmer, farm)
	_check(triggers.has(OccupationReview.PRICE) and OccupationReview.is_urgent(triggers), "a live price at four times worth does, without waiting a year: %s" % [triggers])
	_check(not FamilyMarket.gets_price_news(city, "tools"), "a toolmaker has no reason to leave dear tools")
	city.market_prices["tools"] = 1.9 * TownMarket.get_base_price("tools")
	_check(not FamilyMarket.gets_price_news(city, "food"), "under twice its worth it is no news")
	city.market_prices["tools"] = 0.4 * TownMarket.get_base_price("tools")
	_check(not FamilyMarket.gets_price_news(city, "tools") and not FamilyMarket.gets_price_news(city, "food"), "cheap tools send no toolmaker away: buyers may only be poor")
	city.market_prices["tools"] = 4.0 * TownMarket.get_base_price("tools")
	city.resources["food"] = 0
	_check(FamilyInitiative.get_food_insecurity(city) >= OccupationReview.SHORTAGE_TRIGGER, "setup: the town's food is insecure")
	_check(not FamilyMarket.gets_price_news(city, "food") and FamilyMarket.gets_price_news(city, "wood"), "with food insecure, dear tools call a woodcutter but no farmer")
	city.resources["food"] = 100000
	var project: ConstructionProject = city.construction.request_building("tool_mender", FamilyInitiative.choose_site(city, city.households[1], "tool_mender"), ConstructionProject.REQUESTED_BY_HOUSEHOLD, city.households[1].id, city.households[1].id)
	_check(project != null and not FamilyMarket.gets_price_news(city, "food"), "with a family already setting up to make tools, the rest wait to see")
	city.construction.projects.erase(project)
	_check(FamilyMarket.gets_price_news(city, "food"), "setup: without it they look")
	city.construction.day += EconomyBalance.PRICE_LIVE_DAYS + 1
	_check(not FamilyMarket.gets_price_news(city, "food") and not FamilyMarket.reads_price(city, "tools"), "a price no one has paid for a season tells nothing")
	var loaded: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	_check(loaded.market_priced_days == city.market_priced_days and not loaded.market_priced_days.is_empty(), "the days prices were set come back with the save")

func reasons(desire: Dictionary) -> Array:
	return (desire["terms"] as Array).map(func(t: Dictionary) -> String: return str(t["reason"]))

# The weight of the first term whose reason contains `part` (0 if none).
func term(desire: Dictionary, part: String) -> float:
	for t: Dictionary in desire["terms"]:
		if str(t["reason"]).contains(part):
			return float(t["weight"])
	return 0.0

# M3: the Overview tells the player what the last market day found dear, cheap or offered by no one,
# from what the market day noted; reading the page never changes the town.
# C1 (meta "market_worth"): a carver uses no tools that fetch more at market than its carving is worth,
# and carves again once tools are cheap. Off, it carves whatever tools fetch.
func test_work_weighs_its_inputs() -> void:
	for worth: bool in [true, false]:
		var city: City = town()
		if worth:
			city.set_meta(FamilyMarket.META_WORTH, true)
		var carver: Household = city.households[0]
		var shop: Building = holding(city, carver, "carver", Vector2i(6, 6))
		give(city, carver, "tools", 10)
		give(city, carver, "wood", 10)
		var inputs: Dictionary = {"wood": 1, "tools": 1}
		city.market_prices["tools"] = 9.0
		var tools_before: int = TownLedger.get_share(carver, "tools")
		var made: int = city.apply_input_output_production("carved_goods", 2, inputs, shop)
		if worth:
			_check(made == 0 and TownLedger.get_share(carver, "tools") == tools_before, "with tools at 9 food and carvings worth %.1f, the carver keeps its tools (made %d)" % [TownMarket.get_base_price("carved_goods"), made])
			city.market_prices["tools"] = 2.0
			_check(city.apply_input_output_production("carved_goods", 2, inputs, shop) == 2, "with tools at 2 food, it carves")
		else:
			_check(made == 2, "off, the carver carves whatever tools fetch (made %d)" % made)

func test_the_market_card() -> void:
	var city: City = town()
	clamp_case(city)
	var lines: Array = FamilyMarket.get_card_lines(city)
	var tools_line: Array = lines.filter(func(line: String) -> bool: return line.begins_with("Tools: dear"))
	_check(tools_line.size() == 1 and str(tools_line[0]).contains("5 families wanted") and str(tools_line[0]).contains("1 offered"), "dear tools are told with who wanted and who offered: %s" % [lines])
	_check(str(lines[0]).begins_with("No one offered"), "a good no one offers comes first: %s" % [lines])
	# The stockpile as the first day places it: a town that never ticked would have it placed by any
	# first reader (DEF-UI1, no change to play), which is not what this checks.
	city.logistics.ensure_ready()
	var before: String = JSON.stringify(GameState.capture_city(city))
	var cards: Array = SidebarOverviewPage.get_attention(city).filter(func(c: Dictionary) -> bool: return str(c["title"]) == "What the market day said")
	_check(cards.size() == 1, "the Overview shows the market card")
	SidebarOverviewPage.build({"city": city})
	_check(JSON.stringify(GameState.capture_city(city)) == before, "building the Overview leaves the saved town as it was")
	# Wanted with none offered.
	var dry: City = town()
	var buyer: Household = dry.households[0]
	holding(dry, buyer, Building.BUILDING_FARM, Vector2i(28, 4))
	give(dry, buyer, "food", 3000)
	TownMarket.hold(dry)
	_check(str(FamilyMarket.get_card_lines(dry)).contains("No one offered tools: 1 family wanted"), "a good no one offers is told: %s" % [FamilyMarket.get_card_lines(dry)])
	# Off, no card.
	var off: City = town(false)
	clamp_case(off)
	_check(SidebarOverviewPage.get_market_card(off).is_empty(), "off, the Overview has no market card")

func test_a_played_town() -> void:
	var first: City = Reference.make()
	first.set_meta(META, true)
	Reference.play(first, 150)
	var second: City = Reference.make()
	second.set_meta(META, true)
	Reference.play(second, 150)
	_check(Reference.fingerprint(first) == Reference.fingerprint(second), "a played town under the family market plays the same twice")
	for good: String in first.market_prices.keys():
		var price: float = float(first.market_prices[good])
		_check(price > 0.0 and is_finite(price), "every price is above nothing and finite: %s %.2f" % [good, price])
	var off: City = Reference.make()
	Reference.play(off, 150)
	_check(Reference.fingerprint(off) != Reference.fingerprint(first), "the meta changes play (so this test can fail)")

# Past a year's use in store, those who make wood ease off; at twice that they do a little. Not with the market off.
func test_no_one_works_at_a_glut() -> void:
	var city: City = town(false)
	var cutter: Building = holding(city, city.households[0], Building.BUILDING_WOODCUTTER, Vector2i(20, 20))
	city.resources["wood"] = 50000
	_check(FamilyMarket.get_glut_pace(city, cutter) == 1.0, "with the living market off a glut slows no one")
	city.live_market = true
	_check(is_equal_approx(FamilyMarket.get_glut_pace(city, cutter), EconomyBalance.GLUT_LEAST) and OccupationReview.is_oversupplied(city, cutter), "with it on, a great glut leaves little work and a reason to look at it again")
	city.resources["wood"] = int(EconomyBalance.GLUT_FLOOR)
	_check(FamilyMarket.get_glut_pace(city, cutter) == 1.0, "a store the town will use slows no one")
	var farm: Building = holding(city, city.households[1], Building.BUILDING_FARM, Vector2i(30, 30))
	_check(FamilyMarket.get_glut_pace(city, farm) == 1.0, "and food is never a glut")

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
