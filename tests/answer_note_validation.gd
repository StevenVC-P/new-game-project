extends SceneTree

# What the first stranger to play could not tell (docs/DEFINITION_OF_DONE.md, line 2): what a press did, which aims were
# ticked, and what day a thing happened on.

var failures: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_a_press_is_answered()
	test_ticked_aims_stay_in_place()
	test_dates_are_the_calendars()
	test_share_steppers()
	test_an_old_word_makes_way()
	if failures > 0:
		push_error("Answer note validation failed: %d failure(s)" % failures)
		quit(1)
		return
	print("Answer note validation passed.")
	quit()

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error(what)

func make_town() -> City:
	var city: City = City.new("Answer Town", Vector2(6, 6), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)
	WholeWorld.turn_on(city)
	city.day_of_year = 1
	return city

func test_a_press_is_answered() -> void:
	var city: City = make_town()
	FocusedAppeal.make(city, "wood")
	var asked: String = SidebarAnswerNote.describe(city, {"action": "make_appeal", "good": "wood"}, "Ask families for wood")
	_check(asked.contains("wood") and asked.begins_with("Asked"), "asking is answered: %s" % asked)
	TownCompact.set_preset(city, "shared")
	TownCompact.change_rate(city, TownCompact.FOOD, 1)
	var share: String = SidebarAnswerNote.describe(city, {"action": "change_compact_rate", "category": TownCompact.FOOD, "steps": 1}, "+")
	_check(share.contains("%d%%" % roundi(TownCompact.get_category_rate(city, TownCompact.FOOD) * 100.0)), "a changed share is said back as it now stands: %s" % share)
	_check(SidebarAnswerNote.describe(city, {"action": "works"}, "Build it by the well").contains("Build it by the well"), "anything else says what was chosen")
	_check(SidebarAnswerNote.describe(city, {"action": "select_tool", "tool": "x"}, "Mark woods") == "", "a tool taken up answers for itself")

func test_ticked_aims_stay_in_place() -> void:
	var city: City = make_town()
	var before: Array[String] = TownCharter.get_offers(city)
	TownCharter.act(city, {"do": "choose", "aim": before[1]})
	TownCharter.act(city, {"do": "choose", "aim": before[3]})
	_check(TownCharter.get_offers(city) == before, "ticking an aim moves nothing: %s, then %s" % [before, TownCharter.get_offers(city)])
	TownCharter.act(city, {"do": "choose", "aim": before[2]})
	var card: Dictionary = TownCharter.get_cards(city)[0]
	var ticked: Array = (card["buttons"] as Array).filter(func(b: Dictionary) -> bool: return b.get("active", false))
	var shut: Array = (card["buttons"] as Array).filter(func(b: Dictionary) -> bool: return not b.get("enabled", true))
	_check(ticked.size() == 3 and shut.size() == before.size() - 3, "three ticks show, and no fourth can be had: %d, %d" % [ticked.size(), shut.size()])
	_check(str(card["buttons"].back()["text"]).contains("3"), "the button that swears says how many: %s" % card["buttons"].back()["text"])
	TownCharter.act(city, {"do": "swear"})
	var sworn: String = SidebarAnswerNote.describe(city, {"action": "charter", "do": "swear"}, "")
	_check(TownCharter.get_aims(city).all(func(aim: Dictionary) -> bool: return sworn.contains(TownCharter.AIMS[aim["id"]]["words"])), "swearing says back what was sworn: %s" % sworn)
	_check(TownCharter.get_offers(city).all(func(id: String) -> bool: return TownCharter.get_aim(city, id).is_empty()), "sworn, an aim is no longer on offer")

func test_dates_are_the_calendars() -> void:
	var city: City = make_town()
	city.day_of_year = 3
	city.settlement.record("a", "Sworn on the first morning")
	_check(city.settlement.get_chronicle_lines().back().begins_with("Year 1, spring"), "founded on the third of spring, it is spring: %s" % city.settlement.get_chronicle_lines().back())
	city.construction.day = 19
	city.day_of_year = 22
	_check(SettlementStage.format_day(city, 19) == "spring, month 1, day 22", "the day is the top bar's: %s" % SettlementStage.format_day(city, 19))
	# The first day of the second spring, 358 days after a founding on the third.
	city.construction.day = 358
	city.day_of_year = 1
	city.settlement.record("b", "The second spring")
	_check(city.settlement.get_chronicle_lines().back().begins_with("Year 2, spring"), "the year turns with the calendar: %s" % city.settlement.get_chronicle_lines().back())
	_check(SettlementStage.format_day(city, 19).ends_with("year 1"), "a day of another year says which")

func test_share_steppers() -> void:
	var city: City = make_town()
	TownCompact.set_preset(city, "shared")
	var painter: SidebarPainter = SidebarPainter.new()
	var laid: Dictionary = painter.layout([SidebarCommunityPage.get_compact_card(city)], 0.0, 0.0, 380.0, {})
	var steps: Array = (laid["prims"] as Array).filter(func(p: Dictionary) -> bool: return str(p["p"]) == "hit" and str((p["action"] as Dictionary).get("action", "")) == "change_compact_rate")
	_check(steps.size() == TownCompact.CATEGORIES.size() * 2, "each share has its own - and +: %d" % steps.size())
	for index in range(0, steps.size(), 2):
		_check(steps[index]["rect"].position.y == steps[index + 1]["rect"].position.y and int(steps[index]["action"]["steps"]) == -1, "on one row, less to the left")

func test_an_old_word_makes_way() -> void:
	var city: City = make_town()
	FirstYearGuide.turn_on(city)
	for id: String in ["arrive", "charter", "time"]:
		FirstYearGuide.finish(city, id)
	city.guide["clock"] = 0
	city.charter["sworn"] = 0
	var first: String = str(FirstYearGuide.get_step(city).get("id", ""))
	for day in range(FirstYearGuide.DAYS_TO_READ + 3):
		FirstYearGuide.advance_day(city)
		city.construction.day += 1
	_check(first == "families" and str(FirstYearGuide.get_step(city).get("id", "")) != "families", "a word left standing makes way for the next: %s, then %s" % [first, FirstYearGuide.get_step(city).get("id", "")])
