extends SceneTree

# The community's wood (WIN1b; docs/sprint/briefs/WIN1_winter_options.md; TownMarket, WinterOptions): on
# market day the community sells the wood beyond its keep for food (option SELL), trades it for one chosen
# good (BARTER), and the player donates a month of a hearth's wood to one family (donate). Rules: selling
# never dips below the keep; barter conserves goods at the market's relative prices and moves no food; W2
# and selling exclude each other in a month; a gift moves shares and is judged only with social life on;
# the same state gives the same trades; the sell and barter signals fire where the brief says. With the
# options off the market plays as before (WIN1a's and TOOLR's reference towns, in their own tests).

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_the_keep()
	test_selling()
	test_selling_limits()
	test_buying_wins_the_month()
	test_barter()
	test_barter_limits()
	test_same_state_same_trades()
	test_signals()
	test_donate()
	test_review_fixes()
	if failure_count > 0:
		push_error("Winter community wood validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Winter community wood validation passed.")
	quit()

# A shared-compact town in winter (the test town's first day) with `wood` the community's, release open,
# every family without wood of its own and with `food` of its own to pay with.
func town(wood: int, food: int = 3000) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.resources["wood"] = wood
	city.resources["tools"] = 0
	city.resources["food"] = 100000
	TownCompact.set_preset(city, "shared")
	city.release = 1.0
	city.winter_short_mark = 0
	for household: Household in city.households:
		household.larder = 0.0
		household.values = {}
		household.value_strengths = {}
		TownLedger.set_share(household, "food", food)
	return city

func sorted(city: City) -> Array[Household]:
	var ordered: Array[Household] = city.households.duplicate()
	ordered.sort_custom(func(a: Household, b: Household) -> bool: return a.id < b.id)
	return ordered

func place(city: City, type: String, tile: Vector2i, household: Household) -> Building:
	var building: Building = Building.new(-1, type, tile, city.construction.get_size(type))
	city.add_building(building, household)
	return building

func test_the_keep() -> void:
	var city: City = town(5000)
	var hearths: float = TownMarket.get_hearths_wood_month(city)
	var season: int = city.get_season_index()
	var expected: float = 0.0
	for household: Household in city.households:
		expected += TownFuel.get_household_need(city, household, season) * float(EconomyBalance.COMMUNITY_WOOD_DAYS)
	_check(is_equal_approx(hearths, expected) and hearths > 0.0, "the hearths' month is each hearth's need over a month: %.1f, expected %.1f" % [hearths, expected])
	var keep: int = TownMarket.get_wood_keep(city)
	_check(keep == TownFuel.get_reserve(city, "wood") + int(ceil(hearths)), "with the release open the keep is the hearths' reserve and their month: %d" % keep)
	_check(TownMarket.get_spare_wood(city) == 5000 - keep, "the spare is what the community holds beyond it")
	city.release = 0.5
	_check(TownMarket.get_wood_keep(city) == keep + TownRelease.get_held_back(city, "wood"), "the release's held-back wood is kept too")
	city.release = 1.0
	city.set_meta(WinterOptions.W4, true)
	city.day_of_year = 200
	var autumn_keep: int = TownMarket.get_wood_keep(city)
	_check(autumn_keep >= TownFuel.get_reserve(city, "wood"), "W4's wood banked ahead is kept (reserve %d)" % TownFuel.get_reserve(city, "wood"))
	var site: City = town(5000)
	var before: int = TownMarket.get_wood_keep(site)
	site.construction.request_building(Building.BUILDING_WEAVER, Vector2i(36, 20))
	_check(TownMarket.get_wood_keep(site) > before, "wood an open site still waits for is kept")

