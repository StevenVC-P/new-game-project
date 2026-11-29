extends SceneTree

# A tool reserve for upkeep (TOOLR; docs/sprint/briefs/TOOLR_tool_reserve.md), behind the city meta
# "tool_reserve", off by default: carvers and sculptors use only the community's tools beyond
# TOOL_RESERVE_DAYS of the upkeep every kept-up workplace draws (City.get_tool_reserve), as workshops
# leave the hearths' wood. Their family's own tools stay theirs; upkeep and building sites still draw
# the reserved tools. With the meta off, a 240-day reference town plays exactly as before TOOLR (field
# for field), and with it on, a town with no carver or sculptor plays as with it off.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const Reference = preload("res://tests/tool_reserve_reference_town.gd")

const META: String = "tool_reserve"
const CARVING: Dictionary = {"wood": 1, "tools": 1}

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_reserve_counts_the_upkeep()
	test_carvers_leave_the_reserve()
	test_upkeep_draws_the_reserve()
	test_builders_draw_the_reserve()
	test_inert_without_crafts()
	test_off_is_unchanged()
	if failure_count > 0:
		push_error("Tool reserve validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Tool reserve validation passed.")
	quit()

# A shared-compact town with plenty of wood (the hearths' reserve aside) and no tools.
func town(on: bool) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.resources["wood"] = 5000
	city.resources["food"] = 5000
	city.resources["tools"] = 0
	TownCompact.set_preset(city, "shared")
	for household: Household in city.households:
		household.mending = 0.0
	if on:
		city.set_meta(META, true)
	return city

func place(city: City, type: String, tile: Vector2i, household: Household = null) -> Building:
	var building: Building = Building.new(-1, type, tile, city.construction.get_size(type))
	city.add_building(building, household)
	return building

# Days of upkeep the reserve holds for these intervals.
static func reserve_for(intervals: Array) -> int:
	var per_day: float = 0.0
	for interval: int in intervals:
		per_day += float(EconomyBalance.MAINTENANCE_TOOL_COST) / float(interval)
	return int(ceil(per_day * EconomyBalance.TOOL_RESERVE_DAYS))

func test_reserve_counts_the_upkeep() -> void:
	var city: City = town(true)
	_check(city.get_tool_reserve() == 0, "a town with no workplace to keep up holds no tools back")
	place(city, Building.BUILDING_FARM, Vector2i(28, 4), city.households[0])
	var woodcutter: Building = place(city, Building.BUILDING_WOODCUTTER, Vector2i(52, 20), city.households[1])
	place(city, Building.BUILDING_CARVER, Vector2i(16, 16), city.households[2])
	var farm_days: int = EconomyBalance.get_maintenance_interval(Building.BUILDING_FARM)
	var cutter_days: int = EconomyBalance.get_maintenance_interval(Building.BUILDING_WOODCUTTER)
	var carver_days: int = EconomyBalance.get_maintenance_interval(Building.BUILDING_CARVER)
	var expected: int = reserve_for([farm_days, cutter_days, carver_days])
	_check(city.get_tool_reserve() == expected, "it holds %d days of every kept-up workplace's upkeep: %d, expected %d" % [int(EconomyBalance.TOOL_RESERVE_DAYS), city.get_tool_reserve(), expected])
	woodcutter.receives_maintenance = false
	_check(city.get_tool_reserve() == reserve_for([farm_days, carver_days]), "a workplace left without upkeep needs none held back")
	var off: City = town(false)
	place(off, Building.BUILDING_FARM, Vector2i(28, 4), off.households[0])
	_check(off.get_tool_reserve() == 0, "with the meta off nothing is held back")

