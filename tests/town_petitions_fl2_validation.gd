extends SceneTree

# Petitions FL2 (TownPetitions, docs/FAMILIES_LEAD_PLAY.md, owner decisions 9b and 10): non-urgent
# petitions (work, land, calling, a settler turned back) wait for the season's council and open with
# it, up to PETITION_COUNCIL_MAX on the same day, while relief and newcomers still come as they arise;
# a calling's card shows what the town would lose; the metas fl1_petition_pacing and no_calling_cost
# restore FL1; and what waits for the council survives a save.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
# The stand-in players (choose_wisely, static): the wise player's FL2 rule is tested here.
const DivergenceCheck = preload("res://tests/sim/divergence_check.gd")

const SUMMER_COUNCIL_DAY: int = 3 * 30 + 1

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_non_urgent_petitions_wait_for_the_council()
	test_the_council_brings_them_together()
	test_urgent_petitions_still_come_between_councils()
	test_fl1_pacing_restores_the_drip()
	test_the_calling_card_shows_its_cost_in_food()
	test_the_calling_card_shows_its_cost_in_wood()
	test_the_cost_counts_an_upgrade_under_way()
	test_the_cost_says_when_a_good_would_run_short()
	test_the_wise_player_reads_the_cost()
	test_no_calling_cost_restores_the_fl1_card()
	test_what_waits_survives_a_save()
	if failure_count > 0:
		push_error("Town petitions FL2 validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Town petitions FL2 validation passed.")
	quit()

func profile(calling: String) -> Dictionary:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	return CultureValues.make_random_profile(rng, {
		CultureValues.CATEGORY_CALLING: [calling],
		CultureValues.CATEGORY_WORK_ETHIC: ["steady"],
		CultureValues.CATEGORY_HOME_PLACE: ["open_country"],
	})

func town() -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.social.set_enabled(true)
	city.set_meta("economy_no_proficiency_effects", true)
	# FL2's newcomers, who ask on arrival (FL3 has them wait for the council: tests/fl3_newcomers_validation.gd).
	city.set_meta("fl1_newcomers_on_arrival", true)
	city.resources["wood"] = 500
	city.resources["tools"] = 200
	TownCompact.set_preset(city, "shared")
	return city

# A town with more non-urgent petitions waiting than one council brings: no food or wood made and
# none in store (work petitions for both), two families whose callings only the town builds (a
# carver's shop, a watch post), and a settler turned back for want of a house.
func crowded_town(metas: Array = []) -> City:
	var city: City = town()
	for meta: String in metas:
		city.set_meta(meta, true)
	city.resources["food"] = 0
	city.resources["wood"] = 0
	wants_calling(city.households[0], "muse")
	wants_calling(city.households[1], "shield")
	return city

func wants_calling(household: Household, calling: String) -> void:
	household.set_values(profile(calling))
	household.ambition = FamilyAmbitions.CALLING
	household.ambition_months = TownPetitions.CALLING_PETITION_MONTHS

func day(city: City, today: int) -> void:
	city.construction.day = today
	TownPetitions.advance_day(city)

func kinds(city: City) -> Array:
	return city.petitions.map(func(r: Dictionary) -> String: return str(r["kind"]))

func give(city: City, household: Household, type: String, origin: Vector2i) -> Building:
	var building: Building = Building.new(-1, type, origin, city.construction.get_size(type))
	city.add_building(building, household)
	return building

func test_non_urgent_petitions_wait_for_the_council() -> void:
	var city: City = crowded_town()
	for today: int in [TownPetitions.MONTH_DAY, 30 + TownPetitions.MONTH_DAY, 60 + TownPetitions.MONTH_DAY]:
		day(city, today)
		TownPetitions.on_settler_blocked(city)
	_check(city.petitions.is_empty(), "between councils no work, land, calling or settler petition opens: %s" % str(kinds(city)))
	_check(city.petition_recent.has(TownPetitions.SETTLER_BLOCKED_KEY), "the settler turned back is kept for the council")
	_check(city.decisions_opened == 0, "and nothing new is put to the player: %d" % city.decisions_opened)

