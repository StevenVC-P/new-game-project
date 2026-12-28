extends SceneTree

# Governors (docs/REALM.md, R7): a keeper set over the towns around it; what it asks of them, keeps, and whom it names; how its
# following grows; what it demands, and how it leads towns out or is stopped; saves.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_who_it_is_over", "test_two_in_a_month", "test_dues", "test_the_cut", "test_naming", "test_loyal", "test_a_demand", "test_given", "test_leading_out", "test_stopped", "test_taken_back", "test_the_post", "test_the_page", "test_saved"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Governors validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Governors validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

static func make_town(name: String, families: int, at: Vector2i) -> City:
	var city: City = ConstructionTest.make_city()
	city.role = City.ROLE_PLAYER
	city.influence.enabled = true
	city.social.set_enabled(true)
	ProductLines.turn_on(city)
	TownCompact.set_preset(city, "shared")
	TownSteward.turn_on(city)
	DaughterTown.turn_on(city)
	city.global_site = at
	city.name = name
	while city.households.size() > families:
		city.households.pop_back()
	for household: Household in city.households:
		household.values = {}
		household.value_strengths = {}
		household.personality = {}
		household.trust = 0
	city.resources["food"] = 3000
	return city

static func hold(household: Household, values: Array) -> void:
	for value: String in values:
		var category: String = CultureValues.get_category_of(value)
		household.values[category] = household.values.get(category, []) + [value]

# A seat and three towns in a row; the first is kept by a family that holds the values.
static func make_realm(values: Array = []) -> Array[Dictionary]:
	var places: Array[Dictionary] = []
	for index: int in range(4):
		var town: City = make_town(["Oldham", "Newstead", "Farley", "Holm"][index], 5, Vector2i(30 * index, 0))
		if index > 0:
			Realm.join(town, places[0]["city"])
		places.append({"city": town, "position": Vector2(30 * index, 0) * RegionalTerrain.TILE_WORLD_UNITS})
	var first: City = places[1]["city"]
	hold(first.households[0], values)
	TownSteward.appoint(first, first.households[0])
	for index: int in [2, 3]:
		var town: City = places[index]["city"]
		TownSteward.appoint(town, town.households[0])
	return places

func governed(values: Array = [], trust: int = 0) -> Array[Dictionary]:
	var places: Array[Dictionary] = make_realm(values)
	Governors.prepare(places)
	Realm.act(places[1]["city"], {"do": "govern"})
	(places[1]["city"] as City).households[0].trust = trust
	Governors.prepare(places)
	return places

func test_who_it_is_over() -> bool:
	var places: Array[Dictionary] = make_realm()
	var first: City = places[1]["city"]
	_check(not Governors.appoint(first), "no one governs before it is known what is near")
	Governors.prepare(places)
	_check(first.realm["near"] == ["Farley", "Holm"], "a keeper could be set over the towns near it")
	_check(Governors.appoint(first), "and is")
	Governors.prepare(places)
	_check(Governors.is_under(places[2]["city"]) and Governors.is_under(places[3]["city"]) and not Governors.is_under(places[0]["city"]), "over every town but the seat")
	(places[2]["city"] as City).realm["near"] = ["Holm"]
	_check(not Governors.can_govern(places[2]["city"]), "no one under a governor is set over others")
	return true

func test_two_in_a_month() -> bool:
	var places: Array[Dictionary] = make_realm()
	Governors.prepare(places)
	var towns: Array[City] = []
	towns.assign(places.map(func(place: Dictionary) -> City: return place["city"]))
	var farther: City = make_town("Farther", 5, Vector2i(120, 0))
	Realm.join(farther, towns[0])
	TownSteward.appoint(farther, farther.households[0])
	farther.realm["near"] = ["Holm", "Beyond"]
	towns.append(farther)
	Realm.act(towns[1], {"do": "govern"}, towns)
	_check(not Governors.can_govern(towns[2]) and not Governors.can_govern(towns[3]), "the towns given to one are not set over others in the same month")
	_check(farther.realm["near"] == ["Beyond"], "nor offered to another")
	return true