func test_selling() -> void:
	var city: City = town(5000)
	var ordered: Array[Household] = sorted(city)
	var keep: int = TownMarket.get_wood_keep(city)
	var wood_stock: int = int(city.resources["wood"])
	var food_stock: int = int(city.resources["food"])
	var community_food: int = TownLedger.get_community(city, "food")
	var family_food: int = TownLedger.get_shares_total(city, "food")
	var sold: int = TownMarket.community_sells_wood(city, ordered)
	_check(sold > 0, "the community sells wood to families that want it (%d)" % sold)
	_check(TownLedger.get_community(city, "wood") >= keep, "selling never dips below the keep: holds %d, keeps %d" % [TownLedger.get_community(city, "wood"), keep])
	_check(int(city.resources["wood"]) == wood_stock and int(city.resources["food"]) == food_stock, "goods stay in the store: only whose they are changes")
	var paid: int = family_food - TownLedger.get_shares_total(city, "food")
	_check(paid > 0 and TownLedger.get_community(city, "food") == community_food + paid, "the food families paid is the community's: %d" % paid)
	var price: float = TownMarket.get_price(city, "wood")
	_check(abs(float(paid) - float(sold) * price) <= float(city.households.size()), "paid at the market's price (%d for %d wood at %.2f)" % [paid, sold, price])
	_check(WinterOptions.get_count(city, "wood_sold") == sold and WinterOptions.get_count(city, "food_for_sold") == paid, "and the season's tally counts it")
	_check(int(city.market_traded.get("wood", 0)) == sold, "the market's totals count it")

func test_selling_limits() -> void:
	# Nothing spare, nothing sold.
	var poor: City = town(10)
	_check(TownMarket.community_sells_wood(poor, sorted(poor)) == 0, "a community holding less than its keep sells nothing")
	# Families that cannot pay buy nothing.
	var broke: City = town(5000, 0)
	_check(TownMarket.community_sells_wood(broke, sorted(broke)) == 0, "families with no food of their own buy nothing")
	# No trade for a payment that rounds to nothing: a price under half a food a unit, one unit wanted.
	var cheap: City = town(5000)
	cheap.set_meta(FamilyWood.META, true)
	cheap.market_prices["wood"] = 0.01
	for household: Household in cheap.households:
		TownLedger.set_share(household, "food", 3000)
	var cheap_sold: int = TownMarket.community_sells_wood(cheap, sorted(cheap))
	var cheap_paid: int = 0
	for household: Household in cheap.households:
		cheap_paid += 3000 - TownLedger.get_share(household, "food")
	_check(cheap_sold == 0 or cheap_paid > 0, "wood is never sold for no food at all (%d wood for %d food)" % [cheap_sold, cheap_paid])
	# Without the reckoning the price is the market's capped price; with it, uncapped.
	var capped: City = town(5000)
	var price: float = TownMarket.get_sell_price(capped, 10, 1)
	_check(is_equal_approx(price, TownMarket.get_price(capped, "wood")), "without wood_reckoning the community sells at the market's last price")
	var reckoned: City = town(5000)
	reckoned.set_meta(FamilyWood.META, true)
	if FamilyWood.is_on(reckoned):
		var scarce: float = TownMarket.get_sell_price(reckoned, 100, 1)
		_check(scarce > TownMarket.get_base_price("wood") * EconomyBalance.MARKET_PRICE_MAX, "under wood_reckoning the community's price is uncapped: %.2f against a cap of %.2f" % [scarce, TownMarket.get_base_price("wood") * EconomyBalance.MARKET_PRICE_MAX])
		reckoned.market_last["wood"] = {"units": 1, "price": 3.0, "food": 3}
		reckoned.market_prices["wood"] = 3.0
		_check(is_equal_approx(TownMarket.get_sell_price(reckoned, 100, 1), 3.0), "and when the families' market cleared wood this month it sells at that price")
	else:
		_check(false, "the reckoning should be on in the test town")

