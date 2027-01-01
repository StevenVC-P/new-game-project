extends SceneTree

# A nation's coin (NationCoin, CoinMarket; docs/COINS_AND_NATIONS.md). A town of no nation has no coin.
# Each kingdom strikes one coin of one metal; its worth follows want against supply; families pay in
# coin, food or goods, whichever serves them best; deals make and lose nothing; hungry families buy food
# with coin; purses come and go with families; it survives a save; and a founded town joins the kingdom
# that holds its land.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const MainScript = preload("res://scripts/main.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_no_nation_no_coin()
	test_one_coin_each()
	test_worth_follows_supply_and_demand()
	test_an_odd_price_is_forgotten()
	test_coin_buys_goods()
	test_goods_buy_goods()
	test_a_buyer_takes_the_best_deal()
	test_values_change_what_coin_is_worth_to_a_family()
	test_nothing_is_made_or_lost()
	test_hungry_families_buy_food()
	test_purses_come_and_go()
	test_it_survives_a_save()
	await test_founding_in_a_nation()
	if failure_count > 0:
		push_error("Coin validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Coin validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

func kingdom(id: int = 0) -> WorldMapData.Kingdom:
	var made: WorldMapData.Kingdom = WorldMapData.Kingdom.new()
	made.id = id
	made.name = "Testmark"
	return made

# A town of private families with empty stores and no leanings, in a nation unless told otherwise.
func town(in_nation: bool = true) -> City:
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
	if in_nation:
		NationCoin.join(city, 1, kingdom())
	return city

# Gives every family a month of food in hand, so food isn't what they are after.
func feed(city: City, days: float) -> void:
	for household: Household in city.households:
		TownLedger.credit(city, household, "food", int(ceil(HouseholdEconomy.get_daily_need(household) * days)), "made")

func set_purse(city: City, household: Household, coins: int) -> void:
	NationCoin.take_purse_away(city, household)
	TownLedger.credit(city, household, NationCoin.COIN, coins, "test")

func test_no_nation_no_coin() -> void:
	var city: City = town(false)
	TownMarket.hold(city)
	_check(city.nation.is_empty() and not city.resources.has(NationCoin.COIN), "a town of no nation has no coin")
	_check(TownLedger.get_shown_goods(city) == TownLedger.SHOWN_GOODS, "and lists none")
	NationCoin.join(city, 1, null)
	_check(not NationCoin.is_on(city), "land no kingdom holds brings no nation")

func test_one_coin_each() -> void:
	var metals: Dictionary = {}
	for id in range(NationCoin.METALS.size()):
		var coin: Dictionary = NationCoin.describe(7, kingdom(id))
		_check(coin == NationCoin.describe(7, kingdom(id)), "a kingdom's coin is always the same")
		_check(TownCompact.get_value(str(coin["metal"])) > 1.0, "of a metal the game has")
		metals[coin["metal"]] = true
	_check(metals.size() == NationCoin.METALS.size(), "neighbours strike different metals")

func test_worth_follows_supply_and_demand() -> void:
	var usual: City = town()
	feed(usual, 60.0)
	var plenty: City = town()
	feed(plenty, 60.0)
	for household: Household in plenty.households:
		TownLedger.credit(plenty, household, NationCoin.COIN, NationCoin.get_purse(household) * 3, "test")
	var few: City = town()
	feed(few, 60.0)
	for household: Household in few.households:
		set_purse(few, household, 5)
	for city: City in [usual, plenty, few]:
		CoinMarket.read_coin(city, {})
	_check(NationCoin.get_value(plenty) < 0.6 * NationCoin.get_value(usual), "more coin than families want makes it cheap: %.2f against %.2f" % [NationCoin.get_value(plenty), NationCoin.get_value(usual)])
	_check(NationCoin.get_value(few) > 1.5 * NationCoin.get_value(usual), "too little makes it dear, with no cap: %.2f" % NationCoin.get_value(few))
	var hungry: City = town()
	feed(hungry, 10.0)
	CoinMarket.read_coin(hungry, {})
	_check(NationCoin.get_value(hungry) < NationCoin.get_value(usual), "coin buys less food where food is short")

# One odd market day made wood six times its worth, and then no one wanted any. The price stood for years, and toolmakers
# left the full wood stores alone because the wood was "dearer" than the tools.
func test_an_odd_price_is_forgotten() -> void:
	for part: String in ["on", "off"]:
		var city: City = town()
		city.set_meta(FamilyMarket.PART_FADES if part == "on" else "no_price_fades", true)
		feed(city, 60.0)
		for household: Household in city.households:
			TownLedger.credit(city, household, "wood", 400, "made")
		var worth: float = TownMarket.get_base_price("wood")
		city.market_prices["wood"] = worth * 6.0
		for _month: int in 12:
			TownMarket.hold(city)
		if part == "on":
			_check(TownMarket.get_price(city, "wood") < worth * 1.3, "with full stores the odd price is forgotten: %.2f" % TownMarket.get_price(city, "wood"))
		else:
			_check(is_equal_approx(TownMarket.get_price(city, "wood"), snappedf(worth * 6.0, 0.01)) or is_equal_approx(TownMarket.get_price(city, "wood"), worth * 6.0), "without the rule it stands: %.2f" % TownMarket.get_price(city, "wood"))

# A family with only coin buys wood from one with only wood.
func test_coin_buys_goods() -> void:
	var city: City = town()
	feed(city, 40.0)
	var seller: Household = city.households[1]
	TownLedger.credit(city, seller, "wood", 1000, "made")
	var purse: int = NationCoin.get_purse(seller)
	TownMarket.hold(city)
	_check(TownLedger.get_share(city.households[0], "wood") > 0, "a family with coin and no spare food buys wood")
	_check(NationCoin.get_purse(seller) > purse, "and the seller's purse grows")
	_check(int(city.nation["month"].get("coin", 0)) > 0 and int(city.nation["month"].get("food", 0)) == 0, "paid in coin: %s" % city.nation["month"])

# Two families with no coin and no spare food, each with what the other needs.
func test_goods_buy_goods() -> void:
	var city: City = town()
	feed(city, 40.0)
	for household: Household in city.households:
		set_purse(city, household, 0)
	var cutter: Household = city.households[0]
	var smith: Household = city.households[1]
	TownLedger.credit(city, cutter, "wood", 1000, "made")
	TownLedger.credit(city, smith, "tools", 100, "made")
	var day: CoinMarket.Day = CoinMarket.Day.new()
	day.city = city
	day.offers = {cutter.id: {"wood": 500}, smith.id: {"tools": 50}}
	day.wants = {cutter.id: {"tools": 4}, smith.id: {"wood": 100}}
	day.prices = {"coin": 1.0, "food": 1.0, "wood": 1.5, "tools": 10.0}
	day.sellers = {"wood": [cutter] as Array[Household], "tools": [smith] as Array[Household]}
	for household: Household in [cutter, smith]:
		day.taste[household.id] = 1.0
		day.asks[household.id] = 1.0
		day.wanted_coins[household.id] = 10
		day.hungry[household.id] = false
	CoinMarket.buy(day, smith, "wood", 60, 0)
	_check(TownLedger.get_share(cutter, "tools") > 0 and TownLedger.get_share(smith, "wood") > 0, "families with no coin swap goods for goods")
	_check(TownLedger.get_share(cutter, "tools") <= 4, "and a seller takes no more of a good than it wants")

# Two sellers of the same wood, one of them a haggler: the buyer goes to the fairer one.
func test_a_buyer_takes_the_best_deal() -> void:
	var city: City = town()
	feed(city, 40.0)
	var buyer: Household = city.households[0]
	var dear: Household = city.households[1]
	var fair: Household = city.households[2]
	dear.values = {"hagglers": true}
	dear.value_strengths = {"hagglers": 3}
	for seller: Household in [dear, fair]:
		TownLedger.credit(city, seller, "wood", 200, "made")
	set_purse(city, buyer, 100)
	var day: CoinMarket.Day = CoinMarket.Day.new()
	day.city = city
	day.offers = {buyer.id: {}, dear.id: {"wood": 100}, fair.id: {"wood": 100}}
	day.wants = {buyer.id: {"wood": 20}, dear.id: {}, fair.id: {}}
	day.prices = {"coin": 1.0, "food": 1.0, "wood": 1.5}
	day.sellers = {"wood": [dear, fair] as Array[Household]}
	for household: Household in [buyer, dear, fair]:
		day.taste[household.id] = 1.0
		day.asks[household.id] = 1.0 + EconomyBalance.COIN_HAGGLE_PER_POINT * float(HouseholdCharacter.get_strength(household, "hagglers"))
		day.wanted_coins[household.id] = 10
		day.hungry[household.id] = false
	CoinMarket.buy(day, buyer, "wood", 20, 0)
	_check(TownLedger.get_share(fair, "wood") == 180 and TownLedger.get_share(dear, "wood") == 200, "the buyer finds the cheaper stall")
	# With food to spare that costs it less than coin it is short of, it pays in food.
	set_purse(city, buyer, 5)
	day.offers[buyer.id] = {"food": 100}
	day.wants[fair.id] = {"food": 100}
	TownLedger.credit(city, buyer, "food", 100, "made")
	var food: int = TownLedger.get_share(buyer, "food")
	CoinMarket.buy(day, buyer, "wood", 10, 0)
	_check(TownLedger.get_share(buyer, "food") < food and NationCoin.get_purse(buyer) == 5, "and pays in whatever costs it least")
	# Nothing well over its worth: a price of one coin for something worth a tenth of one.
	day.prices["wood"] = 0.1
	_check(CoinMarket.weigh(day, buyer, fair, "wood", 1, "coin")["rate"] > EconomyBalance.COIN_WORTH_LIMIT, "a bad bargain is seen as one")

func test_values_change_what_coin_is_worth_to_a_family() -> void:
	var city: City = town()
	var plain: Household = city.households[0]
	var keen: Household = city.households[1]
	var wary: Household = city.households[2]
	keen.value_strengths = {"coin_minded": 2}
	keen.values = {"coin_minded": true}
	wary.value_strengths = {"old_ways": 2}
	wary.values = {"old_ways": true}
	_check(NationCoin.get_taste(keen) > NationCoin.get_taste(plain) and NationCoin.get_taste(wary) < NationCoin.get_taste(plain), "coin-minded families like coin, families of the old ways don't")

func totals(city: City) -> Dictionary:
	var sums: Dictionary = {}
	for good: String in ["food", "wood", "tools", "coin"]:
		sums[good] = [int(city.resources.get(good, 0)), TownLedger.get_shares_total(city, good)]
	return sums

func test_nothing_is_made_or_lost() -> void:
	var city: City = town()
	feed(city, 90.0)
	TownLedger.credit(city, city.households[0], "wood", 1500, "made")
	TownLedger.credit(city, city.households[1], "tools", 60, "made")
	var before: Dictionary = totals(city)
	TownMarket.hold(city)
	_check(not (city.nation["month"] as Dictionary).is_empty(), "families trade")
	_check(totals(city) == before, "a market day only changes whose things are: %s, %s" % [before, totals(city)])
	for household: Household in city.households:
		for good: String in household.stores_share:
			_check(TownLedger.get_share(household, good) > 0, "no family ends below nothing")

func test_hungry_families_buy_food() -> void:
	var city: City = town()
	var hungry: Household = city.households[0]
	var farmer: Household = city.households[1]
	TownLedger.credit(city, farmer, "food", 3000, "made")
	CoinMarket.read_coin(city, {})
	var purse: int = NationCoin.get_purse(hungry)
	var stock: int = int(city.resources["food"])
	var got: float = CoinMarket.buy_food(city, hungry, 5.0)
	_check(absf(got - 5.0) < 0.01, "a hungry family with coin eats: %.2f" % got)
	_check(NationCoin.get_purse(hungry) < purse and stock - int(city.resources["food"]) == 5, "it pays, and only what it ate leaves the store")
	set_purse(city, hungry, 0)
	_check(CoinMarket.buy_food(city, hungry, 5.0) == 0.0, "no coin, no food this way")

func test_purses_come_and_go() -> void:
	var city: City = town()
	var leaver: Household = city.households[0]
	var coin: int = int(city.resources["coin"])
	var purse: int = NationCoin.get_purse(leaver)
	_check(purse > 0 and TownLedger.get_community(city, "coin") > 0, "founders bring purses, and the community a chest")
	HouseholdMigration.release_departing_household_work(city, leaver, 0)
	_check(int(city.resources["coin"]) == coin - purse, "a family that leaves takes its purse")
	var parent: Household = city.households[1]
	var child: Household = city.households[2]
	var both: int = NationCoin.get_purse(parent) + NationCoin.get_purse(child)
	NationCoin.give_dowry(parent, child)
	_check(NationCoin.get_purse(parent) + NationCoin.get_purse(child) == both and NationCoin.get_purse(child) > both / 2, "a new family takes part of its parents' purse")

func test_it_survives_a_save() -> void:
	var city: City = town()
	feed(city, 90.0)
	TownLedger.credit(city, city.households[0], "wood", 1500, "made")
	TownMarket.hold(city)
	var restored: City = GameState.restore_city(str_to_var(var_to_str(GameState.capture_city(city))))
	_check(restored.nation == city.nation, "the nation and its coin come back from a save")
	for _day in range(35):
		city.tick()
		restored.tick()
	_check(var_to_str(GameState.capture_city(restored)) == var_to_str(GameState.capture_city(city)), "and the town plays on the same")

func test_founding_in_a_nation() -> void:
	var main: Node2D = MainScript.new()
	main.use_authored_world = true
	root.add_child(main)
	for _frame in range(3):
		await process_frame
	main.world_map_view.request_region_entry(main.world_map_data.find_region_by_name("Highmoor").id)
	main.wait_for_neighbourhood_job()
	for _frame in range(3):
		await process_frame
	var founded: bool = false
	for site: Vector2i in main.region_founding_sites:
		var holder: WorldMapData.Kingdom = main.get_kingdom_holding_tile(site)
		if holder == null:
			continue
		main.set_pending_founding_tile(site)
		_check(main.pending_site_survey.any(func(line: String) -> bool: return line.contains(holder.name)), "the site says whose land it is")
		founded = main.found_player_city_at_pending_site()
		var city: City = main.cities[main.selected_city_index]
		_check(founded and int(city.nation.get("id", -1)) == holder.id, "a town founded on a kingdom's land belongs to it")
		_check(NationCoin.get_purse(city.households[0]) > 0, "and its families hold its coin")
		_check(str(SidebarCommunityPage.get_nation_card(city)["title"]) == holder.name, "the town's page names it")
		break
	_check(founded, "a town can be founded on kingdom land")
	main.queue_free()
	await process_frame
