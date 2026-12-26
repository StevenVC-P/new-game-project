extends SceneTree

# One of the player's towns standing with another (RealmGuard): those who go leave their work and their town's food, and
# make a hold likelier; who falls is lost to the family that sent them; both towns remember; a beaten town no one came to
# remembers that; a town too far, in danger itself, or kept by the disloyal sends no one; it saves on the road.

const RealmTest = preload("res://tests/realm_validation.gd")
const MarchTest = preload("res://tests/town_march_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_told", "test_sent", "test_fight", "test_lost_one", "test_abandoned", "test_paid_off", "test_bars", "test_cards", "test_saved"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Realm guard validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Realm guard validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

# Oldham, with a founded town a day away, and a band five days from that town.
func make_realm(strength: int = 4) -> Array[Dictionary]:
	var towns: MarchTest = MarchTest.new()
	var places: Array[Dictionary] = []
	for index: int in 2:
		var city: City = towns.town()
		city.role = City.ROLE_PLAYER
		city.influence.enabled = true
		TownCompact.set_preset(city, "shared")
		TownSteward.turn_on(city)
		DaughterTown.turn_on(city)
		city.name = ["Oldham", "Newstead"][index]
		city.global_site = Vector2i(20 * index, 0)
		city.resources["food"] = 2000
		for household: Household in city.households:
			household.working_adults = maxi(3, household.working_adults)
			household.trust = 0
			household.trust_progress = 0.0
			TownLedger.set_share(household, "food", 0)
		places.append({"city": city, "position": Vector2(city.global_site) * RegionalTerrain.TILE_WORLD_UNITS})
	towns.free()
	Realm.join(places[1]["city"], places[0]["city"])
	(places[1]["city"] as City).defense.raid_day = (places[1]["city"] as City).construction.day + 5
	(places[1]["city"] as City).defense.raid_strength = strength
	(places[1]["city"] as City).defense.raid_kind = "outlaws"
	return places

func send(places: Array[Dictionary]) -> bool:
	return RealmGuard.send(places, SisterTowns.get_key(places[0]["city"]), SisterTowns.get_key(places[1]["city"]))

# A day for both, without the rest of their lives.
func pass_day(places: Array[Dictionary]) -> bool:
	for place: Dictionary in places:
		(place["city"] as City).construction.day += 1
	return RealmGuard.advance_day(places)

func count_adults(city: City) -> int:
	return city.households.reduce(func(sum: int, h: Household) -> int: return sum + h.working_adults + h.adult_children, 0)

func test_told() -> bool:
	var places: Array[Dictionary] = make_realm()
	_check(RealmGuard.advance_day(places), "the player is told when a town is in danger and another could help")
	_check(not pass_day(places), "once")
	return true

func test_sent() -> bool:
	var places: Array[Dictionary] = make_realm()
	var seat: City = places[0]["city"]
	var town: City = places[1]["city"]
	var militia: Array[int] = town.defense.choose_militia()
	var alone: float = TownBattle.get_forecast(town, militia)
	var food: int = int(seat.resources["food"])
	_check(send(places), "fighters are sent")
	var sent: int = RealmGuard.get_guests(town).size()
	_check(sent > 0 and (seat.realm["lent"] as Array).size() == sent, "%d of them, and both towns know" % sent)
	_check(int(seat.resources["food"]) < food, "their town feeds them on the road")
	_check(seat.households.filter(func(h: Household) -> bool: return WarWounds.is_away(h)).size() == sent, "and works without them")
	_check(TownBattle.get_forecast(town, militia) > alone, "the town is likelier to hold: %.2f against %.2f" % [TownBattle.get_forecast(town, militia), alone])
	_check(not send(places), "they can't be sent twice")
	return true

func test_fight() -> bool:
	var places: Array[Dictionary] = make_realm(1)
	var seat: City = places[0]["city"]
	var town: City = places[1]["city"]
	send(places)
	var bond: float = Realm.get_bond(town)
	town.defense.fight_raid()
	_check(bool(town.defense.battle_reports.back()["won"]) and int(town.defense.battle_reports.back()["sent"]) > 0, "with no one of its own on guard, those who came hold it")
	pass_day(places)
	_check(RealmGuard.get_guests(town).is_empty() and Realm.get_bond(town) > bond, "they leave, and the town is closer to the player")
	_check(not (seat.realm["lent"] as Array).is_empty(), "still on the road home")
	pass_day(places)
	_check((seat.realm["lent"] as Array).is_empty(), "and then home")
	_check(seat.households.all(func(h: Household) -> bool: return not WarWounds.is_away(h)), "back at work")
	_check(seat.households.any(func(h: Household) -> bool: return float(h.military_proficiency.get(MilitarySkill.FORMATION, 0.0)) > 0.0), "the wiser for it")
	return true

func test_lost_one() -> bool:
	var places: Array[Dictionary] = make_realm()
	var seat: City = places[0]["city"]
	var town: City = places[1]["city"]
	send(places)
	var before: int = count_adults(seat)
	var here: int = count_adults(town)
	var first: Dictionary = seat.realm["lent"][0]
	RealmGuard.on_fight(town, {int(first["id"]): "killed"}, true)
	town.defense.end_raid()
	pass_day(places)
	pass_day(places)
	_check(count_adults(seat) == before - 1 and count_adults(town) == here, "who falls there is lost to the town that sent them")
	_check(seat.defense.killed == 1, "and counted among its dead")
	_check(str(seat.realm["tale"]["lines"]).contains("lost"), "word of it comes home: %s" % [seat.realm["tale"]["lines"]])
	return true

func test_abandoned() -> bool:
	var places: Array[Dictionary] = make_realm(9)
	var town: City = places[1]["city"]
	RealmGuard.advance_day(places)
	var bond: float = Realm.get_bond(town)
	town.defense.fight_raid()
	pass_day(places)
	_check(is_equal_approx(Realm.get_bond(town), bond - EconomyBalance.GUARD_ABANDONED_BOND), "beaten while others stayed home, it remembers")
	pass_day(places)
	_check(is_equal_approx(Realm.get_bond(town), bond - EconomyBalance.GUARD_ABANDONED_BOND), "once")
	return true

func test_paid_off() -> bool:
	var places: Array[Dictionary] = make_realm()
	var seat: City = places[0]["city"]
	var adults: int = count_adults(seat)
	send(places)
	(places[1]["city"] as City).defense.end_raid()
	pass_day(places)
	pass_day(places)
	_check((seat.realm["lent"] as Array).is_empty() and count_adults(seat) == adults and seat.households.all(func(h: Household) -> bool: return not WarWounds.is_away(h)), "paid to go, the band is gone and everyone comes home")
	# The town itself lost to the player while they were in it.
	places = make_realm()
	seat = places[0]["city"]
	send(places)
	var left: Array[Dictionary] = [places[0]]
	pass_day(left)
	pass_day(left)
	_check((seat.realm["lent"] as Array).is_empty(), "they come home from a town that is no longer the player's")
	return true

func test_bars() -> bool:
	var places: Array[Dictionary] = make_realm()
	var seat: City = places[0]["city"]
	var town: City = places[1]["city"]
	town.defense.raid_day = town.construction.day
	_check(RealmGuard.get_bar(places[0], places[1]).contains("too late"), "too far to come in time")
	places = make_realm()
	seat = places[0]["city"]
	seat.defense.raid_day = seat.construction.day + 3
	_check(not send(places), "in danger itself")
	places = make_realm()
	seat = places[0]["city"]
	seat.resources["food"] = 0
	_check(not send(places), "without food for the road")
	places = make_realm()
	seat = places[0]["city"]
	var keeper: Household = seat.households[0]
	keeper.value_strengths = {"self_governing": 3}
	TownSteward.appoint(seat, keeper)
	keeper.trust = 0
	_check(not send(places), "kept by one who takes orders from no one")
	keeper.trust = 3
	keeper.value_strengths = {}
	_check(send(places), "but a loyal keeper sends them")
	return true

func test_cards() -> bool:
	var places: Array[Dictionary] = make_realm()
	RealmGuard.advance_day(places)
	var seat_cards: Array[Dictionary] = RealmGuard.get_warnings(places[0]["city"])
	_check(seat_cards.size() == 1 and (seat_cards[0]["buttons"] as Array).size() == 1, "the town that could help says so, with a button")
	print(seat_cards[0]["title"], "\n", "\n".join(seat_cards[0]["lines"]), "\n[", seat_cards[0]["buttons"][0]["text"], "]")
	var lines: Array = []
	var buttons: Array = []
	RealmGuard.add_help(places[1]["city"], lines, buttons)
	_check(lines.size() == 1 and buttons.size() == 1, "and so does the one in danger")
	print("\n".join(lines), "\n[", buttons[0]["text"], "]")
	send(places)
	_check((RealmGuard.get_warnings(places[0]["city"])[0]["buttons"] as Array).is_empty(), "sent, there is nothing more to decide")
	return true

func test_saved() -> bool:
	var places: Array[Dictionary] = make_realm(2)
	send(places)
	pass_day(places)
	var again: Array[Dictionary] = []
	for place: Dictionary in places:
		again.append({"city": GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(place["city"])))), "position": place["position"]})
	for each: Array[Dictionary] in [places, again] as Array[Array]:
		(each[1]["city"] as City).defense.fight_raid()
		for day: int in 3:
			pass_day(each)
	for index: int in 2:
		_check((again[index]["city"] as City).realm == (places[index]["city"] as City).realm and count_adults(again[index]["city"]) == count_adults(places[index]["city"]), "saved on the road, it ends the same")
	return true
