extends SceneTree

# Village by-laws, POL1b (TownPolicies; owner, 2026-11-28: docs/sprint/briefs/POL1_standing_policies.md):
# the Village tier unlocks only with the title and a new-problem signal (never before Village, never
# with policies off); a by-law needs a meeting hall and pauses without one; rules test up to three
# readings and say why the first that fails didn't hold; the "no" fallback answers instead of asking;
# the newcomer quota, the relief budget (drawing down, refusing once spent, new each season, needing a
# storehouse), backing work and callings by the cost card each answer through the player's own
# answers; misfires and reviews are tallied; a save made mid-season with a budget part spent plays on
# as the original; the Policies section shows the by-laws under their tier; and the meeting hall is
# offered on the Planning page only with policies on.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const SUMMER_COUNCIL_DAY: int = 3 * 30 + 1

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_village_unlocks_with_title_and_signal()
	test_the_signals()
	test_bylaws_need_the_meeting_hall()
	test_conditions_on_up_to_three_readings()
	test_the_no_fallback()
	test_the_newcomer_quota()
	test_the_relief_budget()
	test_backing_work()
	test_hall_less_bylaws_at_a_council()
	test_callings_by_the_cost_card()
	test_misfires_and_reviews_are_tallied()
	test_a_save_with_a_budget_part_spent()
	test_the_policies_section_shows_the_bylaws()
	test_the_meeting_hall_in_the_build_menu()
	test_the_meeting_hall_is_commissioned()
	if failure_count > 0:
		push_error("Village policies validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Village policies validation passed.")
	quit()

func town(policies: bool = true, metas: Array = []) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.social.set_enabled(true)
	city.set_meta("economy_no_proficiency_effects", true)
	if policies:
		city.set_meta("pol1a_policies", true)
	for meta: String in metas:
		city.set_meta(meta, true)
	city.resources["wood"] = 500
	city.resources["tools"] = 200
	TownCompact.set_preset(city, "shared")
	return city

# A Village with its by-laws unlocked (as the unlock would note them), a meeting hall standing if
# asked, and the given rules set at their starting values.
func village(kinds: Array = [], hall: bool = true) -> City:
	var city: City = town()
	city.settlement.stage = SettlementStage.VILLAGE
	day(city, 2)
	city.policy_unlocked[TownPolicies.VILLAGE] = 2
	if hall:
		raise(city, Building.BUILDING_MEETING_HALL)
	for kind: String in kinds:
		TownPolicies.change(city, {"kind": kind, "change": "set"})
	return city

# Stands a common work finished on its nearest site (a test's shortcut; in play a project finishes).
func raise(city: City, building_type: String) -> Building:
	var tile: Vector2i = TownPetitions.find_site(city, building_type)
	var building: Building = Building.new(-1, building_type, tile, city.construction.get_size(building_type))
	city.add_building(building)
	return building

func day(city: City, today: int) -> void:
	city.construction.day = today
	TownPetitions.advance_day(city)

func arrive(city: City, household: Household, today: int) -> void:
	city.construction.day = today
	TownPetitions.on_arrival(city, household)

func in_danger(household: Household) -> void:
	household.short_days_this_month = EconomyBalance.DANGER_SHORT_DAYS
	TownLedger.set_share(household, "food", 0)

func eating(city: City) -> float:
	return maxf(1.0, float(city.get_food_consumption_for_population(city.get_total_population())))

func change(city: City, kind: String, what: String, extra: Dictionary = {}) -> bool:
	var data: Dictionary = {"kind": kind, "change": what}
	data.merge(extra)
	return TownPolicies.change(city, data)

