extends SceneTree

# Working to need (HouseholdEffort, docs/WORK_TO_NEED.md; owner, 2026-11-19): under a compact a
# family works as hard as it needs; short of anything it works harder (to make it or trade for it),
# with what it needs it eases off a stage a month; its culture decides how far; everyone survives
# first; pooled towns and the comparison meta keep the game before it.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_off_where_it_should_be()
	test_plenty_eases_off_a_stage_a_month()
	test_short_works_hard()
	test_short_of_what_it_does_not_make()
	test_survival_first()
	test_culture_moves_it()
	test_each_wisdom_has_its_reason()
	test_stores_counted_by_stance()
	test_output_follows_effort()
	if failure_count > 0:
		push_error("Household effort validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Household effort validation passed.")
	quit()

func town() -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.social.set_enabled(true)
	TownCompact.set_preset(city, "shared")
	for household: Household in city.households:
		household.larder = 0.0
		household.values = {}
		household.value_strengths = {}
		household.personality = {}
	return city

# Gives a family its own food and wood for `days` of its enough.
func stock(city: City, household: Household, days: float) -> void:
	var needs: Dictionary = HouseholdEffort.get_needs(city, household)
	for good: String in needs.keys():
		TownLedger.credit(city, household, good, ceili(float(needs[good]) * days / HouseholdEffort.get_enough_days(household)), "made")
		city.resources[good] = int(city.resources.get(good, 0)) + ceili(float(needs[good]) * days / HouseholdEffort.get_enough_days(household))

func empty_community(city: City) -> void:
	for good: String in TownLedger.SHOWN_GOODS:
		city.resources[good] = TownLedger.get_shares_total(city, good)

func test_off_where_it_should_be() -> void:
	var pooled: City = ConstructionTest.make_city()
	pooled.households[0].effort_stage = HouseholdEffort.LAZY
	_check(not HouseholdEffort.is_on(pooled), "a pooled town doesn't work to need")
	_check(HouseholdEffort.get_output_factor(pooled, pooled.households[0]) == 1.0, "a pooled town's families work in full")
	var city: City = town()
	city.set_meta("no_work_to_need", true)
	city.households[0].effort_stage = HouseholdEffort.LAZY
	_check(HouseholdEffort.get_output_factor(city, city.households[0]) == 1.0, "the comparison meta works in full")

func test_plenty_eases_off_a_stage_a_month() -> void:
	var city: City = town()
	empty_community(city)
	var household: Household = city.households[0]
	stock(city, household, 400.0)
	var stages: Array[int] = []
	for month in range(4):
		HouseholdEffort.advance_month(city)
		stages.append(household.effort_stage)
	_check(stages == [1, 2, 3, 3], "a family with plenty eases off a stage a month to lazy: %s" % str(stages))
	_check(HouseholdEffort.get_output_factor(city, household) == EconomyBalance.EFFORT_OUTPUT[HouseholdEffort.LAZY], "a lazy family makes its lazy share")
	_check(household.effort_note.begins_with("Lazy"), "its card says why: %s" % household.effort_note)

func test_short_works_hard() -> void:
	var city: City = town()
	empty_community(city)
	var household: Household = city.households[0]
	household.effort_stage = HouseholdEffort.LAZY
	stock(city, household, 45.0)
	var desire: Dictionary = HouseholdEffort.get_desire(city, household)
	_check(HouseholdEffort.get_target(float(desire["score"])) == HouseholdEffort.DEDICATED, "half its need met, it wants to work its hardest: %.2f" % float(desire["score"]))
	HouseholdEffort.advance_month(city)
	_check(household.effort_stage == HouseholdEffort.SATISFIED, "it climbs one stage a month: %d" % household.effort_stage)

func test_short_of_what_it_does_not_make() -> void:
	var city: City = town()
	if not TownFuel.is_on(city):
		return
	empty_community(city)
	var household: Household = city.households[0]
	var needs: Dictionary = HouseholdEffort.get_needs(city, household)
	TownLedger.credit(city, household, "food", ceili(float(needs["food"]) * 2.0), "made")
	city.resources["food"] = int(city.resources.get("food", 0)) + ceili(float(needs["food"]) * 2.0)
	var coverage: Dictionary = HouseholdEffort.get_coverage(city, household)
	_check(str(coverage["short"]) == "wood", "plenty of food but no wood: short of wood: %s" % str(coverage["short"]))
	_check(float(coverage["met"]) < 1.0, "the wood it lacks counts against what it has: %.2f" % float(coverage["met"]))
	var desire: Dictionary = HouseholdEffort.get_desire(city, household)
	_check(float(desire["score"]) > EconomyBalance.EFFORT_STAGE_SCORES[HouseholdEffort.SATISFIED], "so it works on, to trade for it: %.2f" % float(desire["score"]))

func test_survival_first() -> void:
	var city: City = town()
	empty_community(city)
	var household: Household = city.households[0]
	household.personality = {HouseholdCharacter.DILIGENCE: -2, HouseholdCharacter.AMBITION: -2}
	household.effort_stage = HouseholdEffort.SATISFIED
	HouseholdEffort.advance_month(city)
	_check(household.effort_stage == HouseholdEffort.EAGER, "a leisure-loving family with nothing to eat works harder: %d" % household.effort_stage)
	_check(household.effort_note.contains("eat first"), "because it must eat: %s" % household.effort_note)

