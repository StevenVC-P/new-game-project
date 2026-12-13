extends SceneTree

# The tools line, C3a "iron comes to town" (IronLine; docs/TOOLS_LINE_BRIEF.md, meta "c3_iron"). Off
# (no meta, stage 0): no one smelts, toolmakers ignore iron in store, traders deal in none, and the town
# plays as it did before C3a (tests/iron_line_reference_town.gd, pinned on 612f730). On: a smelting
# hearth or bloomery stands only on iron with woods near, digs 2 ore and fells 12 wood a bar, makes none
# in winter; a toolmaker works iron first, 5 tools a bar, in winter too, and wood tools without it; a
# trader may offer iron, so a town without ore can buy it; the market brings the smelter's own iron to
# the smith; the tools outlook counts iron; the stage and tallies save and play on as the original does.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const HuntingTest = preload("res://tests/hunting_grounds_validation.gd")
const Reference = preload("res://tests/iron_line_reference_town.gd")

# On the reference town's land: iron at x 40-44, y 4-9; woods from x 46.
const SMELTER_SITE: Vector2i = Vector2i(43, 6)
const SUMMER_DAY: int = 120
const WINTER_DAY: int = 300

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_off_plays_as_before_c3a()
	test_off_changes_nothing_in_an_iron_town()
	test_smelting_stands_on_iron_by_woods()
	test_the_trial_alone_offers_smelting()
	test_a_smith_keeps_its_iron()
	test_the_bloomery_and_the_hearth()
	test_each_bar_takes_ore_and_wood()
	test_no_smelting_in_winter()
	test_ore_worked_out_frees_the_family()
	test_the_toolmaker_works_iron()
	test_traders_deal_in_iron_only_under_the_meta()
	test_a_town_without_ore_buys_iron()
	test_the_market_brings_iron_to_the_smith()
	test_the_outlook_counts_iron()
	test_the_smelters_terms()
	test_the_stores_show_iron()
	test_saved_and_played_on()
	test_a_played_town_is_deterministic()
	if failure_count > 0:
		push_error("Iron line validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Iron line validation passed.")
	quit()

func profile(calling: String) -> Dictionary:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	return CultureValues.make_random_profile(rng, {
		CultureValues.CATEGORY_CALLING: [calling],
		CultureValues.CATEGORY_WORK_ETHIC: ["steady"],
		CultureValues.CATEGORY_HOME_PLACE: ["monument_makers"],
	})

# A family-led town on the reference town's land (iron beside the woods; `ore` false: no iron at all),
# every family neutral.
func town(on: bool, ore: bool = true) -> City:
	var city: City = ConstructionTest.make_city()
	city.local_map = Reference.land()
	if not ore:
		for row: Array in city.local_map:
			for tile: Dictionary in row:
				if str(tile["resource"]) == "iron":
					tile["resource"] = "none"
	city.logistics.mark_layout_changed()
	city.logistics.ensure_ready()
	city.influence.enabled = true
	city.resources["food"] = 5000
	city.resources["wood"] = 500
	city.resources["tools"] = 200
	for household: Household in city.households:
		household.set_values(profile("road"))
		for axis: String in HouseholdCharacter.AXES:
			household.personality[axis] = 0
		household.value_strengths.clear()
		for value_id: String in HouseholdCharacter.get_held_values(household):
			household.value_strengths[value_id] = 0
	if on:
		city.set_meta(IronLine.META, true)
	city.set_meta("hunger_horizon_only", true)
	return city

func give(city: City, household: Household, type: String, origin: Vector2i) -> Building:
	var building: Building = Building.new(-1, type, origin, city.construction.get_size(type))
	city.add_building(building, household)
	return building

func has_reason(terms: Array, reason: String) -> bool:
	return terms.any(func(term: Dictionary) -> bool: return str(term["reason"]).begins_with(reason))

