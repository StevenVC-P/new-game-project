extends SceneTree

# C1b: the community's store comes to market (FamilyMarket, city meta "community_market", needs
# "family_market"; off by default; docs/MARKET_MODEL.md). On market day the community offers what it
# holds beyond its keep (the protected reserve, the sites' materials, the hearths' wood) and wants what
# its keep is short of, so prices read the whole town. Under its own meta "community_inputs_paid" (off in
# every arm), a workshop drawing the community's goods buys them at the last market price from its
# family's food. Constructed cases prove each rule; the pinned reference towns prove the meta off plays
# exactly as the build before it. C1e ("community_buys", needs community_market): the community's wood
# keeps the coming season from sale; its goods are each town's own.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const Reference = preload("res://tests/tool_reserve_reference_town.gd")

const HOME: Vector2i = Vector2i(10, 5)
# The TOOLR reference town played 150 days under the family market's metas with community_market off.
# Pinned first at fa0c584, the build before C1b (7d02d711... and 05b19a11...), and held through C1b
# (69d5698); re-pinned at C1c (b54685d) and again at C1d, each of which changes the family market's price
# on purpose (paying demand, FamilyMarket.get_paying_price; C1d: no paying demand leaves the last price,
# paying wants with none offered raise it). With family_market off the TOOLR pins
# (tool_reserve_validation) hold.
const PINS: Dictionary = {
	# Pinned anew 2026-12-27: saves no longer hold the farming year's fields; play is the same (checked apart).
	"family_market": "b21ffdd3db1eaffadaa01277d6e8c7d1",
	"family_market,market_work,market_worth": "62626f58522aea88e3e27470ebb49ffa",
}

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_off_changes_nothing()
	test_spare_tools_lower_the_price()
	test_a_shortfall_raises_the_price()
	test_never_offers_below_the_reserve()
	test_a_carver_pays_for_community_tools()
	test_a_toolmaker_pays_for_community_wood()
	test_inputs_paid_is_its_own_switch()
	test_the_community_keeps_the_month_it_supplies()
	test_buys_keeps_a_season_ahead()
	test_the_goods_are_the_towns_own()
	test_nothing_trades_for_nothing()
	test_the_card_names_the_community()
	test_a_played_town()
	if failure_count > 0:
		push_error("Community market validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Community market validation passed.")
	quit()

# An autumn town under the shared compact, every family blank of values with a home and nothing of its
# own, the family market on, and the community's market on or off. The community holds `tools` tools.
func town(on: bool = true, tools: int = 0) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.influence.self_sufficiency = true
	city.day_of_year = 200
	city.resources["food"] = 5000
	# The community holds nothing to deal but the tools each case gives it, so its food moves only by them.
	for good: String in FamilyMarket.get_community_goods(city):
		city.resources[good] = 0
	city.resources["tools"] = tools
	TownCompact.set_preset(city, "shared")
	for household: Household in city.households:
		blank(household)
		city.add_building(Building.new(-1, Building.BUILDING_HOUSE, HOME, Vector2i(2, 2)), household)
	city.set_meta(FamilyMarket.META, true)
	if on:
		city.set_meta(FamilyMarket.META_COMMUNITY, true)
	return city

func blank(household: Household) -> void:
	household.values = {}
	household.value_strengths.clear()
	for axis: String in HouseholdCharacter.AXES:
		household.personality[axis] = 0

# A proper workplace the family works and paid for itself, so it keeps the holding up.
func holding(city: City, household: Household, type: String, tile: Vector2i) -> Building:
	var building: Building = Building.new(-1, type, tile, city.construction.get_size(type))
	building.funded = {"wood": {household.id: 10}}
	city.add_building(building, household)
	return building

func give(city: City, household: Household, good: String, amount: int) -> void:
	TownLedger.credit(city, household, good, amount, "made")

# `count` farmers who keep their own farms up, with food to pay: they want tools.
func farmers(city: City, count: int) -> void:
	for i in range(count):
		var household: Household = city.households[i]
		holding(city, household, Building.BUILDING_FARM, Vector2i(28 + 6 * i, 4))
		give(city, household, "food", 3000)

func tools_reserve(city: City) -> int:
	return int(city.influence.get_protected_reserve().get("tools", 0))

