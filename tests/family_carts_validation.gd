extends SceneTree

# Families' own carts (FamilyCarts): a family short of food takes what it can spare to the town that gives the
# most for it, is short a pair of hands meanwhile, and comes home with food of its own; one with food, or with
# nothing to sell, stays; it is saved.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_a_hungry_family_goes()
	test_who_stays()
	test_an_empty_house()
	test_saved()
	if failure_count > 0:
		push_error("Family carts validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Family carts validation passed.")
	quit()

func town(wood: int = 400) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.social.set_enabled(true)
	city.set_meta(FamilyCarts.SWITCH, true)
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
	TownLedger.credit(city, city.households[0], "wood", wood, "made")
	return city

# A week, so each family has thought of it.
func think(city: City) -> void:
	for _day in range(EconomyBalance.FAMILY_CART_THINKS_DAYS):
		city.construction.day += 1
		FamilyCarts.advance_day(city)

func test_a_hungry_family_goes() -> void:
	var city: City = town()
	var family: Household = city.households[0]
	var wood: int = int(city.resources["wood"])
	city.nation["towns"][0]["stocks"]["wood"] = 5000.0
	think(city)
	check(FamilyCarts.get_carts(city).size() == 1 and FamilyCarts.is_away(city, family), "the one family with goods goes: %s" % [FamilyCarts.get_carts(city)])
	var cart: Dictionary = FamilyCarts.get_carts(city)[0]
	check(int(cart["town"]) == 1, "to the town that gives more for wood")
	check(int(city.resources["wood"]) == wood - int(cart["give_amount"]) and TownLedger.get_share(family, "wood") == int(city.resources["wood"]), "with its own wood")
	check(FamilyCarts.get_hands_left(city, family) < 1.0 and FamilyCarts.get_hands_left(city, city.households[1]) == 1.0, "and is short a pair of hands")
	check(int(city.resources["food"]) == 0, "the food isn't home yet")
	var brings: int = int(cart["get_amount"])
	city.construction.day = int(cart["arrives"])
	FamilyCarts.come_home(city)
	check(int(city.resources["food"]) == brings and TownLedger.get_share(family, "food") == brings, "it comes home to the family that went: %d" % brings)
	check(FamilyCarts.get_hands_left(city, family) == 1.0, "and all its hands are back")

func test_who_stays() -> void:
	var fed: City = town()
	fed.resources["food"] = 100000
	think(fed)
	check(FamilyCarts.get_carts(fed).is_empty(), "no one goes from a town with plenty")
	var bare: City = town(0)
	think(bare)
	check(FamilyCarts.get_carts(bare).is_empty(), "nor with nothing to sell")
	var off: City = town()
	off.remove_meta(FamilyCarts.SWITCH)
	think(off)
	check(FamilyCarts.get_carts(off).is_empty() and not off.nation.has("family_carts"), "nor with it off")

func test_an_empty_house() -> void:
	var city: City = town()
	think(city)
	var cart: Dictionary = FamilyCarts.get_carts(city)[0]
	city.households.erase(city.households[0])
	city.construction.day = int(cart["arrives"])
	FamilyCarts.come_home(city)
	check(TownLedger.get_community(city, "food") == int(cart["get_amount"]), "a cart home to an empty house is the town's")

func test_saved() -> void:
	var city: City = town()
	think(city)
	var restored: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	check(FamilyCarts.get_carts(restored) == FamilyCarts.get_carts(city) and FamilyCarts.get_carts(restored).size() == 1, "a cart on the road is saved")

func check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
