extends SceneTree

# What holds a realm together (RealmTies): it is asked of a great realm and never of a small one; kin, offices and a meeting
# each do what their card says, and nothing is made or lost by them; the meeting asks for what pulls its towns away, and
# each answer does what it says; a keeper's town is never asked; all of it is saved.

const GovernorsTest = preload("res://tests/governors_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_when_asked", "test_kin", "test_offices", "test_voted_dues", "test_what_is_asked", "test_answers", "test_no_answer", "test_a_leaders_choice", "test_saved"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Realm ties validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Realm ties validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

# A seat and three towns, each with a keeper.
func make_realm(way: String = "") -> Array[Dictionary]:
	var places: Array[Dictionary] = GovernorsTest.make_realm()
	var seat: City = places[0]["city"]
	seat.set_meta("realm_ties", true)
	seat.realm = {"towns": 4, "people": EconomyBalance.TIES_ASKED, "news": ""}
	if way != "":
		RealmTies.act(seat, {"do": "ties", "way": way})
	RealmTies.prepare(places)
	return places

func get_town(places: Array[Dictionary], index: int) -> City:
	return places[index]["city"]

func pass_days(places: Array[Dictionary], days: int) -> void:
	for place: Dictionary in places:
		(place["city"] as City).construction.day += days

func test_when_asked() -> bool:
	var places: Array[Dictionary] = make_realm()
	var seat: City = get_town(places, 0)
	_check(RealmTies.is_asked(seat) and RealmTies.get_notices(seat)[0]["buttons"].size() == 4, "a great realm asks, with four answers")
	RealmTies.prepare(places)
	_check(seat.decisions_opened == 1, "and the clock stops for it once")
	seat.realm["people"] = 900
	_check(not RealmTies.is_asked(seat) and RealmTies.is_open(seat) and RealmTies.get_blocks(seat).size() == 2, "a small one may settle it, and isn't asked")
	seat.realm["towns"] = 2
	_check(not RealmTies.is_open(seat) and RealmTies.get_blocks(seat).is_empty(), "two towns need nothing of the kind")
	_check(not RealmTies.is_open(get_town(places, 1)), "a town that belongs to the realm never settles it")
	seat.realm["towns"] = 4
	RealmTies.act(seat, {"do": "ties", "way": "kin"})
	_check(RealmTies.get_way(seat) == RealmTies.KIN and not RealmTies.may_change(seat), "settled, it holds")
	RealmTies.act(seat, {"do": "ties", "way": "meeting"})
	_check(RealmTies.get_way(seat) == RealmTies.KIN, "for some years")
	return true

func test_kin() -> bool:
	var places: Array[Dictionary] = make_realm(RealmTies.KIN)
	var town: City = get_town(places, 2)
	var plain: Array = []
	RealmTies.add_bond(town, plain)
	for household: Household in town.households:
		GovernorsTest.hold(household, ["ancestral"])
	var glad: Array = []
	RealmTies.add_bond(town, glad)
	_check(not plain.is_empty() and FamilyInitiative.sum(glad) > FamilyInitiative.sum(plain), "towns that look to their forebears hold closer: %.2f, %.2f" % [FamilyInitiative.sum(plain), FamilyInitiative.sum(glad)])
	Governors.prepare(places)
	Realm.act(get_town(places, 1), {"do": "govern"})
	Governors.prepare(places)
	var followed: float = Governors.get_following(get_town(places, 1))
	get_town(places, 1).realm.erase("tied")
	Governors.prepare(places)
	_check(followed > Governors.get_following(get_town(places, 1)), "and a governor who is kin is followed more")
	var bond: float = Realm.get_bond(town)
	get_town(places, 3).realm["refusing"] = 1
	RealmTies.judge(places)
	_check(is_equal_approx(Realm.get_bond(town), bond - EconomyBalance.TIES_KIN_HEAR), "when one turns, its cousins hear of it")
	return true

func test_offices() -> bool:
	var asked: Array[float] = []
	for way: String in ["", RealmTies.OFFICES]:
		var places: Array[Dictionary] = make_realm(way)
		var town: City = get_town(places, 2)
		var seat: City = get_town(places, 0)
		seat.resources["food"] = 0
		town.realm["dues"] = Realm.HEAVY
		var had: int = int(town.resources["food"])
		var paid: float = Realm.pay(town, seat, 3)
		var sent: int = (seat.trade.sisters.get("carts", []) as Array).reduce(func(sum: int, cart: Dictionary) -> int: return sum + int((cart["goods"] as Dictionary).get("food", 0)), 0)
		_check(sent > 0 and had - int(town.resources["food"]) == sent, "what leaves the town is on the road, and no more")
		_check(absf(paid - Realm.get_due(town)) < 6.0, "it feels the whole of what it was asked for: %.1f of %.1f" % [paid, Realm.get_due(town)])
		asked.append(float(sent))
	_check(asked[1] < asked[0] * 0.8, "the clerks' part never reaches the seat: %.0f, %.0f" % [asked[0], asked[1]])
	var short: Array[Dictionary] = make_realm(RealmTies.OFFICES)
	var town: City = get_town(short, 2)
	town.realm["dues"] = Realm.HEAVY
	town.resources["food"] = 60
	TownSteward.get_keeper(town).trust = -3
	GovernorsTest.hold(TownSteward.get_keeper(town), ["self_governing", "free_spirited"])
	_check(Realm.pay(town, get_town(short, 0), 3) > 0.0, "a keeper who would pay nothing pays, with officers beside it")
	return true

func test_voted_dues() -> bool:
	var places: Array[Dictionary] = make_realm()
	var town: City = get_town(places, 2)
	town.realm["dues"] = Realm.HEAVY
	var before: float = Realm.get_due(town)
	RealmTies.act(get_town(places, 0), {"do": "ties", "way": "meeting"})
	RealmTies.prepare(places)
	_check(is_equal_approx(Realm.get_due(town), before * EconomyBalance.TIES_VOTED_DUES), "a meeting votes itself lighter dues")
	return true

# A realm whose meeting is due, its towns pulled away by `why`.
func make_meeting(why: String) -> Array[Dictionary]:
	var places: Array[Dictionary] = make_realm(RealmTies.MEETING)
	for index: int in [1, 2, 3]:
		get_town(places, index).realm["terms"] = [{"weight": -0.4 * index, "reason": why}]
		get_town(places, index).realm["dues"] = Realm.LIGHT
	pass_days(places, EconomyBalance.TIES_MEET_DAYS)
	RealmTies.prepare(places)
	return places

func test_what_is_asked() -> bool:
	for case: Array in [[Realm.WHY_DUES, RealmTies.DUES], [Realm.WHY_HUNGER, RealmTies.BREAD], [Realm.WHY_KEEPER, RealmTies.KEEPER]]:
		var seat: City = get_town(make_meeting(case[0]), 0)
		var ask: Dictionary = RealmTies.get_state(seat).get("ask", {})
		_check(ask.get("what", "") == case[1] and ask["town"] == "Holm", "it asks for what pulls most, for the town it pulls hardest: %s" % ask)
		_check(RealmTies.has_unanswered(seat) and RealmTies.get_notices(seat).size() == 1 and seat.decisions_opened == 1, "and the player is told")
	var content: Array[Dictionary] = make_meeting("old grudges fade")
	_check(not RealmTies.get_state(get_town(content, 0)).has("ask") and Realm.get_bond(get_town(content, 1)) > EconomyBalance.REALM_BOND_START, "with nothing to ask, they go home closer")
	return true

func test_answers() -> bool:
	var places: Array[Dictionary] = make_meeting(Realm.WHY_DUES)
	var town: City = get_town(places, 1)
	_check(Realm.get_due(town) > 0.0, "dues are due")
	Realm.act(get_town(places, 0), {"do": "ties_answer", "answer": "grant"})
	RealmTies.prepare(places)
	_check(Realm.get_due(town) == 0.0 and Realm.get_bond(town) == EconomyBalance.REALM_BOND_START + EconomyBalance.TIES_GRANTED, "granted, none are, and all are closer")
	pass_days(places, EconomyBalance.TIES_FREE_DAYS)
	RealmTies.prepare(places)
	_check(Realm.get_due(town) > 0.0, "for two years")

	places = make_meeting(Realm.WHY_HUNGER)
	var seat: City = get_town(places, 0)
	seat.resources["food"] = 60000
	Realm.act(seat, {"do": "ties_answer", "answer": "grant"})
	RealmTies.prepare(places)
	var carts: Array = get_town(places, 3).trade.sisters.get("carts", [])
	_check(carts.size() == 1 and int(carts[0]["goods"]["food"]) == 60000 - int(seat.resources["food"]), "bread goes by cart, out of the seat's store")

	places = make_meeting(Realm.WHY_HUNGER)
	get_town(places, 0).resources["food"] = 0
	Realm.act(get_town(places, 0), {"do": "ties_answer", "answer": "grant"})
	RealmTies.prepare(places)
	_check(Realm.get_bond(get_town(places, 1)) < EconomyBalance.REALM_BOND_START, "bread promised and not sent is a refusal")

	places = make_meeting(Realm.WHY_KEEPER)
	Realm.act(get_town(places, 0), {"do": "ties_answer", "answer": "grant"})
	RealmTies.prepare(places)
	_check(not TownSteward.is_kept(get_town(places, 3)) and TownSteward.is_kept(get_town(places, 1)), "the keeper they dislike is gone, and no other")
	return true

func test_no_answer() -> bool:
	var places: Array[Dictionary] = make_meeting(Realm.WHY_DUES)
	var seat: City = get_town(places, 0)
	pass_days(places, Calendar.DAYS_PER_MONTH)
	RealmTies.prepare(places)
	_check(RealmTies.has_unanswered(seat), "they wait a while")
	pass_days(places, EconomyBalance.TIES_WAIT_DAYS)
	RealmTies.prepare(places)
	_check(not RealmTies.get_state(seat).has("ask") and Realm.get_bond(get_town(places, 1)) == EconomyBalance.REALM_BOND_START - EconomyBalance.TIES_REFUSED, "and take silence for an answer")
	return true

func test_a_leaders_choice() -> bool:
	for case: Array in [[{"self_governing": 2, "egalitarian": 2}, "ties_meeting"], [{"hierarchical": 2, "cosmopolitan": 2, "reformist": 2}, "ties_offices"], [{"ancestral": 2, "elder_reverence": 2}, "ties_kin"]]:
		var places: Array[Dictionary] = make_realm()
		for household: Household in get_town(places, 0).households:
			household.values = {}
		var done: String = RealmTies.rule(get_town(places, 0), case[0])
		_check(done == case[1], "a leader settles it as it believes: %s" % done)
	var meeting: Array[Dictionary] = make_meeting(Realm.WHY_DUES)
	_check(RealmTies.rule(get_town(meeting, 0), {"hierarchical": 2, "martial": 1}) == "ties_refuse", "and answers a meeting so too")
	return true

func test_saved() -> bool:
	var seat: City = get_town(make_meeting(Realm.WHY_KEEPER), 0)
	var again: Dictionary = str_to_var(var_to_str(seat.realm))
	_check(again == seat.realm and (again["ties"] as Dictionary).has("ask"), "the way, the meeting and what it asked are in what is saved")
	return true