func test_the_council_brings_them_together() -> void:
	var city: City = crowded_town()
	day(city, TownPetitions.MONTH_DAY)
	TownPetitions.on_settler_blocked(city)
	var before: int = city.decisions_opened
	day(city, SUMMER_COUNCIL_DAY)
	_check(TownPetitions.is_council_open(city), "the summer council sits")
	_check(city.petitions.size() == EconomyBalance.PETITION_COUNCIL_MAX, "up to %d petitions are brought to it, more were waiting: %s" % [EconomyBalance.PETITION_COUNCIL_MAX, str(kinds(city))])
	_check(city.petitions.all(func(r: Dictionary) -> bool: return bool(r.get("council", false)) and int(r["day"]) == SUMMER_COUNCIL_DAY), "all opened with the council, the same day")
	_check(kinds(city).has(TownPetitions.WORK) and kinds(city).has(TownPetitions.CALLING) and kinds(city).has(TownPetitions.SETTLER), "taking the kinds in turn: %s" % str(kinds(city)))
	_check(not city.petition_recent.has(TownPetitions.SETTLER_BLOCKED_KEY), "the settler's wait ends at the council")
	# One day's rise in decisions_opened is one pause (main.gd's pause_for_new_decision compares the
	# count after each day with the one it saw).
	_check(city.decisions_opened == before + 1 + EconomyBalance.PETITION_COUNCIL_MAX, "the council and its petitions all count that day: %d -> %d" % [before, city.decisions_opened])
	var seen: int = city.decisions_opened
	var pauses: int = 0
	for today in range(SUMMER_COUNCIL_DAY + 1, SUMMER_COUNCIL_DAY + 20):
		day(city, today)
		pauses += 1 if city.decisions_opened > seen else 0
		seen = city.decisions_opened
	_check(pauses == 0, "and nothing more opens in the days after: %d" % pauses)
	day(city, SUMMER_COUNCIL_DAY + EconomyBalance.PETITION_EXPIRY_DAYS)
	_check(city.petitions.is_empty() and int(city.petition_counts.get("calling:lapsed", 0)) >= 1, "unanswered, they lapse after the usual days: %s" % str(city.petition_counts))

func test_urgent_petitions_still_come_between_councils() -> void:
	var city: City = crowded_town()
	day(city, TownPetitions.MONTH_DAY)
	day(city, SUMMER_COUNCIL_DAY)
	_check(city.petitions.size() == EconomyBalance.PETITION_COUNCIL_MAX, "the council's petitions stand")
	city.resources["food"] = 5000
	var hungry: Household = city.households[3]
	hungry.short_days_this_month = EconomyBalance.DANGER_SHORT_DAYS
	TownLedger.set_share(hungry, "food", 0)
	var today: int = SUMMER_COUNCIL_DAY + 1
	while today % 7 != TownPetitions.RELIEF_WEEKDAY or today % Calendar.DAYS_PER_MONTH == TownPetitions.MONTH_DAY:
		today += 1
	day(city, today)
	_check(city.petitions.any(func(r: Dictionary) -> bool: return str(r["kind"]) == TownPetitions.RELIEF and int(r["household"]) == hungry.id), "relief opens as it arises, the council's batch counting toward neither gap nor cap: %s" % str(kinds(city)))
	city.petition_last_day = -1
	TownPetitions.on_arrival(city, city.households[4])
	_check(kinds(city).has(TownPetitions.NEWCOMER), "and so does a newcomer: %s" % str(kinds(city)))

