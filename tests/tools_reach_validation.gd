extends SceneTree

# Goods reach the work that needs them (TOOLS2; docs/sprint/briefs/TOOLS1_tool_collapse.md), three
# fixes each behind its own city meta, off by default but for the first and third (sprint defaults,
# SprintDefaults: the tests turn those off with "no_<meta>" where they mean off):
# - "upkeep_tools_reach": a community-funded holding the community's tools can't keep up is kept up
#   from its working family's own tools, and while the community is short a family keeps and buys
#   tools for its holding's upkeep at market (a family with no food to spare stays short);
# - "workshop_inputs_at_market": a working workshop keeps and buys a month of its inputs (a toolmaker
#   short of wood buys it from a woodcutter's share), net of the community's it can draw;
# - "vacant_not_producer": a toolmaker nobody works doesn't count as making tools; an empty farm
#   still counts as making food.
# With all three off, a 240-day reference town plays exactly as before TOOLS2 (field for field).

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

const ALL_METAS: Array[String] = ["upkeep_tools_reach", "workshop_inputs_at_market", "vacant_not_producer"]
# The reference town's saved state after 240 days, from this file's make_reference() and play() on
# the pre-TOOLS2 build (d56c26e). A deliberate change to the default game changes it too: regenerate
# it on the build before that change and say why in the commit.
const REFERENCE_MD5: String = "2ed2f6aad58672c4c770fee02ea22634"
const REFERENCE_DAYS: int = 240

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_upkeep_from_the_working_family()
	test_farmer_buys_tools_at_market()
	test_a_poor_family_stays_short()
	test_toolmaker_buys_wood()
	test_inputs_net_of_the_community()
	test_vacant_toolmaker_is_no_producer()
	test_off_is_unchanged()
	if failure_count > 0:
		push_error("Tools reach validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Tools reach validation passed.")
	quit()

# A shared-compact town with nothing in store and no values, as the market test builds it.
func town(metas: Array = []) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.resources["wood"] = 0
	city.resources["food"] = 0
	city.resources["tools"] = 0
	TownCompact.set_preset(city, "shared")
	for household: Household in city.households:
		household.larder = 0.0
		household.mending = 0.0
		household.values = {}
		household.value_strengths = {}
	# The sprint defaults (two are this test's) off but for those named: on against off, as before.
	SprintDefaults.turn_all_off(city, metas)
	for meta: String in metas:
		city.set_meta(meta, true)
	return city

# A workplace paid for by the community (no funding record), worked by `household`.
func place(city: City, type: String, tile: Vector2i, household: Household = null) -> Building:
	var building: Building = Building.new(-1, type, tile, city.construction.get_size(type))
	city.add_building(building, household)
	return building

func due_for_upkeep(building: Building) -> void:
	building.upkeep_grace_days = 0
	building.maintenance_timer = building.get_maintenance_interval() - 1

func test_upkeep_from_the_working_family() -> void:
	for on: bool in [false, true]:
		var city: City = town(["upkeep_tools_reach"] if on else [])
		var farmer: Household = city.households[0]
		var farm: Building = place(city, Building.BUILDING_FARM, Vector2i(28, 4), farmer)
		TownLedger.credit(city, farmer, "tools", 3, "made")
		_check(city.get_upkeep_payer(farm) == null and TownLedger.get_community(city, "tools") == 0, "the farm is the community's and the community has no tools")
		due_for_upkeep(farm)
		farm.maintenance_level = 75
		city.update_building_maintenance(farm)
		if on:
			_check(farm.maintenance_level == 100, "on: the farm is kept up (%d)" % farm.maintenance_level)
			_check(TownLedger.get_share(farmer, "tools") == 2 and int(city.resources["tools"]) == 2, "on: from the farming family's own tools, through the store (share %d, store %d)" % [TownLedger.get_share(farmer, "tools"), int(city.resources["tools"])])
		else:
			_check(farm.maintenance_level == 50 and TownLedger.get_share(farmer, "tools") == 3, "off: the farm wears and the family's tools stay its own, as before")
	# The community gives what it has first; the family pays only the rest.
	var shared: City = town(["upkeep_tools_reach"])
	var worker: Household = shared.households[0]
	var field: Building = place(shared, Building.BUILDING_FARM, Vector2i(28, 4), worker)
	TownLedger.credit(shared, worker, "tools", 3, "made")
	due_for_upkeep(field)
	shared.update_building_maintenance(field)
	_check(TownLedger.get_share(worker, "tools") == 2, "with no community tools the whole upkeep (1) comes from the family")
	shared.add_resource("tools", 1, "made")
	due_for_upkeep(field)
	shared.update_building_maintenance(field)
	_check(TownLedger.get_share(worker, "tools") == 2 and TownLedger.get_community(shared, "tools") == 0, "a community tool pays first")
	# Another family's tools never pay.
	var other: City = town(["upkeep_tools_reach"])
	var idle_farm: Building = place(other, Building.BUILDING_FARM, Vector2i(28, 4), other.households[0])
	TownLedger.credit(other, other.households[1], "tools", 5, "made")
	due_for_upkeep(idle_farm)
	idle_farm.maintenance_level = 100
	other.update_building_maintenance(idle_farm)
	_check(idle_farm.maintenance_level == 75 and TownLedger.get_share(other.households[1], "tools") == 5, "another family's tools stay its own: the farm wears")