# What a workplace makes over some days, worked by a neutral two-adult family in a town with no map
# (so the land sets no limit), on `day` of the year: {"iron", "tools", "wood_used", "iron_used"}.
func make_over(type: String, days: int, day: int, iron: int, wood: int, on: bool = true) -> Dictionary:
	var city: City = City.new("Iron Town", Vector2(6, 6), City.ROLE_PLAYER, 0)
	if on:
		city.set_meta(IronLine.META, true)
	city.day_of_year = day
	city.resources["food"] = 100000
	city.resources["food_shortage"] = false
	city.resources["wood"] = wood
	city.resources["iron"] = iron
	city.resources["tools"] = 0
	var home: Building = Building.new(0, Building.BUILDING_HOUSE)
	city.buildings.append(home)
	var family: Household = Household.new(1, home.id, Household.WORK_PREF_NEUTRAL, 2, Household.RESIDENCE_HOUSED)
	family.working_adults = 2
	family.update_labor_capacity()
	family.move_to_house(home.id)
	family.set_values(profile("road"))
	city.households.append(family)
	var building: Building = Building.new(1, type)
	city.buildings.append(building)
	building.assign_household(family, Building.ASSIGNMENT_PLAYER)
	city.update_household_assignments()
	for tick in range(days):
		city.resources["production_tick_count"] = tick
		city.apply_building_production(building)
	return {"iron": int(city.resources.get("iron", 0)) - iron, "tools": int(city.resources["tools"]), "wood_used": wood - int(city.resources["wood"]), "city": city, "building": building}

# --- Off ------------------------------------------------------------------------------------------

# The reference town (iron by the woods, a toolmaker with iron in store, a family of the Deep Earth,
# traders by road, the shared compact's market), played 240 days with no meta, saves field for field
# as the same script's town did on the build before C3a (612f730).
func test_off_plays_as_before_c3a() -> void:
	var city: City = Reference.make()
	Reference.play(city)
	var md5: String = Reference.fingerprint(city)
	_check(md5 == Reference.REFERENCE_MD5, "with the meta off the reference town plays exactly as before C3a: %s, expected %s" % [md5, Reference.REFERENCE_MD5])
	_check(city.iron_line.is_empty() and city.iron_line_stage == 0 and int(city.resources["iron"]) == 40, "and C3a's state stays empty, the iron untouched")
	var on: City = Reference.make()
	on.set_meta(IronLine.META, true)
	Reference.play(on)
	_check(Reference.fingerprint(on) != md5, "with it on the same town plays differently, so the reference meets what C3a changes")
	_check(on.iron_line_stage == IronLine.STAGE_IRON and int(on.resources.get("iron", 0)) < 40, "on, the stage is saved and the toolmaker worked the iron: %d left" % int(on.resources.get("iron", 0)))

func test_off_changes_nothing_in_an_iron_town() -> void:
	var city: City = town(false)
	_check(not FamilyInitiative.get_occupations(city).has(Building.BUILDING_BLOOMERY), "off: no smelting is offered: %s" % str(FamilyInitiative.get_occupations(city)))
	var deep: Household = city.households[0]
	deep.set_values(profile("deep_earth"))
	_check(not HouseholdEconomy.get_known_trades(deep, city).has(Building.BUILDING_BLOOMERY) and not FamilyAmbitions.get_calling_work(deep, city).has(Building.BUILDING_BLOOMERY), "off: a family of the Deep Earth knows and wants no smelting")
	_check(TownLedger.get_shown_goods(city) == TownLedger.SHOWN_GOODS, "off: the stores show nothing new")
	city.resources["iron"] = 30
	_check(FamilyInitiative.count_use(city, IronLine.IRON, 90) == 0.0 and FamilyInitiative.get_shortage(city, IronLine.IRON) == 0.0, "off: no use of iron is counted")
	_check(not ToolOutlook.read(city).has("iron_worked"), "off: the tools outlook reads as before")
	var wood_only: Dictionary = make_over(Building.BUILDING_TOOLMAKER, 30, SUMMER_DAY, 50, 1000, false)
	var no_iron: Dictionary = make_over(Building.BUILDING_TOOLMAKER, 30, SUMMER_DAY, 0, 1000, false)
	_check(int(wood_only["iron"]) == 0 and int(wood_only["tools"]) == int(no_iron["tools"]) and int(wood_only["tools"]) >= 30 and int(wood_only["wood_used"]) == 2 * int(wood_only["tools"]), "off: a toolmaker leaves the iron in store and makes wood tools: %s" % str(wood_only))
	city.logistics.ensure_ready()
	var before: Dictionary = GameState.capture_city(city)
	IronLine.advance_month(city)
	_check(GameState.capture_city(city) == before, "off: the month step writes nothing")

