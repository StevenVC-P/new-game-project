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
	test_unanswered_town_plays_as_before(["no_calling_cost"])
	test_a_saved_town_plays_on_with_its_petitions()
	test_a_family_asks_for_a_commons()
	test_a_commons_refused_or_left_to_lapse()
	test_no_commons_petition_with_commissions_off()
	test_a_commons_petition_survives_a_save()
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

# When they come to be asked about, tests/fl3_newcomers_validation.gd.
func ask(city: City, kind: String, household_id: int) -> void:
	TownPetitions.open(city, {"kind": kind, "household": household_id}, city.construction.day)

func test_newcomers_ask_to_stay() -> void:
	var city: City = town()
	var newcomer: Household = city.households.back()
	var pool: int = int(city.resources["regional_migrant_families"])
	var families: int = city.households.size()
	ask(city, TownPetitions.NEWCOMER, newcomer.id)
	_check(city.petitions.size() == 1 and str(city.petitions[0]["kind"]) == TownPetitions.NEWCOMER, "a newcomer asks to stay")
	_check("\n".join(TownPetitions.describe(city, city.petitions[0], city.get_household_by_id(int(city.petitions[0]["household"])))["lines"]).contains("%d live here" % city.get_total_population()), "its card says how many the town feeds, and how many live there")
	TownPetitions.answer(city, int(city.petitions[0]["id"]), TownPetitions.TURN_AWAY)
	_check(city.households.size() == families - 1 and not city.households.has(newcomer), "turned away, it leaves at once")
	_check(int(city.resources["regional_migrant_families"]) == mini(HouseholdMigration.POOL_MAX_FAMILIES, pool + 1), "back to the region's families looking for a home")
	var welcomed: City = town()
	var guest: Household = welcomed.households.back()
	var content: int = guest.contentment
	ask(welcomed, TownPetitions.NEWCOMER, guest.id)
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
	# A town that doesn't feed itself says whether open ground would feed the newcomers (OpenFields).
	var hungry: City = town()
	hungry.logistics.ensure_ready()
	var hopeful: Household = hungry.households.back()
	var plea: Dictionary = {"kind": TownPetitions.NEWCOMER, "household": hopeful.id}
	hungry.resources["food"] = 40 * hungry.get_food_consumption_for_population(hungry.get_total_population())
	var ground: int = OpenFields.feeds(hungry, hopeful)
	var said: String = " ".join(TownPetitions.describe(hungry, plea, hopeful)["lines"])
	_check(FamilyInitiative.get_food_ratio(hungry) < 1.0 and ground > hopeful.total_population and said.contains("feed about %d. Working it" % ground), "the card says what open ground would feed (%d): %s" % [ground, said])
	_check(not TownRule.lets_in(hungry, {"welcome": "fed"}, plea), "with 40 days in store there is no time for a harvest, so a careful ruler refuses")
	hungry.resources["food"] = 200 * hungry.get_food_consumption_for_population(hungry.get_total_population())
	_check(TownRule.lets_in(hungry, {"welcome": "fed"}, plea), "with 200 days in store the newcomers can break their own field")
	# Reading the card changes nothing a save holds.
	var live: City = town()
	var guest_two: Household = live.households.back()
	workplace(live, "toolmaker", guest_two)
	guest_two.set_values(values_of("steady", "lavish"))
	ask(live, TownPetitions.NEWCOMER, guest_two.id)
	var before: String = JSON.stringify(GameState.capture_city(live))
	TownPetitions.get_cards(live)
	TownPetitions.get_reading(live, live.petitions[0])
	TownPetitions.get_cards(live)
	var after: Dictionary = GameState.capture_city(live)
	var was: Dictionary = JSON.parse_string(before)
	var differs: Array = after.keys().filter(func(key: Variant) -> bool: return JSON.stringify(after[key]) != JSON.stringify(was.get(str(key))) and JSON.stringify(JSON.parse_string(JSON.stringify(after[key]))) != JSON.stringify(was.get(str(key))))
	_check(JSON.stringify(after) == before, "reading the newcomer card leaves the saved town identical, but for %s" % str(differs))