func test_off_changes_nothing() -> void:
	# The family market without C1b plays field for field as the build before it.
	for metas: String in PINS.keys():
		var city: City = Reference.make()
		for meta: String in metas.split(","):
			city.set_meta(meta, true)
		Reference.play(city, 150)
		_check(Reference.fingerprint(city) == str(PINS[metas]), "with community_market off, %s plays as before C1b (%s)" % [metas, Reference.fingerprint(city)])
	# community_market alone (no family market) and on a pooled town is inert.
	var plain: City = Reference.make()
	var alone: City = Reference.make()
	alone.set_meta(FamilyMarket.META_COMMUNITY, true)
	_check(not FamilyMarket.is_community_on(alone), "community_market needs family_market")
	Reference.play(plain, 120)
	Reference.play(alone, 120)
	_check(capture(plain) == capture(alone), "community_market without family_market changes nothing")
	var pooled_plain: City = ConstructionTest.make_city()
	var pooled_on: City = ConstructionTest.make_city()
	for meta: String in [FamilyMarket.META, FamilyMarket.META_COMMUNITY]:
		pooled_on.set_meta(meta, true)
	_check(not FamilyMarket.is_community_on(pooled_on), "a pooled town has no market")
	ConstructionTest.run_days(pooled_plain, 60)
	ConstructionTest.run_days(pooled_on, 60)
	_check(capture(pooled_plain) == capture(pooled_on), "a pooled town plays the same with both metas")

# The saved town as the first day places its stockpile.
func capture(city: City) -> String:
	city.logistics.ensure_ready()
	return JSON.stringify(GameState.capture_city(city))

func test_spare_tools_lower_the_price() -> void:
	var prices: Array[float] = []
	for on: bool in [false, true]:
		var city: City = town(on, 200)
		farmers(city, 5)
		var seller: Household = city.households[5]
		give(city, seller, "tools", TownMarket.get_keep(city, seller, "tools") + 1)
		var food_before: int = TownLedger.get_community(city, "food")
		TownMarket.hold(city)
		prices.append(TownMarket.get_price(city, "tools"))
		if on:
			var sold: int = 200 - TownLedger.get_community(city, "tools")
			_check(sold > 0, "the community sells of its spare tools (%d)" % sold)
			_check(TownLedger.get_community(city, "food") > food_before, "and is paid in food (%d -> %d)" % [food_before, TownLedger.get_community(city, "food")])
	_check(prices[1] < prices[0], "the community's spare tools lower their price: %.2f against %.2f without" % [prices[1], prices[0]])
	_check(prices[1] < TownMarket.get_base_price("tools"), "190 spare against a handful wanted is a glut: %.2f" % prices[1])

func test_a_shortfall_raises_the_price() -> void:
	var prices: Array[float] = []
	for on: bool in [false, true]:
		var city: City = town(on, 0)
		farmers(city, 1)
		var seller: Household = city.households[5]
		give(city, seller, "tools", TownMarket.get_keep(city, seller, "tools") + 30)
		var seller_food: int = TownLedger.get_share(seller, "food")
		var food_before: int = TownLedger.get_community(city, "food")
		TownMarket.hold(city)
		prices.append(TownMarket.get_price(city, "tools"))
		if on:
			var bought: int = TownLedger.get_community(city, "tools")
			_check(bought > 0 and bought <= tools_reserve(city), "short of its reserve, the community buys up to it (%d of %d)" % [bought, tools_reserve(city)])
			var paid: int = food_before - TownLedger.get_community(city, "food")
			_check(paid > 0 and TownLedger.get_share(seller, "food") - seller_food >= paid, "it pays from its food, and the seller has it (%d)" % paid)
	_check(prices[1] > prices[0], "the community's shortfall raises the tools price: %.2f against %.2f without" % [prices[1], prices[0]])

func test_never_offers_below_the_reserve() -> void:
	var city: City = town(true, 0)
	farmers(city, 5)
	var reserve: int = tools_reserve(city)
	city.resources["tools"] = int(city.resources["tools"]) + reserve + 5
	var dealings: Dictionary = FamilyMarket.get_community_dealings(city)
	_check(int((dealings["offers"] as Dictionary).get("tools", 0)) == 5, "it offers only what lies beyond its reserve of %d: %s" % [reserve, dealings])
	TownMarket.hold(city)
	_check(TownLedger.get_community(city, "tools") >= reserve, "five farmers wanting more never take it below the reserve (%d of %d)" % [TownLedger.get_community(city, "tools"), reserve])
	# Wood keeps the hearths' reserve and the sites' materials too.
	var wood: City = town(true, 0)
	var keep: int = FamilyMarket.get_community_keep(wood, "wood", wood.influence.get_protected_reserve(), true)
	_check(keep >= TownFuel.get_reserve(wood, "wood") + EconomyBalance.INFLUENCE_WOOD_RESERVE, "its wood keep holds the hearths' reserve and the protected reserve (%d)" % keep)