func test_fl1_pacing_restores_the_drip() -> void:
	var city: City = crowded_town(["fl1_petition_pacing"])
	day(city, TownPetitions.MONTH_DAY)
	_check(kinds(city) == [TownPetitions.WORK], "with fl1_petition_pacing the month's scan opens one at once: %s" % str(kinds(city)))
	TownPetitions.on_settler_blocked(city)
	_check(not city.petition_recent.has(TownPetitions.SETTLER_BLOCKED_KEY), "a settler doesn't wait for a council")
	day(city, SUMMER_COUNCIL_DAY)
	_check(city.petitions.size() <= 1 and not city.petitions.any(func(r: Dictionary) -> bool: return bool(r.get("council", false))), "and the council brings none: %s" % str(kinds(city)))

# A six-family town where three families farm: the hand computation of what the town would lose if
# the first left its farm for a carver's shop.
func food_town() -> City:
	var city: City = town()
	city.resources["food"] = 5000
	give(city, city.households[0], "farm", Vector2i(14, 3))
	give(city, city.households[1], "farm", Vector2i(20, 3))
	give(city, city.households[2], "farm", Vector2i(26, 3))
	wants_calling(city.households[0], "muse")
	return city

func calling_record(city: City, household: Household) -> Dictionary:
	return {"id": 99, "kind": TownPetitions.CALLING, "household": household.id, "building": "carver", "day": city.construction.day}

func card_lines(city: City) -> Array:
	var cards: Array[Dictionary] = TownPetitions.get_cards(city)
	return cards[0]["lines"] if not cards.is_empty() else []

func test_the_calling_card_shows_its_cost_in_food() -> void:
	var city: City = food_town()
	var family: Household = city.households[0]
	var record: Dictionary = calling_record(city, family)
	var farms: Array = city.buildings.filter(func(b: Building) -> bool: return b.type == "farm")
	var own: float = FamilyInitiative.get_building_output(city, farms[0])
	var making: float = 0.0
	for farm: Building in farms:
		making += FamilyInitiative.get_building_output(city, farm)
	var eats: float = maxf(1.0, float(city.get_food_consumption_for_population(city.get_total_population())))
	var cost: Dictionary = TownPetitions.get_calling_cost(city, record)
	_check(making > 0.0 and own > 0.0, "the farms bring food in: %.2f of %.2f" % [own, making])
	_check(str(cost["good"]) == TownInfluence.ACTIVITY_FOOD and str(cost["work"]) == "farm", "the cost is in food, from its farm: %s" % str(cost))
	_check(is_equal_approx(float(cost["now"]), making / eats), "now: %.3f against %.3f by hand" % [float(cost["now"]), making / eats])
	_check(is_equal_approx(float(cost["after"]), (making - own) / eats), "after: %.3f against %.3f by hand" % [float(cost["after"]), (making - own) / eats])
	_check(is_equal_approx(float(cost["loss"]), own / making), "lost: %.3f against %.3f by hand" % [float(cost["loss"]), own / making])
	city.petitions.append(record)
	var expected: String = "the town would make about %d%% less food, %d%% of what it eats, against %d%% now." % [roundi(100.0 * own / making), roundi(100.0 * (making - own) / eats), roundi(100.0 * making / eats)]
	_check(card_lines(city).any(func(line: String) -> bool: return line.ends_with(expected)), "the card says it in plain words: '%s' in %s" % [expected, str(card_lines(city))])
	var idle: Household = city.households[5]
	_check(str(TownPetitions.get_calling_cost(city, calling_record(city, idle))["work"]) == "", "a family with no work of its own costs the town nothing it makes")

