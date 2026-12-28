extends SceneTree

# What a year came to (YearTale, a sprint default; docs/MIDDLE_YEARS.md): counted, told at the year's end,
# put away by the player, kept in the save, and changing nothing in the town.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_a_year()
	test_families_named()
	test_the_only_cutter()
	test_morals()
	test_watches_only()
	if failure_count > 0:
		push_error("Year tale validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Year tale validation passed.")
	quit()

func check(ok: bool, what: String) -> void:
	if not ok:
		failure_count += 1
		push_error("Failed: " + what)

func town(day: int = 0) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	TownCompact.set_preset(city, "shared")
	city.construction.day = day
	return city

func end_year(city: City) -> void:
	city.construction.day = (city.construction.day / Calendar.DAYS_PER_YEAR + 1) * Calendar.DAYS_PER_YEAR
	YearTale.advance_day(city)

func test_a_year() -> void:
	var city: City = town()
	YearTale.advance_day(city)
	check(city.year_tale.has("start") and YearTale.get_card(city).is_empty(), "the first year begins, with nothing to tell")
	end_year(city)
	var card: Dictionary = YearTale.get_card(city)
	check(card.get("title", "") == "What the town's year 1 came to", "at its end it is told")
	YearTale.act(city, {})
	check(YearTale.get_card(city).is_empty() and YearTale.get_past(city).size() == 1, "put away, it stays among the years past")
	end_year(city)
	check(YearTale.get_card(city)["title"] == "What the town's year 2 came to" and YearTale.get_past(city).size() == 2, "and the next is told")
	var saved: Dictionary = bytes_to_var(var_to_bytes(GameState.capture_city(city)))
	check(saved["fields"]["year_tale"] == city.year_tale, "saved")
	var late: City = town(Calendar.DAYS_PER_YEAR - 30)
	YearTale.advance_day(late)
	end_year(late)
	check(YearTale.get_past(late).is_empty(), "a month is no year to tell")

func test_families_named() -> void:
	var city: City = town()
	YearTale.advance_day(city)
	var smith: Household = city.households[1]
	var others: Array[Household] = [city.households[2], city.households[3]]
	YearTale.note_made(city, smith, "tools", 80)
	YearTale.note_made(city, others[0], "tools", 20)
	YearTale.note_made(city, others[0], "food", 40)
	YearTale.note_made(city, others[1], "food", 35)
	YearTale.note_made(city, smith, "food", 25)
	YearTale.note_made(city, smith, "bricks", 900)
	YearTale.note_did(city, "levy")
	YearTale.note_did(city, "levy")
	YearTale.note_did(city, "train")
	city.year_tale["start"]["people"] = 999
	for household: Household in city.households:
		city.social.adjust_trust(household, -1.5, "the community levied its goods")
	end_year(city)
	var text: String = "\n".join(YearTale.get_card(city)["lines"])
	print(text)
	check(text.contains("%s fed more of the town than anyone: 40 of every 100" % city.get_household_label(others[0].id)), "who fed it")
	check(text.contains("%s made 80 of every 100 tools" % city.get_household_label(smith.id)), "and whose hands it can least spare")
	check(text.contains("levied families' goods twice and saw wagons home once") or text.contains("levied families' goods twice, "), "what the leaders did")
	check(text.contains("less than a year ago; the biggest reason: the community levied its goods"), "and what it cost")
	check(text.contains("A levy fills the store."), "and the lesson")
	check(not text.contains("bricks"), "nothing is told of goods it doesn't follow")

func test_the_only_cutter() -> void:
	var city: City = town()
	YearTale.advance_day(city)
	YearTale.note_made(city, city.households[1], "wood", 50)
	end_year(city)
	check("\n".join(YearTale.get_card(city)["lines"]).contains("%s brought in every load of wood." % city.get_household_label(city.households[1].id)), "one who cut all of it")

func test_morals() -> void:
	var city: City = town()
	var start: Dictionary = YearTale.take_figures(city)
	YearTale.begin(city)
	start["feeds"] = 1.0
	var now: Dictionary = start.duplicate(true)
	check(YearTale.QUIET_LINES.has(YearTale.tell_moral(city, start, now, "")), "a quiet year is told as one")
	start["feeds"] = 1.2
	now["feeds"] = 1.2
	check(YearTale.QUIET_LINES.has(YearTale.tell_moral(city, start, now, "")), "a fed town's too")
	now["feeds"] = 0.7
	now["people"] = int(start["people"]) + 5
	check(YearTale.tell_moral(city, start, now, "").begins_with("The town opened its door"), "more mouths than the fields feed")
	now["feeds"] = 1.2
	start["timber"] = 1000
	now["timber"] = 500
	check(YearTale.tell_moral(city, start, now, "tools").begins_with("Nobody decided to fell"), "woods felled freely")
	now["deaths"] = 2
	check(YearTale.tell_moral(city, start, now, "tools").begins_with("There are places"), "the dead come before all of it")
	check(YearTale.tell_people(start, now).contains("Hunger and cold took 2."), "and are counted")

# The same town, told and not: nothing else differs.
func test_watches_only() -> void:
	var states: Array[String] = []
	for off: bool in [false, true]:
		var city: City = town()
		if off:
			city.set_meta("no_year_tale", true)
		for _day in range(Calendar.DAYS_PER_YEAR + 40):
			city.tick()
		check(city.year_tale.is_empty() == off, "told unless off")
		check(not off or YearTale.get_card(city).is_empty(), "off, no card")
		var fields: Dictionary = (GameState.capture_city(city)["fields"] as Dictionary).duplicate()
		fields.erase("year_tale")
		states.append(var_to_str(fields).md5_text())
	check(states[0] == states[1], "the town goes on the same, told or not")