func test_a_carver_pays_for_community_tools() -> void:
	var city: City = town(true, 50)
	city.set_meta(FamilyMarket.META_INPUTS_PAID, true)
	var carver: Household = city.households[0]
	var shop: Building = holding(city, carver, "carver", Vector2i(6, 6))
	give(city, carver, "wood", 10)
	city.market_prices["tools"] = 9.0
	var inputs: Dictionary = {"wood": 1, "tools": 1}
	var made: int = city.apply_input_output_production("carved_goods", 2, inputs, shop)
	_check(made == 0 and TownLedger.get_community(city, "tools") == 50, "with no food to pay, the carver draws none of the community's tools (made %d)" % made)
	var keep: int = TownMarket.get_keep(city, carver, "food")
	give(city, carver, "food", keep + 9)
	var family_food: int = TownLedger.get_share(carver, "food")
	var community_food: int = TownLedger.get_community(city, "food")
	made = city.apply_input_output_production("carved_goods", 2, inputs, shop)
	_check(made == 1, "food for one tool at 9 buys one carving's tool (made %d)" % made)
	_check(TownLedger.get_share(carver, "food") == family_food - 9 and TownLedger.get_community(city, "food") == community_food + 9, "it pays 9 food: family %d -> %d, community %d -> %d" % [family_food, TownLedger.get_share(carver, "food"), community_food, TownLedger.get_community(city, "food")])
	_check(TownLedger.get_community(city, "tools") == 49 and is_zero_approx(carver.inputs_food_owed), "one community tool drawn, nothing left owing")
	# The tool it bought is its own input now: TownCompact.deliver_output returns its worth to the carver.
	_check(TownLedger.get_share(carver, "carved_goods") == made, "the carving is the carver's, who paid for all its inputs (%d)" % TownLedger.get_share(carver, "carved_goods"))
	# Off, the carver draws the community's tools free, as before.
	var off: City = town(false, 50)
	var free_carver: Household = off.households[0]
	var free_shop: Building = holding(off, free_carver, "carver", Vector2i(6, 6))
	give(off, free_carver, "wood", 10)
	off.market_prices["tools"] = 9.0
	_check(off.apply_input_output_production("carved_goods", 2, inputs, free_shop) == 2 and TownLedger.get_community(off, "tools") == 48, "off, it draws the community's tools without paying")

func test_a_toolmaker_pays_for_community_wood() -> void:
	var city: City = town(true, 0)
	city.set_meta(FamilyMarket.META_INPUTS_PAID, true)
	var maker: Household = city.households[0]
	var shop: Building = holding(city, maker, Building.BUILDING_TOOLMAKER, Vector2i(28, 4))
	city.resources["wood"] = 400
	give(city, maker, "food", TownMarket.get_keep(city, maker, "food") + 10)
	city.market_prices["wood"] = 0.5
	var inputs: Dictionary = {"wood": EconomyBalance.TOOLMAKER_WOOD_PER_TOOL}
	var family_food: int = TownLedger.get_share(maker, "food")
	var community_food: int = TownLedger.get_community(city, "food")
	var made: int = city.apply_input_output_production("tools", 2, inputs, shop)
	var cost: int = int(round(2.0 * float(EconomyBalance.TOOLMAKER_WOOD_PER_TOOL) * 0.5))
	_check(made == 2 and TownLedger.get_share(maker, "food") == family_food - cost and TownLedger.get_community(city, "food") == community_food + cost, "two tools' wood at 0.5 costs %d food: family %d -> %d, community %d -> %d" % [cost, family_food, TownLedger.get_share(maker, "food"), community_food, TownLedger.get_community(city, "food")])
	# Cheap wood: a draw worth under a unit of food is owed and paid as it adds up, never taken free.
	city.market_prices["wood"] = 0.3
	family_food = TownLedger.get_share(maker, "food")
	city.apply_input_output_production("tools", 1, inputs, shop)
	_check(TownLedger.get_share(maker, "food") == family_food and is_equal_approx(maker.inputs_food_owed, 0.6), "two wood at 0.3 is owed, not paid in a fraction (owed %.2f)" % maker.inputs_food_owed)
	_check(TownMarket.get_food_budget(city, maker) < float(family_food - TownMarket.get_keep(city, maker, "food")), "what it owes is spoken for")
	city.apply_input_output_production("tools", 1, inputs, shop)
	_check(TownLedger.get_share(maker, "food") == family_food - 1 and is_equal_approx(maker.inputs_food_owed, 0.2), "the next draw makes a whole unit, paid (owed %.2f)" % maker.inputs_food_owed)