# A farm family with food to spare; a toolmaking family holding tools nobody buys.
func farmer_and_toolmaker(city: City, farmer_food: int) -> Array[Household]:
	var farmer: Household = city.households[0]
	var maker: Household = city.households[1]
	place(city, Building.BUILDING_FARM, Vector2i(28, 4), farmer)
	place(city, Building.BUILDING_TOOLMAKER, Vector2i(12, 12), maker)
	TownLedger.credit(city, farmer, "food", farmer_food, "made")
	TownLedger.credit(city, maker, "tools", 20, "made")
	return [farmer, maker]

func test_farmer_buys_tools_at_market() -> void:
	for on: bool in [false, true]:
		var city: City = town(["upkeep_tools_reach"] if on else [])
		var pair: Array[Household] = farmer_and_toolmaker(city, 2000)
		var farmer: Household = pair[0]
		var maker: Household = pair[1]
		var maker_food: int = TownLedger.get_share(maker, "food")
		var stock: Dictionary = city.resources.duplicate()
		var want: int = int(TownMarket.get_wants(city, farmer).get("tools", 0))
		var needs: Dictionary = HouseholdEffort.get_needs(city, farmer)
		TownMarket.hold(city)
		if on:
			_check(want == 2 and float(needs.get("tools", 0.0)) >= 2.0, "on: a farmer with no community tools wants two upkeeps of tools, for market and for effort (%d)" % want)
			_check(TownLedger.get_share(farmer, "tools") == 2, "on: it buys them from the toolmaker (%d)" % TownLedger.get_share(farmer, "tools"))
			_check(TownLedger.get_share(maker, "food") > maker_food, "on: and the toolmaker is paid in food")
			_check(TownLedger.get_share(maker, "tools") >= TownMarket.get_keep(city, maker, "tools") and TownMarket.get_keep(city, maker, "tools") == 2, "on: the toolmaker keeps its own workshop's upkeep")
		else:
			_check(want == 0 and not needs.has("tools") and TownLedger.get_share(farmer, "tools") == 0, "off: the farmer wants no tools for the community's farm, as before")
		_check(int(city.resources["tools"]) == int(stock["tools"]) and int(city.resources["food"]) == int(stock["food"]), "the goods stay in the store; only whose they are changes")
	# Once the community holds its protected reserve, nobody wants tools for its holding again.
	var stocked: City = town(["upkeep_tools_reach"])
	var stocked_pair: Array[Household] = farmer_and_toolmaker(stocked, 2000)
	stocked.add_resource("tools", int(stocked.influence.get_protected_reserve()["tools"]), "made")
	_check(int(TownMarket.get_wants(stocked, stocked_pair[0]).get("tools", 0)) == 0, "a farmer wants no tools while the community holds its reserve")
	_check(TownMarket.get_keep(stocked, stocked_pair[1], "tools") == 0 and int(TownMarket.get_offers(stocked, stocked_pair[1]).get("tools", 0)) == 20, "and the toolmaker keeps none back for its upkeep then: it offers all 20")

func test_a_poor_family_stays_short() -> void:
	var city: City = town(["upkeep_tools_reach"])
	var farmer: Household = city.households[0]
	var pair: Array[Household] = farmer_and_toolmaker(city, 0)
	TownLedger.credit(city, farmer, "food", TownMarket.get_keep(city, farmer, "food"), "made")
	TownMarket.hold(city)
	_check(TownLedger.get_share(farmer, "tools") == 0 and TownLedger.get_share(pair[1], "tools") == 20, "a farmer with no food beyond its keep buys nothing: it stays short")