func test_buying_wins_the_month() -> void:
	# W2 and selling both on, a community short of wood and a woodcutter's family holding plenty: it buys, and sells none.
	var both: City = town(0)
	both.set_meta(WinterOptions.W2, true)
	both.set_meta(WinterOptions.SELL, true)
	TownLedger.credit(both, both.households[1], "wood", 4000, "made")
	TownMarket.hold(both)
	_check(WinterOptions.get_count(both, "wood_bought") > 0, "W2 bought wood on market day (%d)" % WinterOptions.get_count(both, "wood_bought"))
	_check(WinterOptions.get_count(both, "wood_sold") == 0, "and in the month it bought it sold none")
	# Selling alone, with the community's wood plentiful: it sells on market day.
	var selling: City = town(5000)
	selling.set_meta(WinterOptions.SELL, true)
	TownMarket.hold(selling)
	_check(WinterOptions.get_count(selling, "wood_sold") > 0, "with only selling on, market day sells (%d)" % WinterOptions.get_count(selling, "wood_sold"))
	var off: City = town(5000)
	TownMarket.hold(off)
	_check(WinterOptions.get_count(off, "wood_sold") == 0 and WinterOptions.get_count(off, "wood_bartered") == 0, "with every option off market day sells and trades nothing of the community's")

# A town where one family (index 2) holds tools it offers and the community lacks the upkeep tools.
func barter_town() -> City:
	var city: City = town(5000)
	place(city, Building.BUILDING_FARM, Vector2i(28, 4), city.households[0])
	TownLedger.credit(city, city.households[2], "tools", 30, "made")
	city.wood_barter_for = "tools"
	return city

func test_barter() -> void:
	var city: City = barter_town()
	var ordered: Array[Household] = sorted(city)
	var wood_before: int = TownLedger.get_community(city, "wood")
	var tools_before: int = TownLedger.get_community(city, "tools")
	var food_before: int = TownLedger.get_shares_total(city, "food")
	var total_wood: int = int(city.resources["wood"])
	var total_tools: int = int(city.resources["tools"])
	var family_wood: Array[int] = []
	var family_tools: Array[int] = []
	for household: Household in ordered:
		family_wood.append(TownLedger.get_share(household, "wood"))
		family_tools.append(TownLedger.get_share(household, "tools"))
	var ratio: float = TownMarket.get_price(city, "wood") / TownMarket.get_price(city, "tools")
	_check(TownMarket.get_barter_need(city, "tools") > 0, "the community lacks tools for upkeep (%d)" % TownMarket.get_barter_need(city, "tools"))
	var given: int = TownMarket.community_barters_wood(city, ordered)
	_check(given > 0, "the community trades wood for tools (%d wood)" % given)
	_check(int(city.resources["wood"]) == total_wood and int(city.resources["tools"]) == total_tools, "goods are conserved: the store's wood and tools are unchanged")
	var tools_got: int = TownLedger.get_community(city, "tools") - tools_before
	_check(wood_before - TownLedger.get_community(city, "wood") == given and tools_got > 0, "the community gives %d wood and gets %d tools" % [given, tools_got])
	_check(TownLedger.get_shares_total(city, "food") == food_before, "no food moves")
	var worth_ok: bool = true
	for i in range(ordered.size()):
		var wood_in: int = TownLedger.get_share(ordered[i], "wood") - family_wood[i]
		var tools_out: int = family_tools[i] - TownLedger.get_share(ordered[i], "tools")
		if wood_in > 0 and absf(float(tools_out) - float(wood_in) * ratio) > 0.5 + 0.000001:
			worth_ok = false
		if (wood_in > 0) != (tools_out > 0):
			worth_ok = false
	_check(worth_ok, "each family's trade is at the market's relative price (a unit of wood is %.3f tools)" % ratio)
	_check(WinterOptions.get_count(city, "wood_bartered") == given and WinterOptions.get_count(city, "good_bartered") == tools_got, "the season's tally counts the trade")
	# Through market day: the barter runs from hold, and the trader's lots are not touched.
	var held: City = barter_town()
	TownMarket.hold(held)
	_check(WinterOptions.get_count(held, "wood_bartered") > 0, "market day runs the barter")

