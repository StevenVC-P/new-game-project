extends SceneTree

# Petitions and councils (TownPetitions, docs/FAMILIES_LEAD_PLAY.md; owner, 2026-11-21): where
# families lead, a family in danger asks for food, a family with nowhere to build asks for land, the
# town lacking something essential is offered a family to take it up, and a newcomer asks to stay;
# each answer acts through the town's own systems and is remembered; unanswered petitions lapse and
# change nothing, so a town no one answers plays as it did before; the pace is governed; a council
# sits each season; and petitions survive a save.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_relief_is_asked_and_given()
	test_relief_refused_is_remembered()
	test_unanswered_petitions_lapse_and_change_nothing()
	test_the_pace_is_governed()
	test_backing_pulls_a_family_to_the_work()
	test_newcomers_ask_to_stay()
	test_newcomer_card_shows_work_and_values()
	test_get_fit()
	test_settlers_ask_for_a_home()
	test_a_calling_is_built_for_the_family()
	test_a_council_sits_each_season()
	test_only_where_families_lead()
	test_cards_offer_the_answers()
	test_petitions_survive_a_save()
	test_unanswered_town_plays_as_before()
	test_unanswered_town_plays_as_before(["fl1_petition_pacing", "no_calling_cost"])
	test_a_saved_town_plays_on_with_its_petitions()
	if failure_count > 0:
		push_error("Town petitions validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Town petitions validation passed.")
	quit()

func town() -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.social.set_enabled(true)
	city.resources["wood"] = 500
	TownCompact.set_preset(city, "shared")
	return city

# The day of the week relief is looked for, at least `after`.
func relief_day(after: int) -> int:
	var day: int = after
	while day % 7 != TownPetitions.RELIEF_WEEKDAY or day % Calendar.DAYS_PER_MONTH == TownPetitions.MONTH_DAY:
		day += 1
	return day

func in_danger(city: City, household: Household) -> void:
	household.short_days_this_month = EconomyBalance.DANGER_SHORT_DAYS
	TownLedger.set_share(household, "food", 0)

func open_relief(city: City, day: int = 10) -> Dictionary:
	in_danger(city, city.households[0])
	city.construction.day = relief_day(day)
	TownPetitions.advance_day(city)
	return city.petitions[0] if not city.petitions.is_empty() else {}

func test_relief_is_asked_and_given() -> void:
	var city: City = town()
	var asker: Household = city.households[0]
	var record: Dictionary = open_relief(city)
	_check(str(record.get("kind", "")) == TownPetitions.RELIEF and int(record.get("household", -1)) == asker.id, "a family in danger asks for food: %s" % str(record))
	if record.is_empty():
		return
	var community: int = TownLedger.get_community(city, "food")
	var trust: float = asker.trust + asker.trust_progress
	var memories: int = asker.memories.size()
	_check(TownPetitions.answer(city, int(record["id"]), TownPetitions.GIVE), "the answer is taken")
	_check(TownLedger.get_share(asker, "food") == int(record["amount"]), "giving makes the food the family's own: %d of %d" % [TownLedger.get_share(asker, "food"), int(record["amount"])])
	_check(TownLedger.get_community(city, "food") == community - int(record["amount"]), "the community holds that much less")
	_check(asker.trust + asker.trust_progress > trust, "the family trusts the gathering more")
	_check(asker.memories.size() == memories + 1, "the family remembers it")
	_check(city.petitions.is_empty() and int(city.petition_counts.get("relief:give", 0)) == 1, "the petition is answered and counted")
	_check(not TownPetitions.answer(city, int(record["id"]), TownPetitions.GIVE), "an answered petition can't be answered again")