# A toolmaking family with food and no wood; a woodcutting family with wood to spare.
func toolmaker_and_woodcutter(city: City) -> Array[Household]:
	var maker: Household = city.households[0]
	var cutter: Household = city.households[1]
	place(city, Building.BUILDING_TOOLMAKER, Vector2i(12, 12), maker)
	place(city, Building.BUILDING_WOODCUTTER, Vector2i(6, 20), cutter)
	TownLedger.credit(city, maker, "food", 3000, "made")
	TownLedger.credit(city, cutter, "wood", 2000, "made")
	TownLedger.credit(city, cutter, "food", TownMarket.get_keep(city, cutter, "food"), "made")
	return [maker, cutter]

func test_toolmaker_buys_wood() -> void:
	var bought: Dictionary = {}
	var month: int = int(ceil(EconomyBalance.TOOLMAKER_TOOLS_PER_DAY * float(EconomyBalance.TOOLMAKER_WOOD_PER_TOOL * EconomyBalance.WORKSHOP_INPUT_MARKET_DAYS)))
	for on: bool in [false, true]:
		var city: City = town(["workshop_inputs_at_market"] if on else [])
		var pair: Array[Household] = toolmaker_and_woodcutter(city)
		var maker: Household = pair[0]
		var cutter: Household = pair[1]
		var cutter_food: int = TownLedger.get_share(cutter, "food")
		if on:
			_check(TownMarket.get_workshop_input_need(city, maker, "wood") == month, "on: a toolmaker wants a month of wood at its pace (%d)" % TownMarket.get_workshop_input_need(city, maker, "wood"))
			_check(float(HouseholdEffort.get_needs(city, maker).get("wood", 0.0)) >= float(month), "on: and needs it, so it works for the food to buy it")
			_check(TownMarket.get_workshop_input_need(city, cutter, "wood") == 0, "on: a woodcutter has no inputs to buy")
		TownMarket.hold(city)
		bought[on] = TownLedger.get_share(maker, "wood")
		if on:
			_check(TownLedger.get_share(cutter, "food") > cutter_food, "on: the woodcutter is paid in food")
	_check(int(bought[true]) - int(bought[false]) == month, "the toolmaker buys its month of wood from the woodcutter's share: %d against %d off" % [int(bought[true]), int(bought[false])])

func test_inputs_net_of_the_community() -> void:
	var city: City = town(["workshop_inputs_at_market"])
	var pair: Array[Household] = toolmaker_and_woodcutter(city)
	var maker: Household = pair[0]
	var full: int = TownMarket.get_workshop_input_need(city, maker, "wood")
	city.add_resource("wood", TownFuel.get_reserve(city, "wood") + 25, "made")
	_check(TownMarket.get_workshop_input_need(city, maker, "wood") == full - 25, "what the community holds beyond the hearths' reserve counts against the want (%d of %d)" % [TownMarket.get_workshop_input_need(city, maker, "wood"), full])
	city.add_resource("wood", 1000, "made")
	_check(TownMarket.get_workshop_input_need(city, maker, "wood") == 0, "and a well-stocked community leaves nothing to buy")
	var idle: City = town(["workshop_inputs_at_market"])
	var idle_pair: Array[Household] = toolmaker_and_woodcutter(idle)
	FamilyInitiative.get_holding(idle, idle_pair[0]).maintenance_level = 0
	_check(TownMarket.get_workshop_input_need(idle, idle_pair[0], "wood") == 0, "a workshop that can't work wants no inputs")
	# A carver uses wood and tools; it buys its wood, but tools only through upkeep_tools_reach.
	var carving: City = town(["workshop_inputs_at_market"])
	var carver: Household = carving.households[0]
	place(carving, "carver", Vector2i(12, 12), carver)
	TownLedger.credit(carving, carver, "food", 3000, "made")
	_check(TownMarket.get_workshop_input_need(carving, carver, "wood") > 0, "a carver wants wood for its work")
	_check(TownMarket.get_workshop_input_need(carving, carver, "tools") == 0 and int(TownMarket.get_wants(carving, carver).get("tools", 0)) == 0, "but no tools: a workshop's tools aren't bought at market")
	_check(not HouseholdEffort.get_needs(carving, carver).has("tools"), "nor counted in its needs")

