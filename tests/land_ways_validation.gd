extends SceneTree

# How families see the land (LandWays; docs/LAND_WAYS.md): beliefs and work lead to a way, children take it on, it changes
# what is taken and wasted, places are asked for and answered, a town goes by its signs, and saves keep it all. A town
# without the part is as it was.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const HuntingTest = preload("res://tests/hunting_grounds_validation.gd")

const WOODS: Rect2i = Rect2i(12, 8, 9, 14)
const LAKE: Rect2i = Rect2i(26, 8, 10, 10)

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_where_a_way_comes_from()
	test_what_life_teaches()
	test_children()
	test_what_it_takes()
	test_left_alone()
	test_refused()
	test_opened_again()
	test_cleared_without_asking()
	test_a_shore()
	test_one_who_moves_on()
	test_signs()
	test_the_map_draws_it()
	test_saved()
	test_without_the_part()
	if failure_count > 0:
		push_error("Land ways validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Land ways validation passed.")
	quit()

func check(ok: bool, what: String) -> void:
	if not ok:
		failure_count += 1
		push_error("Failed: " + what)

static func town(with_part: bool = true) -> City:
	var city: City = ConstructionTest.make_city()
	var woods: Array[Rect2i] = [WOODS]
	city.local_map = HuntingTest.open_map(woods)
	for y: int in range(LAKE.position.y, LAKE.end.y):
		for x: int in range(LAKE.position.x, LAKE.end.x):
			city.local_map[y][x]["type"] = "water"
			city.local_map[y][x]["water_kind"] = "lake"
	city.logistics.mark_layout_changed()
	city.woodland.forget_frontier()
	city.influence.enabled = true
	city.set_meta(ProductLines.META, true)
	if with_part:
		city.set_meta(LandWays.PART, true)
	for household: Household in city.households:
		believe(household, [])
	return city

static func believe(household: Household, values: Array) -> void:
	household.values.clear()
	household.value_strengths.clear()
	household.trust = 0
	household.trust_progress = 0.0
	for value: String in values:
		household.value_strengths[value] = 2

static func give(city: City, household: Household, type: String, at: Vector2i) -> Building:
	var building: Building = Building.new(-1, type, at, city.construction.get_size(type))
	city.add_building(building, household)
	building.assigned_household_id = household.id
	return building

func month(city: City, times: int = 1) -> void:
	for _month: int in times:
		city.construction.day += Calendar.DAYS_PER_MONTH
		LandWays.advance_month(city)

func fare(household: Household, well: bool) -> void:
	household.short_days_this_month = 0 if well else EconomyBalance.LIVED_HUNGRY_DAYS
	household.contentment = 100 if well else 10

func test_where_a_way_comes_from() -> void:
	var city: City = town()
	var beliefs: Array = [["ancestral", "omen_watchers"], ["stewardship", "rooted"], ["thrifty", "landholding"], ["acquisitive", "expedient"], []]
	for index: int in beliefs.size():
		believe(city.households[index], beliefs[index])
	month(city)
	for index: int in beliefs.size():
		var expected: String = (LandWays.WAYS + [""])[index]
		check(LandWays.get_way(city, city.households[index]) == expected, "beliefs %s lead to '%s', not '%s'" % [beliefs[index], expected, LandWays.get_way(city, city.households[index])])

