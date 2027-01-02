extends SceneTree

# What a player who plans the town is told (BuildAdvice, WhoWalks), the ground they are given for homes (WhoPlans.found), and
# the curves worn ways are drawn on (TownFootWays): the playtest of 2027-01-01, docs/BUILD_THE_TOWN.md.

const StakesTest = preload("res://tests/founding_stakes_validation.gd")

var failures: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_homes()
	test_stores()
	test_most_needed()
	test_ground_for_homes()
	test_ways_are_curves()
	test_who_walks()
	if failures > 0:
		push_error("Build advice validation failed: %d failure(s)" % failures)
		quit(1)
		return
	print("Build advice validation passed")
	quit()

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error(what)

func make_town(planner: String = WhoPlans.PLAYER) -> City:
	return StakesTest.make_town(planner)

func live(city: City, days: int) -> void:
	for i: int in days:
		city.tick()

func test_homes() -> void:
	var city: City = make_town()
	var families: int = city.households.size()
	var advice: Dictionary = BuildAdvice.read(city, FoundingStakes.HOME)
	_check(advice["state"] == BuildAdvice.LACKING and int(advice["count"]) == families and is_zero_approx(advice["part"]), "a new camp is told how many homes it needs: %s" % advice)
	# Two rows of stakes by hand, so that no family takes one meanwhile.
	for i: int in families:
		city.construction.designate_plot(Vector2i(14 + i * 2, 20))
	_check(BuildAdvice.read(city, FoundingStakes.HOME)["state"] == BuildAdvice.ENOUGH, "and that it has staked enough")
	for household: Household in city.households:
		household.housing_status = Household.RESIDENCE_HOUSED
	# A founding family may have a grown child, who needs one of them.
	var grown: int = city.households.filter(func(household: Household) -> bool: return household.can_form_new_family()).size()
	advice = BuildAdvice.read(city, FoundingStakes.HOME)
	_check(advice["state"] == BuildAdvice.ENOUGH and int(advice["count"]) == 0 and is_equal_approx(advice["part"], 1.0) and (str(advice["why"]).contains("spare") or str(advice["why"]).contains("%d more" % (families - grown))), "with every family housed, the stakes are spare: %s" % advice)
	city.petitions.append({"kind": TownPetitions.SETTLER, "household": -1, "id": 900, "day": city.construction.day})
	for household: Household in city.households:
		household.adult_children = 0
	_check(BuildAdvice.read(city, FoundingStakes.HOME)["state"] == BuildAdvice.LACKING, "but not while newcomers wait for a house to stand")

func test_stores() -> void:
	var city: City = make_town()
	city.resources["wood"] = 2
	var cost: Dictionary = BuildAdvice.read_cost(city, FoundingStakes.HOME)
	_check(cost["is_short"] and str(cost["text"]).contains("6 wood") and str(cost["text"]).contains("hut"), "a house the store can't spare says so, and what comes instead: %s" % cost)
	city.resources["wood"] = 400
	cost = BuildAdvice.read_cost(city, FoundingStakes.HOME)
	_check(not cost["is_short"] and str(cost["text"]).contains("%d wood free" % BuildAdvice.get_free(city, "wood")), "one it can says how much there is: %s" % cost)
	_check(str(BuildAdvice.read_cost(city, "farm")["text"]).contains("costs nothing") and (BuildAdvice.read_cost(city, "farm")["goods"] as Array).is_empty(), "hand work is free")
	_check(cost["goods"] == [{"good": "wood", "takes": 6, "free": BuildAdvice.get_free(city, "wood")}], "and the strip can show a house's cost by signs: %s" % [cost["goods"]])
	# The same figures as the side panel's.
	city.resources["wood"] = 0
	var part: float = float(SidebarOverviewPage.get_wood_ahead(city)["part"])
	_check(part < BuildAdvice.WOOD_ENOUGH and BuildAdvice.read(city, "woodcutter")["state"] == BuildAdvice.LACKING and str(BuildAdvice.read(city, "woodcutter")["why"]).contains("%d%%" % floori(part * 100.0)), "wood is low as the winter row has it")
	city.resources["food"] = 0
	_check(BuildAdvice.read(city, "farm")["state"] == BuildAdvice.LACKING, "a camp with no food and no one raising any lacks food")

func test_most_needed() -> void:
	var city: City = make_town()
	city.resources["food"] = 0
	var most: Dictionary = BuildAdvice.find_most_needed(city)
	_check(most["kind"] in BuildAdvice.FOOD_KINDS, "food comes first: %s" % most)
	for kind: String in FoundingStakes.get_kinds(city):
		_check(BuildAdvice.tell(city, kind).length() > 20, "each kind has something to say: %s" % kind)
	_check(BuildAdvice.count_free(city) == city.households.size(), "and who is free to take it")
	test_strip(city)