# The workshops-pay half is its own switch: with community_market alone, workshops draw the community's
# goods free, as before C1b. The marginal_s0 toolmaker, with no food of its own, made no tool in six years
# while it had to pay; without the switch it works the community's wood.
func test_inputs_paid_is_its_own_switch() -> void:
	var alone: City = town(true, 0)
	alone.set_meta(FamilyMarket.META_INPUTS_PAID, true)
	alone.remove_meta(FamilyMarket.META_COMMUNITY)
	_check(not FamilyMarket.is_inputs_paid_on(alone), "community_inputs_paid needs community_market")
	var inputs: Dictionary = {"wood": EconomyBalance.TOOLMAKER_WOOD_PER_TOOL}
	for paid: bool in [false, true]:
		var city: City = town(true, 0)
		if paid:
			city.set_meta(FamilyMarket.META_INPUTS_PAID, true)
		var maker: Household = city.households[0]
		var shop: Building = holding(city, maker, Building.BUILDING_TOOLMAKER, Vector2i(28, 4))
		city.resources["wood"] = 400
		city.market_prices["wood"] = 0.5
		var wood: int = TownLedger.get_community(city, "wood")
		var made: int = city.apply_input_output_production("tools", 2, inputs, shop)
		if paid:
			_check(made == 0 and TownLedger.get_community(city, "wood") == wood, "paying, a toolmaker with no food of its own makes nothing (made %d)" % made)
		else:
			_check(made == 2 and TownLedger.get_community(city, "wood") == wood - 2 * EconomyBalance.TOOLMAKER_WOOD_PER_TOOL, "with community_market alone, it draws the community's wood free (made %d)" % made)
			_check(TownLedger.get_share(maker, "food") == 0 and is_zero_approx(maker.inputs_food_owed), "and owes nothing for it")
	# A carver too: community_market alone draws its tools free.
	var carving: City = town(true, 50)
	var carver: Household = carving.households[0]
	var shop: Building = holding(carving, carver, "carver", Vector2i(6, 6))
	give(carving, carver, "wood", 10)
	carving.market_prices["tools"] = 9.0
	_check(carving.apply_input_output_production("carved_goods", 2, {"wood": 1, "tools": 1}, shop) == 2 and TownLedger.get_community(carving, "tools") == 48, "with community_market alone, a carver draws the community's tools free")

# The community sells no wood the month ahead needs: the hearths it warms and its toolmakers
# (TownMarket.get_community_wood_target), not only the hearths' reserve. It buys only to the reserve:
# buying for the month ahead is W2's, the player's setting.
func test_the_community_keeps_the_month_it_supplies() -> void:
	var city: City = town(true, 0)
	city.day_of_year = 300
	var reserve: Dictionary = city.influence.get_protected_reserve()
	var target: int = TownMarket.get_community_wood_target(city)
	var hearths_reserve: int = TownFuel.get_reserve(city, "wood")
	_check(target > hearths_reserve, "setup: a month of the hearths is more than their reserve (%d against %d)" % [target, hearths_reserve])
	# Above the protected reserve and the hearths' reserve, short of the month ahead: before the fix it
	# offered the difference.
	city.resources["wood"] = int(reserve.get("wood", 0)) + hearths_reserve + 5
	var dealings: Dictionary = FamilyMarket.get_community_dealings(city)
	_check(not (dealings["offers"] as Dictionary).has("wood"), "it offers none of the month's wood its hearths need: %s (target %d)" % [dealings, target])
	_check(not (dealings["wants"] as Dictionary).has("wood"), "and without W2 wants none either: buying ahead is the player's setting (%s)" % [dealings])
	city.resources["wood"] = int(reserve.get("wood", 0)) + target + 7
	_check(int((FamilyMarket.get_community_dealings(city)["offers"] as Dictionary).get("wood", 0)) == 7, "beyond the month ahead it offers the rest: %s" % [FamilyMarket.get_community_dealings(city)])
	# Under W2 it wants the month ahead, as W2 buys.
	city.resources["wood"] = 0
	city.set_meta(WinterOptions.W2, true)
	var wants: int = int((FamilyMarket.get_community_dealings(city)["wants"] as Dictionary).get("wood", 0))
	_check(wants >= TownMarket.get_community_wood_target(city), "under W2 it wants the month ahead (%d of %d)" % [wants, TownMarket.get_community_wood_target(city)])