func test_the_calling_card_shows_its_cost_in_wood() -> void:
	var city: City = town()
	var cutter: Household = city.households[0]
	give(city, cutter, "woodcutter", Vector2i(57, 14))
	wants_calling(cutter, "muse")
	var record: Dictionary = calling_record(city, cutter)
	var cost: Dictionary = TownPetitions.get_calling_cost(city, record)
	var horizon: int = FamilyInitiative.SHORTAGE_HORIZON_DAYS
	var making: float = FamilyInitiative.get_working_output(city, TownInfluence.ACTIVITY_WOOD)
	var daily_use: float = FamilyInitiative.get_use(city, TownInfluence.ACTIVITY_WOOD, horizon) / float(horizon)
	_check(str(cost["good"]) == TownInfluence.ACTIVITY_WOOD and is_equal_approx(float(cost["loss"]), 1.0), "the only woodcutter takes all the town's wood work with it: %s" % str(cost))
	_check(daily_use <= 0.0 or is_equal_approx(float(cost["now"]), making / daily_use), "set against what the town will burn and use: %s" % str(cost))
	_check(bool(cost["covered"]) == (500.0 >= daily_use * horizon), "and the store's 500 wood judges whether it runs short: %s" % str(cost))
	city.petitions.append(record)
	_check(card_lines(city).any(func(line: String) -> bool: return line.contains("less wood")), "the card words it for wood: %s" % str(card_lines(city)))

# A family improving its forager's garden into a farm: the town loses the garden and the farm's part
# under way, so what is left is exactly the other two farms.
func test_the_cost_counts_an_upgrade_under_way() -> void:
	var city: City = town()
	city.resources["food"] = 5000
	var family: Household = city.households[0]
	var garden: Building = give(city, family, "forager_garden", Vector2i(14, 3))
	var others: Array = [give(city, city.households[1], "farm", Vector2i(20, 3)), give(city, city.households[2], "farm", Vector2i(26, 3))]
	wants_calling(family, "muse")
	var project: ConstructionProject = city.construction.request_upgrade(garden.id, ConstructionProject.REQUESTED_BY_HOUSEHOLD, family.id)
	_check(project != null, "the garden's upgrade is under way")
	if project == null:
		return
	var rest: float = 0.0
	for farm: Building in others:
		rest += FamilyInitiative.get_building_output(city, farm)
	var making: float = FamilyInitiative.get_working_output(city, TownInfluence.ACTIVITY_FOOD)
	var eats: float = maxf(1.0, float(city.get_food_consumption_for_population(city.get_total_population())))
	var cost: Dictionary = TownPetitions.get_calling_cost(city, calling_record(city, family))
	_check(making > rest + FamilyInitiative.get_building_output(city, garden) + 0.001, "the upgrade under way adds to what the town counts: %.3f" % making)
	_check(is_equal_approx(float(cost["after"]), rest / eats), "after: %.3f against the other farms' %.3f" % [float(cost["after"]), rest / eats])
	_check(is_equal_approx(float(cost["loss"]), (making - rest) / making), "lost: %.3f, the garden and its upgrade, against %.3f" % [float(cost["loss"]), (making - rest) / making])

# The only woodcutter, and no wood in store: leaving would leave the town short within the season.
func test_the_cost_says_when_a_good_would_run_short() -> void:
	var city: City = town()
	city.resources["wood"] = 0
	var cutter: Household = city.households[0]
	give(city, cutter, "woodcutter", Vector2i(57, 14))
	wants_calling(cutter, "muse")
	var record: Dictionary = calling_record(city, cutter)
	var use: float = FamilyInitiative.get_use(city, TownInfluence.ACTIVITY_WOOD, FamilyInitiative.SHORTAGE_HORIZON_DAYS)
	var cost: Dictionary = TownPetitions.get_calling_cost(city, record)
	_check(use > 0.0 and not bool(cost["covered"]), "with nothing in store and nothing made, wood runs short: use %.1f, %s" % [use, str(cost)])
	city.petitions.append(record)
	_check(card_lines(city).any(func(line: String) -> bool: return line.contains("run short within the season")), "the card says so: %s" % str(card_lines(city)))
	_check(DivergenceCheck.choose_wisely(city, record) == TownPetitions.NOT_NOW, "and the wise player says not now")

