extends SceneTree

# LEAD5 (meta neglect_lapses, docs/sprint/results/LEAD1_trace.md): a petition no one answers used to
# lapse to the good answer, so a town left alone was played well. With the meta, an unanswered
# newcomer moves on (the leaving path of a family that goes) and an unanswered relief petition costs
# the family some regard and some endurance; work, land, calling and settler petitions lapse as
# before; a by-law's answer is an answer; and with the meta off nothing changes.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_an_unanswered_newcomer_moves_on()
	test_an_unanswered_relief_petition_costs_regard()
	test_other_kinds_lapse_as_before()
	test_meta_off_is_unchanged()
	test_a_by_law_answer_prevents_the_lapse()
	test_an_answered_petition_is_not_neglected()
	test_the_cards_say_what_neglect_costs()
	if failure_count > 0:
		push_error("Neglect lapses validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Neglect lapses validation passed.")
	quit()

func town(on: bool) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.social.set_enabled(true)
	city.resources["wood"] = 500
	TownCompact.set_preset(city, "shared")
	if on:
		city.set_meta(TownPetitions.NEGLECT_LAPSES, true)
	return city

func lapse(city: City, record: Dictionary) -> void:
	city.petition_last_day = -1
	TownPetitions.open(city, record, 10)
	city.construction.day = 10 + EconomyBalance.PETITION_EXPIRY_DAYS
	TownPetitions.expire(city, city.construction.day)

func test_an_unanswered_newcomer_moves_on() -> void:
	var city: City = town(true)
	var newcomer: Household = city.households.back()
	var pool: int = int(city.resources["regional_migrant_families"])
	var families: int = city.households.size()
	var departed: int = int(city.resources["departed_households"])
	lapse(city, {"kind": TownPetitions.NEWCOMER, "household": newcomer.id})
	_check(city.petitions.is_empty() and int(city.petition_counts.get("newcomer:lapsed", 0)) == 1, "the petition lapses")
	_check(int(city.petition_counts.get("newcomer:neglected", 0)) == 1, "and is counted as neglect")
	_check(city.households.size() == families - 1 and not city.households.has(newcomer), "no one welcomed the family and it moves on")
	_check(int(city.resources["departed_households"]) == departed + 1 and int(city.resources.get("turned_away_households", 0)) == 0, "as a family that leaves, not one turned away")
	_check(int(city.resources["regional_migrant_families"]) == mini(HouseholdMigration.POOL_MAX_FAMILIES, pool + 1), "back to the region's families")

func test_an_unanswered_relief_petition_costs_regard() -> void:
	var city: City = town(true)
	var asker: Household = city.households[0]
	asker.contentment = 3
	var trust: float = asker.trust + asker.trust_progress
	lapse(city, {"kind": TownPetitions.RELIEF, "household": asker.id, "amount": 10})
	_check(int(city.petition_counts.get("relief:neglected", 0)) == 1, "counted as neglect")
	_check(asker.trust + asker.trust_progress < trust, "the family trusts the town's leadership less")
	_check(absf((trust - (asker.trust + asker.trust_progress)) - EconomyBalance.NEGLECT_REGARD_STEP) < 0.001, "by one regard step")
	_check(asker.contentment == 2, "and endures a little less before it leaves")
	_check(city.households.has(asker) and TownLedger.get_share(asker, "food") == 0, "it stays, with no food given")

func test_other_kinds_lapse_as_before() -> void:
	var city: City = town(true)
	var family: Household = city.households[0]
	var families: int = city.households.size()
	var trust: float = family.trust + family.trust_progress
	var content: int = family.contentment
	for record: Dictionary in [
		{"kind": TownPetitions.LAND, "household": family.id},
		{"kind": TownPetitions.WORK, "household": family.id, "activity": TownInfluence.ACTIVITY_TOOLS},
		{"kind": TownPetitions.CALLING, "household": family.id, "building": "carver"},
		{"kind": TownPetitions.SETTLER, "household": TownPetitions.NO_HOUSEHOLD},
	]:
		lapse(city, record)
		city.petition_recent.clear()
	_check(int(city.petition_counts.get("land:lapsed", 0)) == 1 and int(city.petition_counts.get("work:lapsed", 0)) == 1 and int(city.petition_counts.get("calling:lapsed", 0)) == 1 and int(city.petition_counts.get("settler:lapsed", 0)) == 1, "each lapses: %s" % str(city.petition_counts))
	_check(city.households.size() == families and family.trust + family.trust_progress == trust and family.contentment == content, "and costs nothing")
	_check(not city.petition_counts.has("land:neglected") and not city.petition_counts.has("work:neglected"), "no neglect is counted")

