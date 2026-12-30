extends SceneTree

# Fish and game as goods of their own (KeptCatch; docs/LAND_WAYS.md, LW3): what a town can't eat is dried and smoked, only of its
# own kind and only beyond what the town keeps; it is dear inland and cheap by the sea, and buys more bread than it would have
# been; a hungry town opens its casks; racks stand by the huts; and a town without the part makes none.

const WaysTest = preload("res://tests/land_ways_validation.gd")

var failures: int = 0

func _init() -> void:
	call_deferred("run")

func check(passed: bool, what: String) -> void:
	if not passed:
		push_error("FAILED: " + what)
		failures += 1

func town(on: bool = true) -> City:

	var city: City = WaysTest.town()
	ProductLines.turn_on(city)
	if on:
		city.set_meta(KeptCatch.PART, true)
	return city

func hut(city: City, type: String, index: int) -> Building:
	return WaysTest.give(city, city.households[index], type, WaysTest.LAKE.position + Vector2i(-3, 1))

# A day's catch of eight comes in, as City.apply_building_production lands it.
func land(city: City, building: Building, days: int) -> void:
	for _day: int in days:
		city.add_resource("food", 8, "made")
		city.food_mix["fish"] = float(city.food_mix.get("fish", 0.0)) + 8.0 - float(KeptCatch.put_by(city, building, 8))

func run() -> void:
	var city: City = town()
	var huts: Building = hut(city, Building.BUILDING_FISHER, 0)
	var days: int = KeptCatch.get_days_worth(city, 1.0)
	city.resources["food"] = days * 20
	city.food_mix = {"grain": float(days * 20)}
	land(city, huts, 3)
	check(ProductLines.get_stock(city, KeptCatch.FISH) == 0 and float(city.food_mix["fish"]) == 24.0, "with twenty days of food it dries nothing")
	city.resources["food"] = days * 200
	city.food_mix = {"grain": float(days * 200)}
	land(city, huts, 4)
	var dried: int = ProductLines.get_stock(city, KeptCatch.FISH)
	check(dried == 24 and int(city.resources["food"]) == days * 200 and float(city.food_mix["fish"]) == 0.0, "with plenty the catch goes on the racks, and a quarter is lost: %d" % dried)
	land(city, huts, 400)
	check(absf(float(ProductLines.get_stock(city, KeptCatch.FISH)) - ProductLines.get_target(city, KeptCatch.FISH)) <= 6.0, "until it has all it means to sell")
	check(ProductLines.get_held_goods(city).has(KeptCatch.FISH) and NationTrade.get_goods(city).has(KeptCatch.FISH) and TownOrders.makes(Building.BUILDING_FISHER, KeptCatch.FISH), "it is a good like others: held, traded, ordered")
	# What it is worth, by where it goes.
	var steppe: Dictionary = {"id": 7, "name": "Orsk", "people": 900, "days": 4, "stocks": {}, "land": ["steppe", "river", "city"]}
	var shore: Dictionary = {"id": 8, "name": "Walea", "people": 900, "days": 6, "stocks": {}, "land": ["coast"]}
	var plain: Dictionary = {"id": 9, "name": "Ashfield", "people": 900, "days": 6, "stocks": {}, "land": ["Plains", "river"]}
	for far: Dictionary in [steppe, shore, plain]:
		print("  60 dried fish at %s are worth %d food at home's price" % [far["name"], roundi(NationTrade.get_worth_to(city, far, KeptCatch.FISH, 60, true) / TownMarket.get_base_price("food"))])
	check(NationTrade.get_price(city, steppe, KeptCatch.FISH) > NationTrade.get_price(city, shore, KeptCatch.FISH) * 1.5, "dear on the steppe, cheap by the sea")
	check(NationTrade.get_worth_to(city, plain, KeptCatch.FISH, 60, true) / NationTrade.get_price(city, plain, "food") > 120.0, "and on the plains it buys at least twice its weight in grain")
	# Those who deal in it come for a wagonload, with the coin for it; not where it is as cheap at home.
	city.nation = {"id": 1, "name": "Ashland", "metal": "tin", "one": "mark", "many": "marks"}
	var trade: TownTrade = city.trade
	trade.wants = {}
	trade.offers = {NationTrade.COIN: 10}
	city.resources[KeptCatch.FISH] = 100
	KeptCatch.bring_buyers(trade, {KeptCatch.FISH: 1.1})
	check(trade.wants.is_empty(), "no one comes for what is as cheap at home")
	KeptCatch.bring_buyers(trade, {KeptCatch.FISH: 0.4})
	check(int(trade.wants[KeptCatch.FISH]) == 100 and int(trade.offers[NationTrade.COIN]) > 10, "a trader comes for the whole of it, with the coin")
	city.nation = {}
	# A hungry season.
	city.resources[KeptCatch.FISH] = 50
	for household: Household in city.households:
		TownLedger.set_share(household, KeptCatch.FISH, 0)
		TownLedger.set_share(household, "food", 0)
	TownLedger.set_share(city.households[0], KeptCatch.FISH, 30)
	city.resources["food"] = 0
	city.food_mix = {}
	KeptCatch.advance_day(city)
	check(ProductLines.get_stock(city, KeptCatch.FISH) == maxi(0, 50 - days * 10) and int(city.resources["food"]) == mini(50, KeptCatch.get_days_worth(city, EconomyBalance.KEPT_OPEN_DAYS)), "a hungry town opens its casks")
	check(TownLedger.get_share(city.households[0], "food") >= 1 and TownLedger.get_share(city.households[0], KeptCatch.FISH) <= ProductLines.get_stock(city, KeptCatch.FISH), "and what a family dried is that family's to eat")
	# Racks on the map.
	city.resources[KeptCatch.FISH] = 100
	var racks: Array[Dictionary] = KeptCatch.get_racks(city)
	check(racks.size() == 5 and racks.all(func(rack: Dictionary) -> bool: return rack["what"] == "fish" and KeptCatch.is_open(city, rack["at"])), "a rack for each twenty, on open ground: %d" % racks.size())
	# Left to choose its own day.
	city = town()
	huts = hut(city, Building.BUILDING_FISHER, 0)
	city.resources.merge({"wood": 5000, "food": 20000}, true)
	city.food_mix = {"grain": 20000.0}
	for _day: int in 40:
		city.apply_building_production(huts)
	check(ProductLines.get_stock(city, KeptCatch.FISH) > 0, "a hut dries what it lands, by itself")
	var again: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	check(ProductLines.get_stock(again, KeptCatch.FISH) == ProductLines.get_stock(city, KeptCatch.FISH), "it is saved")
	var without: City = town(false)
	check(not NationTrade.get_goods(without).has(KeptCatch.FISH) and KeptCatch.get_good(without, "fisher") == "" and KeptCatch.get_racks(without).is_empty(), "without the part there is none of it")
	print("kept_catch_validation: %s" % ("ok" if failures == 0 else "%d failures" % failures))
	quit(1 if failures > 0 else 0)