# C1e, community_buys: before the cold the community keeps back the coming season's month of wood, which
# this season's own target doesn't hold. (The test town's autumn is mild, so the case is autumn before
# winter; in the smoke towns it is summer before autumn too.) What it wants is unchanged.
func test_buys_keeps_a_season_ahead() -> void:
	var city: City = town(true, 0)
	city.day_of_year = 200
	var protected: int = int(city.influence.get_protected_reserve().get("wood", 0))
	var now: int = TownMarket.get_community_wood_target(city)
	var winter: int = TownMarket.get_community_wood_target(city, 3)
	_check(city.get_season_index() == 2 and winter > now, "setup: in autumn winter's month is more than today's (%d against %d, season %d)" % [winter, now, city.get_season_index()])
	city.resources["wood"] = protected + now + 5
	_check(int((FamilyMarket.get_community_dealings(city)["offers"] as Dictionary).get("wood", 0)) == 5, "off, it offers beyond this month's target, as C1d: %s" % [FamilyMarket.get_community_dealings(city)])
	var alone: City = town(false, 0)
	alone.set_meta(FamilyMarket.META_BUYS, true)
	_check(not FamilyMarket.is_buys_on(alone), "community_buys needs community_market")
	city.set_meta(FamilyMarket.META_BUYS, true)
	_check(FamilyMarket.is_buys_on(city), "on with community_market")
	_check(not (FamilyMarket.get_community_dealings(city)["offers"] as Dictionary).has("wood"), "on, it offers none of winter's month: %s (winter %d)" % [FamilyMarket.get_community_dealings(city), winter])
	city.resources["wood"] = protected + winter + 3
	_check(int((FamilyMarket.get_community_dealings(city)["offers"] as Dictionary).get("wood", 0)) == 3, "and beyond it offers the rest: %s" % [FamilyMarket.get_community_dealings(city)])
	# Buying is unchanged: with no wood it wants what it wanted off (its hearths' reserve), not the season.
	city.resources["wood"] = 0
	var on_wants: Dictionary = FamilyMarket.get_community_dealings(city)["wants"]
	city.remove_meta(FamilyMarket.META_BUYS)
	var off_wants: Dictionary = FamilyMarket.get_community_dealings(city)["wants"]
	_check(on_wants == off_wants, "what it wants is the same on and off: %s against %s" % [on_wants, off_wants])
	# With the player's W2 on as well, it bids for the season ahead; W2 alone buys this month's, as before.
	city.set_meta(WinterOptions.W2, true)
	_check(TownMarket.get_community_wood_want(city) == now, "W2 alone buys to this month's target: %d, got %d" % [now, TownMarket.get_community_wood_want(city)])
	city.set_meta(FamilyMarket.META_BUYS, true)
	_check(TownMarket.get_community_wood_want(city) == winter and int((FamilyMarket.get_community_dealings(city)["wants"] as Dictionary).get("wood", 0)) >= winter, "W2 with community_buys bids in autumn for winter's month: %d, got %d" % [winter, TownMarket.get_community_wood_want(city)])

# The goods the community deals in are the town's own: iron only in a town under the iron line, read
# fresh for each town (a list cached for the first town asked would serve every town after it).
func test_the_goods_are_the_towns_own() -> void:
	var plain: City = town(true, 0)
	var iron: City = town(true, 0)
	iron.set_meta(IronLine.META, true)
	_check(not FamilyMarket.get_community_goods(plain).has(IronLine.IRON), "a town without the iron line lists no iron: %s" % [FamilyMarket.get_community_goods(plain)])
	_check(FamilyMarket.get_community_goods(iron).has(IronLine.IRON), "a town under c3_iron lists iron: %s" % [FamilyMarket.get_community_goods(iron)])
	_check(not FamilyMarket.get_community_goods(plain).has(IronLine.IRON), "and the first town still lists none after it")
	var without_iron: Array[String] = FamilyMarket.get_community_goods(iron).duplicate()
	without_iron.erase(IronLine.IRON)
	_check(without_iron == FamilyMarket.get_community_goods(plain), "the rest of the list is the same")
	# Iron the community holds beyond its keep comes to market.
	iron.resources[IronLine.IRON] = 12
	_check(int((FamilyMarket.get_community_dealings(iron)["offers"] as Dictionary).get(IronLine.IRON, 0)) > 0, "the community offers its spare iron: %s" % [FamilyMarket.get_community_dealings(iron)])
	_check(not (FamilyMarket.get_community_dealings(plain)["offers"] as Dictionary).has(IronLine.IRON), "and the plain town none")

