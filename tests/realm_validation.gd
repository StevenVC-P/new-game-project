extends SceneTree

# The player's towns as a realm (Realm): dues leave the town and reach the seat, none made or lost; a disloyal keeper pays
# only what the town can spare; the bond moves for reasons it can name; a town warns, then refuses, then goes its own way,
# and a kinder realm wins it back before that; all of it is saved.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_dues", "test_disloyal", "test_reasons", "test_losing_one", "test_winning_back", "test_help", "test_too_many", "test_the_letter", "test_no_one_left", "test_saved"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Realm validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Realm validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

func make_town(families: int, at: Vector2i) -> City:
	var city: City = ConstructionTest.make_city()
	city.role = City.ROLE_PLAYER
	city.influence.enabled = true
	city.social.set_enabled(true)
	ProductLines.turn_on(city)
	TownCompact.set_preset(city, "shared")
	TownSteward.turn_on(city)
	DaughterTown.turn_on(city)
	city.global_site = at
	while city.households.size() > families:
		city.households.pop_back()
	for household: Household in city.households:
		household.values = {}
		household.value_strengths = {}
		household.personality = {}
		household.trust = 0
	return city

# A seat short of food, and a town founded from it with plenty.
func make_realm() -> Array[Dictionary]:
	var seat: City = make_town(6, Vector2i(0, 0))
	var town: City = make_town(5, Vector2i(30, 0))
	seat.name = "Oldham"
	town.name = "Newstead"
	seat.resources["food"] = 0
	town.resources["food"] = 3000
	town.resources["wood"] = 200
	Realm.join(town, seat)
	return [{"city": seat, "position": Vector2.ZERO}, {"city": town, "position": Vector2(30, 0) * RegionalTerrain.TILE_WORLD_UNITS}] as Array[Dictionary]

func on_the_road(city: City, good: String) -> int:
	return (city.trade.sisters.get("carts", []) as Array).reduce(func(sum: int, cart: Dictionary) -> int: return sum + int((cart["goods"] as Dictionary).get(good, 0)), 0)

func test_dues() -> bool:
	var places: Array[Dictionary] = make_realm()
	var seat: City = places[0]["city"]
	var town: City = places[1]["city"]
	Realm.advance_month(places)
	_check(int(town.resources["food"]) == 3000, "asked for nothing, it pays nothing")
	Realm.act(town, {"do": "dues", "dues": Realm.HEAVY})
	var due: float = Realm.get_due(town)
	_check(due > 0.0, "heavy dues are something")
	Realm.advance_month(places)
	var left: int = 3000 - int(town.resources["food"])
	_check(left > 0 and left <= ceili(due) and on_the_road(seat, "food") == left, "what leaves the town is on the road to the seat: %d of %.1f, %d" % [left, due, on_the_road(seat, "food")])
	Realm.act(town, {"do": "dues", "dues": "crushing"})
	_check(town.realm["dues"] == Realm.HEAVY, "only the dues there are can be asked")
	return true

func test_disloyal() -> bool:
	var places: Array[Dictionary] = make_realm()
	var town: City = places[1]["city"]
	town.resources["food"] = 30
	town.resources["wood"] = 0
	town.resources["tools"] = 0
	Realm.act(town, {"do": "dues", "dues": Realm.HEAVY})
	var keeper: Household = town.households[0]
	TownSteward.appoint(town, keeper)
	keeper.trust = 0
	keeper.value_strengths = {"self_governing": 3}
	_check(Realm.pay(town, places[0]["city"], 1) == 0.0 and int(town.resources["food"]) == 30, "a keeper who takes orders from no one keeps what the town needs")
	keeper.value_strengths = {}
	keeper.trust = 3
	_check(Realm.pay(town, places[0]["city"], 1) > 0.0 and int(town.resources["food"]) < 30, "a loyal one pays, and the town goes short")
	return true

func test_reasons() -> bool:
	var places: Array[Dictionary] = make_realm()
	var town: City = places[1]["city"]
	Realm.act(town, {"do": "dues", "dues": Realm.HEAVY})
	for household: Household in town.households:
		household.trust = -2
	var before: float = Realm.get_bond(town)
	Realm.advance_month(places)
	_check(Realm.get_bond(town) < before, "dues and distrust pull it away")
	var why: Array[String] = FamilyInitiative.get_reasons(town.realm["terms"], false, 9)
	_check(why.has("it pays you dues") and why.has("its people don't trust you"), "and it says so: %s" % [why])
	_check(is_equal_approx(before + FamilyInitiative.sum(town.realm["terms"]), Realm.get_bond(town)), "the reasons are all there is")
	return true

func press(places: Array[Dictionary]) -> int:
	var town: City = places[1]["city"]
	Realm.act(town, {"do": "dues", "dues": Realm.HEAVY})
	for household: Household in town.households:
		household.trust = -3
	var months: int = 0
	while not Realm.is_refusing(town) and months < 60:
		Realm.advance_month(places)
		months += 1
	return months