func test_relief_refused_is_remembered() -> void:
	var city: City = town()
	var asker: Household = city.households[0]
	var record: Dictionary = open_relief(city)
	if record.is_empty():
		_check(false, "a relief petition should open")
		return
	var trust: float = asker.trust + asker.trust_progress
	TownPetitions.answer(city, int(record["id"]), TownPetitions.REFUSE)
	_check(TownLedger.get_share(asker, "food") == 0, "refused, the family gets nothing")
	_check(asker.trust + asker.trust_progress < trust, "and trusts the gathering less")
	_check(str(asker.memories.back()["kind"]) == "food_refused", "and remembers the refusal")

func test_unanswered_petitions_lapse_and_change_nothing() -> void:
	var city: City = town()
	var asker: Household = city.households[0]
	var record: Dictionary = open_relief(city)
	if record.is_empty():
		_check(false, "a relief petition should open")
		return
	var trust: float = asker.trust + asker.trust_progress
	var memories: int = asker.memories.size()
	city.construction.day = int(record["day"]) + EconomyBalance.PETITION_EXPIRY_DAYS - 1
	TownPetitions.advance_day(city)
	_check(city.petitions.size() == 1, "a petition stands until it lapses")
	city.construction.day = int(record["day"]) + EconomyBalance.PETITION_EXPIRY_DAYS
	TownPetitions.advance_day(city)
	_check(city.petitions.is_empty() and int(city.petition_counts.get("relief:lapsed", 0)) == 1, "then lapses")
	_check(TownLedger.get_share(asker, "food") == 0 and asker.trust + asker.trust_progress == trust and asker.memories.size() == memories, "a lapsed petition gives nothing and leaves no mark")

func test_the_pace_is_governed() -> void:
	var city: City = town()
	var first: Dictionary = open_relief(city)
	in_danger(city, city.households[1])
	city.construction.day = relief_day(int(first["day"]) + 1)
	TownPetitions.advance_day(city)
	_check(city.petitions.size() == 1, "no new petition before the gap: %d open" % city.petitions.size())
	city.construction.day = relief_day(int(first["day"]) + EconomyBalance.PETITION_MIN_GAP_DAYS)
	TownPetitions.advance_day(city)
	_check(city.petitions.size() == 1 and int(city.petitions[0]["household"]) == city.households[1].id, "after the gap the next family's petition opens (the first lapsed): %s" % str(city.petitions))
	# Never more than PETITION_MAX_OPEN at once, however many families are in danger.
	for household: Household in city.households:
		in_danger(city, household)
	city.petition_recent.clear()
	for step in range(3):
		city.petition_last_day = -1
		city.construction.day = relief_day(city.construction.day + 1)
		TownPetitions.advance_day(city)
	_check(city.petitions.size() == EconomyBalance.PETITION_MAX_OPEN, "at most %d open at once: %d" % [EconomyBalance.PETITION_MAX_OPEN, city.petitions.size()])
	city.petitions.clear()
	city.petition_last_day = -1
	in_danger(city, city.households[0])
	city.construction.day = relief_day(city.construction.day + 1)
	TownPetitions.advance_day(city)
	_check(not city.petitions.any(func(r: Dictionary) -> bool: return int(r["household"]) == city.households[0].id), "a family doesn't ask again soon after")

func test_backing_pulls_a_family_to_the_work() -> void:
	var city: City = town()
	var family: Household = city.households[0]
	city.petitions.append({"id": 1, "kind": TownPetitions.WORK, "household": family.id, "activity": TownInfluence.ACTIVITY_TOOLS, "day": city.construction.day})
	_check(TownPetitions.answer(city, 1, TownPetitions.BACK), "backing is an answer")
	_check(family.backed_activity == TownInfluence.ACTIVITY_TOOLS and family.backed_until == city.construction.day + EconomyBalance.BACKED_DAYS, "the family is backed in tool-making")
	var terms: Array = []
	TownPetitions.add_backed_term(city, family, "toolmaker", terms)
	_check(terms.size() == 1 and float(terms[0]["weight"]) == TownPetitions.BACKED_WEIGHT, "it weighs the town's backing in its choice of tool work")
	var other: Array = []
	TownPetitions.add_backed_term(city, family, "farm", other)
	_check(other.is_empty(), "and only for that work")
	_check(TownPetitions.is_backed_elsewhere(city, family, FamilyInitiative.get_holding(city, family)), "a backed family has a reason to look at its work now")
	_check(OccupationReview.is_urgent([OccupationReview.BACKED]), "a reason that doesn't wait for its year")
	city.construction.day = family.backed_until + 1
	TownPetitions.clear_backing(city, city.construction.day)
	_check(family.backed_activity == "", "the backing ends when it runs out")