func test_village_unlocks_with_title_and_signal() -> void:
	var city: City = town()
	city.settlement.stage = SettlementStage.HAMLET
	day(city, 2)
	_check(TownPolicies.get_signal(city) == "", "the test town reads no signal of its own")
	var waiting: Building = raise(city, "farm")
	waiting.succession_vacancy_months = 0
	_check(TownPolicies.get_signal(city) == "succession", "a workplace waiting for its successor is a signal: %s" % TownPolicies.get_signal(city))
	day(city, 12)
	_check(not TownPolicies.is_unlocked(city, TownPolicies.VILLAGE), "a hamlet with the signal has no by-laws: never before Village")
	_check(not change(city, TownPetitions.WORK, "set") and TownPolicies.get_state(city, TownPetitions.WORK) == TownPolicies.LOCKED, "and none can be set")
	city.settlement.stage = SettlementStage.VILLAGE
	waiting.succession_vacancy_months = -1
	day(city, 42)
	_check(not TownPolicies.is_unlocked(city, TownPolicies.VILLAGE), "a village with no new trouble has none either")
	waiting.succession_vacancy_months = 0
	day(city, 50)
	_check(not TownPolicies.is_unlocked(city, TownPolicies.VILLAGE), "the signals are read at the month's check, not every day")
	day(city, 72)
	_check(int(city.policy_unlocked.get(TownPolicies.VILLAGE, -1)) == 72 and str(city.policy_unlocked.get("village_signal", "")) == "succession", "title and signal: the by-laws unlock that day, noting why: %s" % str(city.policy_unlocked))
	waiting.succession_vacancy_months = -1
	city.settlement.stage = SettlementStage.HAMLET
	day(city, 102)
	_check(TownPolicies.is_unlocked(city, TownPolicies.VILLAGE), "once earned they stay unlocked")
	city.council_day = 91
	_check(TownPolicies.get_council_lines(city).any(func(l: String) -> bool: return l.begins_with("The village faces new troubles (a workplace waits for its successor)")), "the council announces it: %s" % str(TownPolicies.get_council_lines(city)))
	var off: City = town(false)
	off.settlement.stage = SettlementStage.VILLAGE
	raise(off, "farm").succession_vacancy_months = 0
	for today: int in [2, 12, 42]:
		day(off, today)
	_check(not off.policy_unlocked.has(TownPolicies.VILLAGE) and not off.policy_unlocked.has("village_signal"), "with policies off nothing is read or noted: %s" % str(off.policy_unlocked))

func test_the_signals() -> void:
	var dry: City = town(true, [TownWater.META])
	dry.households[0].water_share = EconomyBalance.POLICY_SIGNAL_WATER_SHARE
	_check(TownPolicies.get_signal(dry) == "water", "a family whose water takes half the cap's time (URB1a): %s" % TownPolicies.get_signal(dry))
	var wet: City = town()
	wet.households[0].water_share = 0.2
	_check(TownPolicies.get_signal(wet) == "", "the water signal only where water costs time")
	var cloth: City = town(true, [Industries.META_CLOTH])
	raise(cloth, "weaver")
	cloth.buildings.back().assign_household(cloth.households[0], Building.ASSIGNMENT_AUTO)
	cloth.resources["wool"] = 0
	_check(TownPolicies.get_signal(cloth) == "input", "a weaver with no wool (IND1a): %s" % TownPolicies.get_signal(cloth))
	cloth.resources["wool"] = 5
	_check(TownPolicies.get_signal(cloth) == "", "not while there is wool")

func test_bylaws_need_the_meeting_hall() -> void:
	var city: City = village([TownPetitions.NEWCOMER, TownPetitions.RELIEF], false)
	_check(change(city, TownPetitions.WORK, "set"), "a by-law can be set before the hall stands")
	_check(TownPolicies.get_state(city, TownPetitions.WORK) == TownPolicies.PAUSED and TownPolicies.get_missing_institution(city, TownPetitions.WORK) == "a meeting hall", "but waits for one")
	_check(TownPolicies.get_state(city, TownPetitions.NEWCOMER) == TownPolicies.ACTIVE, "a Hamlet rule needs no hall")
	_check(change(city, TownPetitions.NEWCOMER, "add", {"reading": "leaving"}) and TownPolicies.get_state(city, TownPetitions.NEWCOMER) == TownPolicies.PAUSED, "with a second condition it is a by-law, and pauses")
	var hall: Building = raise(city, Building.BUILDING_MEETING_HALL)
	_check(hall.required_workers == 0 and not hall.is_production_building() and hall.assigned_household_id < 0, "the hall is nobody's work")
	_check(TownPolicies.get_state(city, TownPetitions.NEWCOMER) == TownPolicies.ACTIVE and TownPolicies.get_state(city, TownPetitions.WORK) == TownPolicies.ACTIVE, "with the hall standing the by-laws are active")
	# Lost (URB1c's fire will be the first way): the by-laws pause and their petitions come to the player.
	city.buildings.erase(hall)
	_check(TownPolicies.get_state(city, TownPetitions.NEWCOMER) == TownPolicies.PAUSED and TownPolicies.get_state(city, TownPetitions.RELIEF) == TownPolicies.ACTIVE, "the hall lost, the by-laws pause and the Hamlet rule goes on")
	arrive(city, city.households.back(), 40)
	_check(city.newcomers_waiting.size() == 1 and not city.newcomers_waiting[0].has("policy_note"), "and a newcomer waits for the player, as without a rule")
	city.council_day = 91
	var lines: Array = TownPolicies.get_council_lines(city)
	_check(lines.has("The welcome rule is paused: it needs a meeting hall, so its petitions come to you."), "the council says why: %s" % str(lines))
	var project: ConstructionProject = city.construction.request_building(Building.BUILDING_MEETING_HALL, TownPetitions.find_site(city, Building.BUILDING_MEETING_HALL), ConstructionProject.REQUESTED_BY_PLAYER)
	_check(project != null and project.claimant_household_id < 0 and TownSocial.is_communal(project), "rebuilding it is a common work no family claims")

