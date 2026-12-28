extends SceneTree

# What a town lives by, its families come to believe (LivedBy): laws, the charter and who owns the workshops teach those
# who fare well under them, and turn those who go hungry against them.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_what_teaches", "test_good_years", "test_hungry_years", "test_a_broken_word", "test_no_family_is_made_a_zealot", "test_newcomers_lean", "test_it_is_told", "test_the_card", "test_saves_and_off"]:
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
	_check(blocks.size() == 1 and (blocks[0]["lines"] as Array).size() >= 3 and LivedBy.get_blocks(town("")).is_empty(), "the player can read what the ways teach: %s" % [blocks])
	return true

func test_saves_and_off() -> bool:
	var city: City = town()
	live(city, 6)
	var again: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	_check(var_to_str(again.product_lines) == var_to_str(city.product_lines), "it saves whole")
	var bare: City = town()
	bare.remove_meta(LivedBy.PART)
	live(bare, 120)
	_check(strength(bare, "sharing") == 0 and LivedBy.lean(bare, {"sharing": 1}) == {"sharing": 1}, "without the part nothing is taught")
	return true