# As they arrive, FL2's newcomers (FL3 has them wait for the council: tests/fl3_newcomers_validation.gd).
func test_newcomers_ask_to_stay() -> void:
	var city: City = town()
	city.set_meta("fl1_newcomers_on_arrival", true)
	var newcomer: Household = city.households.back()
	var pool: int = int(city.resources["regional_migrant_families"])
	var families: int = city.households.size()
	TownPetitions.on_arrival(city, newcomer)
	_check(city.petitions.size() == 1 and str(city.petitions[0]["kind"]) == TownPetitions.NEWCOMER, "a newcomer asks to stay")
	TownPetitions.answer(city, int(city.petitions[0]["id"]), TownPetitions.TURN_AWAY)
	_check(city.households.size() == families - 1 and not city.households.has(newcomer), "turned away, it leaves at once")
	_check(int(city.resources["regional_migrant_families"]) == mini(HouseholdMigration.POOL_MAX_FAMILIES, pool + 1), "back to the region's families looking for a home")
	var welcomed: City = town()
	welcomed.set_meta("fl1_newcomers_on_arrival", true)
	var guest: Household = welcomed.households.back()
	var content: int = guest.contentment
	welcomed.petition_last_day = -1
	TownPetitions.on_arrival(welcomed, guest)
	TownPetitions.answer(welcomed, int(welcomed.petitions[0]["id"]), TownPetitions.WELCOME)
	_check(welcomed.households.has(guest) and guest.contentment == mini(EconomyBalance.MAX_CONTENTMENT, content + 1), "welcomed, it stays and is content")

# CultureValues.get_fit: the one definition of shared and clashing (POL1e, POL1f).
func test_get_fit() -> void:
	var held: Dictionary = {"steady": 2, "lavish": 1, "devout": 3, "festive": 0}
	# Ten others: widely held means 4 or more of them (a third) and at least 2.
	var counts: Dictionary = {"steady": 6, "thrifty": 5, "devout": 3, "austere": 9, "sharing": 4}
	var fit: Dictionary = CultureValues.get_fit(held, counts, 10)
	_check(fit["shared"] == ["steady"], "shared are the held values widely held: %s" % str(fit["shared"]))
	_check(fit["clashing"] == ["lavish"] and fit["against"] == ["thrifty"], "lavish clashes with the town's thrift: %s" % str(fit["clashing"]))
	_check(not (fit["clashing"] as Array).has("festive"), "a value at strength 0 is not held, so it can't clash (austere is widely held)")
	_check(absf(float(fit["fit"]) - 1.0 / 3.0) < 0.0001, "fit is shared over held (strength 0 left out): %s" % str(fit["fit"]))
	_check(not (fit["shared"] as Array).has("devout") and not (fit["clashing"] as Array).has("devout"), "devout, held by 3 of 10, is neither shared nor clashing")
	# The exclusive groups: three-way lineage rules and pairs alike.
	var line: Dictionary = CultureValues.get_fit({"mothers_line": 1}, {"fathers_line": 5}, 6)
	_check(line["clashing"] == ["mothers_line"], "a lineage rule clashes with another of its three-way group")
	_check((CultureValues.get_fit({"steady": 1}, {"surging": 5}, 6)["clashing"] as Array) == ["steady"], "steady against surging")
	# Small town: fewer than 2 others, nothing is widely held.
	var one: Dictionary = CultureValues.get_fit({"steady": 1, "lavish": 1}, {"steady": 1, "thrifty": 1}, 1)
	_check((one["shared"] as Array).is_empty() and (one["clashing"] as Array).is_empty() and float(one["fit"]) == 0.0, "one other household makes no town's ways")
	var two: Dictionary = CultureValues.get_fit({"steady": 1, "lavish": 1}, {"steady": 2, "thrifty": 2}, 2)
	_check(two["shared"] == ["steady"] and two["clashing"] == ["lavish"], "two others are enough")
	# No held values.
	var none: Dictionary = CultureValues.get_fit({}, counts, 10)
	_check(float(none["fit"]) == 0.0 and (none["shared"] as Array).is_empty(), "nothing held, fit 0")