func test_conditions_on_up_to_three_readings() -> void:
	var city: City = village([TownPetitions.NEWCOMER])
	_check(change(city, TownPetitions.NEWCOMER, "add", {"reading": "leaving"}) and change(city, TownPetitions.NEWCOMER, "add", {"reading": "work"}), "two more readings can be added")
	_check((city.policies[TownPetitions.NEWCOMER]["conditions"] as Dictionary).size() == 3 and not change(city, TownPetitions.NEWCOMER, "add", {"reading": "grants"}) and not change(city, TownPetitions.NEWCOMER, "add", {"reading": "work"}), "three at most, each the kind's own: %s" % str(city.policies))
	_check(not change(city, TownPetitions.NEWCOMER, "drop", {"reading": "days"}), "the first can't be dropped")
	_check(TownPolicies.describe_rule(city, TownPetitions.NEWCOMER) == "Welcome while food holds 30 days counting them and no family thinks of leaving and they have taken up work here, else bring it to me", "described in one line: %s" % TownPolicies.describe_rule(city, TownPetitions.NEWCOMER))
	city.resources["households_considering_departure"] = 1
	arrive(city, city.households.back(), 40)
	_check(city.newcomers_waiting.size() == 1, "one condition failing passes it up")
	var record: Dictionary = {"kind": TownPetitions.NEWCOMER, "household": city.households[3].id, "arrived": 40}
	_check(not TownPolicies.decide(city, record, 41) and str(record.get("policy_note", "")) == "1 family is thinking of leaving; your rule allows 0", "saying which: %s" % str(record))
	city.resources["households_considering_departure"] = 0
	record.erase("policy_note")
	_check(not TownPolicies.decide(city, record, 41) and str(record.get("policy_note", "")) == "they have taken up no work here yet", "the next that fails: %s" % str(record))
	_check(change(city, TownPetitions.NEWCOMER, "drop", {"reading": "work"}) and TownPolicies.decide(city, {"kind": TownPetitions.NEWCOMER, "household": city.households[3].id}, 42), "all holding, it welcomes")
	var hamlet: City = town()
	hamlet.settlement.stage = SettlementStage.HAMLET
	day(hamlet, 2)
	change(hamlet, TownPetitions.NEWCOMER, "set")
	_check(not change(hamlet, TownPetitions.NEWCOMER, "add", {"reading": "leaving"}) and not change(hamlet, TownPetitions.NEWCOMER, "otherwise", {"to": TownPetitions.TURN_AWAY}), "a Hamlet rule takes one reading and only says yes")

# FL3: on arrival a rule may only welcome. A newcomer it doesn't welcome waits for the council, where
# the by-law decides by its conditions then: a family that has taken up work meanwhile is welcomed,
# one that hasn't is turned away.
func test_the_no_fallback() -> void:
	var city: City = village([TownPetitions.NEWCOMER])
	_check(change(city, TownPetitions.NEWCOMER, "otherwise", {"to": TownPetitions.TURN_AWAY}) and not change(city, TownPetitions.NEWCOMER, "otherwise", {"to": TownPetitions.BUILD_HOME}), "the fallback is ask or the kind's other answer")
	change(city, TownPetitions.NEWCOMER, "add", {"reading": "work"})
	var worker: Household = city.households[5]
	var idle: Household = city.households[4]
	var opened: int = city.decisions_opened
	var people: int = city.households.size()
	arrive(city, worker, 40)
	arrive(city, idle, 41)
	_check(city.households.size() == people and city.newcomers_waiting.size() == 2 and city.policy_log.is_empty(), "on arrival, without work yet, neither is turned away: both wait for the council: %s" % str(city.newcomers_waiting))
	raise(city, "farm")
	city.buildings.back().assign_household(worker, Building.ASSIGNMENT_AUTO)
	day(city, SUMMER_COUNCIL_DAY)
	_check(city.get_household_by_id(worker.id) != null and int(city.petition_counts.get("newcomer:welcome:policy", 0)) == 1, "at the council the family that took up work is welcomed by the rule: %s" % str(city.petition_counts))
	_check(city.get_household_by_id(idle.id) == null and int(city.petition_counts.get("newcomer:turn_away:policy", 0)) == 1, "and the one without work turned away")
	_check(not city.petitions.any(func(r: Dictionary) -> bool: return str(r["kind"]) == TownPetitions.NEWCOMER) and city.decisions_opened == opened + 1 + city.petitions.size(), "neither comes to the player; the council's one pause only")
	var entry: Dictionary = city.policy_log.back()
	_check(str(entry["answer"]) == TownPetitions.TURN_AWAY and str(entry["note"]) == "they have taken up no work here yet" and str(entry["text"]).begins_with("The welcome rule turned "), "logged with why: %s" % str(entry))
	_check(TownPolicies.get_tally(city, TownPetitions.NEWCOMER)["no"] == 1, "a no in the tally")
	_check(TownPolicies.get_council_lines(city).has("Rules answered 2 last season: 1 yes, 1 no."), "and the council card says what rules answered in the player's name: %s" % str(TownPolicies.get_council_lines(city)))