func test_barter_limits() -> void:
	# No need, no trade: the community's use of tools is met.
	var met: City = barter_town()
	met.add_resource("tools", 500, "made")
	_check(TownMarket.get_barter_need(met, "tools") == 0 and TownMarket.community_barters_wood(met, sorted(met)) == 0, "a community that has the good it would use trades nothing")
	# No spare wood, no trade.
	var dry: City = barter_town()
	dry.resources["wood"] = 5
	_check(TownMarket.community_barters_wood(dry, sorted(dry)) == 0, "a community with no spare wood trades none")
	# Nobody offers it.
	var none: City = town(5000)
	none.wood_barter_for = "tools"
	place(none, Building.BUILDING_FARM, Vector2i(28, 4), none.households[0])
	_check(TownMarket.community_barters_wood(none, sorted(none)) == 0, "with no family offering the good nothing trades")
	# Capped by the community's use: it never takes more than it needs.
	var capped: City = barter_town()
	var need: int = TownMarket.get_barter_need(capped, "tools")
	TownMarket.community_barters_wood(capped, sorted(capped))
	_check(TownLedger.get_community(capped, "tools") <= need + 1, "it takes no more of the good than it needs: %d against a need of %d" % [TownLedger.get_community(capped, "tools"), need])
	_check(not WinterOptions.set_option(town(0), WinterOptions.BARTER, "gold"), "a good the market doesn't offer cannot be chosen")

func state_of(city: City) -> String:
	var parts: Array = []
	for household: Household in sorted(city):
		parts.append([household.id, household.stores_share])
	return var_to_str([parts, city.resources, city.market_prices, city.winter_tally])

func test_same_state_same_trades() -> void:
	var first: City = barter_town()
	first.set_meta(WinterOptions.SELL, true)
	var second: City = barter_town()
	second.set_meta(WinterOptions.SELL, true)
	TownMarket.hold(first)
	TownMarket.hold(second)
	_check(state_of(first) == state_of(second), "the same state gives the same trades")

func test_signals() -> void:
	# SELL: spare wood beyond a season of the hearths while families want wood.
	var plenty: City = town(100000)
	WinterOptions.advance_month(plenty)
	_check(WinterOptions.is_unlocked(plenty, WinterOptions.SELL) and WinterOptions.get_notice(plenty, WinterOptions.SELL) != "", "a community with spare wood beyond a season of hearths, families wanting wood, unlocks selling")
	var thin: City = town(TownMarket.get_wood_keep(town(0)) + 50)
	WinterOptions.advance_month(thin)
	_check(not WinterOptions.is_unlocked(thin, WinterOptions.SELL), "a little spare wood does not")
	var unwanted: City = town(100000)
	for household: Household in unwanted.households:
		TownLedger.set_share(household, "wood", 100000)
	unwanted.resources["wood"] = 100000 + TownLedger.get_shares_total(unwanted, "wood")
	WinterOptions.advance_month(unwanted)
	_check(not WinterOptions.is_unlocked(unwanted, WinterOptions.SELL), "families that want no wood do not open selling")
	# BARTER: the community waits for a good families offer, with spare wood.
	var waiting: City = barter_town()
	waiting.wood_barter_for = ""
	WinterOptions.advance_month(waiting)
	_check(WinterOptions.is_unlocked(waiting, WinterOptions.BARTER) and str((waiting.winter_unlocked[WinterOptions.BARTER] as Dictionary)["good"]) == "tools", "a community short of tools that a family holds, with spare wood, unlocks barter for tools")
	_check(WinterOptions.set_option(waiting, WinterOptions.BARTER, "tools") and WinterOptions.get_state(waiting, WinterOptions.BARTER) == WinterOptions.ON, "and the player can choose it")
	var quiet: City = town(5000)
	place(quiet, Building.BUILDING_FARM, Vector2i(28, 4), quiet.households[0])
	WinterOptions.advance_month(quiet)
	_check(not WinterOptions.is_unlocked(quiet, WinterOptions.BARTER), "with no family holding what it waits for, barter stays locked")
	var pooled: City = ConstructionTest.make_city()
	pooled.resources["wood"] = 100000
	WinterOptions.advance_month(pooled)
	_check(not WinterOptions.is_unlocked(pooled, WinterOptions.SELL) and not WinterOptions.is_unlocked(pooled, WinterOptions.BARTER), "a pooled town has no market to open")

