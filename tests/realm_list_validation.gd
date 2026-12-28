extends SceneTree

# The list of the player's towns on the regional map (RealmList): every town is in it once in its place, those that need
# the player come first with why, governors' towns stand under them, and a realm of fifty can be scrolled to its end.

const GovernorsTest = preload("res://tests/governors_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_one_town", "test_who_needs_you", "test_provinces", "test_scrolling"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Realm list validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Realm list validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

func get_cities(places: Array[Dictionary]) -> Array[City]:
	var cities: Array[City] = []
	cities.assign(places.map(func(place: Dictionary) -> City: return place["city"]))
	return cities

# What stands under a heading: [names or words].
func get_under(rows: Array[Dictionary], heading: String) -> Array:
	var found: Array = []
	var within: bool = false
	for row: Dictionary in rows:
		if row["kind"] == "heading":
			within = str(row["text"]).begins_with(heading)
		elif within:
			found.append(row["text"])
	return found

func test_one_town() -> bool:
	_check(RealmList.read(get_cities(GovernorsTest.make_realm()).slice(0, 1)).is_empty(), "one town needs no list")
	return true

func test_who_needs_you() -> bool:
	var cities: Array[City] = get_cities(GovernorsTest.make_realm())
	for city: City in cities:
		city.petitions.clear()
		city.resources["food_shortage"] = false
		if Realm.is_held(city):
			city.realm["bond"] = 80.0
	_check(str(RealmList.read(cities)).contains("None of them needs you now"), "a quiet realm says so")
	cities[2].realm["bond"] = EconomyBalance.REALM_UNEASY - 1.0
	cities[3].resources["food_shortage"] = true
	var pressing: Array = get_under(RealmList.read(cities), "Need you")
	_check(pressing == ["Holm", "Some go hungry though its store is full", "Farley", Realm.UNEASY_LINE], "hunger before unease, each with why: %s" % [pressing])
	return true

func test_provinces() -> bool:
	var places: Array[Dictionary] = GovernorsTest.make_realm()
	var cities: Array[City] = get_cities(places)
	Governors.prepare(places)
	Realm.act(cities[1], {"do": "govern"}, cities)
	Governors.prepare(places)
	var rows: Array[Dictionary] = RealmList.read(cities)
	_check(get_under(rows, "In your own hands") == ["Oldham"], "the player's own")
	_check(get_under(rows, "Under ") == ["Newstead", "Farley", "Holm"], "a governor's town and those under it: %s" % [get_under(rows, "Under ")])
	return true

func test_scrolling() -> bool:
	var list: RealmList = RealmList.new()
	list.room = 300.0
	list.tall = 1500.0
	for turn: int in range(100):
		list.scroll_by(1.0)
	_check(list.scroll == 1200.0, "the wheel reaches the end and stops")
	list.scroll_by(-100.0)
	_check(list.scroll == 0.0, "and the top")
	return true