# A six-family town where `farms` families farm, the first wanting a carver's shop.
func farming_town(farms: int) -> City:
	var city: City = town()
	for index in range(farms):
		give(city, city.households[index], "farm", Vector2i(14 + 6 * index, 3))
	wants_calling(city.households[0], "muse")
	city.resources["food"] = 5000
	return city

func test_the_wise_player_reads_the_cost() -> void:
	var plenty: City = farming_town(5)
	var record: Dictionary = calling_record(plenty, plenty.households[0])
	var after: float = float(TownPetitions.get_calling_cost(plenty, record)["after"])
	_check(after >= 1.1, "five farms of six spare one: after %.2f" % after)
	_check(DivergenceCheck.choose_wisely(plenty, record) == TownPetitions.BUILD_IT, "the wise player builds when the town would still make 110%% of what it eats: %.2f" % after)
	var eats: float = maxf(1.0, float(plenty.get_food_consumption_for_population(plenty.get_total_population())))
	plenty.resources["food"] = int(eats * 29.0)
	_check(DivergenceCheck.choose_wisely(plenty, record) == TownPetitions.NOT_NOW, "but not while the store holds less than 30 days of food")
	var tight: City = farming_town(3)
	var tight_record: Dictionary = calling_record(tight, tight.households[0])
	var tight_after: float = float(TownPetitions.get_calling_cost(tight, tight_record)["after"])
	_check(tight_after < 1.1, "three farms of six can't spare one: after %.2f" % tight_after)
	_check(DivergenceCheck.choose_wisely(tight, tight_record) == TownPetitions.NOT_NOW, "the wise player says not now below 110%%: %.2f" % tight_after)
	tight.set_meta("no_calling_cost", true)
	_check(DivergenceCheck.choose_wisely(tight, tight_record) == TownPetitions.BUILD_IT, "with no_calling_cost it is FL1's rule: the store alone")

func test_no_calling_cost_restores_the_fl1_card() -> void:
	var with: City = food_town()
	var without: City = food_town()
	without.set_meta("no_calling_cost", true)
	for city: City in [with, without]:
		# The food line alone: the tools line (on by default since 2026-12-14) rides on the same cost.
		city.set_meta(SprintDefaults.get_off_meta(ToolOutlook.CALLING_COST_META), true)
		city.petitions.append(calling_record(city, city.households[0]))
	_check(card_lines(with).size() == card_lines(without).size() + 1, "no_calling_cost leaves the cost line out: %s" % str(card_lines(without)))
	_check(not card_lines(without).any(func(line: String) -> bool: return line.contains("less food")), "and the card is FL1's")

func test_what_waits_survives_a_save() -> void:
	var original: City = crowded_town()
	day(original, TownPetitions.MONTH_DAY)
	TownPetitions.on_settler_blocked(original)
	var loaded: City = GameState.restore_city(GameState.capture_city(original))
	_check(loaded.petition_recent == original.petition_recent, "the settler waiting for the council comes back with the save")
	for city: City in [original, loaded]:
		wants_calling(city.households[0], "muse")
		wants_calling(city.households[1], "shield")
		day(city, SUMMER_COUNCIL_DAY)
	_check(loaded.petitions == original.petitions and kinds(loaded).has(TownPetitions.SETTLER), "and the loaded town's council brings what the original's does: %s" % str(kinds(loaded)))
	var reloaded: City = GameState.restore_city(GameState.capture_city(original))
	_check(reloaded.petitions == original.petitions, "petitions brought to a council keep their mark through a save")
	var farming: City = food_town()
	farming.petitions.append(calling_record(farming, farming.households[0]))
	var farming_loaded: City = GameState.restore_city(GameState.capture_city(farming))
	# Comparison metas are not saved; the test's own is set again.
	farming_loaded.set_meta("economy_no_proficiency_effects", true)
	_check(card_lines(farming_loaded) == card_lines(farming), "a loaded game shows the same calling card: %s against %s" % [str(card_lines(farming_loaded)), str(card_lines(farming))])

func _check(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error(message)