func test_carvers_leave_the_reserve() -> void:
	for on: bool in [false, true]:
		var city: City = town(on)
		var carver_family: Household = city.households[0]
		place(city, Building.BUILDING_FARM, Vector2i(28, 4), city.households[1])
		var carver: Building = place(city, Building.BUILDING_CARVER, Vector2i(16, 16), carver_family)
		var reserve: int = reserve_for([EconomyBalance.get_maintenance_interval(Building.BUILDING_FARM), EconomyBalance.get_maintenance_interval(Building.BUILDING_CARVER)])
		city.add_resource("tools", reserve + 3, "made")
		var made: int = city.apply_input_output_production("carved_goods", 5, CARVING, carver)
		if on:
			_check(made == 3 and TownLedger.get_community(city, "tools") == reserve, "on: the carver uses only the 3 tools beyond the reserve of %d (made %d, community left %d)" % [reserve, made, TownLedger.get_community(city, "tools")])
			_check(city.apply_input_output_production("carved_goods", 5, CARVING, carver) == 0, "on: at the reserve it carves nothing more from the community's tools")
			TownLedger.credit(city, carver_family, "tools", 2, "made")
			var own: int = city.apply_input_output_production("carved_goods", 5, CARVING, carver)
			_check(own == 2 and TownLedger.get_share(carver_family, "tools") == 0 and TownLedger.get_community(city, "tools") == reserve, "on: its family's own tools stay its own to use (made %d, community %d)" % [own, TownLedger.get_community(city, "tools")])
		else:
			_check(made == 5 and TownLedger.get_community(city, "tools") == reserve - 2, "off: the carver uses the community's tools as before (made %d)" % made)
		_check(int(city.resources["tools"]) == TownLedger.get_community(city, "tools") + TownLedger.get_shares_total(city, "tools"), "the store's tools are the community's plus the families' shares")
	# A sculptor's tools are held back alike.
	var sculpting: City = town(true)
	var sculptor: Building = place(sculpting, Building.BUILDING_SCULPTOR, Vector2i(16, 16), sculpting.households[0])
	sculpting.resources["cut_stone"] = 50
	sculpting.add_resource("tools", sculpting.get_tool_reserve(), "made")
	_check(sculpting.apply_input_output_production("statues", 2, {"cut_stone": 1, "tools": 1}, sculptor) == 0, "on: a sculptor leaves the reserve too")
	# A toolmaker's wood isn't the reserve's.
	var making: City = town(true)
	var maker: Building = place(making, Building.BUILDING_TOOLMAKER, Vector2i(12, 12), making.households[0])
	_check(making.apply_input_output_production("tools", 1, {"wood": EconomyBalance.TOOLMAKER_WOOD_PER_TOOL}, maker) == 1, "on: a toolmaker still makes tools from wood")

func test_upkeep_draws_the_reserve() -> void:
	var city: City = town(true)
	var farm: Building = place(city, Building.BUILDING_FARM, Vector2i(28, 4), city.households[0])
	var reserve: int = city.get_tool_reserve()
	city.add_resource("tools", reserve, "made")
	farm.upkeep_grace_days = 0
	farm.maintenance_timer = farm.get_maintenance_interval() - 1
	farm.maintenance_level = 75
	city.update_building_maintenance(farm)
	_check(farm.maintenance_level == 100 and TownLedger.get_community(city, "tools") == reserve - 1, "on: upkeep draws the reserved tools (level %d, community %d of %d)" % [farm.maintenance_level, TownLedger.get_community(city, "tools"), reserve])

func test_builders_draw_the_reserve() -> void:
	var city: City = town(true)
	place(city, Building.BUILDING_FARM, Vector2i(28, 4), city.households[0])
	var reserve: int = city.get_tool_reserve()
	city.add_resource("tools", reserve, "made")
	var project: ConstructionProject = city.construction.request_building(Building.BUILDING_WEAVER, Vector2i(36, 20))
	var needed: int = int(EconomyBalance.BUILD_COSTS[Building.BUILDING_WEAVER]["tools"])
	_check(ConstructionTest.run_until_built(city, project, 120) > 0, "on: a building site within the reserve goes up")
	_check(int((city._flows.get("tools", {}) as Dictionary).get("built", 0)) == -needed, "on: its builders carried the %d reserved tools it needed" % needed)

func test_inert_without_crafts() -> void:
	var off: City = Reference.make(false)
	var on: City = Reference.make(false)
	on.set_meta(META, true)
	Reference.play(off)
	Reference.play(on)
	_check(Reference.fingerprint(on) == Reference.fingerprint(off), "on, a town with no carver or sculptor plays exactly as with it off")

func test_off_is_unchanged() -> void:
	var off: City = Reference.make()
	Reference.play(off)
	var md5: String = Reference.fingerprint(off)
	_check(md5 == Reference.REFERENCE_MD5, "with the meta off the reference town plays exactly as before TOOLR: %s, expected %s" % [md5, Reference.REFERENCE_MD5])
	var on: City = Reference.make()
	on.set_meta(META, true)
	Reference.play(on)
	_check(Reference.fingerprint(on) != md5, "with it on the same town plays differently, so the reference meets what TOOLR changes")
	var upkeep_off: int = -int((off._flows.get("tools", {}) as Dictionary).get("upkeep", 0))
	var upkeep_on: int = -int((on._flows.get("tools", {}) as Dictionary).get("upkeep", 0))
	var used_off: int = -int((off._flows.get("tools", {}) as Dictionary).get("used", 0))
	var used_on: int = -int((on._flows.get("tools", {}) as Dictionary).get("used", 0))
	_check(upkeep_on > upkeep_off and used_on < used_off, "on, the carver's tools go to upkeep instead (upkeep %d against %d, carving %d against %d)" % [upkeep_on, upkeep_off, used_on, used_off])

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