func test_vacant_toolmaker_is_no_producer() -> void:
	for on: bool in [false, true]:
		var city: City = town(["vacant_not_producer"] if on else [])
		# Nobody works either (a placed workplace takes a free family at once: send it away).
		place(city, Building.BUILDING_TOOLMAKER, Vector2i(12, 12)).unassign_worker()
		place(city, Building.BUILDING_FARM, Vector2i(28, 4)).unassign_worker()
		var tools: int = FamilyInitiative.count_producers(city, TownInfluence.ACTIVITY_TOOLS)
		var food: int = FamilyInitiative.count_producers(city, TownInfluence.ACTIVITY_FOOD)
		_check(tools == (0 if on else 1), "an empty toolmaker counts as making tools only with the meta off (%d)" % tools)
		_check(food == 1, "an empty farm still counts as making food (%d)" % food)
		if on:
			var short: float = FamilyInitiative.get_shortage(city, TownInfluence.ACTIVITY_TOOLS)
			_check(short > 0.0, "on: the town, with no tools for its workplaces' coming upkeep, sees its tool shortage (%.2f)" % short)
			place(city, Building.BUILDING_TOOLMAKER, Vector2i(16, 12), city.households[0])
			_check(FamilyInitiative.count_producers(city, TownInfluence.ACTIVITY_TOOLS) == 1, "on: a worked toolmaker counts")

# --- Off means unchanged -------------------------------------------------------------------------

# A family-led town under the shared compact with two farms, a toolmaker, a woodcutter and an empty
# toolmaker, no tools and little wood: the parts TOOLS2 touches (upkeep, the market's wants, effort,
# producers).
static func make_reference() -> City:
	var city: City = ConstructionTest.make_city()
	# The pinned build had none of the sprint defaults: off, so REFERENCE_MD5 still pins it.
	SprintDefaults.turn_all_off(city)
	city.influence.enabled = true
	city.resources["food"] = 3000
	city.resources["wood"] = 30
	city.resources["tools"] = 0
	TownCompact.set_preset(city, "shared")
	city.add_building(Building.new(-1, Building.BUILDING_FARM, Vector2i(28, 4), city.construction.get_size(Building.BUILDING_FARM)), city.households[0])
	city.add_building(Building.new(-1, Building.BUILDING_FARM, Vector2i(28, 10), city.construction.get_size(Building.BUILDING_FARM)), city.households[1])
	city.add_building(Building.new(-1, Building.BUILDING_TOOLMAKER, Vector2i(12, 12), city.construction.get_size(Building.BUILDING_TOOLMAKER)), city.households[2])
	city.add_building(Building.new(-1, Building.BUILDING_WOODCUTTER, Vector2i(6, 20), city.construction.get_size(Building.BUILDING_WOODCUTTER)), city.households[3])
	city.add_building(Building.new(-1, Building.BUILDING_TOOLMAKER, Vector2i(16, 12), city.construction.get_size(Building.BUILDING_TOOLMAKER)))
	city.buildings[4].unassign_worker()
	return city

static func play(city: City, days: int) -> void:
	for day in range(1, days + 1):
		city.tick()
		if day % Calendar.DAYS_PER_MONTH == 0:
			city.advance_household_lifecycle_month()

# Saved fields added after TOOLS2 (POL1a: FL3 and standing policies; URB1a: water; IND1b: pottery), left out of the comparison.
const ADDED_CITY_FIELDS: Array[String] = ["newcomers_waiting", "policies", "policy_unlocked", "policy_log", "founders_values", "policies_enabled", "pottery"]
const ADDED_HOUSEHOLD_FIELDS: Array[String] = ["water_share", "water_short_days"]

static func fingerprint(city: City) -> String:
	var data: Dictionary = GameState.capture_city(city)
	for key: String in ADDED_CITY_FIELDS:
		(data["fields"] as Dictionary).erase(key)
	for household: Dictionary in data["households"]:
		for key: String in ADDED_HOUSEHOLD_FIELDS:
			household.erase(key)
	return var_to_str(data).md5_text()

func test_off_is_unchanged() -> void:
	var off: City = make_reference()
	play(off, REFERENCE_DAYS)
	var md5: String = fingerprint(off)
	_check(md5 == REFERENCE_MD5, "with all three metas off the reference town plays exactly as before TOOLS2: %s, expected %s" % [md5, REFERENCE_MD5])
	var on: City = make_reference()
	SprintDefaults.turn_all_off(on, ALL_METAS)
	for meta: String in ALL_METAS:
		on.set_meta(meta, true)
	play(on, REFERENCE_DAYS)
	_check(fingerprint(on) != md5, "with them on the same town plays differently, so the reference meets what TOOLS2 changes")

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