# How it waits for the council: town_petitions_fl2_validation.gd.
func test_settlers_ask_for_a_home() -> void:
	var city: City = town()
	TownPetitions.open(city, TownPetitions.find_settler(city, city.construction.day), city.construction.day)
	_check(city.petitions.size() == 1 and str(city.petitions[0]["kind"]) == TownPetitions.SETTLER, "a family that would settle asks for a home")
	_check(TownPetitions.find_settler(city, city.construction.day + 1).is_empty(), "one settler petition at a time")
	var homes: int = city.construction.projects.filter(func(p: ConstructionProject) -> bool: return p.is_home()).size()
	_check(TownPetitions.answer(city, int(city.petitions[0]["id"]), TownPetitions.BUILD_HOME), "the answer is taken without a family to name")
	var built: int = city.construction.projects.filter(func(p: ConstructionProject) -> bool: return p.is_home()).size()
	_check(built == homes + 1 or int(city.petition_counts.get("settler:no_room", 0)) == 1, "a home for newcomers is planned: %d -> %d" % [homes, built])
	var lapsing: City = town()
	TownPetitions.open(lapsing, TownPetitions.find_settler(lapsing, lapsing.construction.day), lapsing.construction.day)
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

# The families say what they would put first and why, and the player can settle it there.
func test_what_is_said(city: City) -> void:
	for household: Household in city.households:
		household.value_strengths = {"communal_labor": 2}
	city._notes.erase(CouncilVoices.HEARD)
	var before: PackedByteArray = var_to_bytes([city.influence.priority, city.influence.swayed, city.record])
	var voices: Array = CouncilVoices.get_voices(city)
	_check(voices.size() >= 1 and voices.size() <= CouncilVoices.MOST and voices.any(func(voice: Dictionary) -> bool: return voice["priority"] == CommunityPriority.COOPERATION and voice["reason"] == "it values working together"), "families who value working together say so: %s" % str(voices.map(func(voice: Dictionary) -> String: return "%s %s" % [voice["priority"], voice["reason"]])))
	_check(CouncilVoices.get_lines(city).any(func(line: String) -> bool: return line.contains("for working together")), "in words: %s" % " / ".join(CouncilVoices.get_lines(city)))
	_check(CouncilVoices.get_buttons(city).all(func(button: Dictionary) -> bool: return button["action"]["action"] == "set_priority" and str(button["detail"]).contains(" for, ") and str(button["detail"]).begins_with(CouncilVoices.PRICES[button["action"]["priority"]])), "each with what it costs and how many are for it")
	_check(before == var_to_bytes([city.influence.priority, city.influence.swayed, city.record]), "hearing them changes nothing")

func test_a_council_sits_each_season() -> void:
	var city: City = town()
	# Tools in store, so no family's petition for tool work opens beside the council.
	city.resources["tools"] = 1000
	city.construction.day = 5
	TownPetitions.advance_day(city)
	_check(not TownPetitions.is_council_open(city), "no council on the town's first days")
	var opened: int = city.decisions_opened
	city.construction.day = 3 * Calendar.DAYS_PER_MONTH + 1
	TownPetitions.advance_day(city)
	_check(TownPetitions.is_council_open(city) and city.decisions_opened == opened + 1, "the summer council sits")
	test_what_is_said(city)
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

# And with the meta no_calling_cost.
func test_unanswered_town_plays_as_before(metas: Array = []) -> void:
	var with: City = town()
	var without: City = town()
	without.set_meta("no_petitions", true)
	for city: City in [with, without]:
		# The town must go hungry for relief to be asked for; with essentials first it feeds itself.
		city.set_meta("no_essentials_first", true)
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

# --- Commons (C2b, TownCommissions) ----------------------------------------------------------------

const HOMES_AT: Array[Vector2i] = [Vector2i(24, 26), Vector2i(26, 26), Vector2i(24, 28), Vector2i(26, 28)]
const SUMMER_COUNCIL: int = 3 * 30 + 1

