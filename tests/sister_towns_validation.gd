extends SceneTree

# The player's own towns supplying one another (SisterTowns).

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_sharing", "test_what_is_kept", "test_selling", "test_views", "test_saves", "test_one_town"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Sister towns validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Sister towns validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

# Two towns: the first rich in food with no tools, the second the other way about.
func towns() -> Array[Dictionary]:
	var places: Array[Dictionary] = []
	for index in range(2):
		var city: City = ConstructionTest.make_city()
		city.name = ["Ashford", "Millbrook"][index]
		city.global_site = Vector2i(10 + index * 20, 10)
		city.social.set_enabled(true)
		for household: Household in city.households:
			household.stores_share = {}
			household.values = {}
			household.value_strengths = {}
			household.contentment = 1
		for good: String in SisterTowns.STAPLES:
			city.resources[good] = 0
		places.append({"city": city, "position": Vector2(index, 0) * RegionalTerrain.TILE_WORLD_UNITS * EconomyBalance.TRADE_TILES_PER_DAY * 3.0})
	places[0]["city"].resources["food"] = 20000
	places[1]["city"].resources["tools"] = 200
	SisterTowns.advance_month(places, 1)
	return places

func test_sharing() -> bool:
	var places: Array[Dictionary] = towns()
	var ashford: City = places[0]["city"]
	var millbrook: City = places[1]["city"]
	_check(int(ashford.resources["food"]) == 20000 and SisterTowns.get_towns(ashford)[0]["name"] == "Millbrook", "they know of each other, and nothing goes unasked")
	_check((SisterTowns.get_towns(ashford)[0]["spares"] as Array).has("food"), "and what could go")
	ashford.defense.set_training({"sister": SisterTowns.get_key(millbrook), "how": SisterTowns.SHARE})
	millbrook.defense.set_training({"sister": SisterTowns.get_key(ashford), "how": SisterTowns.SHARE})
	SisterTowns.advance_month(places, 2)
	_check(int(ashford.resources["food"]) < 20000 and int(millbrook.resources["food"]) == 0, "a cart sets out")
	for city: City in [ashford, millbrook]:
		city.construction.day += 3
		SisterTowns.advance_day(city)
	_check(int(millbrook.resources["food"]) > 0 and int(ashford.resources["tools"]) > 0, "and each has what the other makes")
	_check(str(SisterTowns.get_blocks(ashford)).contains("Millbrook"), "the page tells of it")
	return true

func test_what_is_kept() -> bool:
	var places: Array[Dictionary] = towns()
	var ashford: City = places[0]["city"]
	ashford.resources["food"] = int(SisterTowns.get_wanted(ashford, "food"))
	SisterTowns.change_deal(ashford, SisterTowns.get_key(places[1]["city"]), {"how": SisterTowns.SHARE})
	_check(SisterTowns.send(ashford, places[1]["city"], 3).is_empty(), "a town gives nothing it needs itself")
	ashford.resources["food"] = 20000
	var goods: Dictionary = SisterTowns.send(ashford, places[1]["city"], 3)
	_check(float(goods["food"]) <= EconomyBalance.SISTER_CART, "a cart holds so much: %s" % goods)
	var again: Dictionary = SisterTowns.send(ashford, places[1]["city"], 3)
	_check(int(goods["food"]) + int(again.get("food", 0)) <= ceili(SisterTowns.get_wanted(places[1]["city"], "food")), "and no more goes than is lacked")
	return true

func test_selling() -> bool:
	var places: Array[Dictionary] = towns()
	var ashford: City = places[0]["city"]
	var millbrook: City = places[1]["city"]
	SisterTowns.change_deal(ashford, SisterTowns.get_key(millbrook), {"how": SisterTowns.SELL})
	_check(SisterTowns.send(ashford, millbrook, 3).is_empty(), "no sale without one coin")
	var crown: WorldMapData.Kingdom = WorldMapData.Kingdom.new()
	crown.id = 0
	crown.name = "Aldermark"
	for city: City in [ashford, millbrook]:
		NationCoin.join(city, 11, crown)
		for household: Household in city.households:
			household.stores_share = {}
		city.resources[NationCoin.COIN] = 0
	_check(SisterTowns.send(ashford, millbrook, 3).is_empty(), "nor without coin to pay")
	millbrook.resources[NationCoin.COIN] = 100
	_check(not SisterTowns.send(ashford, millbrook, 3).is_empty() and int(ashford.resources[NationCoin.COIN]) > 0, "paid for from the chest")
	_check(int(ashford.resources[NationCoin.COIN]) + int(millbrook.resources[NationCoin.COIN]) == 100, "no coin is lost")
	return true

func test_views() -> bool:
	var places: Array[Dictionary] = towns()
	var ashford: City = places[0]["city"]
	HouseholdCharacter.set_strength(ashford.households[0], "charitable", 2)
	HouseholdCharacter.set_strength(ashford.households[1], "acquisitive", 2)
	SisterTowns.change_deal(ashford, SisterTowns.get_key(places[1]["city"]), {"sent": EconomyBalance.SISTER_NOTICED * 1.5 * ashford.households.size()})
	SisterTowns.judge(ashford)
	_check(ashford.households[0].contentment == 2 and ashford.households[1].contentment == 0 and ashford.households[2].contentment == 1, "some are glad to give, some are not")
	return true

func test_saves() -> bool:
	var places: Array[Dictionary] = towns()
	SisterTowns.change_deal(places[0]["city"], SisterTowns.get_key(places[1]["city"]), {"how": SisterTowns.SHARE})
	SisterTowns.advance_month(places, 2)
	var millbrook: City = places[1]["city"]
	var restored: City = GameState.restore_city(str_to_var(var_to_str(GameState.capture_city(millbrook))))
	_check(restored.trade.sisters == millbrook.trade.sisters and not (restored.trade.sisters["carts"] as Array).is_empty(), "a cart on the road is kept")
	return true

func test_one_town() -> bool:
	var places: Array[Dictionary] = towns()
	var alone: City = ConstructionTest.make_city()
	SisterTowns.advance_month([{"city": alone, "position": Vector2.ZERO}] as Array[Dictionary], 1)
	_check(alone.trade.sisters.is_empty() and SisterTowns.get_blocks(alone).is_empty() and places.size() == 2, "a town alone keeps nothing of it")
	return true
