extends SceneTree

# Trade between the towns of one nation (NationTrade) and the community's ways of raising goods
# (CommunityLevers; docs/COINS_AND_NATIONS.md): towns differ and their prices answer to trade; offers in
# and out move only the community's goods, and refuse what neither side can or would do; carts take time;
# traders deal with families in coin; the toll, buying and the levy; and it survives a save.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_only_the_nations_towns()
	test_prices_answer_to_trade()
	test_a_proposal_goes_and_comes_back()
	test_no_free_lunch()
	test_only_community_goods()
	test_offers_come_in()
	test_traders_deal_with_families()
	test_pedlars_come_without_a_road()
	test_the_community_deals_with_a_trader()
	test_the_toll()
	test_buying_and_levying()
	test_the_cards()
	test_it_survives_a_save()
	if failure_count > 0:
		push_error("Nation trade validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Nation trade validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

func world() -> WorldMapData:
	var made: WorldMapData = WorldMapData.new()
	made.world_size = Vector2(4000, 2000)
	for index in range(8):
		var settlement: WorldMapData.Settlement = WorldMapData.Settlement.new()
		settlement.id = index
		settlement.name = "Town %d" % index
		settlement.position = Vector2(1000 + 60 * (index + 1), 1000)
		settlement.population = 1500 + 500 * index
		settlement.kingdom_id = 1 if index == 2 else 0
		made.settlements.append(settlement)
	return made

# A coin town of private families, fed, that knows its nation's towns; the community holds some goods.
func town() -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.social.set_enabled(true)
	for good: String in ["wood", "food", "tools"]:
		city.resources[good] = 0
	TownCompact.set_preset(city, "private")
	for household: Household in city.households:
		household.larder = 0.0
		household.values = {}
		household.value_strengths = {}
		TownLedger.credit(city, household, "food", int(ceil(HouseholdEconomy.get_daily_need(household) * 70.0)), "made")
	var kingdom: WorldMapData.Kingdom = WorldMapData.Kingdom.new()
	kingdom.id = 0
	kingdom.name = "Testmark"
	NationCoin.join(city, 1, kingdom)
	# Whatever this nation would choose, these are the rules with no policy leaning on them.
	city.nation["policy"] = NationPolicy.NEUTRAL.duplicate()
	NationTrade.meet_towns(city, world(), Vector2(1000, 1000))
	city.add_resource("wood", 200, "made")
	city.add_resource("tools", 40, "made")
	return city

func test_only_the_nations_towns() -> void:
	var city: City = town()
	var names: Array = NationTrade.get_towns(city).map(func(t: Dictionary) -> String: return str(t["name"]))
	_check(names.size() == EconomyBalance.TRADE_TOWNS_KNOWN and not names.has("Town 2"), "it deals with its own nation's nearest towns: %s" % [names])
	_check(int(NationTrade.get_towns(city)[0]["days"]) < int(NationTrade.get_towns(city)[5]["days"]), "and farther towns take longer")
	var leans: Dictionary = {}
	for t: Dictionary in NationTrade.get_towns(city):
		for good: String in NationTrade.get_goods(city):
			leans[NationTrade.get_lean(t, good)] = true
	_check(leans.size() == 3, "towns have plenty of some goods and lack others")
	var free: City = ConstructionTest.make_city()
	NationTrade.meet_towns(free, world(), Vector2.ZERO)
	NationTrade.advance_month(free)
	NationTrade.advance_day(free)
	_check(free.nation.is_empty() and SidebarTradeCards.get_blocks(free).is_empty(), "a town of no nation has none of this")

func test_prices_answer_to_trade() -> void:
	var city: City = town()
	var other: Dictionary = NationTrade.get_towns(city)[0]
	var before: float = NationTrade.get_price(city, other, "wood")
	NationTrade.change_stock(city, other, "wood", 300)
	var after: float = NationTrade.get_price(city, other, "wood")
	_check(after < before, "selling a town wood makes wood cheaper there")
	NationTrade.advance_month(city)
	var later: float = NationTrade.get_price(city, other, "wood")
	_check(later > after and later <= before + 0.01, "and its price comes back over the months")

func test_a_proposal_goes_and_comes_back() -> void:
	var city: City = town()
	var other: Dictionary = NationTrade.get_towns(city)[1]
	city.nation["draft"] = {"town": 1, "give": "wood", "give_amount": 40, "get": "coin", "get_amount": 1}
	NationTrade.act(city, {"do": "draft", "part": "fair"})
	var asked: int = int(city.nation["draft"]["get_amount"])
	_check(asked > 1 and NationTrade.get_refusal(city) == "", "the most they'd give is taken: %d" % asked)
	NationTrade.act(city, {"do": "draft", "part": "get_amount", "steps": 1})
	_check(NationTrade.get_refusal(city) != "" and not NationTrade.send_draft(city), "more than that is refused")
	city.nation["draft"]["get_amount"] = asked
	var coin: int = int(city.resources["coin"])
	NationTrade.act(city, {"do": "send"})
	_check(TownLedger.get_community(city, "wood") == 160 and int(city.resources["coin"]) == coin, "the goods leave, and nothing is back yet")
	city.construction.day += 2 * NationTrade.get_days(city, other) - 1
	NationTrade.advance_day(city)
	_check(int(city.resources["coin"]) == coin, "a cart takes its days")
	city.construction.day += 1
	NationTrade.advance_day(city)
	_check(int(city.resources["coin"]) == coin + asked and (city.nation["journeys"] as Array).is_empty(), "and brings back what was agreed")

# Trading back and forth with one town never gains.
func test_no_free_lunch() -> void:
	var city: City = town()
	var other: Dictionary = NationTrade.get_towns(city)[0]
	for pair: Array in [["wood", "tools"], ["wood", "coin"], ["coin", "food"], ["tools", "coin"]]:
		var got: int = NationTrade.get_most(city, other, pair[0], 60, pair[1])
		NationTrade.change_stock(city, other, pair[0], 60)
		NationTrade.change_stock(city, other, pair[1], -got)
		var back: int = NationTrade.get_most(city, other, pair[1], got, pair[0])
		_check(back <= 60, "%s for %s and back gives %d for 60" % [pair[0], pair[1], back])
		(other["stocks"] as Dictionary).clear()
	_check(NationTrade.get_most(city, other, "wood", 100000, "tools") <= int(NationTrade.get_stock(city, other, "tools") * EconomyBalance.TRADE_STOCK_PART), "a town keeps part of its stock whatever it is offered")

func test_only_community_goods() -> void:
	var city: City = town()
	TownLedger.credit(city, city.households[0], "bricks", 500, "made")
	_check(not NationTrade.get_givable(city).has("bricks"), "families' goods are not the player's to trade")
	_check(not NationTrade.strike(city, 0, "bricks", 10, "coin", 1), "nor can a deal take them")
	_check(TownLedger.get_share(city.households[0], "bricks") == 500, "they stay the family's")
	_check(not NationTrade.strike(city, 0, "wood", 201, "coin", 1), "nor more than the community holds")

func test_offers_come_in() -> void:
	var city: City = town()
	var seen: int = 0
	for month in range(24):
		city.construction.day += 30
		NationTrade.advance_day(city)
		NationTrade.advance_month(city)
		_check((city.nation["offers"] as Array).size() <= EconomyBalance.TRADE_OFFERS_STANDING, "only so many offers stand at once")
		for offer: Dictionary in city.nation["offers"]:
			_check(int(offer["give_amount"]) <= TownLedger.get_community(city, offer["give"]), "none asks for what the community lacks")
		seen = int(city.nation.get("offers_made", 0))
		for offer: Dictionary in city.nation["offers"]:
			var town: Dictionary = NationTrade.get_towns(city)[int(offer["town"])]
			_check(float(int(offer["give_amount"])) * NationTrade.get_worth(city, offer["give"]) >= EconomyBalance.TRADE_OFFER_ROAD_COST * NationTrade.get_days(city, town), "no one sends a cart so far for so little: %s" % [offer])
	_check(seen >= 5, "towns send offers: %d in two years" % seen)
	while (city.nation["offers"] as Array).is_empty():
		city.construction.day += 1
		NationTrade.receive_offer(city)
	var first: Dictionary = (city.nation["offers"][0] as Dictionary).duplicate()
	var held: int = TownLedger.get_community(city, first["give"])
	NationTrade.act(city, {"do": "accept", "offer": first["id"]})
	_check(TownLedger.get_community(city, first["give"]) == held - int(first["give_amount"]) and (city.nation["journeys"] as Array).size() == 1, "an accepted offer sends the cart")
	_check(not NationTrade.accept(city, int(first["id"])), "once")
	city.construction.day += EconomyBalance.TRADE_OFFER_DAYS + 1
	NationTrade.advance_day(city)
	_check((city.nation["offers"] as Array).is_empty(), "offers lapse")

func dear_and_cheap(city: City) -> void:
	# Wood is worth little here and tools much, so any trader wants one and brings the other.
	city.market_prices["wood"] = 0.3
	city.market_prices["tools"] = 60.0

func test_traders_deal_with_families() -> void:
	var city: City = town()
	dear_and_cheap(city)
	var cutter: Household = city.households[0]
	TownLedger.credit(city, cutter, "wood", 1200, "made")
	var purse: int = NationCoin.get_purse(cutter)
	var before: Dictionary = {"wood": int(city.resources["wood"]), "coin": int(city.resources["coin"])}
	city.trade.arrive(10, TownTrade.LINK_ROAD)
	_check(NationTrade.get_towns(city).any(func(t: Dictionary) -> bool: return t["name"] == city.trade.partner_name), "the trader is from a town of the nation")
	_check(city.trade.offers.has("tools") or (city.nation["trader"]["sold"] as Dictionary).has("tools"), "it brings what is dear here")
	var sold: int = int((city.nation["trader"]["bought"] as Dictionary).get("wood", 0))
	_check(sold > 0 and NationCoin.get_purse(cutter) > purse, "a family sells it what is cheap here, for coin")
	_check(int(city.resources["wood"]) == before["wood"] - sold and TownLedger.get_community(city, "wood") == 200, "the wood leaves town, and none of it the community's")
	_check(city.trade.get_lots().any(func(lot: Dictionary) -> bool: return lot["give"] == "wood"), "and it still has business for the community")
	_check(int(city.resources["coin"]) != before["coin"], "and coin comes in or goes out")
	for household: Household in city.households:
		_check(NationCoin.get_purse(household) >= 0, "no purse below nothing")

func test_pedlars_come_without_a_road() -> void:
	var city: City = town()
	_check(city.trade.get_link() == TownTrade.LINK_NONE and city.trade.get_visit_interval(TownTrade.LINK_NONE) > city.trade.get_visit_interval(TownTrade.LINK_ROAD), "with no road, traders come seldomer")
	city.day_of_year = 100
	for _day in range(EconomyBalance.TRADE_PEDLAR_INTERVAL_DAYS + 1):
		city.construction.day += 1
		city.trade.advance_day()
	_check(city.trade.visits > 0, "but they come")
	var other: Dictionary = NationTrade.get_towns(city)[0]
	var days: int = NationTrade.get_days(city, other)
	city.trade._link = TownTrade.LINK_ROAD
	city.trade._link_version = city.construction.roads_version
	_check(NationTrade.get_days(city, other) * 2 == days, "a road halves every journey at once")

func test_the_community_deals_with_a_trader() -> void:
	var city: City = town()
	dear_and_cheap(city)
	city.trade.arrive(city.construction.day, TownTrade.LINK_ROAD)
	var lots: Array[Dictionary] = city.trade.get_lots()
	var for_coin: int = -1
	for index in range(lots.size()):
		if lots[index]["give"] == "wood" and lots[index]["get"] == "coin":
			for_coin = index
	_check(for_coin >= 0, "the trader pays coin for the community's wood: %s" % [lots])
	if for_coin < 0:
		return
	var chest: int = TownLedger.get_community(city, "coin")
	var carried: int = int(city.trade.offers["coin"])
	var lot: Dictionary = lots[for_coin]
	_check(city.trade.accept_lot(for_coin), "a lot can be taken")
	_check(TownLedger.get_community(city, "coin") == chest + int(lot["get_amount"]) and int(city.trade.offers.get("coin", 0)) == carried - int(lot["get_amount"]), "coin goes from its purse to the chest")

func test_the_toll() -> void:
	var chests: Array[int] = []
	for rate: float in [0.0, 0.2]:
		var city: City = town()
		CommunityLevers.act(city, {"do": "toll", "rate": rate})
		# No food to spare, so nobody can pay in it.
		for household: Household in city.households:
			TownLedger.set_share(household, "food", int(HouseholdEconomy.get_daily_need(household) * 40.0))
		TownLedger.credit(city, city.households[1], "wood", 1000, "made")
		var chest: int = TownLedger.get_community(city, "coin")
		var coin: int = int(city.resources["coin"])
		TownMarket.hold(city)
		_check(int(city.resources["coin"]) == coin, "a toll moves coin, and makes none")
		chests.append(TownLedger.get_community(city, "coin") - chest)
	_check(chests[0] == 0 and chests[1] > 0, "a toll brings the community coin: %s" % [chests])

func test_buying_and_levying() -> void:
	var city: City = town()
	var giving: Household = city.households[0]
	var keeping: Household = city.households[1]
	giving.values = {"common_stores": true}
	giving.value_strengths = {"common_stores": 2}
	keeping.values = {"private_holdings": true}
	keeping.value_strengths = {"private_holdings": 2}
	for household: Household in [giving, keeping]:
		TownLedger.credit(city, household, "bricks", 40, "made")
	city.nation["lever_good"] = "bricks"
	var total: int = int(city.resources["bricks"])
	var purse: int = NationCoin.get_purse(giving)
	CommunityLevers.act(city, {"do": "buy"})
	var bought: int = TownLedger.get_community(city, "bricks")
	_check(bought > 0 and NationCoin.get_purse(giving) > purse and int(city.resources["bricks"]) == total, "the community buys with its coin: %d" % bought)
	_check(giving.trust_progress == 0.0 and keeping.trust_progress == 0.0, "and nobody minds")
	CommunityLevers.act(city, {"do": "levy"})
	_check(TownLedger.get_community(city, "bricks") > bought, "a levy takes more, unpaid")
	_check(keeping.trust_progress + float(keeping.trust) < giving.trust_progress + float(giving.trust) and giving.trust_progress < 0.0, "it costs trust, most with families that keep to their own")
	_check(CommunityLevers.levy(city, "bricks") == 0 and CommunityLevers.get_levy_wait(city) > 0, "and only once a season")
	_check(TownLedger.get_share(keeping, "food") >= TownMarket.get_keep(city, keeping, "food"), "never what a family lives on")

func test_the_cards() -> void:
	var city: City = town()
	while (city.nation["offers"] as Array).is_empty():
		city.construction.day += 1
		NationTrade.receive_offer(city)
	var titles: Array = SidebarTradeCards.get_blocks(city).map(func(b: Dictionary) -> String: return str(b.get("title", b.get("text", ""))))
	for wanted: String in ["Market toll", "Buy or levy", "Propose a trade"]:
		_check(titles.has(wanted), "the page shows %s: %s" % [wanted, titles])
	var sidebar: TownSidebar = TownSidebar.new()
	sidebar.context = {"city": city}
	_check(sidebar.get_tabs().size() == TownSidebar.TABS.size() + 1, "a nation's town has a Trade page")
	city.nation = {}
	_check(sidebar.get_tabs().size() == TownSidebar.TABS.size() + (1 if WagonTrain.is_on(city) else 0), "and another town only for its wagons")
	city.set_meta("no_wagon_train", true)
	_check(sidebar.get_tabs().size() == TownSidebar.TABS.size(), "without them, it has none")
	sidebar.free()
	city = town()
	for part: String in ["town", "give", "give_amount", "get", "get_amount"]:
		for steps: int in [1, -1, 1, 1]:
			NationTrade.act(city, {"do": "draft", "part": part, "steps": steps})
			var draft: Dictionary = NationTrade.get_draft(city)
			_check(draft["give"] != draft["get"] and int(draft["give_amount"]) >= 1 and int(draft["get_amount"]) >= 1, "every step leaves an offer that makes sense: %s" % draft)

func test_it_survives_a_save() -> void:
	var city: City = town()
	dear_and_cheap(city)
	city.trade.arrive(city.construction.day, TownTrade.LINK_ROAD)
	NationTrade.strike(city, 1, "wood", 40, "coin", 5)
	CommunityLevers.act(city, {"do": "toll", "rate": 0.1})
	var restored: City = GameState.restore_city(str_to_var(var_to_str(GameState.capture_city(city))))
	_check(restored.nation == city.nation, "towns, carts and offers come back from a save")
	for day in range(70):
		for one: City in [city, restored]:
			one.tick()
			if day % 30 == 29:
				one.advance_household_lifecycle_month(0)
	_check(var_to_str(GameState.capture_city(restored)) == var_to_str(GameState.capture_city(city)), "and play goes on the same")
