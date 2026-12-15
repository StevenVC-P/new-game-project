extends SceneTree

# FL3 (TownPetitions; owner, 2026-11-28: docs/sprint/briefs/POL1_standing_policies.md): a newcomer is
# noted on arrival and nothing opens; at the next council it is brought first among the kinds the
# council takes in turn, within PETITION_COUNCIL_MAX, its card saying how long it has lived here and
# what work it would leave; one not brought stays, as an unanswered one does; the answers are FL2's;
# the meta fl1_newcomers_on_arrival restores FL2 (and FL1's pacing keeps FL1's newcomers); and the
# newcomers waiting come back with a save.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

const SUMMER_COUNCIL_DAY: int = 3 * 30 + 1

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_newcomers_wait_for_the_council()
	test_the_council_brings_newcomers_first()
	test_the_card_is_honest_about_the_wait()
	test_answers_are_unchanged()
	test_those_not_brought_stay()
	test_a_settler_crowded_out_waits()
	test_fl2_and_fl1_restored()
	test_waiting_survives_a_save()
	if failure_count > 0:
		push_error("FL3 newcomers validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("FL3 newcomers validation passed.")
	quit()

func town(metas: Array = []) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.social.set_enabled(true)
	city.set_meta("economy_no_proficiency_effects", true)
	for meta: String in metas:
		city.set_meta(meta, true)
	city.resources["wood"] = 500
	city.resources["tools"] = 200
	TownCompact.set_preset(city, "shared")
	return city

func day(city: City, today: int) -> void:
	city.construction.day = today
	TownPetitions.advance_day(city)

func kinds(city: City) -> Array:
	return city.petitions.map(func(r: Dictionary) -> String: return str(r["kind"]))

func arrive(city: City, household: Household, today: int) -> void:
	city.construction.day = today
	TownPetitions.on_arrival(city, household)

func test_newcomers_wait_for_the_council() -> void:
	var city: City = town()
	day(city, 5)
	var opened: int = city.decisions_opened
	arrive(city, city.households.back(), 40)
	_check(city.petitions.is_empty(), "on arrival nothing opens: %s" % str(kinds(city)))
	_check(city.decisions_opened == opened, "and the player isn't paused for it")
	_check(city.newcomers_waiting.size() == 1 and int(city.newcomers_waiting[0]["household"]) == city.households.back().id and int(city.newcomers_waiting[0]["day"]) == 40, "the family is noted, with the day it came: %s" % str(city.newcomers_waiting))
	for today in range(41, SUMMER_COUNCIL_DAY):
		day(city, today)
	_check(city.petitions.is_empty() and city.decisions_opened == opened, "and waits, through the season, for the council")

# A town with more waiting than one council brings: no food or wood (work petitions), and three
# newcomers.
func test_the_council_brings_newcomers_first() -> void:
	var city: City = town()
	city.resources["food"] = 0
	city.resources["wood"] = 0
	day(city, 5)
	for index in range(3):
		arrive(city, city.households[3 + index], 20 + index)
	day(city, SUMMER_COUNCIL_DAY)
	_check(TownPetitions.is_council_open(city), "the summer council sits")
	_check(city.petitions.size() == EconomyBalance.PETITION_COUNCIL_MAX, "within the council's %d: %s" % [EconomyBalance.PETITION_COUNCIL_MAX, str(kinds(city))])
	_check(not kinds(city).is_empty() and kinds(city)[0] == TownPetitions.NEWCOMER, "a newcomer is brought first: %s" % str(kinds(city)))
	_check(kinds(city).has(TownPetitions.WORK), "and the kinds are still taken in turn: %s" % str(kinds(city)))
	_check(city.petitions.all(func(r: Dictionary) -> bool: return bool(r.get("council", false))), "as the council's own batch, counting toward neither gap nor cap")
	_check(city.newcomers_waiting.is_empty(), "the waiting list is settled at the council")

func test_the_card_is_honest_about_the_wait() -> void:
	var city: City = town()
	var family: Household = city.households.back()
	var building: Building = Building.new(-1, "farm", Vector2i(14, 3), city.construction.get_size("farm"))
	city.add_building(building, family)
	day(city, 5)
	arrive(city, family, 51)
	day(city, SUMMER_COUNCIL_DAY)
	var cards: Array[Dictionary] = TownPetitions.get_cards(city)
	var card: Dictionary = {}
	for candidate: Dictionary in cards:
		if str(candidate["title"]).ends_with("asks to stay"):
			card = candidate
	_check(not card.is_empty(), "the newcomer's card shows at the council: %s" % str(cards.map(func(c: Dictionary) -> String: return str(c["title"]))))
	if card.is_empty():
		return
	var lines: Array = card["lines"]
	_check(lines.any(func(l: String) -> bool: return l.begins_with("Has lived here %d days and works " % (SUMMER_COUNCIL_DAY - 51))), "it says how long it has lived here and its work: %s" % str(lines))
	_check(lines.any(func(l: String) -> bool: return l.contains("their work goes to whoever takes it up")), "and what turning it away now costs")
	_check(lines.any(func(l: String) -> bool: return l.begins_with("With them, food holds ")), "and the town's reading: %s" % str(lines))
	_check((card["buttons"] as Array).size() == 2, "the answers are the same two")

func test_answers_are_unchanged() -> void:
	var city: City = town()
	var family: Household = city.households.back()
	var families: int = city.households.size()
	day(city, 5)
	arrive(city, family, 30)
	day(city, SUMMER_COUNCIL_DAY)
	var record: Dictionary = city.petitions[0] if not city.petitions.is_empty() else {}
	_check(str(record.get("kind", "")) == TownPetitions.NEWCOMER, "the newcomer is brought: %s" % str(kinds(city)))
	if record.is_empty():
		return
	TownPetitions.answer(city, int(record["id"]), TownPetitions.TURN_AWAY)
	_check(city.households.size() == families - 1 and not city.households.has(family), "turned away at the council, it leaves at once")
	var stays: City = town()
	var guest: Household = stays.households.back()
	day(stays, 5)
	arrive(stays, guest, 30)
	day(stays, SUMMER_COUNCIL_DAY)
	day(stays, SUMMER_COUNCIL_DAY + EconomyBalance.PETITION_EXPIRY_DAYS)
	_check(stays.households.has(guest) and int(stays.petition_counts.get("newcomer:lapsed", 0)) == 1, "unanswered, it lapses and the family stays: %s" % str(stays.petition_counts))

func test_those_not_brought_stay() -> void:
	var city: City = town()
	day(city, 5)
	for index in range(EconomyBalance.PETITION_COUNCIL_MAX + 1):
		arrive(city, city.households[index], 20 + index)
	var gone: Household = city.households[0]
	city.households.erase(gone)
	day(city, SUMMER_COUNCIL_DAY)
	var newcomers: int = kinds(city).count(TownPetitions.NEWCOMER)
	var not_brought: int = int(city.petition_counts.get("newcomer:not_brought", 0))
	_check(newcomers >= 1 and newcomers + not_brought == EconomyBalance.PETITION_COUNCIL_MAX, "four noted, one gone: the other three brought or left to stay: %d brought, %d not, %s" % [newcomers, not_brought, str(kinds(city))])
	_check(not city.petitions.any(func(r: Dictionary) -> bool: return int(r["household"]) == gone.id), "a family that has gone is dropped")
	var crowded: City = town()
	var size: int = crowded.households.size()
	day(crowded, 5)
	for index in range(EconomyBalance.PETITION_COUNCIL_MAX + 1):
		arrive(crowded, crowded.households[index], 20 + index)
	day(crowded, SUMMER_COUNCIL_DAY)
	_check(int(crowded.petition_counts.get("newcomer:not_brought", 0)) >= 1 and crowded.households.size() == size, "one not brought stays, as an unanswered one does: %s" % str(crowded.petition_counts))
	_check(crowded.newcomers_waiting.is_empty(), "and doesn't wait for another council")

func wants_calling(household: Household, calling: String) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	household.set_values(CultureValues.make_random_profile(rng, {CultureValues.CATEGORY_CALLING: [calling], CultureValues.CATEGORY_WORK_ETHIC: ["steady"], CultureValues.CATEGORY_HOME_PLACE: ["open_country"]}))
	household.ambition = FamilyAmbitions.CALLING
	household.ambition_months = TownPetitions.CALLING_PETITION_MONTHS

# A newcomer, a work petition and a calling fill the council's places before the settler's turn: the
# settler turned back waits for the next council, and is brought there.
func test_a_settler_crowded_out_waits() -> void:
	var city: City = town()
	city.resources["food"] = 0
	city.resources["wood"] = 0
	wants_calling(city.households[0], "muse")
	day(city, 5)
	arrive(city, city.households.back(), 20)
	day(city, TownPetitions.MONTH_DAY + 30)
	TownPetitions.on_settler_blocked(city)
	day(city, SUMMER_COUNCIL_DAY)
	_check(city.petitions.size() == EconomyBalance.PETITION_COUNCIL_MAX and not kinds(city).has(TownPetitions.SETTLER), "the places fill before the settler's turn: %s" % str(kinds(city)))
	_check(city.petition_recent.has(TownPetitions.SETTLER_BLOCKED_KEY), "and the settler still waits")
	city.petitions.clear()
	city.resources["food"] = 5000
	city.resources["wood"] = 500
	city.households[0].ambition = ""
	day(city, 2 * SUMMER_COUNCIL_DAY - 1)
	_check(kinds(city).has(TownPetitions.SETTLER), "it is brought to the next council: %s" % str(kinds(city)))
	_check(not city.petition_recent.has(TownPetitions.SETTLER_BLOCKED_KEY), "and its wait ends there")

func test_fl2_and_fl1_restored() -> void:
	for meta: String in ["fl1_newcomers_on_arrival", "fl1_petition_pacing"]:
		var city: City = town([meta])
		day(city, 5)
		var opened: int = city.decisions_opened
		arrive(city, city.households.back(), 40)
		_check(kinds(city) == [TownPetitions.NEWCOMER] and city.decisions_opened == opened + 1, "with %s the newcomer asks on arrival: %s" % [meta, str(kinds(city))])
		_check(city.newcomers_waiting.is_empty() and city.petition_last_day == 40, "and counts toward the pace as before")
		_check(not city.petitions[0].has("arrived") if not city.petitions.is_empty() else false, "its card is FL2's")
		city.petitions.clear()
		arrive(city, city.households[3], 41)
		_check(city.petitions.is_empty(), "the gap still holds the next back")

func test_waiting_survives_a_save() -> void:
	var original: City = town()
	day(original, 5)
	arrive(original, original.households.back(), 40)
	var loaded: City = GameState.restore_city(GameState.capture_city(original))
	loaded.set_meta("economy_no_proficiency_effects", true)
	_check(loaded.newcomers_waiting == original.newcomers_waiting, "the newcomers waiting come back with the save")
	for city: City in [original, loaded]:
		day(city, SUMMER_COUNCIL_DAY)
	_check(loaded.petitions == original.petitions and kinds(loaded).has(TownPetitions.NEWCOMER), "and the loaded town's council brings them: %s" % str(kinds(loaded)))
	# FL3 alone (no policies): saved with a newcomer waiting, loaded and played on.
	var waiting: City = town()
	for today in range(1, 41):
		waiting.tick()
	arrive(waiting, waiting.households.back(), waiting.construction.day)
	var reloaded: City = GameState.restore_city(GameState.capture_city(waiting))
	reloaded.set_meta("economy_no_proficiency_effects", true)
	_check(reloaded.newcomers_waiting == waiting.newcomers_waiting and not waiting.newcomers_waiting.is_empty(), "FL3 alone, the newcomer waiting comes back")
	for city: City in [waiting, reloaded]:
		for today in range(1, 91):
			city.tick()
			if today % Calendar.DAYS_PER_MONTH == 0:
				city.advance_household_lifecycle_month()
	_check(GameState.capture_city(reloaded) == GameState.capture_city(waiting), "and the loaded town plays on through the council exactly as the original")

func _check(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error(message)