func test_the_newcomer_quota() -> void:
	var city: City = village([TownPetitions.NEWCOMER])
	_check(change(city, TownPetitions.NEWCOMER, "add", {"reading": TownPolicies.QUOTA}) and TownPolicies.get_setting(city, TownPetitions.NEWCOMER, TownPolicies.QUOTA) == EconomyBalance.POLICY_DEFAULT_QUOTA, "a quota starts at %d a year" % EconomyBalance.POLICY_DEFAULT_QUOTA)
	_check(change(city, TownPetitions.NEWCOMER, "step", {"reading": TownPolicies.QUOTA, "steps": -2}) and TownPolicies.get_setting(city, TownPetitions.NEWCOMER, TownPolicies.QUOTA) == 1, "stepped to one")
	change(city, TownPetitions.NEWCOMER, "otherwise", {"to": TownPetitions.TURN_AWAY})
	var first: Household = city.households[5]
	var second: Household = city.households[4]
	arrive(city, first, 40)
	_check(city.get_household_by_id(first.id) != null and int(city.petition_counts.get("newcomer:welcome:policy", 0)) == 1, "the first this year is welcomed")
	arrive(city, second, 60)
	_check(city.get_household_by_id(second.id) != null and city.newcomers_waiting.size() == 1, "the next, past the quota, waits for the council")
	day(city, SUMMER_COUNCIL_DAY)
	_check(city.get_household_by_id(second.id) == null and str(city.policy_log.back()["note"]) == "the rule has welcomed 1 this year, its quota", "where the by-law turns it away: %s" % str(city.policy_log.back()))
	arrive(city, city.households[3], 40 + Calendar.DAYS_PER_YEAR)
	_check(int(city.petition_counts.get("newcomer:welcome:policy", 0)) == 2, "a new year, a new quota")
	var closed: City = village([TownPetitions.NEWCOMER])
	change(closed, TownPetitions.NEWCOMER, "add", {"reading": TownPolicies.QUOTA})
	change(closed, TownPetitions.NEWCOMER, "step", {"reading": TownPolicies.QUOTA, "steps": -9})
	var record: Dictionary = {"kind": TownPetitions.NEWCOMER, "household": closed.households[5].id}
	_check(not TownPolicies.decide(closed, record, 40) and str(record.get("policy_note", "")) == "the town's quota is no newcomers", "a quota of none closes the town: %s" % str(record))

