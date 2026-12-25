extends SceneTree

# Essentials first (EssentialsFirst, a sprint default; docs/FIRST_YEAR.md): the food, wood and tool
# work a town lacks passes the standing reserve and comes before houses and other work; families see
# the tools running out ahead; other workshops leave the toolmakers their wood; and the meta
# "no_essentials_first" plays as before.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_food_work_passes_the_reserve()
	test_the_players_hold_still_stands()
	test_other_work_waits()
	test_a_hut_before_a_house()
	test_tools_foreseen()
	test_wood_left_for_the_toolmaker()
	test_own_wood_is_ones_own()
	if failure_count > 0:
		push_error("Essentials first validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Essentials first validation passed.")
	quit()

func town(on: bool = true) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	TownCompact.set_preset(city, "shared")
	city.resources["food"] = 0
	city.resources["wood"] = 0
	city.resources["tools"] = 0
	for household: Household in city.households:
		household.larder = 0.0
		household.values = {}
		household.value_strengths = {}
	if not on:
		city.set_meta("no_essentials_first", true)
	return city

func place(city: City, type: String, tile: Vector2i, household: Household = null) -> Building:
	var building: Building = Building.new(-1, type, tile, city.construction.get_size(type))
	city.add_building(building, household)
	return building

func block(city: City, type: String) -> String:
	return city.influence.get_funding_block(EconomyBalance.get_build_cost(type), [FamilyInitiative.get_activity(type), TownInfluence.ACTIVITY_IMPROVE] as Array[String])

func test_food_work_passes_the_reserve() -> void:
	for on: bool in [true, false]:
		var city: City = town(on)
		city.resources["wood"] = 10
		city.resources["tools"] = 2
		_check((block(city, "farm") == "") == on, "a farm is %s while the town starves" % ("funded" if on else "refused for the reserve"))
		_check((block(city, "toolmaker") == "") == on, "the first toolmaker is %s" % ("funded" if on else "refused"))

func test_the_players_hold_still_stands() -> void:
	var city: City = town()
	city.resources["wood"] = 10
	city.resources["tools"] = 2
	city.release = 0.0
	_check(block(city, "farm") != "", "what the player holds back is still held back")

func test_other_work_waits() -> void:
	# Enough for a brickworks over the ordinary reserve, not over what the missing work will take.
	for on: bool in [true, false]:
		var city: City = town(on)
		city.resources["wood"] = 20
		city.resources["tools"] = 8
		_check((block(city, "brickworks") == "") == (not on), "a brickworks %s" % ("waits for the farms" if on else "takes the timber"))
	# With the essentials at work, nothing more is kept.
	var fed: City = town()
	var types: Array[String] = ["toolmaker", "woodcutter", "farm", "farm", "farm", "farm"]
	for i in range(mini(types.size(), fed.households.size())):
		place(fed, types[i], Vector2i(2 + 4 * i, 2), fed.households[i])
	for activity: String in EssentialsFirst.TRADE_OF.keys():
		if activity != TownInfluence.ACTIVITY_FOOD:
			_check(EssentialsFirst.count_lacking(fed, activity) == 0, "the town has its %s work" % activity)

func test_a_hut_before_a_house() -> void:
	for on: bool in [true, false]:
		var city: City = town(on)
		city.resources["wood"] = 18
		city.resources["tools"] = 8
		city.construction.designate_plot(Vector2i(28, 14))
		var family: Household = city.households[0]
		var project: ConstructionProject = FamilyDevelopment.claim_plot(city, family)
		_check(project != null and project.building_type == ("hut" if on else "house"), "a homeless family (%s; %s) builds a %s" % ["nothing" if project == null else project.building_type, family.home_site_note, "hut and leaves the farms their timber" if on else "house"])

func test_tools_foreseen() -> void:
	var city: City = town()
	city.resources["tools"] = 14
	_check(FamilyInitiative.get_shortage(city, "tools") > 0.0, "founders with 14 tools and no toolmaker see them running out")
	city.resources["tools"] = 1000
	_check(FamilyInitiative.get_shortage(city, "tools") == 0.0, "a full store is no danger")
	city.resources["tools"] = 14
	place(city, "toolmaker", Vector2i(4, 4), city.households[0])
	_check(FamilyInitiative.get_shortage(city, "tools") == 0.0, "nor is it once someone makes them")
	var before: City = town(false)
	before.resources["tools"] = 14
	_check(FamilyInitiative.get_shortage(before, "tools") == 0.0, "off, no one looks ahead")

func test_wood_left_for_the_toolmaker() -> void:
	for on: bool in [true, false]:
		var city: City = town(on)
		city.set_meta("no_fuel", true)
		place(city, "toolmaker", Vector2i(4, 4), city.households[0])
		var kiln: Building = place(city, "brickworks", Vector2i(10, 4), city.households[1])
		var reserve: int = TownFuel.get_reserve(city, "wood")
		city.resources["wood"] = reserve + 4
		var bricks: int = city.apply_input_output_production("bricks", 1, {"wood": 2}, kiln)
		_check((bricks == 0) == on, "the brickworks %s" % ("leaves the toolmaker's wood" if on else "burns it"))
		if on:
			_check(city.apply_input_output_production("tools", 1, {"wood": 2}, city.buildings[-2]) == 1, "and the toolmaker works it")
			city.resources["wood"] = reserve + 1000
			_check(city.apply_input_output_production("bricks", 1, {"wood": 2}, kiln) == 1, "with wood for both, both work")

func test_own_wood_is_ones_own() -> void:
	var city: City = town()
	var maker: Household = city.households[0]
	var shop: Building = place(city, "toolmaker", Vector2i(4, 4), maker)
	TownLedger.credit(city, maker, "wood", 2, "gathered")
	_check(city.apply_input_output_production("tools", 1, {"wood": 2}, shop) == 1, "a family works its own wood though the community's is short")

func _check(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error("FAILED: " + message)