func test_what_life_teaches() -> void:
	var city: City = town()
	var fed: Household = city.households[0]
	var hungry: Household = city.households[1]
	var faithful: Household = city.households[2]
	for household: Household in [fed, hungry, faithful]:
		give(city, household, "fisher", Vector2i(24, 8 + 3 * household.id))
	believe(faithful, ["devout"])
	city.land.fish_stock = 0.75
	for _month: int in 12 * 8:
		fare(fed, true)
		fare(hungry, false)
		fare(faithful, true)
		month(city)
	check(LandWays.get_way(city, fed) == LandWays.KEEP, "full winters off the lake make keepers, not '%s'" % LandWays.get_way(city, fed))
	check(LandWays.get_way(city, hungry) == LandWays.TAKE, "hungry ones make takers, not '%s'" % LandWays.get_way(city, hungry))
	check(LandWays.get_way(city, faithful) == LandWays.HOLY, "and those with a faith hold it holy, not '%s'" % LandWays.get_way(city, faithful))
	var kinds: City = town()
	for index: int in 3:
		give(kinds, kinds.households[index], "farm", Vector2i(4, 22 + 4 * index))
	believe(kinds.households[0], ["wanderlust"])
	believe(kinds.households[1], ["thrifty"])
	for _month: int in 12 * 5:
		for household: Household in kinds.households:
			fare(household, true)
		month(kinds)
	check(LandWays.get_way(kinds, kinds.households[0]) == LandWays.TAKE and LandWays.get_way(kinds, kinds.households[1]) == LandWays.LAST, "the same good years teach a restless family to take more and a thrifty one to make it last")
	var early: City = town()
	give(early, early.households[0], "fisher", Vector2i(24, 8))
	for _month: int in 12:
		fare(early.households[0], true)
		month(early)
	check(LandWays.get_way(early, early.households[0]) == "", "a year is not enough to change a mind")

func test_children() -> void:
	var city: City = town()
	believe(city.households[0], ["stewardship", "rooted"])
	month(city)
	LandWays.get_home(city, city.households[0])["lean"][LandWays.KEEP] = 1.5
	var child: Household = Household.new(900)
	believe(child, [])
	LandWays.inherit(city, child, [city.households[0]])
	check(LandWays.get_way(city, child) == LandWays.KEEP, "a child keeps what its parents kept")
	var other: Household = Household.new(901)
	believe(other, ["acquisitive", "expedient", "wanderlust"])
	LandWays.inherit(city, other, [city.households[0]])
	check(LandWays.get_way(city, other) == LandWays.TAKE, "unless it believes otherwise strongly enough")

func test_what_it_takes() -> void:
	var city: City = town()
	var building: Building = give(city, city.households[0], "fisher", Vector2i(24, 9))
	month(city)
	var plain: float = city.land.get_output_factor(building)
	check(LandWays.get_pace(city, building) == 1.0 and LandWays.get_waste(city, building) == 1.0, "a family with no view takes and wastes as before")
	set_way(city, 0, LandWays.TAKE)
	check(city.land.get_output_factor(building) > plain and LandWays.get_waste(city, building) > 1.0, "one that takes brings more and wastes more")
	var before: float = city.land.fish_stock
	city.land.note_catch(building, 40)
	var spent: float = before - city.land.fish_stock
	city.land.fish_stock = before
	set_way(city, 0, LandWays.HOLY)
	city.land.note_catch(building, 40)
	check(spent > (before - city.land.fish_stock) * 1.4 and before > city.land.fish_stock, "and the lake loses more by it")
	check(city.land.get_output_factor(building) < plain, "one that holds it holy brings less")
	check(LandWays.spares(city, city.households[0]) and not LandWays.spares(city, city.households[1]), "and cuts so that it grows again")

func set_way(city: City, index: int, way: String) -> void:
	LandWays.get_home(city, city.households[index])["way"] = way

# A town with two families who keep to the old faith and one woodcutter, asked for its first place.
func asked() -> City:
	var city: City = town()
	believe(city.households[0], ["ancestral", "omen_watchers"])
	believe(city.households[1], ["ancestral", "devout", "old_ways"])
	give(city, city.households[2], "woodcutter", Vector2i(22, 14))
	city.construction.day = EconomyBalance.LAND_ASKS_FROM
	month(city)
	return city

func answer(city: City, yes: bool) -> void:
	LandWays.act(city, {"action": "land_ways", "yes": yes})