func test_the_relief_budget() -> void:
	var city: City = village([TownPetitions.RELIEF])
	_check(change(city, TownPetitions.RELIEF, "add", {"reading": TownPolicies.BUDGET}) and TownPolicies.get_state(city, TownPetitions.RELIEF) == TownPolicies.PAUSED and TownPolicies.get_missing_institution(city, TownPetitions.RELIEF) == "a storehouse", "a budget is paid from a storehouse, and waits for one")
	raise(city, Building.BUILDING_STOREHOUSE)
	_check(TownPolicies.get_state(city, TownPetitions.RELIEF) == TownPolicies.ACTIVE, "with one standing it is active")
	var a: Household = city.households[0]
	var b: Household = city.households[1]
	var amount_a: int = TownPetitions.get_relief_amount(city, a)
	var rule: Dictionary = city.policies[TownPetitions.RELIEF]
	rule[TownPolicies.BUDGET] = ceili(float(amount_a) / eating(city))
	_check(TownPolicies.get_budget_food(city, rule) >= amount_a and TownPolicies.get_budget_food(city, rule) < amount_a + TownPetitions.get_relief_amount(city, b), "a budget for one gift, not two: %d against %d" % [TownPolicies.get_budget_food(city, rule), amount_a])
	_check(TownPolicies.decide(city, {"kind": TownPetitions.RELIEF, "household": a.id, "amount": amount_a}, 20), "the first gift is given")
	_check(TownPolicies.get_budget_spent(city, rule) == amount_a and TownLedger.get_share(a, "food") == amount_a, "and drawn from the budget: %s" % str(rule))
	var second: Dictionary = {"kind": TownPetitions.RELIEF, "household": b.id, "amount": TownPetitions.get_relief_amount(city, b)}
	_check(not TownPolicies.decide(city, second, 27) and str(second.get("policy_note", "")).begins_with("this season's relief budget would be spent: %d of " % amount_a), "the next would overspend it, so it comes to the player: %s" % str(second))
	change(city, TownPetitions.RELIEF, "otherwise", {"to": TownPetitions.REFUSE})
	second.erase("policy_note")
	_check(TownPolicies.decide(city, second, 28) and int(city.petition_counts.get("relief:refuse:policy", 0)) == 1, "with the no fallback the by-law refuses")
	city.construction.day = SUMMER_COUNCIL_DAY
	_check(TownPolicies.get_budget_spent(city, rule) == 0, "a new season, a new budget")
	var third: Dictionary = {"kind": TownPetitions.RELIEF, "household": b.id, "amount": TownPetitions.get_relief_amount(city, b)}
	_check(TownPolicies.decide(city, third, SUMMER_COUNCIL_DAY) and str(city.policy_log.back()["answer"]) == TownPetitions.GIVE, "and it gives again")
	# The councils' calendar, not days since founding: a town whose year is offset from its day count
	# (City.day_of_year) gets a new budget on the day the season turns.
	var offset: City = village([TownPetitions.RELIEF])
	raise(offset, Building.BUILDING_STOREHOUSE)
	change(offset, TownPetitions.RELIEF, "add", {"reading": TownPolicies.BUDGET})
	var family: Household = offset.households[0]
	offset.construction.day = 10
	offset.day_of_year = 88
	TownPolicies.decide(offset, {"kind": TownPetitions.RELIEF, "household": family.id, "amount": TownPetitions.get_relief_amount(offset, family)}, 10)
	var offset_rule: Dictionary = offset.policies[TownPetitions.RELIEF]
	_check(TownPolicies.get_budget_spent(offset, offset_rule) > 0, "spent late in spring by the calendar")
	offset.construction.day = 13
	offset.day_of_year = 91
	_check(offset.get_season_index() == 1 and TownPolicies.get_budget_spent(offset, offset_rule) == 0, "summer three days on, by the calendar: a new budget")
	offset.day_of_year = 90
	_check(TownPolicies.get_budget_spent(offset, offset_rule) > 0, "still spring, still spent")

# Without the hall, the backing and callings by-laws pause at a council: their petitions come to the
# player, and the council says why.
func test_hall_less_bylaws_at_a_council() -> void:
	var city: City = village([TownPetitions.WORK, TownPetitions.CALLING], false)
	city.resources["food"] = int(eating(city) * 0.5 * float(FamilyInitiative.SHORTAGE_HORIZON_DAYS))
	day(city, SUMMER_COUNCIL_DAY)
	var work: Array = city.petitions.filter(func(r: Dictionary) -> bool: return str(r["kind"]) == TownPetitions.WORK)
	_check(work.size() == 1 and not (work[0] as Dictionary).has("policy_note") and int(city.petition_counts.get("work:back:policy", 0)) == 0, "the work petition comes to the player as without a rule: %s" % str(city.petitions))
	var calling: Dictionary = {"kind": TownPetitions.CALLING, "household": city.households[3].id, "building": "carver"}
	_check(not TownPolicies.decide(city, calling, SUMMER_COUNCIL_DAY) and not calling.has("policy_note") and city.policy_log.is_empty(), "nor does the callings by-law decide one")
	var lines: Array = TownPolicies.get_council_lines(city)
	_check(lines.has("The backing by-law is paused: it needs a meeting hall, so its petitions come to you.") and lines.has("The callings by-law is paused: it needs a meeting hall, so its petitions come to you."), "the council says why: %s" % str(lines))