# POL1e: the newcomer's card shows what the family brings that the town lacks and how its values
# fit the town's, and reading it changes nothing a save holds.
func workplace(city: City, type: String, household: Household) -> void:
	var building: Building = Building.new(-1, type, Vector2i(2, 2), Vector2i(2, 2))
	building.assigned_household_id = household.id
	city.buildings.append(building)

func values_of(ethic: String, risk: String, faith: String = "") -> Dictionary:
	var profile: Dictionary = {CultureValues.CATEGORY_WORK_ETHIC: [ethic], CultureValues.CATEGORY_WEALTH: [risk]}
	if faith != "":
		profile[CultureValues.CATEGORY_FAITH] = [faith]
	return profile

func test_newcomer_card_shows_work_and_values() -> void:
	var city: City = town()
	var newcomer: Household = city.households.back()
	var others: Array[Household] = city.households.filter(func(h: Household) -> bool: return h != newcomer)
	for other: Household in others:
		other.set_values(values_of("steady", "thrifty"))
		workplace(city, "farm", other)
	others[0].set_values(values_of("steady", "thrifty", "devout"))
	newcomer.set_values(values_of("steady", "lavish", "devout"))
	var record: Dictionary = {"kind": TownPetitions.NEWCOMER, "household": newcomer.id}
	# A family of a trade nobody makes: toolmakers the town lacks.
	workplace(city, "toolmaker", newcomer)
	var reading: Dictionary = TownPetitions.get_reading(city, record)
	_check(str((reading["brings"] as Dictionary).get("how", "")) == "none" and str(reading["brings"]["activity"]) == TownInfluence.ACTIVITY_TOOLS and str(reading["brings"]["from"]) == "work", "a newcomer of a missing trade brings it: %s" % str(reading["brings"]))
	_check(reading["shared"] == ["steady"], "it shares the town's steadiness, not a faith one family holds: %s" % str(reading["shared"]))
	_check(reading["clashing"] == ["lavish"] and reading["town_values"] == ["thrifty"], "its lavishness clashes with the town's thrift: %s / %s" % [str(reading["clashing"]), str(reading["town_values"])])
	var text: String = "
