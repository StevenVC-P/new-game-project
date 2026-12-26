extends SceneTree

# Who names a town's keeper (KeeperClaims): families who would sooner have another ask for it, after the keeper's first
# year and not before; yes gives it the town, no and silence are remembered, and the asking isn't repeated at once; a
# founded town can be granted the choice, or a house the town, each with its price; taking it back breaks a word; saved.

const RealmTest = preload("res://tests/realm_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_asking", "test_yes", "test_no", "test_silence", "test_content", "test_town_chooses", "test_house", "test_taking_back", "test_seat_hears", "test_saved"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Keeper claims validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Keeper claims validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

# A founded town whose keeper holds the opposite of what everyone else does, and has held the post for a year.
func make_town(founded: bool = true, days: int = Calendar.DAYS_PER_YEAR) -> City:
	var maker: RealmTest = RealmTest.new()
	var city: City = maker.make_town(9, Vector2i(30, 0))
	maker.free()
	city.name = "Newstead"
	if founded:
		var seat: City = City.new()
		seat.name = "Oldham"
		Realm.join(city, seat)
	for household: Household in city.households:
		household.value_strengths = {"sharing": 2, "welcoming": 2, "common_stores": 2, "charitable": 2}
		household.working_adults = maxi(1, household.working_adults)
	var keeper: Household = city.households[0]
	keeper.value_strengths = {"private_holdings": 2, "clannish": 2, "insular": 2, "acquisitive": 2}
	_check(TownSteward.appoint(city, keeper), "a keeper is sent")
	city.steward["since"] = city.construction.day - days
	for household: Household in city.households:
		household.trust = 0
		household.trust_progress = 0.0
		HouseholdMemory.get_disposition(household, keeper.id)
	return city

func council(city: City) -> void:
	KeeperClaims.advance_day(city, true)

func count_trust(city: City) -> float:
	return city.households.reduce(func(sum: float, h: Household) -> float: return sum + h.trust + h.trust_progress, 0.0)

func test_asking() -> bool:
	var early: City = make_town(true, 30)
	council(early)
	_check(KeeperClaims.get_claim(early).is_empty(), "a new keeper is given a year")
	var city: City = make_town()
	KeeperClaims.advance_day(city, false)
	_check(KeeperClaims.get_claim(city).is_empty(), "they ask at a council")
	council(city)
	var rival: Household = KeeperClaims.get_claimant(city)
	_check(rival != null and rival != TownSteward.get_keeper(city), "ruled by one who holds the opposite, they ask for another")
	_check(KeeperClaims.get_claims_made(city) == 1, "and the player hears of it")
	var cards: Array[Dictionary] = TownSteward.get_warnings(city)
	_check(cards.size() == 1 and (cards[0]["buttons"] as Array).size() == 3, "with three answers in a founded town")
	print("\n".join(cards[0]["lines"]))
	var alone: City = make_town(false)
	council(alone)
	_check((TownSteward.get_warnings(alone)[0]["buttons"] as Array).size() == 2, "and two in the first town, which has no realm to be granted anything by")
	return true

func test_yes() -> bool:
	var city: City = make_town()
	council(city)
	var rival: Household = KeeperClaims.get_claimant(city)
	var bond: float = Realm.get_bond(city)
	var trust: float = count_trust(city)
	TownSteward.act(city, {"do": "claim_yes"})
	_check(TownSteward.get_keeper(city) == rival and KeeperClaims.get_claim(city).is_empty(), "yes gives it the town")
	_check(Realm.get_bond(city) > bond and count_trust(city) > trust, "and the town likes the player better")
	_check(KeeperClaims.find_rival(city, rival) == null, "no one asks for another after that")
	return true

func test_no() -> bool:
	var city: City = make_town()
	council(city)
	var keeper: Household = TownSteward.get_keeper(city)
	var bond: float = Realm.get_bond(city)
	var trust: float = count_trust(city)
	TownSteward.act(city, {"do": "claim_no"})
	_check(TownSteward.get_keeper(city) == keeper and Realm.get_bond(city) < bond and count_trust(city) < trust, "no keeps the one sent, and is remembered")
	council(city)
	_check(KeeperClaims.get_claim(city).is_empty(), "they don't ask again at the next council")
	city.construction.day += Calendar.DAYS_PER_YEAR
	council(city)
	_check(not KeeperClaims.get_claim(city).is_empty(), "but they do a year on")
	return true

func test_silence() -> bool:
	var city: City = make_town()
	council(city)
	var bond: float = Realm.get_bond(city)
	city.construction.day += EconomyBalance.CLAIM_WAITS - 1
	KeeperClaims.advance_day(city, false)
	_check(not KeeperClaims.get_claim(city).is_empty() and Realm.get_bond(city) == bond, "they wait")
	city.construction.day += 1
	KeeperClaims.advance_day(city, false)
	_check(KeeperClaims.get_claim(city).is_empty() and Realm.get_bond(city) < bond, "and take silence for a refusal")
	return true

func test_content() -> bool:
	var city: City = make_town()
	TownSteward.get_keeper(city).value_strengths = city.households[1].value_strengths.duplicate()
	council(city)
	_check(KeeperClaims.get_claim(city).is_empty(), "a town ruled by one of its own mind asks for no one")
	return true

func test_town_chooses() -> bool:
	var city: City = make_town()
	var first: Household = TownSteward.get_keeper(city)
	var bond: float = Realm.get_bond(city)
	TownSteward.act(city, {"do": "grant_town"})
	var chosen: Household = TownSteward.get_keeper(city)
	_check(KeeperClaims.get_grant(city) == KeeperClaims.TOWN and chosen != first, "granted the choice, the town names someone it likes better at once")
	_check(Realm.get_bond(city) > bond, "and draws closer")
	_check(KeeperClaims.get_liking(city, chosen) > KeeperClaims.get_liking(city, first), "the one it chose is the better liked")
	var reasons: Array = (TownSteward.get_loyalty(city, chosen)["terms"] as Array).map(func(term: Dictionary) -> String: return term["reason"])
	_check(reasons.has("its town named it, not you"), "who owes the player less")
	chosen.value_strengths = {"private_holdings": 2, "clannish": 2, "insular": 2, "acquisitive": 2}
	council(city)
	_check(TownSteward.get_keeper(city) == chosen, "it has a year")
	city.construction.day += Calendar.DAYS_PER_YEAR
	council(city)
	_check(TownSteward.get_keeper(city) != chosen, "and is replaced when its people have turned from it")
	var last: Household = TownSteward.get_keeper(city)
	city.households.erase(last)
	TownSteward.advance_day(city)
	_check(TownSteward.is_kept(city) and TownSteward.get_keeper(city) != null, "when it is gone the town names another")
	return true

func test_house() -> bool:
	var city: City = make_town()
	var keeper: Household = TownSteward.get_keeper(city)
	var before: float = float(TownSteward.get_loyalty(city, keeper)["score"])
	TownSteward.act(city, {"do": "grant_house"})
	_check(float(TownSteward.get_loyalty(city, keeper)["score"]) > before, "a house given the town is more loyal")
	council(city)
	_check(KeeperClaims.get_claim(city).is_empty(), "and no one can ask for another")
	var pull: Callable = func() -> float:
		var terms: Array = []
		KeeperClaims.add_bond(city, terms)
		return FamilyInitiative.sum(terms)
	_check(pull.call() == 0.0, "at first it costs nothing")
	city.construction.day += 5 * Calendar.DAYS_PER_YEAR
	var after: float = pull.call()
	city.construction.day += 50 * Calendar.DAYS_PER_YEAR
	_check(after < 0.0 and pull.call() < after and is_equal_approx(pull.call(), -EconomyBalance.GRANT_HOUSE_MOST), "each year the town is more its own, up to a point")
	city.households.erase(keeper)
	TownSteward.advance_day(city)
	_check(not TownSteward.is_kept(city) and KeeperClaims.get_grant(city) == "", "with no one left of the house the town comes back, and nothing was broken")
	return true

func test_taking_back() -> bool:
	for to: String in KeeperClaims.GRANTS:
		var city: City = make_town()
		KeeperClaims.grant(city, to)
		_check(not KeeperClaims.grant(city, to), "it is granted once")
		var bond: float = Realm.get_bond(city)
		var trust: float = count_trust(city)
		TownSteward.act(city, {"do": "dismiss"})
		_check(not TownSteward.is_kept(city) and KeeperClaims.get_grant(city) == "" and Realm.get_bond(city) <= bond - EconomyBalance.GRANT_BROKEN_BOND + 0.01 and count_trust(city) < trust, "taking the town back from a %s breaks a word" % to)
	var plain: City = make_town(false)
	_check(not KeeperClaims.grant(plain, KeeperClaims.TOWN), "only a founded town can be granted it")
	return true

func test_seat_hears() -> bool:
	var maker: RealmTest = RealmTest.new()
	var places: Array[Dictionary] = maker.make_realm()
	maker.free()
	places[1]["city"] = make_town()
	council(places[1]["city"])
	Realm.advance_month(places)
	var news: String = str((places[0]["city"] as City).realm["news"])
	_check(news.contains("Newstead"), "the player's first town is told: " + news)
	return true

func test_saved() -> bool:
	var city: City = make_town()
	council(city)
	var again: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	_check(KeeperClaims.get_claim(again) == KeeperClaims.get_claim(city) and KeeperClaims.get_claims_made(again) == 1, "what is asked is saved")
	for each: City in [city, again]:
		each.construction.day += EconomyBalance.CLAIM_WAITS
		KeeperClaims.advance_day(each, false)
	_check(again.steward == city.steward and again.realm == city.realm and count_trust(again) == count_trust(city), "and plays on the same")
	KeeperClaims.grant(city, KeeperClaims.HOUSE)
	again = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	_check(KeeperClaims.get_grant(again) == KeeperClaims.HOUSE and KeeperClaims.get_years(again) == KeeperClaims.get_years(city), "so is what was granted")
	return true