func test_donate() -> void:
	var city: City = town(3000)
	var target: Household = city.households[1]
	var season: int = city.get_season_index()
	var month: int = int(ceil(TownFuel.get_household_need(city, target, season) * float(EconomyBalance.WINTER_GIFT_DAYS)))
	var community: int = TownLedger.get_community(city, "wood")
	var grants: int = target.grants_received
	var result: Dictionary = WinterOptions.donate(city, target)
	_check(bool(result["ok"]) and int(result["amount"]) == month and month > 0, "a gift is a month of the hearth's wood: %d" % month)
	_check(TownLedger.get_share(target, "wood") == month and TownLedger.get_community(city, "wood") == community - month, "it moves the wood from the community's share to the family's own")
	_check(target.grants_received == grants + 1, "and counts as a grant")
	_check(int(result["approved"]) == 0 and int(result["resented"]) == 0, "with social life off no one judges it")
	_check(WinterOptions.get_count(city, "gifts") == 1 and WinterOptions.get_count(city, "gift_wood") == month, "the tally counts the gift")
	# Judged where social life is on: a family already favoured is resented.
	var judged: City = town(3000)
	judged.social.enabled = true
	var favoured: Household = judged.households[1]
	favoured.grants_received = 3
	favoured.grant_days = [judged.construction.day, judged.construction.day, judged.construction.day]
	var reply: Dictionary = WinterOptions.donate(judged, favoured)
	_check(bool(reply["ok"]) and int(reply["resented"]) > 0, "with social life on a gift to a family already favoured is resented (%d)" % int(reply["resented"]))
	_check(WinterOptions.get_count(judged, "gifts_resented") == int(reply["resented"]), "and the tally keeps the judgments")
	# Limits.
	var empty: City = town(0)
	_check(not bool(WinterOptions.donate(empty, empty.households[0])["ok"]), "an empty store gives nothing")
	var pooled: City = ConstructionTest.make_city()
	pooled.resources["wood"] = 500
	_check(not bool(WinterOptions.donate(pooled, pooled.households[0])["ok"]), "a pooled town has no family wood to give")
	var summer: City = town(3000)
	summer.day_of_year = 100
	var warm_target: Household = summer.households[0]
	if TownFuel.get_household_need(summer, warm_target, summer.get_season_index()) <= 0.0:
		_check(not bool(WinterOptions.donate(summer, warm_target)["ok"]), "no gift where no hearth burns")

func test_review_fixes() -> void:
	# Wood a family bought on market day is not wanted again by the community's sale.
	var city: City = town(5000)
	var ordered: Array[Household] = sorted(city)
	var before: Dictionary = TownMarket.get_wood_wants(city, ordered)
	var first: int = ordered[0].id
	TownMarket._wood_bought_today[city.get_instance_id()] = {first: int(before.get(first, 0))}
	var after: Dictionary = TownMarket.get_wood_wants(city, ordered)
	_check(int(before.get(first, 0)) > 0 and not after.has(first), "a family's wood bought today comes off what it still wants")
	# W2 on and still wanting wood: neither sells nor trades, though it bought nothing.
	var wants: City = town(TownMarket.get_wood_keep(town(0)) + 50)
	place(wants, Building.BUILDING_TOOLMAKER, Vector2i(12, 12), wants.households[0])
	wants.set_meta(WinterOptions.W2, true)
	wants.set_meta(WinterOptions.SELL, true)
	wants.wood_barter_for = "tools"
	var community_wood: int = TownLedger.get_community(wants, "wood")
	_check(TownMarket.get_community_wood_want(wants) > 0, "the test community still wants wood")
	TownMarket.hold(wants)
	_check(WinterOptions.get_count(wants, "wood_sold") == 0 and WinterOptions.get_count(wants, "wood_bartered") == 0 and TownLedger.get_community(wants, "wood") == community_wood, "buying wins the month even when it bought nothing: no sale, no trade")
	# The sell price reads back from the season's tally.
	var sold: City = town(5000)
	TownMarket.community_sells_wood(sold, sorted(sold))
	_check(WinterOptions.get_count(sold, "sell_price") > 0 and WinterOptions.get_cost_line(sold, WinterOptions.SELL).find("at 0.00") < 0, "the price of the season's sales shows in the cost line")

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