func test_meta_off_is_unchanged() -> void:
	var city: City = town(false)
	var newcomer: Household = city.households.back()
	var asker: Household = city.households[0]
	var families: int = city.households.size()
	var trust: float = asker.trust + asker.trust_progress
	var content: int = asker.contentment
	lapse(city, {"kind": TownPetitions.NEWCOMER, "household": newcomer.id})
	lapse(city, {"kind": TownPetitions.RELIEF, "household": asker.id, "amount": 10})
	_check(city.households.size() == families and city.households.has(newcomer), "an unanswered newcomer stays")
	_check(asker.trust + asker.trust_progress == trust and asker.contentment == content, "an unanswered relief petition leaves no mark")
	_check(not city.petition_counts.has("newcomer:neglected") and not city.petition_counts.has("relief:neglected"), "nothing counted as neglect")

func test_a_by_law_answer_prevents_the_lapse() -> void:
	var city: City = town(true)
	city.set_meta("pol1a_policies", true)
	city.settlement.stage = SettlementStage.HAMLET
	city.resources["food"] = 5000
	city.construction.day = 2
	TownPetitions.advance_day(city)
	for kind: String in [TownPetitions.NEWCOMER, TownPetitions.RELIEF]:
		_check(TownPolicies.change(city, {"kind": kind, "change": "set"}), "a %s rule is set" % kind)
	var newcomer: Household = city.households.back()
	var asker: Household = city.households[0]
	var families: int = city.households.size()
	var opened_new: bool = TownPetitions.bring(city, {"kind": TownPetitions.NEWCOMER, "household": newcomer.id}, 10)
	var opened_relief: bool = TownPetitions.bring(city, {"kind": TownPetitions.RELIEF, "household": asker.id, "amount": 10}, 10)
	_check(not opened_new and not opened_relief and city.petitions.is_empty(), "the rules answered both before they could open")
	city.construction.day = 10 + EconomyBalance.PETITION_EXPIRY_DAYS * 2
	TownPetitions.expire(city, city.construction.day)
	_check(city.households.size() == families and city.households.has(newcomer), "the welcomed newcomer stays")
	_check(not city.petition_counts.has("newcomer:neglected") and not city.petition_counts.has("relief:neglected") and not city.petition_counts.has("newcomer:lapsed"), "nothing lapsed or was neglected: %s" % str(city.petition_counts))
	_check(int(city.petition_counts.get("newcomer:welcome:policy", 0)) == 1, "the rule's answer is counted: %s" % str(city.petition_counts))

func test_an_answered_petition_is_not_neglected() -> void:
	var city: City = town(true)
	var newcomer: Household = city.households.back()
	city.petition_last_day = -1
	TownPetitions.open(city, {"kind": TownPetitions.NEWCOMER, "household": newcomer.id}, 10)
	TownPetitions.answer(city, int(city.petitions[0]["id"]), TownPetitions.WELCOME)
	city.construction.day = 100
	TownPetitions.expire(city, 100)
	_check(city.households.has(newcomer) and not city.petition_counts.has("newcomer:neglected"), "a welcomed family is not sent on later")

func test_the_cards_say_what_neglect_costs() -> void:
	var on: City = town(true)
	var off: City = town(false)
	_check(TownPetitions.get_lapse_line(on, TownPetitions.NEWCOMER, 5).contains("If no one welcomes them, they will move on."), "the newcomer card says they move on")
	_check(TownPetitions.get_lapse_line(on, TownPetitions.RELIEF, 5).contains("If no one answers, the family will think less of the town's leaders."), "the relief card says the family thinks less of the leaders")
	_check(TownPetitions.get_lapse_line(on, TownPetitions.WORK, 5).contains("goes on as it would have"), "other kinds still say the family goes on")
	_check(not TownPetitions.get_lapse_line(off, TownPetitions.NEWCOMER, 1).contains("move on") and TownPetitions.get_lapse_line(off, TownPetitions.NEWCOMER, 1).contains("1 day and"), "meta off: the old line, unchanged")
	var newcomer: Household = on.households.back()
	on.petition_last_day = -1
	TownPetitions.open(on, {"kind": TownPetitions.NEWCOMER, "household": newcomer.id}, 10)
	on.construction.day = 12
	var lines: Array = TownPetitions.get_cards(on)[0]["lines"]
	_check(str(lines.back()).contains("they will move on"), "the sidebar card carries the line")

func _check(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error(message)
