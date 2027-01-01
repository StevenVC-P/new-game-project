extends SceneTree

# What a town lives by, its families come to believe (LivedBy): laws, the charter and who owns the workshops teach those
# who fare well under them, and turn those who go hungry against them.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_what_teaches", "test_good_years", "test_hungry_years", "test_a_broken_word", "test_no_family_is_made_a_zealot", "test_newcomers_lean", "test_beliefs_count", "test_the_quarters", "test_it_is_told", "test_the_card", "test_saves_and_off"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Lived by validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Lived by validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

func town(law: String = "bread_usual") -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.social.set_enabled(true)
	ProductLines.turn_on(city)
	city.set_meta(LivedBy.PART, true)
	TownLaws.turn_on(city)
	if law != "":
		city.laws["book"] = [{"id": law, "day": 0, "keeper": -1}]
	for household: Household in city.households:
		household.values = {}
		household.value_strengths = {}
		household.value_evidence = {}
		household.contentment = 2
		household.short_days_this_month = 0
	return city

func live(city: City, months: int, hungry_days: int = 0) -> void:
	for _month in range(months):
		city.construction.day += 30
		for household: Household in city.households:
			household.short_days_this_month = hungry_days
		LivedBy.advance_month(city)

func strength(city: City, value: String) -> int:
	return HouseholdCharacter.get_strength(city.households[0], value)

func test_what_teaches() -> bool:
	_check(LivedBy.get_lessons(town("")).is_empty(), "a town that lives by nothing teaches nothing")
	var city: City = town()
	var lessons: Array = LivedBy.get_lessons(city)
	_check(lessons.any(func(each: Dictionary) -> bool: return each["value"] == "sharing" and float(each["lean"]) > 0.0) and lessons.any(func(each: Dictionary) -> bool: return each["value"] == "acquisitive" and float(each["lean"]) < 0.0), "a bread law teaches sharing, and against taking: %s" % [lessons])
	_check(not lessons.any(func(each: Dictionary) -> bool: return each["value"] == "soil"), "but no one's calling")
	for law: String in TownLaws.LAWS:
		_check(not LivedBy.get_lessons(town(law)).is_empty(), "%s teaches something" % law)
	TownTenure.turn_on(city)
	city.tenure["way"] = TownTenure.NEIGHBOURS
	_check(LivedBy.get_lessons(city)[0]["value"] == "sharing" and LivedBy.get_institutions(city).size() == 2, "who owns the workshops adds to it: %s" % [LivedBy.get_lessons(city)])
	return true

func test_good_years() -> bool:
	var city: City = town()
	live(city, 24)
	_check(strength(city, "sharing") == 0, "two years teach no one yet")
	live(city, 60)
	_check(strength(city, "sharing") > 0, "seven good years do")
	_check_page_agrees(city)
	_check(str(city.households[0].value_change_notes).contains("good years under the law"), "and the family knows why: %s" % [city.households[0].value_change_notes])
	return true

func test_hungry_years() -> bool:
	var city: City = town()
	for household: Household in city.households:
		HouseholdCharacter.set_strength(household, "sharing", 1)
	live(city, 48, 10)
	_check(strength(city, "sharing") == 0, "hungry years under the law turn those who held with it")
	live(city, 60, 10)
	_check(strength(city, "acquisitive") > 0, "and in the end toward its opposite")
	return true

func test_a_broken_word() -> bool:
	var city: City = town("")
	TownCharter.turn_on(city)
	TownCharter.add_aim(city, "none_want")
	city.charter["sworn"] = 0
	_check(LivedBy.get_lessons(city).is_empty(), "a word not yet put to the test teaches nothing")
	TownCharter.get_aim(city, "none_want")["last"] = TownCharter.KEPT
	var kept: Array = LivedBy.get_lessons(city)
	_check(kept[0]["value"] == "sharing" and float(kept[0]["lean"]) > 0.0, "a word kept teaches: %s" % [kept])
	TownCharter.get_aim(city, "none_want")["last"] = TownCharter.BROKEN
	_check(float(LivedBy.get_lessons(city)[0]["lean"]) < 0.0, "a word broken teaches the other way")
	return true

func test_no_family_is_made_a_zealot() -> bool:
	var city: City = town()
	live(city, 360)
	_check(strength(city, "sharing") == EconomyBalance.LIVED_TEACHES_MOST, "a law alone makes no belief a family's defining one")
	return true

func test_newcomers_lean() -> bool:
	var leaning: Dictionary = LivedBy.lean(town(), {"sharing": 1, "acquisitive": 1})
	_check(int(leaning["sharing"]) > 1 and int(leaning["acquisitive"]) == 0, "people who come lean to what the town lives by: %s" % leaning)
	return true