func test_backing_work() -> void:
	var city: City = village([TownPetitions.WORK])
	city.resources["food"] = 0
	var backer: Household = city.households[1]
	var record: Dictionary = {"kind": TownPetitions.WORK, "household": backer.id, "activity": TownInfluence.ACTIVITY_FOOD}
	var reading: Dictionary = TownPetitions.get_reading(city, record)
	_check(float(reading["shortage"]) >= 0.3 and str(reading["own"]) == "" and not bool(reading["essential"]), "no food and no one growing it: a shortage the card shows: %s" % str(reading))
	_check(TownPolicies.decide(city, record, 20) and backer.backed_activity == TownInfluence.ACTIVITY_FOOD and int(city.petition_counts.get("work:back:policy", 0)) == 1, "the by-law backs the family, as the player's Back it does")
	_check(str(city.policy_log.back()["text"]).begins_with("The backing by-law backed "), "with its notice: %s" % str(city.policy_log.back()["text"]))
	change(city, TownPetitions.WORK, "add", {"reading": "essential"})
	var woodcutter: Household = city.households[2]
	raise(city, "woodcutter")
	city.buildings.back().assign_household(woodcutter, Building.ASSIGNMENT_AUTO)
	var essential: Dictionary = {"kind": TownPetitions.WORK, "household": woodcutter.id, "activity": TownInfluence.ACTIVITY_FOOD}
	_check(not TownPolicies.decide(city, essential, 21) and str(essential.get("policy_note", "")) == "they make wood now, essential work", "it spares a family whose work is essential: %s" % str(essential))
	_check(change(city, TownPetitions.WORK, "step", {"reading": "shortage", "steps": 3}) and TownPolicies.get_value(city, TownPetitions.WORK, "shortage") == 90, "the shortage it asks for steps up")
	# At a council, a no by-law answers once for the work, not once for every family that could take it up.
	var council: City = village([TownPetitions.WORK])
	council.resources["food"] = 0
	change(council, TownPetitions.WORK, "step", {"reading": "shortage", "steps": 3})
	change(council, TownPetitions.WORK, "otherwise", {"to": TownPetitions.DECLINE})
	council.resources["food"] = int(eating(council) * 0.5 * float(FamilyInitiative.SHORTAGE_HORIZON_DAYS))
	day(council, SUMMER_COUNCIL_DAY)
	_check(int(council.petition_counts.get("work:decline:policy", 0)) == 1, "one decline for the food: %s" % str(council.petition_counts))

func test_callings_by_the_cost_card() -> void:
	var city: City = village([TownPetitions.CALLING])
	change(city, TownPetitions.CALLING, "add", {"reading": "after"})
	change(city, TownPetitions.CALLING, "add", {"reading": "covered"})
	_check(TownPolicies.describe_rule(city, TownPetitions.CALLING).begins_with("Build a family's calling while food holds 30 days and a food producer leaving still leaves 110% of what the town eats and "), "the wise player's rule: %s" % TownPolicies.describe_rule(city, TownPetitions.CALLING))
	var farmer: Household = city.households[0]
	raise(city, "farm")
	city.buildings.back().assign_household(farmer, Building.ASSIGNMENT_AUTO)
	var record: Dictionary = {"kind": TownPetitions.CALLING, "household": farmer.id, "building": "carver"}
	var cost: Dictionary = TownPetitions.get_reading(city, record)
	_check(str(cost["good"]) == TownInfluence.ACTIVITY_FOOD and float(cost["after"]) < 1.1, "the town's one farmer would leave its field: %s" % str(cost))
	_check(not TownPolicies.decide(city, record, 20) and str(record.get("policy_note", "")).begins_with("the town would make ") and str(record["policy_note"]).ends_with("your rule asks for 110%"), "the by-law reads the cost card and passes it up: %s" % str(record))
	var free: Household = city.households[3]
	var free_record: Dictionary = {"kind": TownPetitions.CALLING, "household": free.id, "building": "carver"}
	var projects: int = city.construction.projects.size()
	_check(TownPolicies.decide(city, free_record, 21) and int(city.petition_counts.get("calling:build_it:policy", 0)) == 1, "a family whose leaving costs nothing counted: built")
	_check(city.construction.projects.size() == projects + 1 or int(city.petition_counts.get("calling:no_site", 0)) == 1, "a carver's shop is planned for it")
	city.resources["food"] = ceili(eating(city) * 10.0)
	var hungry: Dictionary = {"kind": TownPetitions.CALLING, "household": city.households[4].id, "building": "carver"}
	_check(not TownPolicies.decide(city, hungry, 22) and str(hungry.get("policy_note", "")) == "food holds 10 days; your rule asks for 30", "nor while food is short: %s" % str(hungry))

func test_misfires_and_reviews_are_tallied() -> void:
	var city: City = village([TownPetitions.RELIEF])
	change(city, TownPetitions.RELIEF, "otherwise", {"to": TownPetitions.REFUSE})
	var family: Household = city.households[0]
	in_danger(family)
	city.resources["food"] = TownPetitions.get_relief_amount(city, family) + int(eating(city) * 10.0)
	_check(TownPolicies.decide(city, {"kind": TownPetitions.RELIEF, "household": family.id, "amount": TownPetitions.get_relief_amount(city, family)}, 20), "the by-law refuses relief")
	city.households.erase(family)
	day(city, 42)
	_check(str(city.policy_log.back()["misfire"]).contains("after the rule refused it food") and int(city.petition_counts.get("relief:misfire:policy", 0)) == 1, "the family gone after a refusal is a misfire, tallied: %s" % str(city.petition_counts))
	day(city, SUMMER_COUNCIL_DAY)
	_check(int(city.petition_counts.get("relief:review:policy", 0)) == 1 and TownPolicies.get_reviewing(city).size() == 1 and TownPolicies.get_reviewing(city)[0] == TownPetitions.RELIEF, "and its review at the council")

