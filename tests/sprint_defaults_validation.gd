extends SceneTree

# The sprint defaults (SprintDefaults; docs/ARCHITECTURE.md, Sprint defaults): four measured fixes
# that were city metas turning them on are on in a fresh town, "no_<name>" turns each off alone, and
# the old meta still reads as on. Each fix's own rule is tested in tests/tools_reach_validation.gd and
# tests/food_limit_validation.gd; here a fresh town with no metas plays each one.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

# Far from the test map's woods (x >= 56): a snare line here finds no game (tests/food_limit_validation.gd).
const BARE: Vector2i = Vector2i(30, 24)

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_fresh_town_has_all_on()
	test_each_turns_off_alone()
	test_old_metas_and_turn_all_off()
	test_upkeep_tools_reach_plays_by_default()
	test_vacant_not_producer_plays_by_default()
	test_arrivals_read_hunger_plays_by_default()
	test_land_failing_review_plays_by_default()
	if failure_count > 0:
		push_error("Sprint defaults validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Sprint defaults validation passed.")
	quit()

func fresh() -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	return city

func test_fresh_town_has_all_on() -> void:
	_check(SprintDefaults.ALL.size() == 13, "thirteen sprint defaults (%d)" % SprintDefaults.ALL.size())
	var city: City = fresh()
	for name: String in SprintDefaults.ALL:
		_check(SprintDefaults.is_on(city, name), "a fresh town plays %s" % name)
	var loaded: City = GameState.restore_city(GameState.capture_city(city))
	for name: String in SprintDefaults.ALL:
		_check(SprintDefaults.is_on(loaded, name), "a loaded town plays %s" % name)

func test_each_turns_off_alone() -> void:
	for off_name: String in SprintDefaults.ALL:
		var city: City = fresh()
		city.set_meta("no_" + off_name, true)
		for name: String in SprintDefaults.ALL:
			_check(SprintDefaults.is_on(city, name) == (name != off_name), "no_%s turns %s %s" % [off_name, name, "on" if name != off_name else "off"])

func test_old_metas_and_turn_all_off() -> void:
	var city: City = fresh()
	for name: String in SprintDefaults.ALL:
		city.set_meta(name, true)
	for name: String in SprintDefaults.ALL:
		_check(SprintDefaults.is_on(city, name), "the old meta %s still reads as on" % name)
	city.set_meta("no_" + SprintDefaults.ALL[0], true)
	_check(not SprintDefaults.is_on(city, SprintDefaults.ALL[0]), "the off switch wins over the old meta")
	var some: City = fresh()
	SprintDefaults.turn_all_off(some, [SprintDefaults.ALL[1]])
	for name: String in SprintDefaults.ALL:
		_check(SprintDefaults.is_on(some, name) == (name == SprintDefaults.ALL[1]), "turn_all_off leaves on only the one named (%s)" % name)
	SprintDefaults.turn_all_off(some, SprintDefaults.ALL)
	for name: String in SprintDefaults.ALL:
		_check(SprintDefaults.is_on(some, name), "and turns back on all it names (%s)" % name)

# A farm the community paid for and can't keep up, its family holding 3 tools of its own: kept up
# from them by default, wearing with the off switch (tests/tools_reach_validation.gd's case).
func test_upkeep_tools_reach_plays_by_default() -> void:
	for on: bool in [true, false]:
		var city: City = fresh()
		city.resources["tools"] = 0
		TownCompact.set_preset(city, "shared")
		if not on:
			city.set_meta("no_upkeep_tools_reach", true)
		var farmer: Household = city.households[0]
		var farm: Building = Building.new(-1, Building.BUILDING_FARM, Vector2i(28, 4), city.construction.get_size(Building.BUILDING_FARM))
		city.add_building(farm, farmer)
		farmer.mending = 0.0
		TownLedger.credit(city, farmer, "tools", 3, "made")
		farm.upkeep_grace_days = 0
		farm.maintenance_timer = farm.get_maintenance_interval() - 1
		farm.maintenance_level = 75
		city.update_building_maintenance(farm)
		if on:
			_check(farm.maintenance_level == 100 and TownLedger.get_share(farmer, "tools") == 2, "by default the farm is kept up from its family's tools (level %d, share %d)" % [farm.maintenance_level, TownLedger.get_share(farmer, "tools")])
		else:
			_check(farm.maintenance_level == 50 and TownLedger.get_share(farmer, "tools") == 3, "no_upkeep_tools_reach: the farm wears, as before (level %d)" % farm.maintenance_level)

func test_vacant_not_producer_plays_by_default() -> void:
	for on: bool in [true, false]:
		var city: City = fresh()
		if not on:
			city.set_meta("no_vacant_not_producer", true)
		var toolmaker: Building = Building.new(-1, Building.BUILDING_TOOLMAKER, Vector2i(12, 12), city.construction.get_size(Building.BUILDING_TOOLMAKER))
		city.add_building(toolmaker, null)
		toolmaker.unassign_worker()
		var makers: int = FamilyInitiative.count_producers(city, TownInfluence.ACTIVITY_TOOLS)
		_check(makers == (0 if on else 1), "an empty toolmaker makes no tools by default, and does with no_vacant_not_producer (%d)" % makers)

func test_arrivals_read_hunger_plays_by_default() -> void:
	var city: City = fresh()
	_check(HouseholdMigration.reads_hunger(city), "by default arrivals read the families' hunger")
	city.households[0].short_days_this_month = 6
	HouseholdMigration.advance_month(city)
	_check(int(city.resources.get(HouseholdMigration.FAMILIES_SHORT_KEY, -1)) == 1, "and the month keeps its hungry families")
	var off: City = fresh()
	off.set_meta("no_arrivals_read_hunger", true)
	HouseholdMigration.advance_month(off)
	_check(not HouseholdMigration.reads_hunger(off) and not off.resources.has(HouseholdMigration.FAMILIES_SHORT_KEY), "no_arrivals_read_hunger: the table's flag, as before")

func test_land_failing_review_plays_by_default() -> void:
	for on: bool in [true, false]:
		var city: City = fresh()
		if not on:
			city.set_meta("no_land_failing_review", true)
		var family: Household = city.households[0]
		var line: Building = Building.new(-1, "snare_line", BARE, city.construction.get_size("snare_line"))
		city.add_building(line, family)
		line.peak_land_yield = 0.8
		for _month in range(3):
			OccupationReview.update_strain(city, family, line)
		var seen: bool = OccupationReview.get_triggers(city, family, line).has(OccupationReview.LAND_FAILING)
		_check(seen == on, "a season on spent land starts a review by default, not with no_land_failing_review (%s)" % seen)

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