func test_nothing_trades_for_nothing() -> void:
	var city: City = town(true, 100000)
	var buyer: Household = city.households[0]
	holding(city, buyer, Building.BUILDING_FARM, Vector2i(28, 4))
	give(city, buyer, "food", 3000)
	give(city, buyer, "tools", maxi(0, TownMarket.get_keep(city, buyer, "tools") - 1))
	var before: int = TownLedger.get_share(buyer, "tools")
	var food_before: int = TownLedger.get_community(city, "food")
	TownMarket.hold(city)
	var price: float = TownMarket.get_price(city, "tools")
	_check(int(round(price)) <= 0, "setup: a glut prices a tool under half a food (%.2f)" % price)
	_check(TownLedger.get_share(buyer, "tools") == before and TownLedger.get_community(city, "food") == food_before, "the community hands over no tool for no food")

func test_the_card_names_the_community() -> void:
	var city: City = town(true, 200)
	farmers(city, 5)
	TownMarket.hold(city)
	var lines: Array = FamilyMarket.get_card_lines(city)
	_check(str(lines).contains("the community offered"), "the card counts the community among the sellers: %s" % [lines])
	var short: City = town(true, 0)
	farmers(short, 1)
	TownMarket.hold(short)
	_check(str(FamilyMarket.get_card_lines(short)).contains("No one offered tools: the community and 1 family wanted"), "and among those who wanted: %s" % [FamilyMarket.get_card_lines(short)])

func test_a_played_town() -> void:
	var first: City = played(150)
	var second: City = played(150)
	_check(Reference.fingerprint(first) == Reference.fingerprint(second), "a played town under the community's market plays the same twice")
	for good: String in first.market_prices.keys():
		var price: float = float(first.market_prices[good])
		_check(price > 0.0 and is_finite(price), "every price is above nothing and finite: %s %.2f" % [good, price])
	var without: City = Reference.make()
	without.set_meta(FamilyMarket.META, true)
	Reference.play(without, 150)
	_check(Reference.fingerprint(without) != Reference.fingerprint(first), "the meta changes play (so this test can fail)")
	# A save round trip, with and without C1b (the meta off is the control).
	for community: bool in [false, true]:
		round_trip(community)

func round_trip(community: bool) -> void:
	var original: City = played(90, community)
	var loaded: City = GameState.restore_city(GameState.capture_city(original))
	# Metas aren't saved: the reference town's defaults off, and the market's on, as the original.
	SprintDefaults.turn_all_off(loaded)
	for meta: String in [FamilyMarket.META, FamilyMarket.META_COMMUNITY]:
		if community or meta == FamilyMarket.META:
			loaded.set_meta(meta, true)
	Reference.play(original, 60)
	Reference.play(loaded, 60)
	_check(GameState.capture_city(loaded) == GameState.capture_city(original), "a loaded town plays on exactly as the original (community %s): %s" % [community, first_difference(GameState.capture_city(original), GameState.capture_city(loaded))])

func played(days: int, community: bool = true) -> City:
	var city: City = Reference.make()
	city.set_meta(FamilyMarket.META, true)
	if community:
		city.set_meta(FamilyMarket.META_COMMUNITY, true)
	Reference.play(city, days)
	return city

# The first field where two captures differ, for the message.
func first_difference(a: Dictionary, b: Dictionary, path: String = "") -> String:
	for key: Variant in a:
		if not b.has(key):
			return path + str(key) + " missing"
		if a[key] == b[key]:
			continue
		if a[key] is Dictionary and b[key] is Dictionary:
			return first_difference(a[key], b[key], path + str(key) + ".")
		if a[key] is Array and b[key] is Array and (a[key] as Array).size() == (b[key] as Array).size():
			for i in range((a[key] as Array).size()):
				if a[key][i] != b[key][i]:
					if a[key][i] is Dictionary and b[key][i] is Dictionary:
						return first_difference(a[key][i], b[key][i], path + str(key) + "[%d]." % i)
					return path + str(key) + "[%d]: %s vs %s" % [i, str(a[key][i]).left(80), str(b[key][i]).left(80)]
		return path + str(key) + ": " + str(a[key]).left(80) + " vs " + str(b[key]).left(80)
	return "(none)"

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