func test_a_save_with_a_budget_part_spent() -> void:
	var original: City = village([TownPetitions.RELIEF, TownPetitions.NEWCOMER, TownPetitions.WORK, TownPetitions.CALLING])
	raise(original, Building.BUILDING_STOREHOUSE)
	change(original, TownPetitions.RELIEF, "add", {"reading": TownPolicies.BUDGET})
	change(original, TownPetitions.NEWCOMER, "add", {"reading": TownPolicies.QUOTA})
	change(original, TownPetitions.NEWCOMER, "otherwise", {"to": TownPetitions.TURN_AWAY})
	for today in range(3, 31):
		original.tick()
	var family: Household = original.households[0]
	TownPolicies.decide(original, {"kind": TownPetitions.RELIEF, "household": family.id, "amount": TownPetitions.get_relief_amount(original, family)}, original.construction.day)
	arrive(original, original.households.back(), original.construction.day)
	var rule: Dictionary = original.policies[TownPetitions.RELIEF]
	_check(TownPolicies.get_budget_spent(original, rule) > 0 and TownPolicies.get_quota_taken(original, original.policies[TownPetitions.NEWCOMER]) == 1, "saved mid-season with a budget part spent and a quota part used: %s" % str(original.policies))
	var loaded: City = GameState.restore_city(GameState.capture_city(original))
	loaded.set_meta("economy_no_proficiency_effects", true)
	_check(loaded.policies == original.policies and loaded.policy_unlocked == original.policy_unlocked and loaded.policy_log == original.policy_log, "the by-laws, their budget and quota, and the unlock come back")
	_check(TownPolicies.has_meeting_hall(loaded) and TownPolicies.get_state(loaded, TownPetitions.WORK) == TownPolicies.ACTIVE, "with the meeting hall")
	for city: City in [original, loaded]:
		for today in range(1, 151):
			city.tick()
			if today % Calendar.DAYS_PER_MONTH == 0:
				city.advance_household_lifecycle_month()
	_check(GameState.capture_city(loaded) == GameState.capture_city(original), "and the loaded town plays on exactly as the original")

func test_the_policies_section_shows_the_bylaws() -> void:
	var locked: City = town()
	locked.settlement.stage = SettlementStage.HAMLET
	day(locked, 2)
	var locked_section: Dictionary = find_block(SidebarCommunityPage.build({"city": locked}), SidebarCommunityPage.POLICIES_ID)
	_check(card_tags(locked_section).get("Village by-laws") == "locked", "before Village the by-laws are one locked card")
	var city: City = village([TownPetitions.NEWCOMER, TownPetitions.WORK], false)
	change(city, TownPetitions.NEWCOMER, "add", {"reading": "leaving"})
	var section: Dictionary = find_block(SidebarCommunityPage.build({"city": city}), SidebarCommunityPage.POLICIES_ID)
	var tags: Dictionary = card_tags(section)
	_check(not tags.has("Village by-laws") and tags.get("Backing work") == "paused" and tags.get("Callings") == "not set", "unlocked, its by-laws are rows with their states: %s" % str(tags))
	_check(tags.get("Newcomers") == "paused, by-law", "a Hamlet rule using a by-law's conditions says so: %s" % str(tags))
	var texts: Array = (section["blocks"] as Array).filter(func(b: Dictionary) -> bool: return str(b.get("kind", "")) == "text").map(func(b: Dictionary) -> String: return str(b["text"]))
	var village_at: int = texts.find("Village by-laws")
	_check(village_at > texts.find("Hamlet rules") and str(texts[village_at + 1]).contains("the town has none yet"), "under their own heading, after the Hamlet rules, saying the hall is missing: %s" % str(texts))
	var detail: Dictionary = find_block(section["blocks"], SidebarCommunityPage.POLICY_DETAIL_PREFIX + TownPetitions.NEWCOMER)
	_check(find_action(detail["blocks"], func(a: Dictionary) -> bool: return str(a.get("change", "")) == "otherwise" and str(a.get("to", "")) == TownPetitions.TURN_AWAY), "a by-law's detail offers its fallback")
	_check(find_action(detail["blocks"], func(a: Dictionary) -> bool: return str(a.get("change", "")) == "add" and str(a.get("reading", "")) == TownPolicies.QUOTA), "and a quota")
	_check(find_action(detail["blocks"], func(a: Dictionary) -> bool: return str(a.get("change", "")) == "step" and str(a.get("reading", "")) == "leaving"), "and steppers for each condition")