".join(TownPetitions.describe(city, record, newcomer)["lines"])
	_check(text.contains("They make tools; no other family does.") and text.contains("Like the town, they are steady.") and text.contains("Where the town is thrifty, they are lavish."), "the card says so: " + text)
	# One other toolmaker: still scarce. Two: not a lack, so it isn't listed.
	workplace(city, "toolmaker", others[0])
	_check(str(TownPetitions.get_reading(city, record)["brings"].get("how", "")) == "only one", "one other family at it reads 'only one'")
	_check(TownPetitions.describe(city, record, newcomer)["lines"].any(func(l: String) -> bool: return l.contains("only one other family does")), "the card says only one")
	workplace(city, "toolmaker", others[1])
	_check((TownPetitions.get_reading(city, record)["brings"] as Dictionary).is_empty(), "a duplicate trade is not listed")
	_check(not "
".join(TownPetitions.describe(city, record, newcomer)["lines"]).contains("other family does"), "the card leaves it out")
	# One family with two workplaces counts once.
	var twice: City = town()
	var guest: Household = twice.households.back()
	workplace(twice, "toolmaker", guest)
	workplace(twice, "toolmaker", twice.households[0])
	workplace(twice, "toolmaker", twice.households[0])
	_check(str(TownPetitions.get_reading(twice, {"kind": TownPetitions.NEWCOMER, "household": guest.id})["brings"].get("how", "")) == "only one", "a family with two workplaces is one family")
	# No work yet: its trade stands in for it.
	var idle: City = town()
	var farmer: Household = idle.households.back()
	farmer.family_trade = "farming"
	var trade_reading: Dictionary = TownPetitions.get_reading(idle, {"kind": TownPetitions.NEWCOMER, "household": farmer.id})
	_check(str(trade_reading["brings"].get("from", "")) == "trade" and str(trade_reading["brings"]["activity"]) == TownInfluence.ACTIVITY_FOOD and str(trade_reading["brings"]["how"]) == "none", "with no work, its trade is read: %s" % str(trade_reading["brings"]))
	farmer.family_trade = "general"
	_check((TownPetitions.get_reading(idle, {"kind": TownPetitions.NEWCOMER, "household": farmer.id})["brings"] as Dictionary).is_empty(), "a general trade brings nothing named")
	# Reading the card changes nothing a save holds.
	var live: City = town()
	live.set_meta("fl1_newcomers_on_arrival", true)
	var guest_two: Household = live.households.back()
	workplace(live, "toolmaker", guest_two)
	guest_two.set_values(values_of("steady", "lavish"))
	TownPetitions.on_arrival(live, guest_two)
	var before: String = JSON.stringify(GameState.capture_city(live))
	TownPetitions.get_cards(live)
	TownPetitions.get_reading(live, live.petitions[0])
	TownPetitions.get_cards(live)
	_check(JSON.stringify(GameState.capture_city(live)) == before, "reading the newcomer card leaves the saved town identical")

# As they arise, FL1's pacing (with FL2's, a settler waits for the council: town_petitions_fl2_validation.gd).
func test_settlers_ask_for_a_home() -> void:
	var city: City = town()
	city.set_meta("fl1_petition_pacing", true)
	TownPetitions.on_settler_blocked(city)
	_check(city.petitions.size() == 1 and str(city.petitions[0]["kind"]) == TownPetitions.SETTLER, "a family that would settle asks for a home")
	city.petition_last_day = -1
	TownPetitions.on_settler_blocked(city)
	_check(city.petitions.size() == 1, "one settler petition at a time")
	var homes: int = city.construction.projects.filter(func(p: ConstructionProject) -> bool: return p.is_home()).size()
	_check(TownPetitions.answer(city, int(city.petitions[0]["id"]), TownPetitions.BUILD_HOME), "the answer is taken without a family to name")
	var built: int = city.construction.projects.filter(func(p: ConstructionProject) -> bool: return p.is_home()).size()
	_check(built == homes + 1 or int(city.petition_counts.get("settler:no_room", 0)) == 1, "a home for newcomers is planned: %d -> %d" % [homes, built])
	var lapsing: City = town()
	lapsing.set_meta("fl1_petition_pacing", true)
	TownPetitions.on_settler_blocked(lapsing)
	lapsing.construction.day += EconomyBalance.PETITION_EXPIRY_DAYS
	TownPetitions.advance_day(lapsing)
	_check(lapsing.petitions.is_empty() and int(lapsing.petition_counts.get("settler:lapsed", 0)) == 1, "a settler petition lapses like any other")

func test_a_calling_is_built_for_the_family() -> void:
	var city: City = town()
	var family: Household = city.households[0]
	city.petitions.append({"id": 1, "kind": TownPetitions.CALLING, "household": family.id, "building": "carver", "day": city.construction.day})
	_check(TownPetitions.answer(city, 1, TownPetitions.BUILD_IT), "building it is an answer")
	var project: ConstructionProject = null
	for candidate: ConstructionProject in city.construction.projects:
		if candidate.building_type == "carver":
			project = candidate
	_check(project != null or int(city.petition_counts.get("calling:no_site", 0)) == 1, "a carver's shop is planned")
	if project != null:
		_check(project.claimant_household_id == family.id, "with the family that asked to work it")
	_check(TownPetitions.can_run(city, "carver") and not TownPetitions.can_run(city, "stonecutter"), "a stonecutter waits for a quarry")

func test_a_council_sits_each_season() -> void:
	var city: City = town()
	city.construction.day = 5
	TownPetitions.advance_day(city)
	_check(not TownPetitions.is_council_open(city), "no council on the town's first days")
	var opened: int = city.decisions_opened
	city.construction.day = 3 * Calendar.DAYS_PER_MONTH + 1
	TownPetitions.advance_day(city)
	_check(TownPetitions.is_council_open(city) and city.decisions_opened == opened + 1, "the summer council sits")
	TownPetitions.close_council(city)
	_check(not TownPetitions.is_council_open(city) and int(city.petition_counts.get("council:held", 0)) == 1, "and rises when the player is done")
	city.construction.day = 6 * Calendar.DAYS_PER_MONTH + 1
	TownPetitions.advance_day(city)
	city.construction.day += EconomyBalance.COUNCIL_DAYS
	TownPetitions.advance_day(city)
	_check(not TownPetitions.is_council_open(city) and int(city.petition_counts.get("council:lapsed", 0)) == 1, "a council no one attends rises on its own")

func test_only_where_families_lead() -> void:
	var city: City = ConstructionTest.make_city()
	TownCompact.set_preset(city, "shared")
	in_danger(city, city.households[0])
	city.construction.day = relief_day(10)
	TownPetitions.advance_day(city)
	_check(city.petitions.is_empty(), "a town the player builds has no petitions")
	var off: City = town()
	off.set_meta("no_petitions", true)
	in_danger(off, off.households[0])
	off.construction.day = relief_day(10)
	TownPetitions.advance_day(off)
	_check(off.petitions.is_empty(), "the comparison meta switches them off")

func test_cards_offer_the_answers() -> void:
	var city: City = town()
	var record: Dictionary = open_relief(city)
	var cards: Array[Dictionary] = TownPetitions.get_cards(city)
	_check(cards.size() == 1 and (cards[0]["buttons"] as Array).size() == 2, "an open petition is a card with its two answers")
	if cards.is_empty():
		return
	var action: Dictionary = (cards[0]["buttons"] as Array)[0]["action"]
	_check(str(action["action"]) == "petition" and int(action["id"]) == int(record["id"]) and str(action["answer"]) == TownPetitions.GIVE, "its first button gives")
	var titles: Array = SidebarOverviewPage.get_attention(city).map(func(card: Dictionary) -> String: return str(card["title"]))
	_check(titles.has(cards[0]["title"]), "the card shows under Needs attention: %s" % str(titles))

func test_petitions_survive_a_save() -> void:
	var city: City = town()
	open_relief(city)
	city.households[1].backed_activity = TownInfluence.ACTIVITY_TOOLS
	city.households[1].backed_until = 400
	var data: Dictionary = GameState.capture_city(city)
	var loaded: City = GameState.restore_city(data)
	_check(loaded.petitions == city.petitions and loaded.petition_last_day == city.petition_last_day and loaded.decisions_opened == city.decisions_opened, "open petitions come back")
	var family: Household = loaded.get_household_by_id(city.households[1].id)
	_check(family != null and family.backed_activity == TownInfluence.ACTIVITY_TOOLS and family.backed_until == 400, "and so does a family's backing")

# The petition records and the counters that only watch them, left out of the comparison.
const WATCHING: Array[String] = ["petitions", "petition_next_id", "petition_last_day", "petition_counts", "petition_recent", "council_season", "council_day", "decisions_opened", "newcomers_waiting", "policies", "policy_unlocked", "policy_log", "founders_values", "policies_enabled"]

# Under FL2's pacing and, with the metas fl1_petition_pacing and no_calling_cost, FL1's.
func test_unanswered_town_plays_as_before(metas: Array = []) -> void:
	var with: City = town()
	var without: City = town()
	without.set_meta("no_petitions", true)
	for city: City in [with, without]:
		for meta: String in metas:
			city.set_meta(meta, true)
		city.resources["food"] = 400
		in_danger(city, city.households[0])
	# Every kind of petition is brought and left to lapse (relief arises on its own from the family in
	# danger; the rest are opened as the game would open them, the same days in both towns, where the
	# town without petitions ignores them).
	var brought: Dictionary = {
		50: {"kind": TownPetitions.NEWCOMER, "household": 1},
		90: {"kind": TownPetitions.LAND, "household": 2},
		130: {"kind": TownPetitions.WORK, "household": 0, "activity": TownInfluence.ACTIVITY_TOOLS},
		170: {"kind": TownPetitions.CALLING, "household": 1, "building": "carver"},
		205: {"kind": TownPetitions.SETTLER, "household": TownPetitions.NO_HOUSEHOLD},
	}
	for day in range(1, 241):
		for city: City in [with, without]:
			city.tick()
			if brought.has(day) and TownPetitions.is_on(city):
				var record: Dictionary = (brought[day] as Dictionary).duplicate()
				record["household"] = city.households[int(record["household"])].id if int(record["household"]) >= 0 else TownPetitions.NO_HOUSEHOLD
				TownPetitions.open(city, record, city.construction.day)
			if day % Calendar.DAYS_PER_MONTH == 0:
				city.advance_household_lifecycle_month()
	for kind: String in [TownPetitions.RELIEF, TownPetitions.NEWCOMER, TownPetitions.LAND, TownPetitions.WORK, TownPetitions.CALLING, TownPetitions.SETTLER, TownPetitions.COUNCIL]:
		_check(int(with.petition_counts.get(kind + ":" + TownPetitions.LAPSED, 0)) >= 1, "a %s petition lapsed in the compared town: %s" % [kind, str(with.petition_counts)])
	var a: Dictionary = strip(GameState.capture_city(with))
	var b: Dictionary = strip(GameState.capture_city(without))
	_check(a == b, "a town whose petitions lapse plays exactly as one without them %s" % str(metas))

# A town saved while a family is backed and a petition stands, loaded, and played on, plays as the
# town that was never saved.
func test_a_saved_town_plays_on_with_its_petitions() -> void:
	var original: City = town()
	original.petitions.append({"id": 1, "kind": TownPetitions.WORK, "household": original.households[0].id, "activity": TownInfluence.ACTIVITY_TOOLS, "day": original.construction.day})
	original.petition_next_id = 2
	TownPetitions.answer(original, 1, TownPetitions.BACK)
	in_danger(original, original.households[1])
	for day in range(1, 21):
		original.tick()
	var loaded: City = GameState.restore_city(GameState.capture_city(original))
	for day in range(21, 141):
		for city: City in [original, loaded]:
			city.tick()
			if day % Calendar.DAYS_PER_MONTH == 0:
				city.advance_household_lifecycle_month()
	_check(GameState.capture_city(loaded) == GameState.capture_city(original), "a loaded town with a backed family and its petitions plays on exactly as the original")

func strip(value: Variant) -> Variant:
	if value is Dictionary:
		var out: Dictionary = {}
		for key: Variant in value:
			if not WATCHING.has(str(key)):
				out[key] = strip(value[key])
		return out
	if value is Array:
		return (value as Array).map(func(item: Variant) -> Variant: return strip(item))
	return value

func _check(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error(message)