func test_dues() -> bool:
	var places: Array[Dictionary] = governed()
	var first: City = places[1]["city"]
	(places[2]["city"] as City).realm["bond"] = 40.0
	(places[3]["city"] as City).realm["bond"] = 80.0
	Governors.prepare(places)
	_check((places[2]["city"] as City).realm["dues"] == Realm.NONE and (places[3]["city"] as City).realm["dues"] == Realm.HEAVY, "each pays what it can bear")
	Realm.act(first, {"do": "govern_ask", "ask": Governors.FULL})
	Governors.prepare(places)
	_check((places[2]["city"] as City).realm["dues"] == Realm.HEAVY, "or all it can get")
	var kind: Array[Dictionary] = governed(["self_governing", "peaceable"])
	Realm.act(kind[1]["city"], {"do": "govern_ask", "ask": Governors.FULL})
	_check(Governors.get_way(kind[1]["city"]) == Governors.GENTLE, "one that takes no orders goes its own way")
	return true

func test_the_cut() -> bool:
	var places: Array[Dictionary] = governed()
	var first: City = places[1]["city"]
	var family: Household = first.households[0]
	(places[0]["city"] as City).resources["food"] = 0
	Realm.act(first, {"do": "govern_ask", "ask": Governors.FULL})
	var had: int = TownLedger.get_share(family, "food")
	var before: int = places.reduce(func(sum: int, place: Dictionary) -> int: return sum + int((place["city"] as City).resources["food"]), 0)
	Realm.advance_month(places)
	var sent: int = ((places[0]["city"] as City).trade.sisters.get("carts", []) as Array).reduce(func(sum: int, cart: Dictionary) -> int: return sum + int((cart["goods"] as Dictionary).get("food", 0)), 0)
	var after: int = places.reduce(func(sum: int, place: Dictionary) -> int: return sum + int((place["city"] as City).resources["food"]), 0)
	_check(TownLedger.get_share(family, "food") > had, "the governor's family keeps its part")
	_check(sent > 0 and after + sent == before, "and nothing is made or lost: %d and %d of %d" % [after, sent, before])
	return true

func test_naming() -> bool:
	var places: Array[Dictionary] = governed(["common_stores"])
	var town: City = places[2]["city"]
	TownSteward.vacate(town, "No one is left.")
	var like: Household = TownSteward.get_candidates(town).back()
	hold(like, ["common_stores"])
	Governors.prepare(places)
	_check(TownSteward.get_keeper(town) == like, "a town with no keeper gets one who thinks as the governor does")
	_check((places[1]["city"] as City).realm[Governors.KEY]["named"].size() == 1, "and it is owed for it")
	TownSteward.dismiss(town)
	Governors.prepare(places)
	_check(not TownSteward.is_kept(town), "a town the player keeps is left to them")
	return true

func press(places: Array[Dictionary]) -> void:
	(places[1]["city"] as City).realm[Governors.KEY]["since"] = (places[1]["city"] as City).construction.day - 9 * Calendar.DAYS_PER_YEAR
	for place: Dictionary in places.slice(1):
		(place["city"] as City).realm["bond"] = 30.0
	Governors.prepare(places)

func test_loyal() -> bool:
	var places: Array[Dictionary] = governed([], 3)
	press(places)
	_check(Governors.get_following(places[1]["city"]) > EconomyBalance.GOVERNOR_ASKS_AT, "nine years over towns tired of the player give it a following: %d" % Governors.get_following(places[1]["city"]))
	_check(Governors.judge(places).is_empty() and not (places[1]["city"] as City).realm[Governors.KEY].has("asked"), "a loyal one asks for nothing")
	return true

func demand() -> Array[Dictionary]:
	var places: Array[Dictionary] = governed(["proud", "self_governing"])
	press(places)
	Governors.judge(places)
	return places

func test_a_demand() -> bool:
	var places: Array[Dictionary] = demand()
	var first: City = places[1]["city"]
	_check(first.realm[Governors.KEY].has("asked") and str((places[0]["city"] as City).realm["news"]).contains("asks to hold"), "one that isn't asks for its house, and the seat hears")
	_check(Governors.get_warnings(first).size() == 1 and (Governors.get_warnings(first)[0]["buttons"] as Array).size() == 2, "the player can give or refuse")
	first.construction.day += EconomyBalance.GOVERNOR_ASK_DAYS
	Governors.judge(places)
	_check(int(first.realm[Governors.KEY]["breaking"]) == EconomyBalance.GOVERNOR_BREAKS_MONTHS, "silence is a refusal")
	return true