# --- Where smelting stands ------------------------------------------------------------------------

func test_smelting_stands_on_iron_by_woods() -> void:
	var city: City = town(true)
	_check(FamilyInitiative.get_occupations(city).has(Building.BUILDING_BLOOMERY), "on: smelting is a trade families choose")
	_check(city.construction.validate(Building.BUILDING_SMELTING_HEARTH, SMELTER_SITE)["is_valid"] == true and city.construction.validate(Building.BUILDING_BLOOMERY, SMELTER_SITE)["is_valid"] == true, "a hearth and a bloomery on the iron by the woods")
	_check(city.construction.validate(Building.BUILDING_SMELTING_HEARTH, Vector2i(30, 20))["is_valid"] == false, "none on open ground without iron")
	# Rough ground with no iron: the iron tiles' neighbours made rough and bare.
	for y in range(4, 10):
		city.local_map[y][38]["type"] = "rough"
		city.local_map[y][39]["type"] = "rough"
	city.logistics.mark_layout_changed()
	_check(city.construction.validate(Building.BUILDING_SMELTING_HEARTH, Vector2i(38, 5))["is_valid"] == false, "none on rough ground without iron")
	var desire: Dictionary = FamilyInitiative.get_work_desire(city, city.households[0], Building.BUILDING_BLOOMERY)
	_check(bool(desire.get("available", true)) and desire.has("site") and TownDeposits.get_footprint_factor(city.local_map, desire["site"], Vector2i(2, 2), TownDeposits.IRON) > 0.0, "a family can take it up on the iron: %s" % str(desire.get("site", "no site")))
	_check(TownLand.get_reach_kind(Building.BUILDING_SMELTING_HEARTH) == TownLand.IRON and BuildingTiers.get_upgrade_type(Building.BUILDING_SMELTING_HEARTH) == Building.BUILDING_BLOOMERY, "the hearth stands on iron and grows into the bloomery")
	var deep: Household = city.households[1]
	deep.set_values(profile("deep_earth"))
	_check(FamilyAmbitions.get_calling_work(deep, city).has(Building.BUILDING_BLOOMERY) and HouseholdEconomy.get_known_trades(deep, city).has(Building.BUILDING_BLOOMERY), "a family of the Deep Earth is drawn to it and knows it")
	# Iron with no woods near it: no site.
	var bare: City = town(true)
	for row: Array in bare.local_map:
		for tile: Dictionary in row:
			tile["has_trees"] = false
	bare.logistics.mark_layout_changed()
	_check(bare.construction.validate(Building.BUILDING_SMELTING_HEARTH, SMELTER_SITE)["is_valid"] == false, "none on iron with no woods near for its charcoal")
	_check(not bool(FamilyInitiative.get_work_desire(bare, bare.households[0], Building.BUILDING_BLOOMERY).get("available", true)), "so no family can take it up there")
	var no_ore: City = town(true, false)
	_check(not bool(FamilyInitiative.get_work_desire(no_ore, no_ore.households[0], Building.BUILDING_BLOOMERY).get("available", true)), "nor in a town without ore")
	_check(not FamilyAmbitions.get_calling_work(deep, no_ore).has(Building.BUILDING_BLOOMERY), "nor wish for it")

# --- The rates ------------------------------------------------------------------------------------

