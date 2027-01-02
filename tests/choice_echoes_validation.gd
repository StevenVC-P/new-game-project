extends SceneTree

# What came of the player's choices (ChoiceEchoes): told once, in its time, truly, and without touching the town.

var failures: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_an_ask()
	test_a_share_pressed_twice()
	test_a_newcomer()
	test_it_changes_nothing()
	if failures > 0:
		push_error("Choice echoes validation failed: %d failure(s)" % failures)
		quit(1)
		return
	print("Choice echoes validation passed.")
	quit()

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error(what)

func make_town() -> City:
	var city: City = City.new("Echo Town", Vector2(6, 6), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)
	WholeWorld.turn_on(city)
	city.day_of_year = 1
	return city

func pass_days(city: City, days: int) -> void:
	for day: int in days:
		city.construction.day += 1
		city.day_of_year = city.construction.day % Calendar.DAYS_PER_YEAR + 1
		ChoiceEchoes.advance_day(city)

func act(city: City, action: Dictionary, does: Callable) -> void:
	var foreseen: Dictionary = ChoiceEchoes.foresee(city, action)
	does.call()
	ChoiceEchoes.note(city, foreseen)

func told(city: City) -> String:
	return "\n".join(ChoiceEchoes.get_card(city).get("lines", []))

func test_an_ask() -> void:
	var city: City = make_town()
	_check(ChoiceEchoes.is_on(city), "a town played from the founding keeps them")
	act(city, {"action": "make_appeal", "good": "wood"}, func() -> void: FocusedAppeal.make(city, "wood"))
	pass_days(city, 5)
	_check(told(city) == "", "nothing is told while the asking stands: %s" % told(city))
	city.influence.appeals.erase("wood")
	pass_days(city, 1)
	_check(told(city).contains("You asked for wood in spring") and told(city).contains("no family"), "unanswered, it says so: %s" % told(city))
	_check(city.households.any(func(one: Household) -> bool: return told(city).contains(city.get_household_label(one.id))), "and what kept a family from it")
	pass_days(city, ChoiceEchoes.SHOWN_DAYS + 1)
	_check(told(city) == "", "and is not told for ever")

func test_a_share_pressed_twice() -> void:
	var city: City = make_town()
	TownCompact.set_preset(city, "shared")
	var held: int = TownLedger.get_community(city, "food")
	for press: int in 3:
		act(city, {"action": "change_compact_rate", "category": TownCompact.FOOD, "steps": 1}, func() -> void: TownCompact.change_rate(city, TownCompact.FOOD, 1))
	pass_days(city, int(ChoiceEchoes.DAYS[ChoiceEchoes.SHARE]))
	var lines: Array = ChoiceEchoes.get_card(city).get("lines", [])
	_check(lines.size() == 1 and str(lines[0]).contains("held %d food" % held) and str(lines[0]).contains("%d%%" % roundi(TownCompact.get_category_rate(city, TownCompact.FOOD) * 100.0)), "three presses are one choice, told as it stands: %s" % str(lines))

func test_a_newcomer() -> void:
	var city: City = make_town()
	var family: Household = city.households[1]
	var record: Dictionary = {"id": 900, "kind": TownPetitions.NEWCOMER, "household": family.id, "day": 0}
	city.petitions.append(record)
	act(city, {"action": "petition", "id": 900, "answer": TownPetitions.WELCOME}, func() -> void: city.petitions.erase(record))
	pass_days(city, int(ChoiceEchoes.DAYS[ChoiceEchoes.WELCOMED]))
	_check(told(city).begins_with(city.get_household_label(family.id)) and told(city).contains("welcomed in spring"), "the family is named, and what it does now: %s" % told(city))

func test_it_changes_nothing() -> void:
	var city: City = City.new("Bare Town", Vector2(6, 6), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)
	ChoiceEchoes.note(city, ChoiceEchoes.foresee(city, {"action": "change_release", "steps": 1}))
	ChoiceEchoes.advance_day(city)
	_check(city.record.is_empty(), "a town without a record keeps none")