func test_left_alone() -> void:
	var city: City = asked()
	check(LandWays.is_loud(city), "two who hold it holy ask for a place")
	if not LandWays.is_loud(city):
		return
	var card: Dictionary = LandWays.get_cards(city)[0]
	check((card["buttons"] as Array).size() == 2 and "\n".join(card["lines"]).contains("Against: "), "the card names who is against")
	var at: Vector2i = LandWays.get_state(city)["ask"]["at"]
	var trust: float = trust_of(city, 0)
	var cutter: float = trust_of(city, 2)
	answer(city, true)
	check(not LandWays.is_loud(city) and LandWays.get_standing(city, LandWays.GROVE).size() == 1, "it is left alone")
	check(city.woodland.is_protected(at) and city.woodland.cut_from(at, 1000, true) >= 0, "and no one may fell it")
	check(trust_of(city, 0) > trust and trust_of(city, 2) < cutter, "those who asked are glad and the woodcutter isn't")
	month(city, 6)
	check(not LandWays.is_loud(city), "no one asks again at once")
	check(LandWays.get_blocks(city)[0]["lines"].any(func(line: String) -> bool: return line.contains("left alone since")), "the town tells of it")

func trust_of(city: City, index: int) -> float:
	return float(city.households[index].trust) * 1000.0 + city.households[index].trust_progress

func test_refused() -> void:
	var city: City = asked()
	var trust: float = trust_of(city, 0)
	var leaned: float = float(LandWays.get_home(city, city.households[0])["lean"].get(LandWays.HOLY, 0.0))
	answer(city, false)
	check(LandWays.get_places(city).is_empty() and city.woodland.protected.is_empty(), "nothing is kept")
	check(trust_of(city, 0) < trust and float(LandWays.get_home(city, city.households[0])["lean"][LandWays.HOLY]) > leaned, "they trust the town less and hold to it harder")

func test_opened_again() -> void:
	var city: City = asked()
	answer(city, true)
	var tiles: Array = LandWays.get_standing(city)[0]["tiles"]
	# The woods round it go.
	for y: int in range(WOODS.position.y, WOODS.end.y):
		for x: int in range(WOODS.position.x, WOODS.end.x):
			if not tiles.has(Vector2i(x, y)):
				city.local_map[y][x]["has_trees"] = false
				city.local_map[y][x]["resource_remaining"] = 0
	city.construction.day += EconomyBalance.LAND_ASKS_EVERY
	month(city)
	check(LandWays.is_loud(city) and LandWays.get_state(city)["ask"]["kind"] == LandWays.ASK_OPEN, "when the woods are going it is asked for back")
	var trust: float = trust_of(city, 0)
	check(not LandWays.get_cards(city).is_empty(), "with a card")
	answer(city, true)
	check(LandWays.get_standing(city).is_empty() and LandWays.get_places(city).size() == 1, "it is open, and the town remembers there was one")
	check(city.woodland.protected.is_empty() and trust_of(city, 0) < trust, "it can be felled, and those who held it holy mind")

func test_cleared_without_asking() -> void:
	var city: City = asked()
	answer(city, true)
	month(city)
	check(LandWays.get_standing(city).size() == 1, "a kept wood stays kept")
	var trust: float = trust_of(city, 0)
	city.woodland.protected.clear()
	month(city)
	check(LandWays.get_standing(city).is_empty() and trust_of(city, 0) < trust, "lifting the keeping by hand is noticed")

func test_a_shore() -> void:
	var city: City = town()
	believe(city.households[0], ["ancestral", "omen_watchers"])
	believe(city.households[1], ["ancestral", "omen_watchers"])
	give(city, city.households[0], "fisher", Vector2i(24, 9))
	var other: Building = give(city, city.households[2], "fisher", Vector2i(24, 13))
	city.construction.day = EconomyBalance.LAND_ASKS_FROM
	month(city)
	check(LandWays.is_loud(city) and LandWays.get_state(city)["ask"]["place"] == LandWays.SHORE, "a fishing family asks for a shore")
	answer(city, true)
	check(LandWays.get_pace(city, other) < 1.0 and LandWays.get_fish_growth(city) > 1.0, "every fisher rows farther, and the fish breed")

func test_one_who_moves_on() -> void:
	var city: City = town()
	while city.households.size() < EconomyBalance.LAND_MOVES_FROM:
		var more: Household = Household.new(700 + city.households.size())
		believe(more, [])
		city.households.append(more)
	give(city, city.households[0], "fisher", Vector2i(24, 9))
	month(city)
	set_way(city, 0, LandWays.TAKE)
	check(LandWays.get_mover(city) == null, "no one goes while there are fish")
	LandWays.get_state(city)["left"][LandWays.FISH] = 0.2
	check(LandWays.get_mover(city) == city.households[0], "one that takes goes when they are spent")
	check(LandWays.get_mover(city) == null, "and no other for a year")