# The Town rules trial sets only the saved stage, with no meta (save audit and code review, 2026-12-13):
# smelting must be offered all the same, and still after a save and load.
func test_the_trial_alone_offers_smelting() -> void:
	var city: City = town(false)
	_check(not FamilyInitiative.get_occupations(city).has(Building.BUILDING_BLOOMERY), "before the trial no smelting is offered")
	city.iron_line_stage = 1
	_check(not city.has_meta(IronLine.META) and IronLine.is_on(city), "the trial alone turns the line on")
	_check(FamilyInitiative.get_occupations(city).has(Building.BUILDING_BLOOMERY), "and offers smelting: %s" % str(FamilyInitiative.get_occupations(city)))
	var loaded: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	_check(FamilyInitiative.get_occupations(loaded).has(Building.BUILDING_BLOOMERY), "and after a save and load")

# A toolmaker family keeps a month of its own iron work back from market, and wants no more than the
# other families hold.
func test_a_smith_keeps_its_iron() -> void:
	var city: City = town(true)
	var smith: Household = city.households[0]
	var shop: Building = give(city, smith, Building.BUILDING_TOOLMAKER, Vector2i(6, 6))
	var month: int = IronLine.get_month_of_iron(city, shop)
	TownLedger.credit(city, smith, IronLine.IRON, month, "made")
	_check(TownMarket.get_keep(city, smith, IronLine.IRON) >= month, "the smith keeps its month of iron (%d)" % month)
	_check(not TownMarket.get_offers(city, smith).has(IronLine.IRON), "and offers none of it")
	var wants: Dictionary = {}
	IronLine.add_market_wants(city, smith, wants)
	_check(not wants.has(IronLine.IRON), "with no other family holding iron, it wants none at market")

func test_the_bloomery_and_the_hearth() -> void:
	var bloomery: Dictionary = make_over(Building.BUILDING_BLOOMERY, 300, SUMMER_DAY, 0, 0)
	var expected: float = EconomyBalance.BLOOMERY_SELF_IRON_PER_DAY * 300.0
	_check(absf(float(bloomery["iron"]) - expected) <= 4.0, "a bloomery makes about a quarter bar a day: %d in 300 days" % int(bloomery["iron"]))
	_check((bloomery["building"] as Building).needs_maintenance() and int(EconomyBalance.get_build_cost(Building.BUILDING_BLOOMERY).get("wood", 0)) == 10 and int(EconomyBalance.get_build_cost(Building.BUILDING_BLOOMERY).get("tools", 0)) == 1, "it takes tool upkeep and costs 10 wood and a tool")
	_check(int(((bloomery["city"] as City).iron_line.get("made", {}) as Dictionary).get(Building.BUILDING_BLOOMERY, 0)) == int(bloomery["iron"]), "the town counts it by source: %s" % str((bloomery["city"] as City).iron_line))
	var hearth: Dictionary = make_over(Building.BUILDING_SMELTING_HEARTH, 300, SUMMER_DAY, 0, 0)
	var ratio: float = float(hearth["iron"]) / float(bloomery["iron"])
	_check(absf(ratio - EconomyBalance.TIER0_OUTPUT_FRACTION) < 0.05, "the smelting hearth makes a third of that: ratio %.3f" % ratio)
	_check(not (hearth["building"] as Building).needs_maintenance() and EconomyBalance.get_build_cost(Building.BUILDING_SMELTING_HEARTH).is_empty() and is_equal_approx(float(EconomyBalance.BUILD_WORK_DAYS[Building.BUILDING_SMELTING_HEARTH]), 3.0), "with no tools, costing nothing and three days to set up")