func test_beliefs_count() -> bool:
	var city: City = town()
	var family: Household = city.households[0]
	family.set_values({CultureValues.CATEGORY_CALLING: ["soil"], "wealth": ["acquisitive"]} as Dictionary)
	var kind: String = CultureValues.get_category_of("sharing")
	_check(kind == CultureValues.get_category_of("acquisitive"), "the two are of one kind")
	family.set_values({CultureValues.CATEGORY_CALLING: ["soil"], kind: ["acquisitive"]} as Dictionary)
	live(city, 150)
	_check(family.values[kind].has("sharing") and not family.values[kind].has("acquisitive"), "what a family comes to believe is what it is known by, and takes the place of the opposite: %s" % family.values)
	_check(int(TownDemographics.read(city)["values"].get("sharing", 0)) >= 1, "and the town's count of beliefs has it")
	_check(family.values[CultureValues.CATEGORY_CALLING] == ["soil"], "its calling is its own")
	var bare: City = town()
	bare.remove_meta(LivedBy.PART)
	HouseholdMemory.add_evidence(bare, bare.households[0], "sharing", 10.0, "a test")
	_check(bare.households[0].values.is_empty(), "without the part profiles stay as they were")
	return true

func test_the_quarters() -> bool:
	for hungry: int in [0, 1]:
		var city: City = town()
		var cohort: Dictionary = TownQuarters.make_cohort()
		cohort["stages"][0][0] = 200
		cohort["values"] = {"sharing": 60, "acquisitive": 60, "thrifty": 80}
		cohort["hungry"] = hungry
		var quarter: Dictionary = {"id": 1, "cohorts": {"farm": cohort}}
		_check(TownQuarters.count_families(cohort) == 200, "two hundred families")
		for month: int in range(36):
			city.resources["migration_month_index"] = month
			LivedBy.teach_cohort(city, quarter, "farm", LivedBy.get_lessons(city))
		var held: Dictionary = cohort["values"]
		var more: bool = int(held.get("sharing", 0)) > int(held.get("acquisitive", 0))
		_check(more == (hungry == 0), "%s families under a bread law: %s" % ["hungry" if hungry == 1 else "fed", held])
		_check(held.values().reduce(func(sum: int, count: int) -> int: return sum + count, 0) == 200 and held.values().all(func(count: int) -> bool: return count > 0 and count <= 200), "each keeps as many beliefs as it had")
	return true

func test_it_is_told() -> bool:
	var city: City = town()
	while city.households.size() < EconomyBalance.LIVED_TOLD_FROM:
		city.households.append(city.households[0])
	live(city, 120)
	var told: Array = city.settlement.recorded.keys().filter(func(key: String) -> bool: return key.begins_with("belief_sharing_"))
	_check(told.size() == 1, "that most came to hold with it is told once: %s" % [told])
	return true

func test_the_card() -> bool:
	var blocks: Array = LivedBy.get_blocks(town())
	_check(blocks.size() == 1 and (blocks[0]["lines"] as Array).size() == 1 and str(blocks[0]["lines"][0]).contains("sharing (") and str(blocks[0]["lines"][0]).contains("; against ") and LivedBy.get_blocks(town("")).is_empty(), "the player can read what the ways teach: %s" % [blocks])
	return true

func test_saves_and_off() -> bool:
	var city: City = town()
	live(city, 6)
	var again: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	_check(var_to_str(again.product_lines) == var_to_str(city.product_lines), "it saves whole")
	_check(not TakenTown.is_lived(city), "and the town isn't taken for a conquered one")
	var bare: City = town()
	bare.remove_meta(LivedBy.PART)
	live(bare, 120)
	_check(strength(bare, "sharing") == 0 and LivedBy.lean(bare, {"sharing": 1}) == {"sharing": 1}, "without the part nothing is taught")
	return true

# What a family has let go of is not among what its page says it holds to, though its profile keeps the last of a kind.
func _check_page_agrees(city: City) -> void:
	var family: Household = city.households[0]
	var held: Dictionary = family.value_strengths.duplicate()
	for value_id: String in city.get_household_defining_values(family, 12):
		if HouseholdCharacter.MIGRATED_VALUES.has(value_id):
			continue
		HouseholdCharacter.set_strength(family, value_id, 0)
		for line: String in SidebarFamiliesPage.get_belief_lines(city, family):
			_check(not (line.begins_with("Holds to: ") and line.contains(CultureValues.get_display_name(value_id))), "%s is let go of, yet: %s" % [value_id, line])
	family.value_strengths = held