# A town with four homes and commissions on (or off); its food all lies in the open (no storehouse).
func commons_town(on: bool = true) -> City:
	var city: City = town()
	city.set_meta("economy_no_proficiency_effects", true)
	if on:
		city.set_meta(TownCommissions.META, true)
	city.logistics.ensure_ready()
	for index in range(HOMES_AT.size()):
		var house: Building = Building.new(-1, Building.BUILDING_HOUSE, HOMES_AT[index], Vector2i.ONE)
		city.add_building(house, city.households[index])
		city.construction.set_occupied([HOMES_AT[index]] as Array[Vector2i], true)
	city.logistics.ensure_ready()
	TownFood.reconcile(city)
	return city

# The summer council sits and gathers what families bring; the commons petition, or {}.
func sit_council(city: City) -> Dictionary:
	city.construction.day = 5
	TownPetitions.advance_day(city)
	city.construction.day = SUMMER_COUNCIL
	TownCommissions.advance_day(city)
	TownPetitions.advance_day(city)
	for record: Dictionary in city.petitions:
		if str(record["kind"]) == TownPetitions.COMMONS:
			return record
	return {}

func trust_of(household: Household) -> float:
	return float(household.trust) + household.trust_progress

# Food lies in the open with nothing under a roof: at the council a family asks for a storehouse near
# its home. "Commission it" opens the commission there, the family's own; the next day a family sites
# it within reach of the asker's home, and its card names who asked.
func test_a_family_asks_for_a_commons() -> void:
	var city: City = commons_town()
	var petition: Dictionary = sit_council(city)
	_check(not petition.is_empty() and str(petition["work"]) == Building.BUILDING_STOREHOUSE and bool(petition.get("council", false)), "the council brings a family's ask for a storehouse: %s" % str(city.petitions))
	if petition.is_empty():
		return
	_check(str(petition["why"]).contains("lies in the open"), "with the reading behind it: %s" % str(petition["why"]))
	var asker: Household = city.get_household_by_id(int(petition["household"]))
	_check(asker != null and asker.residence_building_id >= 0, "asked by a family with a home")
	var card: Dictionary = {}
	for candidate: Dictionary in TownPetitions.get_cards(city):
		if str(candidate["title"]).contains("asks for a storehouse near its home"):
			card = candidate
	_check(not card.is_empty() and (card["buttons"] as Array).size() == 2 and str(card["buttons"][0]["text"]) == "Commission it" and str(card["buttons"][1]["text"]) == "Not now", "its card offers Commission it and Not now: %s" % str(card))
	_check(TownPetitions.find_commons(city, city.construction.day).is_empty(), "one commons petition at a time")
	var trust: float = trust_of(asker)
	_check(TownPetitions.answer(city, int(petition["id"]), TownPetitions.COMMISSION), "Commission it is an answer")
	_check(is_equal_approx(trust_of(asker) - trust, 0.5), "the family thinks better of the town for it")
	_check(city.commissions.size() == 1, "a commission is opened")
	if city.commissions.is_empty():
		return
	var record: Dictionary = city.commissions[0]
	_check(str(record["area"]) == TownCommissions.NEAR and str(record["source"]) == TownCommissions.SOURCE_PETITION and int(record["household"]) == asker.id, "near the family, asked for by it: %s" % str(record))
	city.tick()
	_check(str(record["state"]) == TownCommissions.BUILDING, "a family sites it the next day: %s" % str(record))
	var home: Vector2i = city.logistics.get_home_tile(asker)
	_check(Vector2(record["site"]).distance_to(Vector2(home)) <= EconomyBalance.COMMISSION_NEAR_RADIUS + 0.01, "within reach of the asker's home: %s from %s" % [str(record["site"]), str(home)])
	var text: String = TownCommissions.describe(city, record)
	_check(text.begins_with("Storehouse (asked for by %s; area: near %s)." % [city.get_household_label(asker.id), city.get_household_label(asker.id)]), "the card names who asked and where: %s" % text)
	_check(TownCommissions.get_council_lines(city).any(func(line: String) -> bool: return line.begins_with("Commissioned: storehouse being built")), "and the council lists it")