func test_each_bar_takes_ore_and_wood() -> void:
	var city: City = town(true)
	city.day_of_year = SUMMER_DAY
	var smelter: Building = give(city, city.households[0], Building.BUILDING_BLOOMERY, SMELTER_SITE)
	var ore: int = TownDeposits.get_left_under(city, smelter)
	var timber: int = city.woodland.get_standing_timber()
	_check(ore == 4 * EconomyBalance.IRON_DEPOSIT_UNITS_PER_TILE, "four iron tiles underfoot: %d" % ore)
	for _day in range(60):
		city.apply_building_production(smelter)
	var made: int = int(city.resources.get("iron", 0))
	_check(made > 0, "it smelted: %d" % made)
	_check(TownDeposits.get_left_under(city, smelter) == ore - EconomyBalance.ORE_PER_IRON * made, "each bar dug 2 ore: %d bars, ore %d -> %d" % [made, ore, TownDeposits.get_left_under(city, smelter)])
	_check(timber - city.woodland.get_standing_timber() == EconomyBalance.SELF_SMELT_WOOD_PER_IRON * made, "and felled 12 wood: %d" % (timber - city.woodland.get_standing_timber()))
	_check(int(city.resources["wood"]) == 500, "its charcoal's wood never reaches the store")

func test_no_smelting_in_winter() -> void:
	var winter: Dictionary = make_over(Building.BUILDING_BLOOMERY, 60, WINTER_DAY, 0, 0)
	_check(int(winter["iron"]) == 0, "no smelting in winter: %d" % int(winter["iron"]))
	var city: City = town(true)
	city.day_of_year = WINTER_DAY
	var smelter: Building = give(city, city.households[0], Building.BUILDING_BLOOMERY, SMELTER_SITE)
	var ore: int = TownDeposits.get_left_under(city, smelter)
	var timber: int = city.woodland.get_standing_timber()
	for _day in range(30):
		city.apply_building_production(smelter)
	_check(TownDeposits.get_left_under(city, smelter) == ore and city.woodland.get_standing_timber() == timber, "nor digging or felling for it")

func test_ore_worked_out_frees_the_family() -> void:
	var city: City = town(true)
	city.day_of_year = SUMMER_DAY
	var smelter: Building = give(city, city.households[0], Building.BUILDING_BLOOMERY, SMELTER_SITE)
	for y in range(smelter.tile.y, smelter.tile.y + smelter.size.y):
		for x in range(smelter.tile.x, smelter.tile.x + smelter.size.x):
			if TownDeposits.is_deposit(city.local_map[y][x], TownDeposits.IRON):
				city.local_map[y][x]["deposit_left"] = 1
	for _day in range(30):
		city.apply_building_production(smelter)
	_check(int(city.resources.get("iron", 0)) <= 2, "a bar needs two ore: one a tile under four tiles makes at most two")
	_check(TownDeposits.is_worked_out(city, smelter) and smelter.assigned_household_id < 0, "a smelter with its ore worked out lets its family go")

# --- The toolmaker ---------------------------------------------------------------------------------

# A day's work is a wood tool or a bar (TOOLMAKER_IRON_PER_DAY to TOOLMAKER_TOOLS_PER_DAY, both 1), so
# the wood-only run's tools count the days' work (its family's pace included).
func test_the_toolmaker_works_iron() -> void:
	var none: Dictionary = make_over(Building.BUILDING_TOOLMAKER, 30, SUMMER_DAY, 0, 1000)
	var work: int = int(none["tools"])
	_check(work >= 30 and int(none["wood_used"]) == 2 * work, "without iron it makes wood tools as before, two wood each: %s" % str(none))
	var iron: Dictionary = make_over(Building.BUILDING_TOOLMAKER, 30, SUMMER_DAY, 100, 1000)
	_check(int(iron["iron"]) == -work and int(iron["tools"]) == work * EconomyBalance.TOOLS_PER_IRON and int(iron["wood_used"]) == 0, "a toolmaker with iron works a bar for each day's work into five tools, and no wood: %s" % str(iron))
	var winter: Dictionary = make_over(Building.BUILDING_TOOLMAKER, 30, WINTER_DAY, 100, 0)
	_check(int(winter["tools"]) == work * EconomyBalance.TOOLS_PER_IRON, "also in winter, with no wood at all: %d tools" % int(winter["tools"]))
	var short: Dictionary = make_over(Building.BUILDING_TOOLMAKER, 30, SUMMER_DAY, 10, 1000)
	_check(int(short["iron"]) == -10 and int(short["tools"]) == 10 * EconomyBalance.TOOLS_PER_IRON + (work - 10) and int(short["wood_used"]) == 2 * (work - 10), "iron first, then wood: %s" % str(short))
	_check(int(((iron["city"] as City).iron_line.get("month", {}) as Dictionary).get("worked", 0)) == work, "the month's iron worked is tallied: %s" % str((iron["city"] as City).iron_line))
	var mender: Dictionary = make_over("tool_mender", 300, SUMMER_DAY, 1000, 0)
	var ratio: float = float(mender["tools"]) / (300.0 * EconomyBalance.TOOLS_PER_IRON)
	_check(absf(ratio - EconomyBalance.TIER0_OUTPUT_FRACTION) < 0.03, "a tool mender working iron makes a third: ratio %.3f" % ratio)

