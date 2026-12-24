extends SceneTree

# Other nations' coins (ForeignCoin; docs/COINS_AND_NATIONS.md, Foreign money): a town knows its nearest
# neighbours; a coin's rate follows who wants it and who has it; weight, trade and a nation's year move
# that want; the laws free, changed and barred hold at market, with traders and with carts; the community's
# table; no profit from changing money back and forth in one town; and it survives a save.

const TradeTest = preload("res://tests/nation_trade_validation.gd")
const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_it_knows_its_neighbours()
	test_a_rate_follows_want_and_supply()
	test_what_makes_a_coin_wanted()
	test_families_pay_and_change()
	test_the_laws()
	test_money_goes_by_cart()
	test_traders_from_abroad()
	test_the_table()
	test_neighbours_change_too()
	test_leavers_take_their_coin()
	test_the_page()
	test_it_survives_a_save()
	if failure_count > 0:
		push_error("Foreign coin validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Foreign coin validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

func world() -> WorldMapData:
	var made: WorldMapData = WorldMapData.new()
	made.world_size = Vector2(40000, 20000)
	for id in range(6):
		var kingdom: WorldMapData.Kingdom = WorldMapData.Kingdom.new()
		kingdom.id = id
		kingdom.name = "Testmark" if id == 0 else "Land %d" % id
		made.kingdoms.append(kingdom)
		for index in range(3):
			var settlement: WorldMapData.Settlement = WorldMapData.Settlement.new()
			settlement.id = id * 10 + index
			settlement.name = "Town %d-%d" % [id, index]
			settlement.position = Vector2(1000 + 300 * id + 50 * (index + 1), 1000)
			settlement.population = 2000
			settlement.kingdom_id = id
			made.settlements.append(settlement)
	return made

# A coin town of private, fed families with neutral laws at home and abroad.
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
	NationCoin.join(city, 1, world().kingdoms[0])
	NationTrade.meet_towns(city, world(), Vector2(1000, 1000))
	set_law(city, {})
	for nation: Dictionary in ForeignCoin.get_nations(city):
		nation["policy"] = NationPolicy.NEUTRAL.duplicate()
	for good: String in ["wood", "tools"]:
		city.add_resource(good, 200, "made")
	return city

func set_law(city: City, changes: Dictionary) -> void:
	var policy: Dictionary = NationPolicy.NEUTRAL.duplicate()
	policy.merge(changes, true)
	city.nation["policy"] = policy

func first(city: City) -> Dictionary:
	return ForeignCoin.get_nations(city)[0]

func abroad(city: City) -> int:
	for index in range(NationTrade.get_towns(city).size()):
		if NationTrade.is_abroad(NationTrade.get_towns(city)[index]):
			return index
	return -1

func hold(city: City) -> void:
	TownMarket.hold(city)

func total(city: City, good: String) -> int:
	return int(city.resources.get(good, 0))

func test_it_knows_its_neighbours() -> void:
	var city: City = town()
	var nations: Array = ForeignCoin.get_nations(city)
	_check(nations.size() == EconomyBalance.FOREIGN_NATIONS_KNOWN and int(first(city)["id"]) == 1, "the nearest neighbours, and only so many")
	var towns: Array = NationTrade.get_towns(city)
	_check(towns.size() == 3 + nations.size() and towns.filter(func(place: Dictionary) -> bool: return NationTrade.is_abroad(place)).size() == nations.size(), "the nation's towns, and one abroad for each neighbour")
	var names: Dictionary = {}
	for nation: Dictionary in nations:
		names[nation["many"]] = true
		_check(str(nation["many"]).begins_with(str(nation["name"])), "a foreign coin goes by its nation's name")
	_check(names.size() == nations.size(), "and no two are called the same")
	var again: City = town()
	_check(str(again.nation) == str(city.nation), "the same world gives the same neighbours")

func test_a_rate_follows_want_and_supply() -> void:
	var city: City = town()
	var good: String = first(city)["good"]
	ForeignCoin.read(city, 1.0)
	var none: float = ForeignCoin.get_rate(city, good)
	for household: Household in city.households:
		TownLedger.credit(city, household, good, ForeignCoin.get_wanted(city, household, good), "made")
	ForeignCoin.read(city, 1.0)
	var enough: float = ForeignCoin.get_rate(city, good)
	for household: Household in city.households:
		TownLedger.credit(city, household, good, 5 * ForeignCoin.get_wanted(city, household, good), "made")
	ForeignCoin.read(city, 1.0)
	_check(none > enough and enough > ForeignCoin.get_rate(city, good), "dear when nobody has any, cheap when purses are full of it")
	# In another town the same: selling it money moves its rate.
	var place: Dictionary = NationTrade.get_towns(city)[0]
	var before: float = ForeignCoin.get_rate_in(city, place, good)
	NationTrade.change_stock(city, place, good, 200)
	_check(ForeignCoin.get_rate_in(city, place, good) < before, "and so it goes in every town")

func test_what_makes_a_coin_wanted() -> void:
	var city: City = town()
	var family: Household = city.households[0]
	# A big household, so whole coins show small differences.
	family.total_population = 60
	var nation: Dictionary = first(city)
	var good: String = nation["good"]
	var worth: Callable = func() -> float: return float(ForeignCoin.get_wanted(city, family, good)) * ForeignCoin.get_metal_worth(nation)
	var plain: float = worth.call()
	_check(plain > 0.0, "families want some of a neighbour's coin")
	nation["policy"]["weight"] = "light"
	_check(worth.call() < plain, "less of a light one")
	nation["policy"]["weight"] = "full"
	nation["event"] = NationPolicy.WAR
	_check(worth.call() < plain, "less from a nation at war")
	nation["event"] = NationPolicy.GOOD_YEARS
	_check(worth.call() > plain, "more from a thriving one")
	nation["event"] = NationPolicy.PEACE
	ForeignCoin.note_dealt(city, NationTrade.get_towns(city)[abroad(city)])
	_check(worth.call() > plain, "more after trading with it")
	nation["dealt"] = -1
	set_law(city, {"weight": "light"})
	var savings: float = worth.call()
	_check(savings > plain, "more as savings when the nation's own coin is light")
	family.values["hard_money"] = true
	family.value_strengths["hard_money"] = 3
	if HouseholdCharacter.get_strength(family, "hard_money") > 0:
		_check(worth.call() > savings, "most with a hard-money family")

# One family holds a pile of foreign coin and little else; the others hold none.
func with_a_pile(city: City, units: int) -> String:
	var good: String = first(city)["good"]
	TownLedger.credit(city, city.households[0], good, units, "made")
	return good

func test_families_pay_and_change() -> void:
	var city: City = town()
	var good: String = with_a_pile(city, 300)
	var coins: int = total(city, NationCoin.COIN)
	hold(city)
	var holders: int = city.households.filter(func(household: Household) -> bool: return TownLedger.get_share(household, good) > 0).size()
	_check(holders > 1, "foreign coin passes from family to family")
	_check(total(city, good) == 300 and total(city, NationCoin.COIN) == coins, "and none is made or lost")
	_check(TownLedger.get_shares_total(city, NationCoin.COIN) <= total(city, NationCoin.COIN), "shares stay within the store")
	_check(int((city.nation["month"] as Dictionary).get("changed", 0)) > 0, "the market day counts money changed")

func test_the_laws() -> void:
	var barred: City = town()
	set_law(barred, {"foreign": "barred"})
	var good: String = with_a_pile(barred, 300)
	hold(barred)
	_check(TownLedger.get_share(barred.households[0], good) == 300, "where it is barred it changes hands with nobody")
	var home: Dictionary = NationTrade.get_towns(barred)[0]
	var foreign: Dictionary = NationTrade.get_towns(barred)[abroad(barred)]
	_check(NationTrade.get_ban(barred, foreign, "wood", good) != "" and NationTrade.get_ban(barred, home, good, "wood") != "", "none comes in, and none is spent in the nation")
	_check(NationTrade.get_ban(barred, foreign, good, "wood") == "", "but it can be spent where it was struck")
	var changed: City = town()
	set_law(changed, {"foreign": "changed"})
	with_a_pile(changed, 300)
	var coins: int = total(changed, NationCoin.COIN)
	hold(changed)
	var month: Dictionary = changed.nation["month"]
	_check(int(month.get("foreign", 0)) == 0 and int(month.get("changed", 0)) > 0, "where it must be changed, it buys money and not goods")
	_check(total(changed, NationCoin.COIN) < coins, "and the crown keeps its part")
	var there: City = town()
	first(there)["policy"]["foreign"] = "barred"
	var place: Dictionary = NationTrade.get_towns(there)[abroad(there)]
	_check(NationTrade.get_ban(there, place, NationCoin.COIN, "wood") != "" and NationTrade.get_ban(there, place, "wood", NationCoin.COIN) == "", "a neighbour that bars foreign coin takes none of ours, and gladly parts with it")

func test_money_goes_by_cart() -> void:
	for law: String in ["free", "changed"]:
		var city: City = town()
		set_law(city, {"foreign": law, "duty": 0.2})
		city.add_resource(NationCoin.COIN, 2000, "made")
		for index in range(NationTrade.get_towns(city).size()):
			var place: Dictionary = NationTrade.get_towns(city)[index]
			for good: String in ForeignCoin.get_goods(city):
				var got: int = NationTrade.get_most(city, place, NationCoin.COIN, 60, good)
				_check(got > 0, "every town changes some money")
				NationTrade.change_stock(city, place, NationCoin.COIN, 60)
				NationTrade.change_stock(city, place, good, -got)
				_check(NationTrade.get_most(city, place, good, got, NationCoin.COIN) < 60, "and changing it back there loses by it")
				(place["stocks"] as Dictionary).clear()
	var city: City = town()
	city.add_resource(NationCoin.COIN, 2000, "made")
	var place: Dictionary = NationTrade.get_towns(city)[0]
	var good: String = first(city)["good"]
	var free: int = NationTrade.get_most(city, place, NationCoin.COIN, 200, good)
	set_law(city, {"duty": 0.3})
	_check(NationTrade.get_most(city, place, NationCoin.COIN, 200, good) == free, "no duty on money for money")
	set_law(city, {"foreign": "changed"})
	_check(NationTrade.get_most(city, place, NationCoin.COIN, 200, good) < free, "but the crown's part of the exchange")
	set_law(city, {})
	_check(NationTrade.strike(city, 0, NationCoin.COIN, 200, good, free), "the cart leaves with coin")
	city.construction.day += 200
	NationTrade.advance_day(city)
	_check(TownLedger.get_community(city, good) == free, "and comes back with the other")
	var index: int = abroad(city)
	var duty: float = NationTrade.get_duty(city, NationTrade.get_towns(city)[index])
	first(city)["policy"]["duty"] = 0.1
	_check(NationTrade.get_duty(city, NationTrade.get_towns(city)[index]) > duty, "abroad, both nations take a duty")

func bring_trader(city: City) -> bool:
	for visit in range(60):
		city.trade.visits = visit
		city.trade.arrive(city.construction.day, TownTrade.LINK_ROAD)
		if NationTrade.is_abroad(NationTrade.get_trader_town(city)):
			return true
	return false

func test_traders_from_abroad() -> void:
	var city: City = town()
	city.add_resource(NationCoin.COIN, 500, "made")
	_check(bring_trader(city), "some traders come from abroad")
	var good: String = NationTrade.get_trader_town(city)["coin"]
	_check(int(city.trade.offers.get(good, 0)) > 0 and int(ForeignCoin.get_nation(city, good)["dealt"]) >= 0, "with their own coin")
	var lots: Array[Dictionary] = city.trade.get_lots()
	var change: Array = lots.filter(func(lot: Dictionary) -> bool: return lot["give"] == NationCoin.COIN and lot["get"] == good)
	_check(change.size() == 1, "and change money with the community")
	if change.size() == 1:
		var held: int = TownLedger.get_community(city, good)
		_check(city.trade.accept_lot(lots.find(change[0])) and TownLedger.get_community(city, good) == held + int(change[0]["get_amount"]), "which lands in the chest")
		_check(not city.trade.last_trade_text.contains(ForeignCoin.PREFIX), "and is told by its name")
	for law: String in ["changed", "barred"]:
		var strict: City = town()
		set_law(strict, {"foreign": law})
		bring_trader(strict)
		_check(ForeignCoin.get_goods(strict).all(func(coin: String) -> bool: return total(strict, coin) == 0 and not strict.trade.offers.has(coin)), "where foreign coin is %s, a trader brings none" % law)

func test_the_table() -> void:
	var takers: Array[int] = []
	for margin: float in [0.0, 0.05, 0.2]:
		var city: City = town()
		ForeignCoin.set_margin(city, margin)
		# A chest deep enough that only the margin decides.
		city.add_resource(NationCoin.COIN, 8000, "made")
		var good: String = with_a_pile(city, 400)
		var ours: int = total(city, NationCoin.COIN)
		hold(city)
		takers.append(TownLedger.get_community(city, good))
		_check(total(city, good) == 400 and total(city, NationCoin.COIN) == ours, "the table makes and loses no coin")
	_check(takers[0] == 0 and takers[1] > 0, "closed it takes nothing, open it buys: %s" % str(takers))
	_check(takers[2] <= takers[1], "a wide margin finds no more takers: %s" % str(takers))
	var seller: City = town()
	ForeignCoin.set_margin(seller, 0.05)
	var coin: String = first(seller)["good"]
	seller.add_resource(coin, 400, "made")
	var chest: int = TownLedger.get_community(seller, NationCoin.COIN)
	hold(seller)
	_check(TownLedger.get_shares_total(seller, coin) > 0 and TownLedger.get_community(seller, NationCoin.COIN) > chest, "it sells families what they want, for coin")
	ForeignCoin.set_margin(seller, 0.5)
	_check(is_equal_approx(ForeignCoin.get_margin(seller), 0.05), "only the margins on offer")

func test_neighbours_change_too() -> void:
	var city: City = town()
	var nation: Dictionary = first(city)
	nation["policy"] = NationPolicy.decide(nation["character"], NationPolicy.PEACE)
	var told: bool = false
	for month in range(1, 121):
		city.resources["migration_month_index"] = month
		city.nation["money_news"] = ""
		ForeignCoin.advance_month(city)
		told = told or city.nation["money_news"] != ""
		_check(nation["policy"] == NationPolicy.decide(nation["character"], nation["event"]), "a neighbour follows its own character and its year")
	_check(told, "and the town hears when its money changes")

func test_leavers_take_their_coin() -> void:
	var city: City = town()
	var good: String = with_a_pile(city, 50)
	NationCoin.take_purse_away(city, city.households[0])
	_check(total(city, good) == 0 and TownLedger.get_share(city.households[0], good) == 0, "a family that leaves takes its foreign coin")

func test_the_page() -> void:
	var city: City = town()
	with_a_pile(city, 100)
	hold(city)
	var text: String = str(SidebarTradeCards.get_blocks(city)) + str(SidebarCommunityPage.get_market_card(city)) + str(SidebarCommunityPage.get_treasury_card(city))
	_check(text.contains("Foreign money") and text.contains("The changing table") and text.contains("Towns abroad"), "the Trade page shows foreign money")
	CommunityLevers.act(city, {"do": "table", "margin": 0.1})
	_check(is_equal_approx(ForeignCoin.get_margin(city), 0.1), "its buttons set the table")
	# A town saved before this knows no neighbours and plays on.
	var old: City = town()
	old.nation.erase("abroad")
	(old.nation["policy"] as Dictionary).erase("foreign")
	old.nation["towns"] = (old.nation["towns"] as Array).filter(func(place: Dictionary) -> bool: return not NationTrade.is_abroad(place))
	hold(old)
	NationTrade.advance_month(old)
	ForeignCoin.advance_month(old)
	_check(not str(SidebarTradeCards.get_blocks(old)).contains("Foreign money"), "an older save plays on without it")

func test_it_survives_a_save() -> void:
	var city: City = town()
	with_a_pile(city, 100)
	ForeignCoin.set_margin(city, 0.05)
	hold(city)
	var kept: Dictionary = bytes_to_var(var_to_bytes(city.nation))
	_check(kept == city.nation, "all of it is plain values")
	for name: String in ["abroad", "table", "towns"]:
		_check(kept.has(name), "%s is saved with the town" % name)
