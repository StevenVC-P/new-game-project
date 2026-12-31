extends SceneTree

# The first year's guide (FirstYearGuide): one thing at a time, at its season, gone when done; never touches the town.

const HuntingTest = preload("res://tests/hunting_grounds_validation.gd")

var failures: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_off_by_default()
	test_the_order()
	test_what_passes_is_let_go()
	test_it_can_be_sent_away()
	test_it_changes_nothing()
	if failures > 0:
		push_error("First year guide validation failed: %d failure(s)" % failures)
		quit(1)
		return
	print("First year guide validation passed")
	quit()

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error(what)

func make_town() -> City:
	var city: City = City.new("Guide Town", Vector2(6, 6), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)
	WholeWorld.turn_on(city)
	var woods: Array[Rect2i] = [Rect2i(2, 2, 8, 8)]
	city.local_map = HuntingTest.open_map(woods)
	return city

func step(city: City) -> String:
	return str(FirstYearGuide.get_step(city).get("id", ""))

func test_off_by_default() -> void:
	var city: City = make_town()
	_check(not FirstYearGuide.is_on(city) and FirstYearGuide.get_card(city).is_empty(), "a town no one asked a guide for has none")
	FirstYearGuide.act(city, {"do": "leave"})
	FirstYearGuide.note_page(city, "families")
	_check(city.guide.is_empty(), "and nothing the player does starts one")

func test_the_order() -> void:
	var city: City = make_town()
	FirstYearGuide.turn_on(city)
	_check(step(city) == "arrive", "a founder speaks first")
	FirstYearGuide.act(city, {"do": "next", "step": "arrive"})
	_check(step(city) == "time", "then the days may run")
	for day in range(FirstYearGuide.DAYS_TO_TRUST_THE_CLOCK + 1):
		FirstYearGuide.advance_day(city)
		city.construction.day += 1
	_check(step(city) == "families" and FirstYearGuide.get_tab(city) == "families", "then the families, and the tab to find them on: %s" % step(city))
	FirstYearGuide.note_page(city, "planning")
	_check(step(city) == "families", "another page doesn't count")
	FirstYearGuide.note_page(city, "families")
	_check(step(city) == "charter", "then what the town is for: %s" % step(city))
	for id: String in TownCharter.get_offers(city).slice(0, 2):
		TownCharter.act(city, {"do": "choose", "aim": id})
	TownCharter.act(city, {"do": "swear"})
	_check(step(city) == "", "nothing more until it matters")
	city.construction.day = 13
	_check(step(city) == "planning", "the land in the second week")
	FirstYearGuide.note_page(city, "planning")
	city.construction.day = 21
	_check(step(city) == "food", "the count of the food in the third week")
	for id: String in ["arrive", "families", "food", "planning", "market"]:
		FirstYearGuide.finish(city, id)
	city.construction.day = 200
	city.day_of_year = 200
	_check(step(city) == "wood", "wood in autumn: %s" % step(city))
	_check(str(FirstYearGuide.get_card(city)["lines"]).contains("%d" % int(city.resources["wood"])), "with the town's own figure")
	city.construction.day = 290
	city.day_of_year = 290
	_check(step(city) == "winter", "the stores in winter: %s" % step(city))
	city.construction.day = 361
	city.day_of_year = 1
	_check(step(city) == "year", "and a word at the year's end")
	FirstYearGuide.act(city, {"do": "next", "step": "year"})
	_check(not FirstYearGuide.is_on(city), "after which the town is the player's own")

func test_what_passes_is_let_go() -> void:
	var city: City = make_town()
	FirstYearGuide.turn_on(city)
	city.construction.day = 400
	city.day_of_year = 40
	TownCharter.swear(city, false)
	_check(step(city) == "year", "a year unread isn't a queue of old news: %s" % step(city))

func test_it_can_be_sent_away() -> void:
	var city: City = make_town()
	FirstYearGuide.turn_on(city)
	var card: Dictionary = FirstYearGuide.get_card(city)
	FirstYearGuide.act(city, (card["buttons"] as Array)[-1]["action"])
	_check(FirstYearGuide.get_card(city).is_empty(), "sent away, it stays away")

# The same town with and without a guide.
func test_it_changes_nothing() -> void:
	var guided: City = make_town()
	var alone: City = make_town()
	FirstYearGuide.turn_on(guided)
	for day in range(60):
		for city: City in [guided, alone]:
			city.construction.day = maxi(city.construction.day, 1)
			city.tick()
		FirstYearGuide.get_card(guided)
	guided.guide = {}
	_check(str(guided.resources) == str(alone.resources) and guided.households.size() == alone.households.size() and guided.social.trust_by_source == alone.social.trust_by_source, "a guided town lives as an unguided one")