# --- Traders -----------------------------------------------------------------------------------------

# Traders' goods over many visits, for a town with or without the meta.
func trader_goods(on: bool) -> Dictionary:
	var city: City = town(on)
	city.logistics.ensure_ready()
	var seen: Dictionary = {"wants": 0, "offers": 0, "amount": 0, "visits": 0}
	for visit in range(60):
		city.trade.visits = visit
		city.trade.arrive(city.construction.day, TownTrade.LINK_ROAD)
		seen["visits"] = int(seen["visits"]) + 1
		if city.trade.wants.has(IronLine.IRON):
			seen["wants"] = int(seen["wants"]) + 1
		if city.trade.offers.has(IronLine.IRON):
			seen["offers"] = int(seen["offers"]) + 1
			seen["amount"] = int(city.trade.offers[IronLine.IRON])
	return seen

func test_traders_deal_in_iron_only_under_the_meta() -> void:
	var off: Dictionary = trader_goods(false)
	_check(int(off["wants"]) == 0 and int(off["offers"]) == 0, "off: no trader deals in iron: %s" % str(off))
	var on: Dictionary = trader_goods(true)
	_check(int(on["offers"]) >= 10 and int(on["offers"]) <= 30 and int(on["wants"]) > 0, "on: iron is on offer at about a third of visits, and sometimes wanted: %s" % str(on))
	_check(int(on["amount"]) == int(EconomyBalance.TRADER_IRON_GRAIN / EconomyBalance.VALUE_IN_GRAIN["iron"]), "a trader offering iron carries about ten bars: %d" % int(on["amount"]))

func test_a_town_without_ore_buys_iron() -> void:
	var city: City = town(true, false)
	city.logistics.ensure_ready()
	city.trade.trader_until_day = city.construction.day + 5
	city.trade.wants = {"food": 80}
	city.trade.offers = {IronLine.IRON: 10}
	var lots: Array[Dictionary] = city.trade.get_lots()
	_check(lots.size() == 1 and str(lots[0]["get"]) == IronLine.IRON and int(lots[0]["get_amount"]) == 1, "a bar's lot gives enough food for one: %s" % str(lots))
	var food: int = int(city.resources["food"])
	_check(city.trade.accept_lot(0) and int(city.resources["iron"]) == 1 and food - int(city.resources["food"]) == int(lots[0]["give_amount"]), "the player takes it and the community holds the bar")
	var smith: Building = give(city, city.households[0], Building.BUILDING_TOOLMAKER, Vector2i(30, 16))
	var tools: int = int(city.resources["tools"])
	city.day_of_year = WINTER_DAY
	city.apply_building_production(smith)
	_check(int(city.resources.get("iron", 0)) == 0 and int(city.resources["tools"]) >= tools + EconomyBalance.TOOLS_PER_IRON, "and its toolmaker works it, even in winter: %d tools" % (int(city.resources["tools"]) - tools))

# --- The market ---------------------------------------------------------------------------------------