func test_given() -> bool:
	var places: Array[Dictionary] = demand()
	var first: City = places[1]["city"]
	var cut: float = Governors.get_cut(first)
	Realm.act(first, {"do": "govern_yes"})
	_check(KeeperClaims.get_grant(first) == KeeperClaims.HOUSE and int(first.realm[Governors.KEY]["breaking"]) == 0, "given, its house holds the land")
	Governors.judge(places)
	_check(int(first.realm[Governors.KEY]["breaking"]) == 0, "and is quiet for a while")
	_check(Governors.get_cut(first) != cut, "but takes its part differently")
	return true

func test_leading_out() -> bool:
	var places: Array[Dictionary] = demand()
	var first: City = places[1]["city"]
	Realm.act(first, {"do": "govern_no"})
	(places[3]["city"] as City).realm["bond"] = 95.0
	(places[2]["city"] as City).realm["bond"] = 5.0
	first.realm["bond"] = 5.0
	var gone: Array[City] = []
	for month: int in range(EconomyBalance.GOVERNOR_BREAKS_MONTHS):
		Governors.weigh(first, [places[2]["city"], places[3]["city"]])
		_check(gone.is_empty(), "there are months of warning")
		gone = Governors.judge(places)
	_check(gone.size() == 2 and gone.has(first) and gone.has(places[2]["city"]), "it leads out the towns that look to it first: %d" % gone.size())
	_check(Realm.is_held(places[3]["city"]) and not Realm.is_held(first), "and the one fond of the player stays")
	_check((places[0]["city"] as City).settlement.recorded.keys().any(func(key: String) -> bool: return key.begins_with("governor_broke_")), "and it is remembered")
	return true

func test_stopped() -> bool:
	var places: Array[Dictionary] = demand()
	var first: City = places[1]["city"]
	Realm.act(first, {"do": "govern_no"})
	for place: Dictionary in places.slice(1):
		(place["city"] as City).realm["bond"] = 80.0
	Governors.prepare(places)
	_check(Governors.judge(places).is_empty() and int(first.realm[Governors.KEY]["breaking"]) == 0, "towns fond of the player keep it from leaving")
	return true

func test_taken_back() -> bool:
	var places: Array[Dictionary] = demand()
	var first: City = places[1]["city"]
	var bond: float = Realm.get_bond(places[2]["city"])
	Realm.act(first, {"do": "govern_end"})
	Governors.prepare(places)
	_check(not Governors.is_governor(first) and not Governors.is_under(places[2]["city"]) and TownSteward.is_kept(first), "taken back, it keeps only its own town")
	_check(Realm.get_bond(places[2]["city"]) < bond, "and its towns feel it")
	bond = Realm.get_bond(places[2]["city"])
	Governors.prepare(places)
	_check(Realm.get_bond(places[2]["city"]) == bond, "once")
	return true

func test_the_post() -> bool:
	var places: Array[Dictionary] = governed()
	var first: City = places[1]["city"]
	TownSteward.dismiss(first)
	Governors.prepare(places)
	_check(not Governors.is_governor(first) and not Governors.is_under(places[2]["city"]), "the post ends with the keeping of its town")
	return true

func test_the_page() -> bool:
	var places: Array[Dictionary] = make_realm()
	Governors.prepare(places)
	_check(str(Realm.get_blocks(places[1]["city"])).contains("over the towns around"), "a keeper with towns near it can be set over them")
	places = demand()
	var page: String = str(Realm.get_blocks(places[1]["city"]))
	_check(page.contains("Give it to the house for good") and page.contains("Its own following is") and not page.contains("Light dues"), "the governor's card")
	_check(str(Realm.get_blocks(places[2]["city"])).contains("governs it") and str(Realm.get_blocks(places[0]["city"])).contains("governs 2 towns"), "its towns and the seat say who governs")
	return true

func test_saved() -> bool:
	var places: Array[Dictionary] = demand()
	var again: Array[Dictionary] = []
	for place: Dictionary in places:
		again.append({"city": GameState.restore_city(str_to_var(var_to_str(GameState.capture_city(place["city"])))), "position": place["position"]})
	for month: int in range(8):
		Realm.advance_month(places)
		Realm.advance_month(again)
	for index: int in range(4):
		_check((places[index]["city"] as City).realm == (again[index]["city"] as City).realm, "town %d goes on the same after a save" % index)
	return true
