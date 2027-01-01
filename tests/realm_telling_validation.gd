extends SceneTree

# The story of the realm (RealmTelling): what it picks, what it says of the charter, the families and the cost, that
# telling changes nothing, and that the menu shows it.

const ConstructionTest: GDScript = preload("res://tests/town_construction_validation.gd")

var failures: int = 0

func _init() -> void:
	call_deferred("run")

func check(passed: bool, what: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", what])
	if not passed:
		failures += 1
		push_error("FAILED: " + what)

func run() -> void:
	var city: City = make_town()
	var before: Dictionary = GameState.capture_city(city)
	var told: Array[Dictionary] = RealmTelling.tell([city] as Array[City])
	check(before == GameState.capture_city(city), "telling it changes nothing")
	for part: Dictionary in told:
		print("  %s: %s" % [part["heading"], " ".join(part["lines"])])
	var all: String = str(told)
	check(all.contains("Levellers from Harrow"), "it begins with who they were")
	check(all.contains("Year 2. The first trade") and all.contains("Year 31. Fever"), "it dates what happened")
	var early: Dictionary = told.filter(func(part: Dictionary) -> bool: return part["heading"] == "The first years")[0]
	check((early["lines"] as Array).size() <= RealmTelling.EVENTS_MOST + 1 and str(early).count("workbench") <= 1, "and tells one everyday thing at most")
	check(all.contains("They kept it 30 years in 40.") and all.contains("They never kept it, in 40 years."), "the charter is reckoned up")
	check(all.contains("3 died of hunger") and all.contains("1 family gave up and left."), "what it cost is said")
	var family: String = FamilyNames.get_lineage(city, city.households[0])
	check((told.filter(func(part: Dictionary) -> bool: return part["heading"] == "The families who made it")[0]["lines"] as Array).size() == 1, "a family with nothing told of it is left out")
	check(RealmTelling.is_named("The %s family" % family, family) and not RealmTelling.is_named("%sford burned" % family, family), "a family isn't a town that starts with its name")
	check(str(told.filter(func(part: Dictionary) -> bool: return part["heading"] == "The families who made it")).contains(family), "the family it tells most of is named")
	check(RealmTelling.get_cards(city).is_empty(), "no card in an ordinary year")
	city.construction.day = 50 * Calendar.DAYS_PER_YEAR + 3
	check(RealmTelling.get_cards(city).size() == 1, "one when a generation has passed")
	city.households.clear()
	check(str(RealmTelling.tell([city] as Array[City])[0]).contains("No one lives there now"), "a town with no one left has its story too")
	check(RealmTelling.tell([] as Array[City]).is_empty(), "no town, no story")

	var menu: GameMenu = GameMenu.new()
	menu.setup(SaveStore.new("user://telling_test"))
	root.add_child(menu)
	menu.telling = told
	menu.show_telling(menu.show_pause)
	var books: Array = menu.content.get_children().filter(func(child: Node) -> bool: return child is TellingBook)
	check(books.size() == 1 and (books[0] as TellingBook).get_text().contains("What they swore"), "the menu shows it")
	check_book(told)
	menu.go_back()
	check(menu.visible and menu.content.get_children().any(func(child: Node) -> bool: return child is Button and (child as Button).text == "Your story so far"), "and goes back to where it was opened")
	print("realm_telling_validation: %s" % ("ok" if failures == 0 else "%d failures" % failures))
	quit(1 if failures > 0 else 0)

# Every word of the story is in the book, no page runs over its foot, and no heading stands last on its page.
func check_book(told: Array[Dictionary]) -> void:
	check(str(told[1]["scene"]) == "company_levellers", "it opens on who they were")
	for wanted: Vector2 in [GameMenu.BOOK_SIZE, Vector2(820.0, 400.0)]:
		var book: TellingBook = TellingBook.new()
		book.setup(told, wanted)
		var page: Vector2 = TellingBook.get_page_size(wanted)
		var squeezed: String = book.get_text().replace(" ", "")
		for part: Dictionary in told:
			for line: String in part["lines"]:
				var said: String = TellingBook.split_year(line)[1].replace(" ", "")
				check(squeezed.contains(said), "the book says: " + line.left(40))
		for items: Array in book.pages:
			check(not items.is_empty() and str(items[-1]["kind"]) != "heading", "no empty page, and no heading alone at a foot")
			for item: Dictionary in items:
				check(float(item["y"]) + 20.0 <= page.y + 1.0, "nothing under the foot of a page: %s" % [item])
		while book.can_turn(1):
			book.turn(1)
		check(book.opened >= book.pages.size() - 2 and not book.can_turn(1) and book.can_turn(-1), "it can be read to the end")
		book.free()

# Forty years in a few lines.
func make_town() -> City:
	var city: City = ConstructionTest.make_city()
	WholeWorld.turn_on(city)
	FoundingCompany.apply(city, {"kind": "levellers", "home": "Harrow", "kingdom": "Torhed"})
	TownCharter.turn_on(city)
	for id: String in ["none_want", "growing"]:
		TownCharter.add_aim(city, id)
	city.charter["sworn"] = 0
	city.charter["creed"] = "egalitarian"
	for day: int in 12:
		city.construction.day = 20 + day
		city.settlement.record("bench_%d" % day, "A family built workbench number %d" % (day + 1))
	city.construction.day = 400
	city.settlement.record("first_trade", "The first trade, with Ashford")
	city.construction.day = 30 * Calendar.DAYS_PER_YEAR + 40
	city.settlement.record("fever_1", "Fever took nine people in Northgate")
	city.settlement.record("feud_wedding_2", "A wedding ended the quarrel between the %s family and the rest" % FamilyNames.get_lineage(city, city.households[0]))
	city.construction.day = 40 * Calendar.DAYS_PER_YEAR
	TownCharter.get_aim(city, "none_want").merge({"years": 40, "held": 30}, true)
	TownCharter.get_aim(city, "growing").merge({"years": 40, "held": 0}, true)
	city.hardship_deaths = {"hunger": 3}
	city.resources["departed_households"] = 1
	return city