func test_the_market_brings_iron_to_the_smith() -> void:
	var city: City = town(true)
	TownCompact.set_preset(city, "shared")
	city.logistics.ensure_ready()
	var bloomer: Household = city.households[0]
	var smith_family: Household = city.households[1]
	give(city, smith_family, Building.BUILDING_TOOLMAKER, Vector2i(30, 16))
	TownLedger.credit(city, bloomer, IronLine.IRON, 12, "test")
	TownLedger.credit(city, smith_family, "food", 2000, "test")
	var wants: Dictionary = TownMarket.get_wants(city, smith_family)
	_check(int(wants.get(IronLine.IRON, 0)) == mini(EconomyBalance.WORKSHOP_INPUT_MARKET_DAYS, 12), "a toolmaker family wants a month of iron, no more than the 12 others hold: %s" % str(wants))
	TownMarket.hold(city)
	_check(TownLedger.get_share(smith_family, IronLine.IRON) > 0 and TownLedger.get_share(bloomer, IronLine.IRON) < 12, "on the market day the smelter's own iron goes to the smith: smith %d, smelter %d" % [TownLedger.get_share(smith_family, IronLine.IRON), TownLedger.get_share(bloomer, IronLine.IRON)])
	var off: City = town(false)
	TownCompact.set_preset(off, "shared")
	give(off, off.households[1], Building.BUILDING_TOOLMAKER, Vector2i(30, 16))
	_check(not TownMarket.get_wants(off, off.households[1]).has(IronLine.IRON), "off: no family wants iron")

# --- Readers ----------------------------------------------------------------------------------------

func test_the_outlook_counts_iron() -> void:
	var city: City = town(true)
	give(city, city.households[0], Building.BUILDING_TOOLMAKER, Vector2i(30, 16))
	for i in range(1, 5):
		give(city, city.households[i], Building.BUILDING_FARM, Vector2i(4 + 4 * i, 1))
	city.resources["wood"] = 0
	var wood_only: Dictionary = ToolOutlook.read(city)
	city.resources["iron"] = 120
	var with_iron: Dictionary = ToolOutlook.read(city)
	_check(float(with_iron["iron_worked"]) > 0.0 and float(with_iron["making"]) > float(wood_only["making"]) + 20.0, "iron in store raises the tools making: %.1f against %.1f" % [float(with_iron["making"]), float(wood_only["making"])])
	_check(is_equal_approx(float(with_iron["iron_worked"]), 10.0), "120 bars over a year: 10 a month worked: %.2f" % float(with_iron["iron_worked"]))
	_check(FamilyInitiative.count_use(city, IronLine.IRON, 30) > 0.0, "toolmakers count as users of iron")
	_check(FamilyInitiative.get_shortage(city, IronLine.IRON) == 0.0, "iron is never an essential shortage: the toolmaker works wood without it")
	city.iron_line = {"last_month": {"worked": 9, "made": 0}, "made": {Building.BUILDING_BLOOMERY: 30}}
	city.resources["iron"] = 14
	var line: String = IronLine.describe_for_outlook(city)
	_check(line.contains("worked 9 iron last month (45 tools); 14 iron in store") and line.contains("made none"), "the card says what the toolmakers worked: %s" % line)
	_check(ToolOutlook.get_lines(ToolOutlook.read(city)).has(line), "on the tools card")

func test_the_smelters_terms() -> void:
	var city: City = town(true)
	give(city, city.households[1], Building.BUILDING_TOOLMAKER, Vector2i(30, 16))
	var family: Household = city.households[0]
	var desire: Dictionary = FamilyInitiative.get_work_desire(city, family, Building.BUILDING_BLOOMERY)
	_check(has_reason(desire["terms"], "no one makes iron"), "a would-be smelter sees that no one makes iron: %s" % str(desire["terms"]))
	_check(not has_reason(desire["terms"], "the town has more iron than it uses"), "iron the toolmakers would work is not a pile no one uses")
	city.resources["food"] = 0
	var hungry: Dictionary = FamilyInitiative.get_work_desire(city, family, Building.BUILDING_BLOOMERY)
	_check(has_reason(hungry["terms"], "the town's food isn't secure yet"), "a deposit trade weighs the town's food: %s" % str(hungry["terms"]))
	city.resources["food"] = 5000
	give(city, city.households[2], Building.BUILDING_BLOOMERY, SMELTER_SITE)
	var second: Dictionary = FamilyInitiative.get_work_desire(city, family, Building.BUILDING_BLOOMERY)
	_check(has_reason(second["terms"], "others already make iron"), "a second smelter meets the first: %s" % str(second["terms"]))

