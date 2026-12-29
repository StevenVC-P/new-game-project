extends SceneTree

# Money in a town of no nation (FreeCoin; docs/COINS_AND_NATIONS.md). It starts with none; traders bring it; families
# make the coin they hold most of the usual one, unless the player settles on another; the usual coin follows its crown's
# doings but brings none of its laws; the town's smith can strike one of its own; changing loses no one their money;
# coin keeps its maker's name between towns; joining a nation, a save, and a town that uses none all still work.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_it_starts_with_none()
	test_traders_bring_it()
	test_families_choose()
	test_the_player_settles_it()
	test_the_issuers_doings_but_not_its_laws()
	test_a_coin_of_its_own()
	test_changing_keeps_what_is_held()
	test_trade_goes_on_through_changes()
	test_no_crowns_business()
	test_coin_between_towns()
	test_joining_a_nation()
	test_a_town_that_uses_none()
	test_the_page()
	test_it_survives_a_save()
	if failure_count > 0:
		push_error("Free coin validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Free coin validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

# Four kingdoms of three towns each, the nearest first, and one town of none.
func world() -> WorldMapData:
	var made: WorldMapData = WorldMapData.new()
	made.world_size = Vector2(40000, 20000)
	for id in range(4):
		var kingdom: WorldMapData.Kingdom = WorldMapData.Kingdom.new()
		kingdom.id = id
		kingdom.name = "Land %d" % id
		made.kingdoms.append(kingdom)
		for index in range(3):
			add_town(made, id * 10 + index, id, 1000 + 300 * id + 50 * (index + 1))
	add_town(made, 99, -1, 1040)
	return made

func add_town(made: WorldMapData, id: int, kingdom_id: int, x: float) -> void:
	var settlement: WorldMapData.Settlement = WorldMapData.Settlement.new()
	settlement.id = id
	settlement.name = "Town %d" % id
	settlement.position = Vector2(x, 1000)
	settlement.population = 2000
	settlement.kingdom_id = kingdom_id
	made.settlements.append(settlement)

func bare() -> City:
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
		TownLedger.credit(city, household, "food", int(ceil(HouseholdEconomy.get_daily_need(household) * 200.0)), "made")
		TownLedger.credit(city, household, "wood", 300, "made")
	return city

func town() -> City:
	var city: City = bare()
	city.set_meta(FreeCoin.PART, true)
	FreeCoin.begin(city, world(), Vector2(1000, 1000))
	for nation: Dictionary in ForeignCoin.get_nations(city) + [FreeCoin.get_issuer(city)]:
		nation["policy"] = NationPolicy.NEUTRAL.duplicate()
	FreeCoin.follow_issuer(city)
	return city

func give(city: City, good: String, coins: int) -> void:
	for household: Household in city.households:
		TownLedger.credit(city, household, good, coins, "test")

func settle_on(city: City, coin: String) -> void:
	FreeCoin.act(city, {"part": "coin", "value": coin})
	FreeCoin.advance_day(city)

func total(city: City, good: String) -> int:
	return int(city.resources.get(good, 0))

func smithy(city: City) -> Household:
	var smith: Household = city.households[0]
	city.add_building(Building.new(-1, Building.BUILDING_TOOLMAKER, Vector2i(30, 16), city.construction.get_size(Building.BUILDING_TOOLMAKER)), smith)
	return smith

func test_it_starts_with_none() -> void:
	var city: City = town()
	_check(NationCoin.is_on(city) and not NationCoin.has_crown(city), "it uses money, and answers to no crown")
	_check(total(city, NationCoin.COIN) == 0 and ForeignCoin.get_goods(city).all(func(good: String) -> bool: return total(city, good) == 0), "and has no coin yet")
	_check(int(city.nation["coin_of"]) == 0 and ForeignCoin.get_nations(city).size() == EconomyBalance.FOREIGN_NATIONS_KNOWN - 1, "it knows the nearest coins, and reckons in the first")
	var newcomer: Household = city.households[0]
	NationCoin.give_purse(city, newcomer)
	_check(NationCoin.get_purse(newcomer) == 0, "newcomers bring none from nowhere")
	TownMarket.hold(city)
	_check(total(city, NationCoin.COIN) == 0, "families go on bartering")

func test_traders_bring_it() -> void:
	var city: City = town()
	var brought: int = 0
	# Wood is cheap here, so it is what they come for.
	city.market_prices["wood"] = 0.4
	for visit in range(12):
		city.construction.day += 40
		city.trade.arrive(city.construction.day, TownTrade.LINK_ROAD)
	for good: String in [NationCoin.COIN] + ForeignCoin.get_goods(city):
		brought += total(city, good)
	_check(brought > 0, "traders pay families in coin")

func test_families_choose() -> void:
	var city: City = town()
	give(city, NationCoin.COIN, 10)
	give(city, "coin_2", 12)
	var alike: String = FreeCoin.get_families_choice(city)
	give(city, "coin_2", 400)
	_check(FreeCoin.get_families_choice(city) == "coin_2" and alike != "coin_1", "families turn to the coin they hold most of")
	city.construction.day = Calendar.DAYS_PER_MONTH * 3
	FreeCoin.advance_day(city)
	_check(int(city.nation["coin_of"]) == 2, "and it becomes the usual one")

func test_the_player_settles_it() -> void:
	var city: City = town()
	city.trade.trader_until_day = city.construction.day + 3
	settle_on(city, "coin_1")
	_check(int(city.nation["coin_of"]) == 0, "not while a trader is in town")
	city.trade.trader_until_day = -1
	FreeCoin.advance_day(city)
	_check(int(city.nation["coin_of"]) == 1, "then the town uses it")
	give(city, "coin_2", 900)
	city.construction.day = Calendar.DAYS_PER_MONTH * 3
	FreeCoin.advance_day(city)
	_check(int(city.nation["coin_of"]) == 1, "whatever else families hold")
	settle_on(city, "coin_77")
	_check(str(city.nation["chosen"]) == "coin_1", "a coin no one here knows can't be chosen")

func test_the_issuers_doings_but_not_its_laws() -> void:
	var city: City = town()
	var issuer: Dictionary = FreeCoin.get_issuer(city)
	var whole: float = NationCoin.get_metal_worth(city)
	issuer["policy"] = {"weight": "light", "mint": "plentiful", "payment": "coin", "duty": 0.2, "traders": "licensed", "crown_good": "wood", "sought": "", "foreign": "barred"}
	FreeCoin.follow_issuer(city)
	_check(NationCoin.get_metal_worth(city) < whole, "when that crown strikes light, the coin here is light")
	var law: Dictionary = NationPolicy.get_policy(city)
	_check(float(law["duty"]) == 0.0 and law["foreign"] == "free" and law["payment"] == "any" and not NationPolicy.is_crown_good(city, "wood"), "but none of its laws hold here")
	var towns: Array = NationTrade.get_towns(city)
	var its_own: Dictionary = towns.filter(func(one: Dictionary) -> bool: return FreeCoin.is_issuers(one))[0]
	var free: Dictionary = towns.filter(func(one: Dictionary) -> bool: return not NationTrade.has_own_law(one))[0]
	_check(is_equal_approx(NationTrade.get_duty(city, its_own), 0.2) and NationTrade.get_ban(city, its_own, "wood", NationCoin.COIN) != "", "its own towns still ask its duty and keep its bans")
	_check(NationTrade.get_duty(city, free) == 0.0 and NationTrade.get_ban(city, free, "wood", NationCoin.COIN) == "", "a town of no nation asks neither")

func test_a_coin_of_its_own() -> void:
	var city: City = town()
	settle_on(city, FreeCoin.OWN + "copper")
	_check(FreeCoin.is_struck_here(city) and NationMint.is_ours(city) and str(city.nation["many"]).begins_with(city.name), "the town has a coin of its own, by its name")
	city.add_resource("copper", 200, "found")
	CoinMarket.read_coin(city, {})
	NationMint.advance_month(city)
	_check(total(city, NationCoin.COIN) == 0 and total(city, "copper") == 200, "without a smith none is struck")
	var smith: Household = smithy(city)
	NationMint.advance_month(city)
	var struck: int = total(city, NationCoin.COIN)
	_check(struck > 0 and total(city, "copper") < 200, "a smith strikes it from the community's metal")
	_check(NationCoin.get_purse(smith) == int(float(struck) * EconomyBalance.FREE_COIN_SMITH_PART) and NationCoin.get_purse(smith) > 0, "and keeps a part")
	_check(NationMint.get_trust(city) < 1.0, "it has yet to be trusted")
	FreeCoin.act(city, {"part": "weight", "value": "light"})
	_check(NationPolicy.get_policy(city)["weight"] == "light", "its weight is the player's to set")
	var far: Dictionary = NationTrade.get_towns(city)[0]
	_check(is_equal_approx(NationTrade.get_price(city, far, NationCoin.COIN), NationCoin.get_worth_of("copper", NationMint.get_weight(city))), "elsewhere it goes for its metal")
	var before: int = total(city, NationCoin.COIN)
	for visit in range(6):
		city.construction.day += 40
		city.trade.arrive(city.construction.day, TownTrade.LINK_ROAD)
	_check(total(city, NationCoin.COIN) <= before, "no trader brings coins of ours that never left")

func test_changing_keeps_what_is_held() -> void:
	var city: City = town()
	give(city, NationCoin.COIN, 40)
	give(city, "coin_1", 25)
	city.add_resource(NationCoin.COIN, 100, "test")
	var family: Household = city.households[0]
	var all: int = total(city, NationCoin.COIN)
	city.nation["journeys"] = [{"town": 0, "get": NationCoin.COIN, "get_amount": 7, "arrives": 999}, {"town": 0, "get": "coin_1", "get_amount": 9, "arrives": 999}]
	settle_on(city, "coin_1")
	_check(NationCoin.get_purse(family) == 25 and TownLedger.get_share(family, "coin_0") == 40, "each family holds what it held")
	_check(total(city, "coin_0") == all and TownLedger.get_community(city, "coin_0") == 100, "and so does the community")
	_check(city.nation["journeys"][0]["get"] == "coin_0" and city.nation["journeys"][1]["get"] == NationCoin.COIN, "carts bring what was agreed")
	settle_on(city, FreeCoin.OWN + "iron")
	_check(TownLedger.get_share(family, "coin_1") == 25 and NationCoin.get_purse(family) == 0, "a new coin starts with none about")
	give(city, NationCoin.COIN, 60)
	settle_on(city, "coin_0")
	_check(NationCoin.get_purse(family) > 40 and ForeignCoin.get_goods(city).size() == EconomyBalance.FOREIGN_NATIONS_KNOWN - 1, "given up, the town's own goes for its metal")

# Coins change month after month while towns, traders and carts deal: no record may keep a name no one here knows, nor
# count one coin as another.
func test_trade_goes_on_through_changes() -> void:
	var city: City = town()
	var towns: Array = NationTrade.get_towns(city)
	towns[0]["stocks"] = {NationCoin.COIN: 11.0, "coin_1": 22.0, "wood": 5.0}
	city.trade.sisters["carts"] = [{"from": "Elsewhere", "goods": {NationCoin.COIN: 9, "wood": 4}, "arrives": 99999}]
	settle_on(city, "coin_1")
	_check(towns[0]["stocks"] == {NationCoin.COIN: 22.0, "coin_0": 11.0, "wood": 5.0}, "what a town holds goes by its new names: %s" % towns[0]["stocks"])
	_check(city.trade.sisters["carts"][0]["goods"] == {"coin_0": 9, "wood": 4}, "and what is on its way")
	city.trade.sisters.erase("carts")
	city.add_resource("copper", 300, "found")
	smithy(city)
	var turns: Array = ["coin_0", FreeCoin.OWN + "copper", "coin_2", FreeCoin.OWN + "tin", "coin_1", ""]
	var strays: Array = []
	for month in range(36):
		city.market_prices["wood"] = 0.4
		city.resources["migration_month_index"] = int(city.resources.get("migration_month_index", 0)) + 1
		city.trade.trader_until_day = -1
		settle_on(city, turns[month % turns.size()])
		TownMarket.hold(city)
		NationPolicy.advance_month(city)
		ForeignCoin.advance_month(city)
		NationTrade.advance_month(city)
		city.construction.day += Calendar.DAYS_PER_MONTH
		NationTrade.advance_day(city)
		city.trade.arrive(city.construction.day, TownTrade.LINK_ROAD)
		for lot: Dictionary in city.trade.get_lots().slice(0, 1):
			city.trade.accept_lot(0)
		var known: Array[String] = ForeignCoin.get_goods(city)
		for one: Dictionary in NationTrade.get_towns(city):
			for good: String in (one["stocks"] as Dictionary):
				if ForeignCoin.is_foreign(good) and not known.has(good):
					strays.append(good)
		for good: String in city.resources:
			if ForeignCoin.is_foreign(good) and not known.has(good) and total(city, good) > 0:
				strays.append(good)
	_check(strays.is_empty() and ForeignCoin.get_goods(city).size() + (0 if FreeCoin.is_struck_here(city) else 1) == EconomyBalance.FOREIGN_NATIONS_KNOWN, "three years of changes lose no coin's name: %s" % [strays])

func test_no_crowns_business() -> void:
	var city: City = town()
	city.defense.battles = true
	_check(not NationArms.is_on(city) and not TownCredit.is_on(city) and not TownArms.is_at_war(city), "no summons, no crown's loans, no crown's war")
	for month in range(24):
		city.resources["migration_month_index"] = int(city.resources.get("migration_month_index", 0)) + 1
		NationPolicy.advance_month(city)
		ForeignCoin.advance_month(city)
		NationTrade.advance_month(city)
	_check((city.nation["coming"] as Dictionary).is_empty() and float(NationPolicy.get_policy(city)["duty"]) == 0.0, "two years pass and no crown gives it a law")

func test_coin_between_towns() -> void:
	var free: City = town()
	var crowned: City = bare()
	NationCoin.join(crowned, 1, world().kingdoms[1])
	NationTrade.meet_towns(crowned, world(), Vector2(1300, 1000))
	_check(NationCoin.carry(crowned, free, NationCoin.COIN, 30) == {"good": "coin_1", "amount": 30}, "a crown's coin is still that crown's in a free town")
	_check(NationCoin.carry(free, crowned, "coin_1", 30) == {"good": NationCoin.COIN, "amount": 30}, "and comes home as its own")
	_check(NationCoin.carry(crowned, bare(), NationCoin.COIN, 30)["amount"] == 0, "a town that uses no money takes none")
	_check(NationCoin.carry(crowned, free, "wood", 30) == {"good": "wood", "amount": 30}, "goods are goods")
	_check(not SisterTowns.can_sell(free, crowned), "towns with different coins don't sell to each other for coin")
	settle_on(free, "coin_1")
	_check(SisterTowns.can_sell(free, crowned), "towns with the same coin do")
	settle_on(free, FreeCoin.OWN + "tin")
	_check(int(NationCoin.carry(free, crowned, NationCoin.COIN, 100)["amount"]) > 0 and not SisterTowns.can_sell(free, free), "a town's own coin goes for its metal")

func test_joining_a_nation() -> void:
	var city: City = town()
	give(city, NationCoin.COIN, 40)
	give(city, "coin_1", 25)
	var family: Household = city.households[0]
	NationCoin.change_nation(city, world(), world().kingdoms[1], Vector2(1000, 1000))
	_check(NationCoin.has_crown(city) and int(city.nation["id"]) == 1, "it can still join a nation")
	_check(NationCoin.get_purse(family) == 25 and TownLedger.get_share(family, "coin_0") == 40, "and its families keep their money")

func test_a_town_that_uses_none() -> void:
	var city: City = bare()
	FreeCoin.begin(city, world(), Vector2(1000, 1000))
	_check(city.nation.is_empty(), "a town without the rule plays as before")
	# An older save may hold coin no one can name.
	give(city, NationCoin.COIN, 5)
	for household: Household in city.households:
		household.trust = 5
	TownCompact.advance_month(city)
	_check(NationCoin.get_purse(city.households[0]) == 5, "coin it can't use is left where it lies")
	city.set_meta(FreeCoin.PART, true)
	FreeCoin.begin(city, world(), Vector2(1000, 1000))
	_check(NationCoin.is_on(city) and NationCoin.get_purse(city.households[0]) == 5, "until it has a name")

func test_the_page() -> void:
	var city: City = town()
	for coin: String in ["", "coin_1", FreeCoin.OWN + "copper"]:
		settle_on(city, coin)
		var text: String = str(SidebarTradeCards.build({"city": city})) + str(SidebarCommunityPage.get_coin_lines(city))
		_check(text.contains("No crown holds this land") and not text.contains("your nation") and not text.contains("not yours to set"), "the Trade page speaks of the town's coin and no nation's (%s)" % coin)
		_check(text.contains("Striking the coin") == FreeCoin.is_struck_here(city), "and of striking only when it strikes")

func test_it_survives_a_save() -> void:
	var city: City = town()
	give(city, NationCoin.COIN, 40)
	settle_on(city, "coin_2")
	var again: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	_check(again.nation == city.nation and FreeCoin.is_on(again), "it is as it was")
	for one: City in [city, again]:
		one.set_meta(FreeCoin.PART, true)
		give(one, "coin_0", 500)
		one.nation["chosen"] = ""
		one.construction.day = Calendar.DAYS_PER_MONTH * 4
		for month in range(3):
			NationPolicy.advance_month(one)
			NationPolicy.advance_day(one)
			TownMarket.hold(one)
	_check(again.nation == city.nation and again.resources == city.resources and int(again.nation["coin_of"]) == 0, "and goes on the same")