func test_the_meeting_hall_in_the_build_menu() -> void:
	var on: City = town()
	var off: City = town(false)
	_check(has_tool(SidebarPlanningPage.build({"city": on}), Building.BUILDING_MEETING_HALL), "with policies on the Planning page offers the meeting hall")
	_check(not has_tool(SidebarPlanningPage.build({"city": off}), Building.BUILDING_MEETING_HALL), "without them it doesn't")
	_check(EconomyBalance.get_build_cost(Building.BUILDING_MEETING_HALL).has("wood") and BuildingTiers.get_display_name(Building.BUILDING_MEETING_HALL) == "Meeting Hall", "with a cost and a name")

# Commissioned commons, C2b (TownCommissions; docs/COMMISSIONING_BRIEF.md): with commissions on the
# player no longer places the hall; a by-law paused for want of one is the reading that argues for it
# (the council's line, a family's petition), a family sites it, and once built the by-laws are active.
func test_the_meeting_hall_is_commissioned() -> void:
	var city: City = village([TownPetitions.WORK], false)
	city.set_meta(TownCommissions.META, true)
	for index in range(3):
		var tile: Vector2i = Vector2i(24 + 2 * index, 26)
		city.add_building(Building.new(-1, Building.BUILDING_HOUSE, tile, Vector2i.ONE), city.households[index])
		city.construction.set_occupied([tile] as Array[Vector2i], true)
	city.logistics.ensure_ready()
	var waiting: Array[String] = [TownPetitions.WORK]
	_check(TownPolicies.get_waiting_for_hall(city) == waiting, "the backing by-law waits for a hall: %s" % str(TownPolicies.get_waiting_for_hall(city)))
	var asks: Array = TownCommissions.get_needs(city).filter(func(need: Dictionary) -> bool: return str(need["work"]) == Building.BUILDING_MEETING_HALL)
	_check(not asks.is_empty() and str(asks[0]["why"]) == "The backing by-law is paused for want of a meeting hall.", "a family would ask for one: %s" % str(asks))
	_check(TownCommissions.get_council_lines(city).has("Rules waiting for a meeting hall: 1."), "and the council reads it: %s" % str(TownCommissions.get_council_lines(city)))
	var blocks: Array = SidebarPlanningPage.build({"city": city})
	_check(not has_tool(blocks, Building.BUILDING_MEETING_HALL), "with commissions on the hall is no longer placed")
	_check(find_action(blocks, func(action: Dictionary) -> bool: return str(action.get("action", "")) == "commission" and str(action.get("work", "")) == Building.BUILDING_MEETING_HALL), "it is commissioned")
	var record: Dictionary = TownCommissions.commission(city, Building.BUILDING_MEETING_HALL, TownCommissions.HOMES)
	city.construction.day += 1
	TownCommissions.advance_day(city)
	_check(str(record["state"]) == TownCommissions.BUILDING and str(record["note"]).contains("from the homes"), "a family sites it among the homes: %s" % str(record))
	var project: ConstructionProject = city.construction.get_project(int(record["project"]))
	_check(project != null and ConstructionTest.run_until_built(city, project, 300) > 0, "families raise it")
	_check(TownPolicies.has_meeting_hall(city) and TownPolicies.get_state(city, TownPetitions.WORK) == TownPolicies.ACTIVE and TownPolicies.get_waiting_for_hall(city).is_empty(), "and the by-law is active")
	_check(TownCommissions.get_needs(city).filter(func(need: Dictionary) -> bool: return str(need["work"]) == Building.BUILDING_MEETING_HALL).is_empty(), "no one asks for another")

func has_tool(blocks: Array, building_type: String) -> bool:
	for block: Dictionary in blocks:
		if str(block.get("kind", "")) == "expander" and has_tool(block["blocks"], building_type):
			return true
		var action: Dictionary = block.get("action", {})
		if str(action.get("action", "")) == "select_tool" and str(action.get("tool", "")) == building_type:
			return true
	return false

func card_tags(section: Dictionary) -> Dictionary:
	var tags: Dictionary = {}
	for block: Dictionary in section.get("blocks", []):
		if str(block.get("kind", "")) == "card":
			tags[str(block["title"])] = str(block.get("tag", ""))
	return tags

func find_block(blocks: Array, id: String) -> Dictionary:
	for block: Dictionary in blocks:
		if str(block.get("kind", "")) == "expander":
			if str(block["id"]) == id:
				return block
			var inner: Dictionary = find_block(block["blocks"], id)
			if not inner.is_empty():
				return inner
	return {}

func find_action(blocks: Array, matches: Callable) -> bool:
	for block: Dictionary in blocks:
		if str(block.get("kind", "")) == "expander" and find_action(block["blocks"], matches):
			return true
		for button: Dictionary in block.get("buttons", []):
			if matches.call(button["action"]):
				return true
	return false

func _check(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error(message)