# "Not now" costs a little trust and commissions nothing; one left unanswered lapses and changes nothing.
func test_a_commons_refused_or_left_to_lapse() -> void:
	var city: City = commons_town()
	var petition: Dictionary = sit_council(city)
	if petition.is_empty():
		_check(false, "a commons petition to refuse")
		return
	var asker: Household = city.get_household_by_id(int(petition["household"]))
	var trust: float = trust_of(asker)
	TownPetitions.answer(city, int(petition["id"]), TownPetitions.NOT_NOW)
	_check(is_equal_approx(trust_of(asker) - trust, -0.25) and city.commissions.is_empty(), "not now: a little trust lost, nothing commissioned")
	_check(TownPetitions.find_commons(city, city.construction.day).is_empty() or int(TownPetitions.find_commons(city, city.construction.day)["household"]) != asker.id, "and the family doesn't ask again soon")
	var lapsing: City = commons_town()
	var left: Dictionary = sit_council(lapsing)
	if left.is_empty():
		_check(false, "a commons petition to leave")
		return
	lapsing.construction.day += EconomyBalance.PETITION_EXPIRY_DAYS
	TownPetitions.advance_day(lapsing)
	_check(not TownPetitions.has_open(lapsing, TownPetitions.COMMONS) and int(lapsing.petition_counts.get("commons:lapsed", 0)) == 1 and lapsing.commissions.is_empty(), "unanswered, it lapses and nothing is commissioned: %s" % str(lapsing.petition_counts))

# With commissions off no family asks for a commons, whatever the town's readings.
func test_no_commons_petition_with_commissions_off() -> void:
	var city: City = commons_town(false)
	_check(sit_council(city).is_empty() and TownPetitions.find_commons(city, city.construction.day).is_empty() and TownCommissions.get_needs(city).is_empty(), "off, no commons petition: %s" % str(city.petitions))
	_check(not TownCommissions.get_council_lines(city).any(func(line: String) -> bool: return line.contains("under a roof")), "and no commons lines at the council")
	var on: City = commons_town()
	sit_council(on)
	_check(TownCommissions.get_council_lines(on).any(func(line: String) -> bool: return line.begins_with("Food under a roof: 0%")), "on, the council reads the food under a roof")

# A town saved while a commons petition stands, loaded, answered the same in both and played on, plays
# as the original; a commission whose asking family has left closes.
func test_a_commons_petition_survives_a_save() -> void:
	var original: City = commons_town()
	var petition: Dictionary = sit_council(original)
	if petition.is_empty():
		_check(false, "a commons petition to save")
		return
	var loaded: City = GameState.restore_city(GameState.capture_city(original))
	loaded.set_meta("economy_no_proficiency_effects", true)
	_check(loaded.petitions == original.petitions, "the petition comes back")
	for city: City in [original, loaded]:
		TownPetitions.answer(city, int(petition["id"]), TownPetitions.COMMISSION)
		for _day in range(30):
			city.tick()
	_check(GameState.capture_city(loaded) == GameState.capture_city(original), "and the loaded town plays on exactly as the original")
	var gone: City = commons_town()
	var asked: Dictionary = sit_council(gone)
	if asked.is_empty():
		return
	TownPetitions.answer(gone, int(asked["id"]), TownPetitions.COMMISSION)
	gone.households.erase(gone.get_household_by_id(int(asked["household"])))
	gone.construction.day += 1
	TownCommissions.advance_day(gone)
	_check(not gone.commissions.is_empty() and str(gone.commissions[0]["state"]) == TownCommissions.CANCELLED and TownCommissions.get_stage_text(gone, gone.commissions[0]).begins_with("Closed: the family that asked for it has gone"), "a commission whose family has left closes: %s" % str(gone.commissions))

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
