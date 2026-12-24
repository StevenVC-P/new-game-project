extends SceneTree

# A nation's own currency and trade policies (NationPolicy; docs/COINS_AND_NATIONS.md): it decides by its
# character and its year, gives notice, and the town can't set them; each policy does what it says; the
# law binds offers, lots and proposals; it survives a save, and an older save takes its nation's policies.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_nations_differ_and_decide()
	test_changes_come_with_notice()
	test_the_player_cannot_set_them()
	test_currency_policies()
	test_duty_and_licences()
	test_the_law_binds_every_deal()
	test_a_sought_good_is_dearer()
	test_the_words()
	test_saves_old_and_new()
	test_no_nation_no_policies()
	if failure_count > 0:
		push_error("Nation policy validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Nation policy validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

func world() -> WorldMapData:
	var made: WorldMapData = WorldMapData.new()
	made.world_size = Vector2(4000, 2000)
	for index in range(6):
		var settlement: WorldMapData.Settlement = WorldMapData.Settlement.new()
		settlement.id = index
		settlement.name = "Town %d" % index
		settlement.position = Vector2(1060 + 60 * index, 1000)
		settlement.population = 2000
		settlement.kingdom_id = 0
		made.settlements.append(settlement)
	return made

func town(changes: Dictionary = {}) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.social.set_enabled(true)
	TownCompact.set_preset(city, "private")
	var kingdom: WorldMapData.Kingdom = WorldMapData.Kingdom.new()
	kingdom.id = 0
	kingdom.name = "Testmark"
	NationCoin.join(city, 1, kingdom)
	NationTrade.meet_towns(city, world(), Vector2(1000, 1000))
	for good: String in ["wood", "tools", "carved_goods"]:
		city.add_resource(good, 200, "made")
	set_policy(city, changes)
	return city

func set_policy(city: City, changes: Dictionary) -> void:
	var policy: Dictionary = NationPolicy.NEUTRAL.duplicate()
	policy.merge(changes, true)
	city.nation["policy"] = policy
	NationPolicy.clear_unlawful(city)

func test_nations_differ_and_decide() -> void:
	var characters: Dictionary = {}
	var events: Dictionary = {}
	for id in range(24):
		var nation: Dictionary = {"id": id, "name": "Nation %d" % id, "metal": "tin"}
		characters[NationPolicy.get_character(nation)] = true
		_check(NationPolicy.get_event(nation, 0) == NationPolicy.PEACE, "the first year is quiet")
		for year in range(1, 6):
			events[NationPolicy.get_event(nation, year)] = true
	_check(characters.size() == NationPolicy.CHARACTERS.size() and events.size() == 4, "nations differ, and so do their years")
	var policies: Dictionary = {}
	for character: String in NationPolicy.CHARACTERS:
		for event: String in NationPolicy.EVENT_LINES:
			var policy: Dictionary = NationPolicy.decide(character, event)
			policies[policy] = true
			_check(policy.keys() == NationPolicy.NEUTRAL.keys() and NationPolicy.DUTIES.has(policy["duty"]), "%s in %s decides everything" % [character, event])
			_check(NationPolicy.get_lines(policy).all(func(line: String) -> bool: return line != ""), "and every part has words")
		_check(float(NationPolicy.decide(character, NationPolicy.WAR)["duty"]) > float(NationPolicy.decide(character, NationPolicy.POOR_HARVEST)["duty"]), "war costs traders more than a poor harvest")
	_check(policies.size() >= 12, "they come to many different policies: %d" % policies.size())

func test_changes_come_with_notice() -> void:
	var city: City = town()
	NationPolicy.adopt(city)
	var changes: int = 0
	for month in range(1, 97):
		city.resources["migration_month_index"] = month
		var before: Dictionary = NationPolicy.get_policy(city).duplicate()
		NationPolicy.advance_month(city)
		_check(NationPolicy.get_policy(city) == before, "an announcement changes nothing yet")
		var announced: Dictionary = (city.nation["coming"] as Dictionary).duplicate(true)
		city.construction.day += EconomyBalance.NATION_NOTICE_DAYS - 1
		NationPolicy.advance_day(city)
		_check(NationPolicy.get_policy(city) == before, "nor before its day")
		city.construction.day += 1
		NationPolicy.advance_day(city)
		if not announced.is_empty():
			changes += 1
			_check(NationPolicy.get_policy(city) == announced["policy"] and (city.nation["coming"] as Dictionary).is_empty(), "then it is in force")
	_check(changes >= 2, "a nation's policies change over eight years: %d times" % changes)

func test_the_player_cannot_set_them() -> void:
	var city: City = town()
	var before: Dictionary = NationPolicy.get_policy(city).duplicate()
	for option: Dictionary in [{"do": "policy"}, {"do": "duty", "rate": 0.0}, {"do": "toll", "rate": 0.1}]:
		NationTrade.act(city, option)
		CommunityLevers.act(city, option)
	_check(NationPolicy.get_policy(city) == before, "nothing the player does sets the nation's policy")
	_check(not SidebarTradeCards.get_policy_card(city).has("buttons"), "and its card offers no way to")

func test_currency_policies() -> void:
	var full: City = town()
	var light: City = town({"weight": "light"})
	_check(NationCoin.get_metal_worth(light) < NationCoin.get_metal_worth(full), "a light coin holds less metal")
	CoinMarket.read_coin(full, {})
	CoinMarket.read_coin(light, {})
	_check(NationCoin.get_value(light) < NationCoin.get_value(full), "and the same purse of them buys less: %.3f against %.3f" % [NationCoin.get_value(light), NationCoin.get_value(full)])
	var paid: Dictionary = {}
	for mint: String in ["scarce", "steady", "plentiful"]:
		var city: City = town({"mint": mint})
		paid[mint] = NationTrade.get_most(city, NationTrade.get_towns(city)[0], "wood", 40, "coin")
	_check(paid["scarce"] < paid["steady"] and paid["steady"] < paid["plentiful"], "the more coin is struck, the more coins wood fetches: %s" % paid)

func test_duty_and_licences() -> void:
	var free: City = town()
	var taxed: City = town({"duty": 0.2, "traders": "licensed"})
	var other: Dictionary = NationTrade.get_towns(free)[0]
	_check(NationTrade.get_most(taxed, NationTrade.get_towns(taxed)[0], "wood", 40, "coin") < NationTrade.get_most(free, other, "wood", 40, "coin"), "a duty leaves less for the town")
	for city: City in [free, taxed]:
		city.nation["trader"] = {"town": 0, "bought": {}, "sold": {}, "kept": {}}
	_check(taxed.trade.get_bid("wood") < free.trade.get_bid("wood") and taxed.trade.get_ask("tools") > free.trade.get_ask("tools"), "and moves a trader's prices both ways")
	_check(taxed.trade.get_visit_interval(TownTrade.LINK_ROAD) > free.trade.get_visit_interval(TownTrade.LINK_ROAD), "licensed traders come seldomer")

func test_the_law_binds_every_deal() -> void:
	var city: City = town({"payment": "coin", "crown_good": "carved_goods"})
	_check(NationTrade.get_most(city, NationTrade.get_towns(city)[0], "wood", 40, "tools") == 0 and not NationTrade.strike(city, 0, "wood", 40, "tools", 1), "goods for goods is refused where the law wants coin")
	_check(NationTrade.get_most(city, NationTrade.get_towns(city)[0], "wood", 40, "coin") > 0, "coin is not")
	_check(not NationTrade.get_givable(city).has("carved_goods") and not NationTrade.strike(city, 0, "carved_goods", 5, "coin", 1), "a crown good is not the town's to trade")
	city.nation["draft"] = {"town": 0, "give": "wood", "give_amount": 40, "get": "tools", "get_amount": 1}
	_check(NationTrade.get_refusal(city) == NationPolicy.get_ban(city, "wood", "tools"), "and the page says which law stands in the way")
	for month in range(40):
		city.construction.day += 30
		city.nation["offers"] = []
		NationTrade.receive_offer(city)
		for offer: Dictionary in city.nation["offers"]:
			_check(NationPolicy.get_ban(city, offer["give"], offer["get"]) == "", "no town sends an unlawful offer: %s" % offer)
	city.market_prices["wood"] = 0.3
	city.market_prices["tools"] = 60.0
	city.trade.arrive(city.construction.day, TownTrade.LINK_ROAD)
	var lots: Array[Dictionary] = city.trade.get_lots()
	_check(not lots.is_empty() and lots.all(func(lot: Dictionary) -> bool: return NationPolicy.get_ban(city, lot["give"], lot["get"]) == ""), "nor does a trader")
	# A standing offer the new law forbids is withdrawn.
	var changing: City = town()
	changing.nation["offers"] = [{"id": 1, "town": 0, "give": "wood", "give_amount": 5, "get": "tools", "get_amount": 1, "until": 999}, {"id": 2, "town": 0, "give": "wood", "give_amount": 5, "get": "coin", "get_amount": 1, "until": 999}]
	set_policy(changing, {"payment": "coin"})
	_check((changing.nation["offers"] as Array).size() == 1 and int(changing.nation["offers"][0]["id"]) == 2, "a new law withdraws the offers it forbids")

func test_a_sought_good_is_dearer() -> void:
	var usual: City = town()
	var sought: City = town({"sought": "tools"})
	_check(NationTrade.get_most(sought, NationTrade.get_towns(sought)[0], "tools", 5, "coin") > NationTrade.get_most(usual, NationTrade.get_towns(usual)[0], "tools", 5, "coin"), "towns pay more for what the nation is buying up")

func test_the_words() -> void:
	var city: City = town()
	city.nation["event"] = NationPolicy.WAR
	city.nation["coming"] = {"policy": NationPolicy.decide(NationPolicy.TRADING, NationPolicy.WAR), "day": city.construction.day + 12}
	var card: Dictionary = SidebarTradeCards.get_coming_card(city)
	_check((card["lines"] as Array).size() == 5 and str(card["tag"]) == "in 12 days", "the announcement lists only what changes: %s" % [card["lines"]])
	var titles: Array = SidebarTradeCards.get_blocks(city).map(func(b: Dictionary) -> String: return str(b.get("title", "")))
	_check(titles.has("The nation's policies") and titles.has(card["title"]), "the Trade page shows both")
	var kingdom: WorldMapData.Kingdom = WorldMapData.Kingdom.new()
	kingdom.id = 0
	kingdom.name = "Testmark"
	_check(NationCoin.describe_site(1, kingdom).size() == 2, "the founding window says what kind of nation it is")

func test_saves_old_and_new() -> void:
	var city: City = town()
	NationPolicy.adopt(city)
	city.nation["coming"] = {"policy": NationPolicy.decide(NationPolicy.GRASPING, NationPolicy.WAR), "day": city.construction.day + 20}
	var restored: City = GameState.restore_city(str_to_var(var_to_str(GameState.capture_city(city))))
	for day in range(60):
		for one: City in [city, restored]:
			one.tick()
			if day % 30 == 29:
				one.advance_household_lifecycle_month(0)
	_check(restored.nation == city.nation and str(city.nation["policy"]["crown_good"]) == "carved_goods", "an announced change comes into force the same after a save")
	var old: City = town()
	for key: String in ["policy", "character", "event", "coming"]:
		old.nation.erase(key)
	_check(NationPolicy.get_policy(old) == NationPolicy.NEUTRAL and not SidebarTradeCards.get_blocks(old).is_empty(), "a town saved before policies plays on")
	NationPolicy.advance_month(old)
	_check(old.nation.has("policy"), "and takes its nation's at the next month")

func test_no_nation_no_policies() -> void:
	var city: City = ConstructionTest.make_city()
	NationPolicy.advance_month(city)
	NationPolicy.advance_day(city)
	_check(city.nation.is_empty() and NationPolicy.get_trader_wait(city) == 1.0 and NationPolicy.get_duty(city) == 0.0, "a town of no nation answers to none")