func test_signs() -> void:
	var city: City = town()
	for index: int in 3:
		give(city, city.households[index], "fisher", Vector2i(24, 8 + 3 * index))
	give(city, city.households[3], "farm", Vector2i(4, 24))
	month(city)
	check(LandWays.get_signs(city) == ["fish"], "a lake town goes by its fish, not %s" % str(LandWays.get_signs(city)))
	check(LandWays.get_door_sign(city, city.households[0], "fisher") == "fish", "over its fishers' doors")
	check(LandWays.get_door_sign(city, city.households[4], "") == "", "and not yet over the others'")
	city.construction.day += Calendar.DAYS_PER_YEAR * 10
	check(LandWays.get_door_sign(city, city.households[4], "") == "fish", "until it is an old custom")
	for index: int in 3:
		give(city, city.households[index], "farm", Vector2i(4 + 4 * index, 28))
		city.buildings = city.buildings.filter(func(building: Building) -> bool: return building.type != "fisher" or building.assigned_household_id != index or index == 0)
	LandWays.get_state(city)["sign_since"] = city.construction.day
	LandWays.choose_signs(city, LandWays.get_state(city))
	check(LandWays.get_signs(city)[0] == "fish", "a new living doesn't change the doors at once")
	city.construction.day += Calendar.DAYS_PER_YEAR * EconomyBalance.LAND_SIGN_YEARS
	LandWays.choose_signs(city, LandWays.get_state(city))
	check(LandWays.get_signs(city)[0] == "sheaf", "but it does in time")
	check(LandWays.get_beast(city) == LandWays.get_beast(city) and LandWays.SIGN_NAMES.has(LandWays.get_beast(city)), "the country's beast is one with a drawing")
	for work: String in LandWays.SIGN_OF:
		check(LandWays.SIGN_NAMES.has(LandWays.SIGN_OF[work]), "%s has a sign with a name" % work)

func test_the_map_draws_it() -> void:
	var city: City = asked()
	answer(city, true)
	check(LandWays.get_places(city).all(func(place: Dictionary) -> bool: return place.has_all(["kind", "why", "at", "tiles", "lost"])), "a place has what the map needs")
	var bent: Array = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]
	var marks: Array[Vector2i] = TownSignPainter.get_marks(bent)
	check(not marks.is_empty() and marks.all(func(at: Vector2i) -> bool: return marks.all(func(other: Vector2i) -> bool: return at == other or (at - other).length_squared() >= 9)), "its stakes don't crowd each other")
	var runs: Array = TownSignPainter.get_runs(bent)
	var length: int = runs.reduce(func(sum: int, run: Array) -> int: return sum + absi(run[1].x - run[0].x) + absi(run[1].y - run[0].y), 0)
	check(runs.size() == 6 and length == 8, "its cloth follows the trees: %s" % str(runs))

func test_saved() -> void:
	var city: City = asked()
	answer(city, true)
	month(city, 14)
	var again: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	again.set_meta(LandWays.PART, true)
	check(var_to_str(LandWays.get_state(again)) == var_to_str(LandWays.get_state(city)), "the ways, places and years are saved")
	check(again.woodland.protected.size() == city.woodland.protected.size(), "and what is kept")
	month(city, 3)
	month(again, 3)
	check(var_to_str(LandWays.get_state(again)) == var_to_str(LandWays.get_state(city)), "and it goes on the same")

func test_without_the_part() -> void:
	var city: City = town(false)
	believe(city.households[0], ["acquisitive", "expedient"])
	var building: Building = give(city, city.households[0], "fisher", Vector2i(24, 9))
	month(city, 20)
	check(LandWays.get_state(city).is_empty() and LandWays.get_blocks(city).is_empty() and LandWays.get_cards(city).is_empty(), "nothing is kept or said")
	check(LandWays.get_pace(city, building) == 1.0 and LandWays.get_waste(city, building) == 1.0 and LandWays.get_mover(city) == null and LandWays.get_fish_growth(city) == 1.0, "and nothing is changed")