# What the strip says at rest and with a kind in hand stays short: the signs say the rest (owner, 2027-01-01).
func test_strip(city: City) -> void:
	var strip: BuildStrip = BuildStrip.new()
	_check(strip.speak(city, FoundingStakes.NOWHERE)["title"] == "Most needed: food", "one thing is named")
	for kind: String in FoundingStakes.get_kinds(city):
		strip.kind = kind
		var said: Dictionary = strip.speak(city, FoundingStakes.NOWHERE)
		_check(str(said["text"]).length() < 60 and not (said["chips"] as Array).is_empty(), "%s is shown by its cost, not told: %s" % [kind, said])
	strip.kind = "farm"
	_check(strip.get_chips(city)[0]["text"] == "%d free" % city.households.size(), "with who is free for it")

func test_ground_for_homes() -> void:
	var city: City = make_town("")
	WhoPlans.found(city, WhoPlans.PLAYER)
	_check(HomeSites.count_land(city) == 0 and HomeSites.is_open_ground(city), "a town its player plans is given no block of land for homes")
	var choice: Dictionary = HomeSites.choose(city, city.households[0], Building.BUILDING_HOUSE)
	_check((choice["tile"] as Vector2i).x >= 0 and HomeSites.is_near_heart(city, choice["tile"]), "a family still finds a spot to ask about, near the heart: %s" % choice["note"])
	_check(HomeSites.count_room(city) > 0, "and the town has room")
	WhoPlans.hand_over(city)
	_check(HomeSites.count_land(city) > 0 and not HomeSites.is_open_ground(city), "handed to its families, it has land for their homes")
	var families: City = make_town("")
	var land: int = HomeSites.count_land(families)
	WhoPlans.found(families, WhoPlans.FAMILIES)
	_check(HomeSites.count_land(families) == land and land > 0, "where the families plan, theirs is left as it was")

# A route as the grid gives it: straight, then slantwise, with a bit worn off to one side.
func test_ways_are_curves() -> void:
	var city: City = make_town()
	var levels: Dictionary = {}
	for i: int in 24:
		levels[Vector2i(30 + i, 41)] = TownLogistics.PATH_WORN
		levels[Vector2i(54 + i, 41 - i)] = TownLogistics.PATH_WORN
	levels[Vector2i(40, 60)] = TownLogistics.PATH_WORN
	levels[Vector2i(41, 60)] = TownLogistics.PATH_WORN
	var ways: TownFootWays = TownFootWays.new()
	ways.update(city, levels)
	_check(ways.lines.size() == 1, "one route is one line, and a scrap beside it none: %d" % ways.lines.size())
	if ways.lines.is_empty():
		return
	var points: PackedVector2Array = ways.lines[0]["points"]
	var sharpest: float = 0.0
	for i: int in range(1, points.size() - 1):
		sharpest = maxf(sharpest, absf((points[i] - points[i - 1]).angle_to(points[i + 1] - points[i])))
	_check(rad_to_deg(sharpest) < 12.0, "its bend is a curve: %.1f degrees at most, where the grid turns 45" % rad_to_deg(sharpest))
	for end: Vector2 in [TownLogistics.cell_position(Vector2i(30, 41)), TownLogistics.cell_position(Vector2i(77, 18))]:
		_check(minf(points[0].distance_to(end), points[-1].distance_to(end)) < 1.0, "and it still runs from end to end")
	var route: Array = []
	for i: int in 24:
		route.append(Vector2i(30 + i, 41))
	var walked: PackedVector2Array = ways.along(route)
	_check(walked[0].distance_to(points[0]) < 0.6 or walked[0].distance_to(points[-1]) < 0.6, "whoever walks it is on it")
	# A wall on the inside of the bend: the line goes round it.
	for tile: Vector2i in TownLogistics.footprint(Vector2i(25, 18), Vector2i(2, 2)):
		city.local_map[tile.y][tile.x]["occupied"] = true
	city.logistics.mark_layout_changed()
	ways.update(city, levels)
	for line: Dictionary in ways.lines:
		for point: Vector2 in line["points"]:
			_check(not Rect2(25.15, 18.15, 1.7, 1.7).has_point(point), "no way runs through a wall: %s" % point)
	var mask: PackedByteArray = ways.bake()
	_check(mask.size() == ways.get_mask_size().x * ways.get_mask_size().y * 4, "the mask is as large as it says")
	_check(mask == ways.bake(), "and the same every time")

func test_who_walks() -> void:
	var city: City = make_town()
	for x: int in 6:
		FoundingStakes.put(city, FoundingStakes.HOME, Vector2i(14 + x * 2, 22))
	for x: int in 4:
		FoundingStakes.put(city, "farm", Vector2i(14 + x * 5, 10))
	live(city, 75)
	var told: int = 0
	var before: int = hash(var_to_str(GameState.capture_city(city)))
	for cell: Vector2i in city.logistics.cell_levels:
		var said: Dictionary = WhoWalks.tell(city, TownLogistics.cell_tile(cell))
		_check(not said.is_empty(), "a worn cell has words")
		told += 1 if str(said.get("text", "")).contains(", ") and not (said["routes"] as Array).is_empty() else 0
	_check(told > 0, "and some say who walks there: %d of %d" % [told, city.logistics.cell_levels.size()])
	for kind: String in FoundingStakes.get_kinds(city):
		BuildAdvice.tell(city, kind)
	BuildAdvice.find_most_needed(city)
	_check(hash(var_to_str(GameState.capture_city(city))) == before, "asking changes nothing in the town")
