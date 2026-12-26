extends SceneTree

# Hungry neighbours' cart (NeighboursCart): with no food for sale at home, families that are short put their coins
# together for a cart of food, and share what comes home by what each put in. No cart while someone at home sells, when
# no one has coin, or while one is on the road; it is saved; off, nothing goes.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_a_cart", "test_none", "test_saved"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Neighbours' cart validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Neighbours' cart validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

func town(coins: int = 40) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.social.set_enabled(true)
	ProductLines.turn_on(city)
	NeighboursCart.turn_on(city)
	for good: String in ["wood", "food", "tools"]:
		city.resources[good] = 0
	TownCompact.set_preset(city, "private")
	for household: Household in city.households:
		household.larder = 0.0
		household.values = {}
		household.value_strengths = {}
	var kingdom: WorldMapData.Kingdom = WorldMapData.Kingdom.new()
	kingdom.id = 0
	kingdom.name = "Testmark"
	NationCoin.join(city, 1, kingdom)
	city.nation["policy"] = NationPolicy.NEUTRAL.duplicate()
	city.nation["towns"] = [{"id": 1, "name": "Eastmere", "people": 2000, "days": 4, "stocks": {}}, {"id": 2, "name": "Westmere", "people": 2000, "days": 4, "stocks": {}}]
	for there: Dictionary in city.nation["towns"]:
		there["stocks"]["food"] = 900.0
		there["stocks"]["wood"] = 50.0
	for household: Household in city.households:
		NationCoin.take_purse_away(city, household)
		TownLedger.credit(city, household, NationCoin.COIN, coins, "test")
		household.short_today = true
	return city

func test_a_cart() -> bool:
	var city: City = town()
	var first: Household = city.households[0]
	var second: Household = city.households[1]
	TownLedger.set_share(second, NationCoin.COIN, 10)
	city.resources[NationCoin.COIN] = city.households.reduce(func(sum: int, h: Household) -> int: return sum + NationCoin.get_purse(h), 0)
	NeighboursCart.advance_day(city)
	var cart: Dictionary = NeighboursCart.get_cart(city)
	_check(not cart.is_empty(), "the hungry send a cart")
	if cart.is_empty():
		return true
	_check(int(city.resources[NationCoin.COIN]) == city.households.reduce(func(sum: int, h: Household) -> int: return sum + NationCoin.get_purse(h), 0), "the store holds the coin families still have")
	_check(NationCoin.get_purse(first) < 40, "each pays its part")
	var before: Dictionary = cart.duplicate(true)
	NeighboursCart.advance_day(city)
	_check(NeighboursCart.get_cart(city) == before, "one cart at a time")
	city.construction.day = int(cart["arrives"])
	NeighboursCart.advance_day(city)
	_check(TownLedger.get_share(first, "food") > TownLedger.get_share(second, "food") and TownLedger.get_share(second, "food") > 0, "food is shared by what each put in: %d and %d" % [TownLedger.get_share(first, "food"), TownLedger.get_share(second, "food")])
	_check(int(city.resources["food"]) == int(cart["food"]), "all that was bought came home")
	_check(NeighboursCart.get_cart(city).is_empty(), "and the cart is free again")
	return true

func test_none() -> bool:
	var fed: City = town()
	for household: Household in fed.households:
		household.short_today = false
	NeighboursCart.advance_day(fed)
	_check(NeighboursCart.get_cart(fed).is_empty(), "no cart where no one is hungry")
	var poor: City = town(0)
	NeighboursCart.advance_day(poor)
	_check(NeighboursCart.get_cart(poor).is_empty(), "nor without coin")
	var selling: City = town()
	selling.households[0].short_today = false
	TownLedger.credit(selling, selling.households[0], "food", 2000, "made")
	NeighboursCart.advance_day(selling)
	_check(NeighboursCart.get_cart(selling).is_empty(), "nor while a neighbour has food to sell")
	var off: City = town()
	off.product_lines.erase(NeighboursCart.KEY)
	NeighboursCart.advance_day(off)
	_check(NeighboursCart.get_cart(off).is_empty(), "nor with it off")
	return true

func test_saved() -> bool:
	var city: City = town()
	NeighboursCart.advance_day(city)
	var again: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	_check(NeighboursCart.get_cart(again) == NeighboursCart.get_cart(city) and not NeighboursCart.get_cart(again).is_empty(), "a cart on the road is saved")
	again.construction.day = int(NeighboursCart.get_cart(again)["arrives"])
	NeighboursCart.advance_day(again)
	_check(int(again.resources["food"]) > 0, "and comes home after")
	return true
