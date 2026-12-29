extends SceneTree

# The town's order (TownOrders): it draws families to a trade and makes them look at their work again, hunger ends
# that, the community pays the market's price and never more than it has, a broken word costs trust, and it is saved.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_off", "test_the_draft", "test_families_are_drawn", "test_hunger_ends_it", "test_a_month", "test_the_share_counts", "test_never_more_than_it_has", "test_its_end", "test_a_broken_word", "test_the_lines", "test_cards", "test_save"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Town orders validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Town orders validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

func town(on: bool = true) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.influence.self_sufficiency = true
	city.influence.reconsider_work = true
	city.social.set_enabled(true)
	TownCompact.set_preset(city, "private")
	if on:
		TownOrders.turn_on(city)
	city.resources["food"] = 20000
	city.construction.day = 400
	for household: Household in city.households:
		household.values = {}
		household.value_strengths = {}
		household.trust = 0
		household.trust_progress = 0.0
	return city

func order(city: City, good: String, amount: int = 10) -> void:
	city.town_orders["draft"] = {"good": good, "amount": amount, "pays": "food", "term": 360}
	_check(TownOrders.place(city), "an order for %s is placed" % good)

func give_work(city: City, household: Household, type: String) -> Building:
	var building: Building = Building.new(-1, type, Vector2i(30 + 4 * household.id, 30))
	city.add_building(building)
	building.assigned_household_id = household.id
	building.assigned_workers = 1
	return building

func hold(city: City, household: Household, good: String, units: int) -> void:
	TownLedger.credit(city, household, good, units, "made")

func test_off() -> bool:
	var city: City = town(false)
	_check(not TownOrders.place(city) and TownOrders.get_blocks(city).is_empty() and TownOrders.get_enough_part(city, "quarry", null) == 1.0, "off, there is nothing to order")
	return true

func test_the_draft() -> bool:
	var city: City = town()
	var goods: Array[String] = TownOrders.get_goods(city)
	_check(goods.has("stone_blocks") and goods.has("tools") and not goods.has("food"), "goods families can make, and never food: %s" % [goods])
	var first: String = str(TownOrders.get_draft(city)["good"])
	TownOrders.act(city, {"do": "draft", "part": "good", "steps": 1})
	_check(str(TownOrders.get_draft(city)["good"]) != first, "the next good")
	TownOrders.act(city, {"do": "draft", "part": "amount", "steps": 1})
	_check(int(TownOrders.get_draft(city)["amount"]) == EconomyBalance.ORDER_AMOUNTS[1], "more of it")
	TownOrders.act(city, {"do": "place"})
	_check(not TownOrders.get_order(city).is_empty() and not TownOrders.place(city), "one order at a time")
	return true

func test_families_are_drawn() -> bool:
	var city: City = town()
	var farm: Building = give_work(city, city.households[0], Building.BUILDING_FARM)
	_check(not TownOrders.calls_for(city, farm), "no order, no reason to look again")
	order(city, "stone_blocks")
	var terms: Array = []
	TownOrders.add_term(city, "quarry", null, 1.0, terms)
	_check(terms.size() == 1 and float(terms[0]["weight"]) > 1.0, "a sure customer draws a family: %s" % [terms])
	terms = []
	TownOrders.add_term(city, "herder", null, 1.0, terms)
	_check(terms.is_empty(), "only to the trade it is for")
	_check(TownOrders.get_enough_part(city, "quarry", null) < 0.5, "and others at it count for less")
	_check(TownOrders.calls_for(city, farm) and OccupationReview.get_triggers(city, city.households[0], farm).has(OccupationReview.ORDERED), "a farming family has a reason to look at its work again")
	TownOrders.get_order(city)["last"] = 10
	terms = []
	TownOrders.add_term(city, "quarry", null, 1.0, terms)
	_check(terms.is_empty() and not TownOrders.calls_for(city, farm), "a filled order draws no one more")
	terms = []
	TownOrders.add_term(city, "quarry", give_work(city, city.households[1], Building.BUILDING_QUARRY), 1.0, terms)
	_check(terms.size() == 1, "but it keeps the one who fills it")
	return true

func test_hunger_ends_it() -> bool:
	var city: City = town()
	order(city, "stone_blocks")
	var terms: Array = []
	TownOrders.add_term(city, "quarry", null, 0.0, terms)
	_check(terms.is_empty(), "a hungry family pays it no heed")
	city.resources["food"] = 0
	TownOrders.add_term(city, "quarry", null, 1.0, terms)
	_check(terms.is_empty() and TownOrders.get_pull(city, true) == 0.0, "nor does anyone when the town has no food")
	return true

func test_a_month() -> bool:
	var city: City = town()
	var household: Household = city.households[0]
	order(city, "stone_blocks")
	hold(city, household, "stone_blocks", 30)
	var price: float = TownMarket.get_price(city, "stone_blocks")
	var food_before: int = TownLedger.get_share(household, "food")
	var held_before: int = int(city.resources["stone_blocks"])
	var food_in_store: int = int(city.resources["food"])
	TownOrders.advance_month(city)
	_check(TownLedger.get_share(household, "stone_blocks") == 20 and TownLedger.get_community(city, "stone_blocks") >= 10, "it buys what it ordered and no more")
	_check(TownLedger.get_share(household, "food") - food_before == int(ceil(10.0 * price - 0.0001)), "at the market's price: %d for ten at %.2f" % [TownLedger.get_share(household, "food") - food_before, price])
	_check(int(city.resources["stone_blocks"]) == held_before and int(city.resources["food"]) == food_in_store, "goods change hands and none appear")
	return true