func test_the_stores_show_iron() -> void:
	var city: City = town(true)
	_check(TownLedger.get_shown_goods(city).has(IronLine.IRON), "on: the stores list iron")
	city.resources["iron"] = 7
	var card: Dictionary = SidebarCommunityPage.get_treasury_card(city)
	_check(str(card).contains("7 iron"), "the treasury card shows it: %s" % str(card))
	var smith: Building = give(city, city.households[0], Building.BUILDING_TOOLMAKER, Vector2i(30, 16))
	_check(str(ProductionRequirementHelper.get_requirement_lines(city, smith)).contains("Working iron: 7 in store"), "the toolmaker's info says it works iron")
	_check(str(SiteSurvey.get_lines(city.local_map, null)).contains("ore with woods by it") and str(SiteSurvey.get_lines(town(true, false).local_map, null)).contains("Iron: none in reach"), "the site survey says whether iron is in reach")

# --- Saves and determinism ------------------------------------------------------------------------

# A town with a smelter and a toolmaker on the iron, played past its first month (the meta copied to
# the stage), saved mid-line, loaded without the meta, and played on 60 days alongside the original.
func line_town() -> City:
	var city: City = town(true)
	TownCompact.set_preset(city, "shared")
	city.resources["food"] = 3000
	give(city, city.households[0], Building.BUILDING_BLOOMERY, SMELTER_SITE)
	give(city, city.households[1], Building.BUILDING_TOOLMAKER, Vector2i(30, 16))
	for i in range(2, city.households.size()):
		give(city, city.households[i], "forager_garden", Vector2i(10 + 4 * i, 38))
	return city

func test_saved_and_played_on() -> void:
	var city: City = line_town()
	city.day_of_year = -1
	play(city, 130)
	_check(city.iron_line_stage == IronLine.STAGE_IRON and IronLine.get_made_total(city) > 0 and int(city.iron_line.get("worked", 0)) > 0, "the smelter made iron and the toolmaker worked it before the save: %s" % str(city.iron_line))
	city.logistics.ensure_ready()
	var loaded: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	loaded.set_meta("hunger_horizon_only", true)
	_check(loaded.iron_line == city.iron_line and loaded.iron_line_stage == IronLine.STAGE_IRON and IronLine.is_on(loaded), "the stage and the tallies come back, and the line is on without the meta")
	_check(int(loaded.resources.get("iron", 0)) == int(city.resources.get("iron", 0)), "and the iron in store")
	city.remove_meta(IronLine.META)
	play(city, 60)
	play(loaded, 60)
	city.logistics.ensure_ready()
	loaded.logistics.ensure_ready()
	_check(GameState.capture_city(loaded) == GameState.capture_city(city), "a loaded town plays on as the original")
	var old: Dictionary = GameState.capture_city(town(false))
	(old["fields"] as Dictionary).erase("iron_line_stage")
	(old["fields"] as Dictionary).erase("iron_line")
	var from_old: City = GameState.restore_city(old)
	_check(from_old.iron_line_stage == 0 and from_old.iron_line.is_empty() and not IronLine.is_on(from_old), "a save from before C3a loads with the line off")

func test_a_played_town_is_deterministic() -> void:
	var first: City = line_town()
	var second: City = line_town()
	play(first, 150)
	play(second, 150)
	first.logistics.ensure_ready()
	second.logistics.ensure_ready()
	_check(GameState.capture_city(first) == GameState.capture_city(second), "the same town on the line plays the same twice")

func play(city: City, days: int) -> void:
	for _day in range(days):
		city.tick()
		if city.construction.day % 30 == 0:
			city.advance_household_lifecycle_month(0)

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