func test_culture_moves_it() -> void:
	var city: City = town()
	empty_community(city)
	var household: Household = city.households[0]
	stock(city, household, 400.0)
	var easy: float = float(HouseholdEffort.get_desire(city, household)["score"])
	household.personality = {HouseholdCharacter.DILIGENCE: 2}
	household.value_strengths = {"perfectionist": 2}
	var tireless: float = float(HouseholdEffort.get_desire(city, household)["score"])
	_check(is_equal_approx(tireless - easy, 2.0), "a tireless perfectionist works on past its need: %.2f more" % (tireless - easy))
	household.personality = {}
	household.value_strengths = {"thrifty": 2}
	_check(HouseholdEffort.get_enough_days(household) == 150.0, "a thrifty family wants more put by: %.0f days" % HouseholdEffort.get_enough_days(household))
	household.value_strengths = {"lavish": 3}
	_check(HouseholdEffort.get_enough_days(household) == EconomyBalance.EFFORT_ENOUGH_MIN_DAYS, "a lavish one less, never under the least: %.0f" % HouseholdEffort.get_enough_days(household))
	household.value_strengths = {}
	var before: float = float(HouseholdEffort.get_desire(city, household)["score"])
	GuidingWisdom.choose(city, GuidingWisdom.PRIDE)
	var desire: Dictionary = HouseholdEffort.get_desire(city, household)
	var pride: float = float(desire["appeals"].get(GuidingWisdom.PRIDE, 0.0))
	_check(pride > 0.0 and float(desire["score"]) > before, "Take Pride in Your Work moves families to work on: %.2f" % pride)

# Each other wisdom moves families to work on only where it bears on them.
func test_each_wisdom_has_its_reason() -> void:
	var city: City = town()
	empty_community(city)
	var household: Household = city.households[0]
	for wisdom: String in [GuidingWisdom.PREPARE, GuidingWisdom.ENDURE, GuidingWisdom.RESPECT]:
		city.social.wisdoms.append(wisdom)
		city.social.ensure_norms()
		city.social.norms[GuidingWisdom.NORMS[wisdom]]["promoted"] = true
	# Enough but not half again: Prepare asks it to put by more.
	stock(city, household, 100.0)
	var appeals: Dictionary = HouseholdEffort.get_desire(city, household)["appeals"]
	_check(float(appeals.get(GuidingWisdom.PREPARE, 0.0)) > 0.0, "Prepare for Hard Times: put by more while not well stocked")
	# The town's store is nearly empty of food: Endure asks it to work for the neighbours.
	_check(float(appeals.get(GuidingWisdom.ENDURE, 0.0)) > 0.0, "We Endure Together: work on while the town runs short")
	# It holds more than every other family: Respect has nothing to ask.
	_check(not appeals.has(GuidingWisdom.RESPECT), "Respect What Others Build: nothing to ask of the town's best-off family")
	# Well stocked, in a town with food: neither Prepare nor Endure asks; a poorer family hears Respect.
	stock(city, household, 400.0)
	city.resources["food"] = int(city.resources["food"]) + 5000
	city.resources["wood"] = int(city.resources.get("wood", 0)) + 5000
	for other: Household in city.households.slice(2):
		stock(city, other, 60.0)
	appeals = HouseholdEffort.get_desire(city, household)["appeals"]
	_check(not appeals.has(GuidingWisdom.PREPARE) and not appeals.has(GuidingWisdom.ENDURE), "a well-stocked family in a fed town hears neither: %s" % str(appeals.keys()))
	var poorer: Household = city.households[1]
	_check(float(HouseholdEffort.get_desire(city, poorer)["appeals"].get(GuidingWisdom.RESPECT, 0.0)) > 0.0, "a family with less than the middle wants something of its own")

func test_stores_counted_by_stance() -> void:
	var city: City = town()
	empty_community(city)
	city.resources["food"] = int(city.resources["food"]) + 1000
	var hoarder: Household = city.households[0]
	hoarder.value_strengths = {"acquisitive": 3}
	var ordinary: Household = city.households[1]
	var proud: Household = city.households[2]
	proud.value_strengths = {"proud": 3}
	var part: float = 1000.0 / float(city.households.size())
	_check(is_equal_approx(HouseholdEffort.get_have(city, hoarder, "food"), part), "a hoarder counts all its part of the stores: %.1f" % HouseholdEffort.get_have(city, hoarder, "food"))
	_check(is_equal_approx(HouseholdEffort.get_have(city, ordinary, "food"), part * 0.5), "an ordinary family half")
	_check(HouseholdEffort.get_have(city, proud, "food") == 0.0, "a proud family none")
	city.release = 0.5
	_check(is_equal_approx(HouseholdEffort.get_have(city, hoarder, "food"), part * 0.5), "only what is released counts")

func test_output_follows_effort() -> void:
	var city: City = town()
	var household: Household = city.households[0]
	var full: float = HouseholdEffort.get_output_factor(city, household)
	household.effort_stage = HouseholdEffort.SATISFIED
	_check(full == 1.0 and HouseholdEffort.get_output_factor(city, household) == EconomyBalance.EFFORT_OUTPUT[HouseholdEffort.SATISFIED], "a satisfied family makes less")

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error("FAILED: " + message)