func test_the_share_counts() -> bool:
	var city: City = town()
	TownCompact.set_preset(city, "shared")
	var maker: Household = city.households[0]
	var quarry: Building = give_work(city, maker, Building.BUILDING_QUARRY)
	order(city, "stone_blocks", 10)
	TownCompact.deliver_output(city, quarry, "stone_blocks", 12, {})
	var given: int = 12 - TownLedger.get_share(maker, "stone_blocks")
	var food: int = TownLedger.get_share(maker, "food")
	_check(given > 0, "the community takes its share: %d" % given)
	TownOrders.advance_month(city)
	var standing: Dictionary = TownOrders.get_order(city)
	_check(int(standing["last"]) == 10 and TownLedger.get_share(maker, "stone_blocks") == 2, "share and purchase together fill it, no more: %s" % standing)
	_check(TownLedger.get_share(maker, "food") - food >= int(floor(10.0 * TownMarket.get_price(city, "stone_blocks"))), "and all ten are paid for")
	return true

func test_never_more_than_it_has() -> bool:
	var city: City = town()
	var household: Household = city.households[0]
	order(city, "stone_blocks", 40)
	hold(city, household, "stone_blocks", 100)
	city.resources["food"] = 0
	TownOrders.advance_month(city)
	_check(TownLedger.get_share(household, "stone_blocks") == 100 and int(TownOrders.get_order(city)["unpaid"]) == 40, "it buys nothing it can't pay for")
	_check(household.trust_progress < 0.0, "and the seller holds it against the town")
	return true

func test_its_end() -> bool:
	var city: City = town()
	order(city, "stone_blocks")
	hold(city, city.households[0], "stone_blocks", 10)
	city.construction.day += 360
	TownOrders.advance_month(city)
	_check(TownOrders.get_order(city).is_empty() and str(city.town_orders["news"]).contains("run its term"), "it ends with its term: %s" % city.town_orders["news"])
	_check(city.households[0].trust_progress == 0.0 and city.households[0].trust == 0, "and no one minds")
	return true

func test_a_broken_word() -> bool:
	var city: City = town()
	var maker: Household = city.households[0]
	var seller: Household = city.households[1]
	order(city, "stone_blocks", 40)
	give_work(city, maker, Building.BUILDING_QUARRY)
	hold(city, maker, "stone_blocks", 20)
	hold(city, seller, "stone_blocks", 10)
	TownOrders.advance_month(city)
	TownOrders.act(city, {"do": "call_off"})
	var lost: Callable = func(h: Household) -> float: return -(float(h.trust) + h.trust_progress)
	_check(TownOrders.get_order(city).is_empty() and float(lost.call(maker)) > float(lost.call(seller)) and float(lost.call(seller)) > 0.0, "it costs trust, most with the one who lives by it: %.2f, %.2f" % [lost.call(maker), lost.call(seller)])
	_check(float(lost.call(city.households[2])) == 0.0, "and none with those who had no part in it")
	return true

func test_the_lines() -> bool:
	var city: City = town()
	ProductLines.turn_on(city)
	SecondCraft.turn_on(city)
	var before: float = ProductLines.get_target(city, "candles")
	order(city, "candles", 20)
	_check(ProductLines.get_target(city, "candles") == before + 40.0, "workshops and homes make two months ahead of it")
	_check(TownOrders.is_maker(city, "tannery", "candles"), "a tanner can fill it")
	var terms: Array = []
	TownOrders.add_specialty_term(city, ["leather"], terms)
	_check(terms.is_empty(), "it is no reason to turn a tannery to something else")
	TownOrders.add_specialty_term(city, ["candles", "soap"], terms)
	_check(terms.size() == 1 and float(terms[0]["weight"]) > 1.0, "but one to turn it to candles")
	return true

func test_cards() -> bool:
	var city: City = town()
	_check(str(TownOrders.get_blocks(city)[1]["title"]).begins_with("Ask for something to be made"), "an order to draw up")
	order(city, "stone_blocks")
	var card: Dictionary = TownOrders.get_blocks(city)[1]
	_check(str(card["title"]).begins_with("The town buys") and (card["buttons"] as Array).size() == 1, "and one standing")
	_check(TownOrders.describe_standing(city, "stone_blocks") != "", "with how the trade stands")
	give_work(city, city.households[0], Building.BUILDING_QUARRY)
	_check(TownOrders.describe_standing(city, "stone_blocks").begins_with("Established"), "one family at it: " + TownOrders.describe_standing(city, "stone_blocks"))
	return true

func test_save() -> bool:
	var city: City = town()
	order(city, "stone_blocks")
	hold(city, city.households[0], "stone_blocks", 30)
	TownOrders.advance_month(city)
	var again: City = GameState.restore_city(GameState.capture_city(city))
	_check(again.town_orders == city.town_orders, "the order is saved")
	for each: City in [city, again]:
		TownOrders.advance_month(each)
	_check(again.town_orders == city.town_orders and TownLedger.get_share(again.households[0], "stone_blocks") == TownLedger.get_share(city.households[0], "stone_blocks"), "and goes on the same")
	return true