func test_losing_one() -> bool:
	var places: Array[Dictionary] = make_realm()
	var town: City = places[1]["city"]
	var seat: City = places[0]["city"]
	var months: int = press(places)
	_check(months >= 6 and months < 60, "pressed hard, it takes some months to have enough: %d" % months)
	_check(str(seat.realm["news"]).contains("Newstead"), "the seat hears of it")
	var food: int = int(town.resources["food"])
	Realm.advance_month(places)
	_check(int(town.resources["food"]) == food, "refusing, it pays nothing")
	var gone: Array[City] = []
	for month: int in range(EconomyBalance.REALM_PATIENCE + 1):
		if gone.is_empty():
			gone = Realm.advance_month(places)
	_check(gone.size() == 1 and gone[0] == town and not town.is_player_city() and not Realm.is_held(town), "nothing done, it goes its own way")
	return true

func test_winning_back() -> bool:
	var places: Array[Dictionary] = make_realm()
	var town: City = places[1]["city"]
	press(places)
	Realm.act(town, {"do": "dues", "dues": Realm.NONE})
	for household: Household in town.households:
		household.trust = 3
	for month: int in range(EconomyBalance.REALM_PATIENCE):
		town.realm["given"] = Realm.get_month_food(town) * 0.5
		Realm.advance_month(places)
	_check(town.is_player_city() and not Realm.is_refusing(town), "trusted and helped in time, it stays: bond %.1f" % Realm.get_bond(town))
	return true

func test_help() -> bool:
	var places: Array[Dictionary] = make_realm()
	var town: City = places[1]["city"]
	town.trade.sisters["carts"] = [{"from": "Oldham", "goods": {"food": 50}, "arrives": 0}]
	SisterTowns.advance_day(town)
	_check(float(town.realm["given"]) > 0.0, "a cart from another of your towns counts")
	Realm.advance_month(places)
	_check(FamilyInitiative.get_reasons(town.realm["terms"], true, 9).has("your other towns sent it carts"), "and draws it closer")
	return true

func test_too_many() -> bool:
	var places: Array[Dictionary] = make_realm()
	var town: City = places[1]["city"]
	var bond: Array[float] = []
	for count: int in [EconomyBalance.REALM_IN_PERSON - 1, EconomyBalance.REALM_IN_PERSON + 9]:
		var many: Array[Dictionary] = places.duplicate()
		for index: int in count:
			var other: City = City.new("Other %d" % index, Vector2.ZERO)
			Realm.join(other, places[0]["city"])
			many.append({"city": other, "position": Vector2(60 + index, 0) * RegionalTerrain.TILE_WORLD_UNITS})
		town.realm["bond"] = EconomyBalance.REALM_BOND_START
		Realm.advance_month(many)
		bond.append(Realm.get_bond(town))
	_check(bond[0] > bond[1] and Realm.get_stretched(town) == 10, "more towns than a leader can look to drift away: %s" % [bond])
	_check(Realm.describe_reach(places[0]["city"]).contains("drift"), "and the page says so")
	town.realm[Governors.UNDER] = {"key": "x", "name": "someone", "following": 0.0}
	var terms: Array = Realm.weigh(town, 0.0)
	_check(not FamilyInitiative.get_reasons(terms, false, 9).has("you have more towns than you can look to yourself"), "but not one a governor looks to")
	return true

func test_the_letter() -> bool:
	var places: Array[Dictionary] = make_realm()
	var town: City = places[1]["city"]
	TownSteward.appoint(town, town.households[0])
	Realm.act(town, {"do": "dues", "dues": Realm.HEAVY})
	Realm.advance_month(places)
	TownSteward.write_letter(town, town.households[0], {})
	_check((town.steward["letters"].back()["lines"] as Array).any(func(line: String) -> bool: return line.contains("in dues")), "the letter says what was paid in dues: %s" % [town.steward["letters"].back()["lines"]])
	return true

func test_no_one_left() -> bool:
	var town: City = make_realm()[1]["city"]
	TownSteward.appoint(town, town.households[0])
	_check(TownSteward.get_warnings(town).is_empty(), "a town that is kept asks for no one")
	var heard: int = town.decisions_opened
	town.households.remove_at(0)
	TownSteward.advance_day(town)
	_check(not TownSteward.is_kept(town) and TownSteward.get_warnings(town).size() == 1 and town.decisions_opened == heard + 1, "when the last who could keep it is gone, the player is told")
	TownSteward.act(town, {"do": "keep"})
	_check(TownSteward.get_warnings(town).is_empty(), "and can say they will keep it themselves")
	return true

func test_saved() -> bool:
	var GameState = load("res://scripts/persistence/game_state.gd")
	var town: City = make_realm()[1]["city"]
	Realm.act(town, {"do": "dues", "dues": Realm.LIGHT})
	var again: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(town))))
	_check(again.realm == town.realm and Realm.is_held(again), "its bond and dues are saved")
	return true
