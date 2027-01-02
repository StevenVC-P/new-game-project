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
	# C3b, the line splits (meta "c3_iron_line").
	test_c3b_off_plays_as_before()
	test_the_split_offers_the_stages()
	test_the_mine_rests_without_use()
	test_the_mine_and_the_collier()
	test_the_bloomery_buys_or_falls_back()
	test_the_smith_takes_charcoal()
	test_a_split_town_runs_and_breaks()
	test_the_petition_names_the_short_stage()
	test_split_saved_and_played_on()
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
func make_over(type: String, days: int, day: int, iron: int, wood: int, on: bool = true, line: bool = false, extra: Dictionary = {}) -> Dictionary:
	var city: City = City.new("Iron Town", Vector2(6, 6), City.ROLE_PLAYER, 0)
	if on:
		city.set_meta(IronLine.META, true)
	if line:
		city.set_meta(IronLine.META_LINE, true)
	city.day_of_year = day
	city.resources["food"] = 100000
	city.resources["food_shortage"] = false
	city.resources["wood"] = wood
	city.resources["iron"] = iron
	city.resources["tools"] = 0
	# The ore's user, worked but not played, so a mine doesn't rest (IronLine.limit_digging).
	if BuildingTiers.get_base_type(type) == Building.BUILDING_MINE:
		var user: Building = Building.new(2, Building.BUILDING_BLOOMERY)
		user.assigned_workers = user.required_workers
		city.buildings.append(user)
	for good: String in extra.keys():
		city.resources[good] = int(extra[good])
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
	return {"iron": int(city.resources.get("iron", 0)) - iron, "tools": int(city.resources["tools"]), "wood_used": wood - int(city.resources["wood"]), "ore": int(city.resources.get("ore", 0)) - int(extra.get("ore", 0)), "charcoal": int(city.resources.get("charcoal", 0)) - int(extra.get("charcoal", 0)), "city": city, "building": building}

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

# --- C3b, the line splits ---------------------------------------------------------------------------

# The reference town's full saved state with C3a's meta alone, generated on develop 21dd1cd (C3a merged,
# before C3b) from Reference.make() with IronLine.META set, Reference.play() and the capture below.
# Pinned anew 2026-12-27: town-wide sums settle once a day (9ad6bcc) and paths once a week (08f3b07), for speed.
# And again the same day: shared water, woods and pasture are settled before anyone works (City.open_work).
# Pinned anew 2026-12-27: saves no longer hold the removed wood plans and farming year; play is the same (checked apart).
const C3A_REFERENCE_MD5: String = "c8512394afb80c8b986dd4a21860547d"
# A mine on the ore's north-west corner and a collier's hearth by the woods, on the reference land.
const MINE_SITE: Vector2i = Vector2i(40, 4)
const COLLIER_SITE: Vector2i = Vector2i(43, 12)

func test_c3b_off_plays_as_before() -> void:
	var c3a: City = Reference.make()
	c3a.set_meta(IronLine.META, true)
	Reference.play(c3a)
	c3a.logistics.ensure_ready()
	var saved: Dictionary = GameState.capture_city(c3a)
	# Saved since the pin; empty while the product lines are off.
	_check((saved["fields"]["product_lines"] as Dictionary).is_empty(), "the product lines keep nothing in it")
	(saved["fields"] as Dictionary).erase("product_lines")
	_check((saved["fields"]["common_calls"] as Dictionary).is_empty(), "no call was made on the families' stores")
	(saved["fields"] as Dictionary).erase("common_calls")
	_check((saved["fields"]["wagon_train"] as Dictionary).is_empty(), "and no wagons were sent")
	(saved["fields"] as Dictionary).erase("wagon_train")
	_check((saved["fields"]["common_woods"] as Dictionary).is_empty(), "and the woods have no rule")
	(saved["fields"] as Dictionary).erase("common_woods")
	_check((saved["fields"]["town_orders"] as Dictionary).is_empty(), "nor has the town ordered anything")
	(saved["fields"] as Dictionary).erase("town_orders")
	for key: String in ["steward", "carried_names", "realm"]:
		_check((saved["fields"][key] as Dictionary).is_empty(), "nor does anyone keep it, or did it come from another town: %s" % key)
		(saved["fields"] as Dictionary).erase(key)
	# The year being counted (YearTale) watches the town and changes nothing in it.
	(saved["fields"] as Dictionary).erase("year_tale")
	_check((saved["fields"]["nation"] as Dictionary).is_empty(), "nor does a nation's coin")
	(saved["fields"] as Dictionary).erase("nation")
	_check((saved["trade"]["sisters"] as Dictionary).is_empty(), "nor does a town alone deal with others of the player's")
	(saved["trade"] as Dictionary).erase("sisters")
	# The battles trial (TownBattle), off.
	var defense: Dictionary = saved["defense"]
	_check(not bool(defense["battles"]) and (defense["battle_reports"] as Array).is_empty() and int(defense["wounded"]) + int(defense["killed"]) == 0, "nor do battles, off")
	_check(defense["drill"] == "none" and not bool(defense["musters"]) and (defense["mustered_household_ids"] as Array).is_empty() and (defense["drilling_household_ids"] as Array).is_empty(), "and no one drills")
	_check(not bool(defense["pays"]) and defense["raid_kind"] == "" and int(defense["tribute_day"]) == -1 and (defense["tradition"] as Dictionary).is_empty(), "nor is anyone paid, or known for a way of fighting")
	_check((defense["camp"] as Dictionary).is_empty() and (defense["march"] as Dictionary).is_empty() and int(defense["quiet_until"]) == 0 and (defense["front"] as Dictionary).is_empty(), "and there is no camp, or front")
	for key: String in Reference.SprintAddedFields.DEFENSE:
		defense.erase(key)
	for household: Dictionary in saved["households"]:
		_check((household["wounds"] as Array).is_empty() and (household["military_proficiency"] as Dictionary).is_empty(), "no one is wounded, or trained")
		household.erase("wounds")
		household.erase("military_proficiency")
		# The days it was helped (TownSocial.count_grant), read only under fair_relief.
		household.erase("grant_days")
		_check(household["came_from"] == "", "nor is anyone written down as from elsewhere")
		household.erase("came_from")
		# Its last decisions, told on its page (FamilyInitiative.note).
		household.erase("decision_log")
	# A field of the market's, empty here (C1f).
	_check((saved["fields"]["market_priced_days"] as Dictionary).is_empty(), "a town without market_review keeps no price days")
	(saved["fields"] as Dictionary).erase("market_priced_days")
	_check((saved["fields"]["perils"] as Dictionary).is_empty(), "nor does the world trouble a bare town")
	# What only a town founded in the game has: its company, its weather and the living market.
	_check((saved["fields"]["founding_company"] as Dictionary).is_empty() and (saved["fields"]["weather"] as Dictionary).is_empty() and (saved["fields"]["mood"] as Dictionary).is_empty() and (saved["fields"]["tenure"] as Dictionary).is_empty() and (saved["fields"]["hired"] as Dictionary).is_empty() and (saved["fields"]["charter"] as Dictionary).is_empty() and (saved["fields"]["guide"] as Dictionary).is_empty() and (saved["fields"]["menus"] as Dictionary).is_empty() and (saved["fields"]["record"] as Dictionary).is_empty() and (saved["fields"]["settlers_chest"] as Dictionary).is_empty() and (saved["fields"]["quarters"] as Dictionary).is_empty() and (saved["fields"]["laws"] as Dictionary).is_empty() and not bool(saved["fields"]["makes_do"]) and (saved["fields"]["works"] as Dictionary).is_empty() and not bool(saved["fields"]["live_market"]) and (saved["fields"]["founding"] as Dictionary).is_empty(), "a bare town has no company, weather or living market")
	for key: String in ["founding_company", "weather", "mood", "tenure", "hired", "charter", "guide", "menus", "record", "settlers_chest", "quarters", "laws", "makes_do", "works", "live_market", "founding", "bargains", "perils", "favours"]:
		(saved["fields"] as Dictionary).erase(key)
	# The kinds of wood and stone things are built of (LocalMaterials), off in the pinned town.
	_check(float(saved["fields"]["hardwood_share"]) < 0.0 and saved["fields"]["quarried_stone"] == "", "its store keeps no account of kinds")
	(saved["fields"] as Dictionary).erase("hardwood_share")
	(saved["fields"] as Dictionary).erase("quarried_stone")
	for building: Dictionary in saved["buildings"]:
		for key: String in Reference.SprintAddedFields.BUILDING:
			building.erase(key)
	for project: Dictionary in saved["projects"]:
		project.erase("wood_kind")
		project.erase("stone_kind")
	# Why families trust the town (FamilyFavours), which a bare town doesn't keep.
	for household: Dictionary in saved["households"]:
		_check((household["trust_log"] as Array).is_empty(), "a bare town keeps no account of trust")
		household.erase("trust_log")
	# How yesterday's hours were spent, which every town now saves.
	for key: String in Reference.SprintAddedFields.INFLUENCE:
		(saved["influence"] as Dictionary).erase(key)
	# Families had numbers then, not names.
	Reference.SprintAddedFields.unname(saved, Reference.SprintAddedFields.get_numbers(saved))
	var md5: String = var_to_str(saved).md5_text()
	_check(md5 == C3A_REFERENCE_MD5, "with C3b's meta off a C3a town plays exactly as before C3b: %s, expected %s" % [md5, C3A_REFERENCE_MD5])
	_check(c3a.iron_line_stage == IronLine.STAGE_IRON and not c3a.iron_line.has(IronLine.FORGE_CREDIT), "and nothing of C3b's is written")
	var alone: City = Reference.make()
	alone.set_meta(IronLine.META_LINE, true)
	Reference.play(alone)
	_check(Reference.fingerprint(alone) == Reference.REFERENCE_MD5 and alone.iron_line_stage == 0 and not IronLine.is_split(alone), "C3b's meta without C3a's changes nothing")
	var both: City = Reference.make()
	both.set_meta(IronLine.META, true)
	both.set_meta(IronLine.META_LINE, true)
	Reference.play(both)
	both.logistics.ensure_ready()
	_check(var_to_str(GameState.capture_city(both)).md5_text() != md5 and both.iron_line_stage == IronLine.STAGE_SPLIT, "with both the town plays differently and saves stage 2")
	var stage1: City = town(true)
	_check(not FamilyInitiative.get_occupations(stage1).has(Building.BUILDING_MINE) and not FamilyInitiative.get_occupations(stage1).has(Building.BUILDING_COLLIER) and not TownLedger.get_shown_goods(stage1).has(IronLine.ORE), "under C3a alone no mine or collier is offered and the stores show no ore")

func split_town() -> City:
	var city: City = town(true)
	city.set_meta(IronLine.META_LINE, true)
	return city

func test_the_split_offers_the_stages() -> void:
	var city: City = split_town()
	var occupations: Array[String] = FamilyInitiative.get_occupations(city)
	_check(IronLine.is_split(city) and occupations.has(Building.BUILDING_MINE) and occupations.has(Building.BUILDING_COLLIER) and occupations.has(Building.BUILDING_BLOOMERY), "split: mining and charcoal burning are trades families choose: %s" % str(occupations))
	_check(TownLedger.get_shown_goods(city).has(IronLine.ORE) and TownLedger.get_shown_goods(city).has(IronLine.CHARCOAL), "the stores show ore and charcoal")
	_check(city.construction.validate(Building.BUILDING_ORE_PIT, MINE_SITE)["is_valid"] == true and city.construction.validate(Building.BUILDING_ORE_PIT, Vector2i(30, 20))["is_valid"] == false, "an ore pit stands on the ore and nowhere else")
	_check(city.construction.validate(Building.BUILDING_CHARCOAL_CLAMP, COLLIER_SITE)["is_valid"] == true and city.construction.validate(Building.BUILDING_CHARCOAL_CLAMP, Vector2i(10, 36))["is_valid"] == false, "a clamp stands by the woods and not on open ground far from them")
	var mine: Dictionary = FamilyInitiative.get_work_desire(city, city.households[0], Building.BUILDING_MINE)
	_check(bool(mine.get("available", true)) and not has_reason(mine["terms"], "no one makes ore") and IronLine.lacks_users(city, IronLine.ORE), "with no bloomery at work a family can mine, but no one misses the ore: %s" % str(mine["terms"]))
	_check(not IronLine.lacks_users(city, IronLine.IRON) and not IronLine.lacks_users(town(true), IronLine.ORE), "only the split line's own goods are weighed so")
	var hungry_city: City = split_town()
	hungry_city.resources["food"] = 0
	_check(has_reason(FamilyInitiative.get_work_desire(hungry_city, hungry_city.households[0], Building.BUILDING_MINE)["terms"], "the town's food isn't secure yet"), "mining is a deposit trade that weighs the town's food")
	var no_ore: City = town(true, false)
	no_ore.set_meta(IronLine.META_LINE, true)
	_check(not bool(FamilyInitiative.get_work_desire(no_ore, no_ore.households[0], Building.BUILDING_MINE).get("available", true)), "no mining in a town without ore")
	var deep: Household = city.households[1]
	deep.set_values(profile("deep_earth"))
	_check(FamilyAmbitions.get_calling_work(deep, city).has(Building.BUILDING_MINE), "a family of the Deep Earth is drawn to the mine")
	_check(FamilyInitiative.get_shortage(city, IronLine.ORE) == 0.0 and FamilyInitiative.get_shortage(city, IronLine.CHARCOAL) == 0.0, "ore and charcoal are never essential shortages")
	give(city, city.households[2], Building.BUILDING_BLOOMERY, SMELTER_SITE)
	_check(FamilyInitiative.count_use(city, IronLine.ORE, 30) > 0.0 and FamilyInitiative.count_use(city, IronLine.CHARCOAL, 30) > 0.0, "a bloomery is a user of ore and charcoal")
	var wanted: Dictionary = FamilyInitiative.get_work_desire(city, city.households[0], Building.BUILDING_MINE)
	_check(has_reason(wanted["terms"], "no one makes ore") and has_reason(FamilyInitiative.get_work_desire(city, city.households[0], Building.BUILDING_COLLIER)["terms"], "no one makes charcoal"), "with a bloomery at work a family sees that no one makes ore, or charcoal: %s" % str(wanted["terms"]))

# The potter's rule for the mine: it digs to NO_USE_STOCK with no bloomery at work, and to a season of a
# bloomery's use beyond that with one, counting only ore the bloomery can draw.
func test_the_mine_rests_without_use() -> void:
	var city: City = split_town()
	city.day_of_year = SUMMER_DAY
	var pit: Building = give(city, city.households[0], Building.BUILDING_MINE, MINE_SITE)
	for _day in range(60):
		city.apply_building_production(pit)
	_check(int(city.resources.get("ore", 0)) == FamilyInitiative.NO_USE_STOCK, "with no bloomery the mine stops at %d ore: %d" % [FamilyInitiative.NO_USE_STOCK, int(city.resources.get("ore", 0))])
	_check(str(IronLine.get_building_lines(city, pit)).contains("no bloomery is at work"), "and says why it rests: %s" % str(IronLine.get_building_lines(city, pit)))
	var bloomery: Building = give(city, city.households[2], Building.BUILDING_BLOOMERY, SMELTER_SITE)
	var season: int = int(ceil(IronLine.get_line_use(city, IronLine.ORE, FamilyInitiative.SHORTAGE_HORIZON_DAYS)))
	for _day in range(300):
		city.apply_building_production(pit)
	_check(season > 0 and int(city.resources["ore"]) == season + FamilyInitiative.NO_USE_STOCK, "with one it digs on to a season's use beyond that: %d, season %d" % [int(city.resources["ore"]), season])
	_check(IronLine.limit_digging(city, 4) == 0, "and then rests")
	# The same ore, all the miner's own: the bloomery can draw none of it, so the mine digs on.
	TownLedger.set_share(city.households[0], IronLine.ORE, int(city.resources["ore"]))
	_check(TownLedger.get_community(city, IronLine.ORE) == 0 and IronLine.limit_digging(city, 4) == 4, "ore stranded in the miner's share doesn't stop the mine")
	city.unassign_building_worker(city.buildings.find(bloomery))
	_check(IronLine.limit_digging(city, 4) == 0, "the bloomery's family gone, it rests again")

func test_the_mine_and_the_collier() -> void:
	var mine: Dictionary = make_over(Building.BUILDING_MINE, 60, SUMMER_DAY, 0, 0, true, true)
	_check(near(int(mine["ore"]), EconomyBalance.ORE_PER_DAY * 60.0), "a mine digs four ore a day: %d in 60" % int(mine["ore"]))
	var pit: Dictionary = make_over(Building.BUILDING_ORE_PIT, 200, SUMMER_DAY, 0, 0, true, true)
	_check(absf(float(pit["ore"]) / (EconomyBalance.ORE_PER_DAY * 200.0) - EconomyBalance.TIER0_OUTPUT_FRACTION) < 0.02 and not (pit["building"] as Building).needs_maintenance(), "an ore pit digs a third by hand, with no tools: %d" % int(pit["ore"]))
	var collier: Dictionary = make_over(Building.BUILDING_COLLIER, 100, SUMMER_DAY, 0, 0, true, true)
	_check(near(int(collier["charcoal"]), EconomyBalance.CHARCOAL_PER_DAY * 100.0), "a collier burns two charcoal a day: %d" % int(collier["charcoal"]))
	var winter: Dictionary = make_over(Building.BUILDING_COLLIER, 60, WINTER_DAY, 0, 0, true, true)
	_check(int(winter["charcoal"]) == 0, "none in winter")
	var off: Dictionary = make_over(Building.BUILDING_COLLIER, 30, SUMMER_DAY, 0, 0, true, false)
	_check(int(off["charcoal"]) == 0, "nor under C3a alone")
	# On the map: a mine digs its deposit down, a collier fells four wood a charcoal.
	var city: City = split_town()
	city.day_of_year = SUMMER_DAY
	var pit_site: Building = give(city, city.households[0], Building.BUILDING_MINE, MINE_SITE)
	var hearth: Building = give(city, city.households[1], Building.BUILDING_COLLIER, COLLIER_SITE)
	var ore: int = TownDeposits.get_left_under(city, pit_site)
	var timber: int = city.woodland.get_standing_timber()
	for _day in range(40):
		city.apply_building_production(pit_site)
		city.apply_building_production(hearth)
	var dug: int = int(city.resources.get("ore", 0))
	var burnt: int = int(city.resources.get("charcoal", 0))
	_check(dug > 0 and TownDeposits.get_left_under(city, pit_site) == ore - dug, "the mine dug %d ore from the deposit underfoot (%d -> %d)" % [dug, ore, TownDeposits.get_left_under(city, pit_site)])
	_check(burnt > 0 and timber - city.woodland.get_standing_timber() == EconomyBalance.CHARCOAL_WOOD_PER_UNIT * burnt and int(city.resources["wood"]) == 500, "the collier burnt %d charcoal from %d wood it felled, none from the store" % [burnt, timber - city.woodland.get_standing_timber()])
	_check(TownLand.get_reach_kind(Building.BUILDING_ORE_PIT) == TownLand.ORE and TownLand.get_reach_kind(Building.BUILDING_CHARCOAL_CLAMP) == TownLand.TIMBER, "the pit lives off its ore, the clamp off the trees")

func test_the_bloomery_buys_or_falls_back() -> void:
	var stock: Dictionary = {"ore": 1000, "charcoal": 1000}
	var bought: Dictionary = make_over(Building.BUILDING_BLOOMERY, 100, SUMMER_DAY, 0, 0, true, true, stock)
	_check(near(int(bought["iron"]), EconomyBalance.BLOOMERY_IRON_PER_DAY * 100.0), "with ore and charcoal to draw a bloomery smelts 1.5 a day: %d in 100" % int(bought["iron"]))
	_check(int(bought["ore"]) == -2 * int(bought["iron"]) and int(bought["charcoal"]) == -2 * int(bought["iron"]), "two ore and two charcoal a bar: %s" % str(bought))
	var winter: Dictionary = make_over(Building.BUILDING_BLOOMERY, 30, WINTER_DAY, 0, 0, true, true, stock)
	_check(int(winter["iron"]) >= 40, "and in winter too: %d" % int(winter["iron"]))
	var hearth: Dictionary = make_over(Building.BUILDING_SMELTING_HEARTH, 300, SUMMER_DAY, 0, 0, true, true, stock)
	_check(absf(float(hearth["iron"]) / (EconomyBalance.BLOOMERY_IRON_PER_DAY * 300.0) - EconomyBalance.TIER0_OUTPUT_FRACTION) < 0.02, "a smelting hearth smelts bought inputs at a third: %d" % int(hearth["iron"]))
	var no_charcoal: Dictionary = make_over(Building.BUILDING_BLOOMERY, 100, SUMMER_DAY, 0, 0, true, true, {"ore": 1000})
	_check(absi(int(no_charcoal["iron"]) - roundi(EconomyBalance.BLOOMERY_SELF_IRON_PER_DAY * 100.0)) <= 2 and int(no_charcoal["ore"]) == 0, "short of charcoal it falls back to its own, a quarter bar a day, and leaves the ore: %s" % str(no_charcoal))
	var no_ore: Dictionary = make_over(Building.BUILDING_BLOOMERY, 100, SUMMER_DAY, 0, 0, true, true, {"charcoal": 1000})
	_check(absi(int(no_ore["iron"]) - 25) <= 2 and int(no_ore["charcoal"]) == 0, "short of ore likewise: %s" % str(no_ore))
	var c3a: Dictionary = make_over(Building.BUILDING_BLOOMERY, 100, SUMMER_DAY, 0, 0, true, false, stock)
	_check(absi(int(c3a["iron"]) - 25) <= 2 and int(c3a["ore"]) == 0, "under C3a alone the store's ore and charcoal are left alone: %s" % str(c3a))
	var waits: Dictionary = (no_charcoal["city"] as City).iron_line.get("month", {})
	_check(int(waits.get("wait_charcoal", 0)) >= 1 and int(waits.get("wait_ore", 0)) == 0, "the line note blames charcoal, not ore: %s" % str(waits))

func test_the_smith_takes_charcoal() -> void:
	var with_charcoal: Dictionary = make_over(Building.BUILDING_TOOLMAKER, 30, SUMMER_DAY, 100, 1000, true, true, {"charcoal": 100})
	var work: int = int(make_over(Building.BUILDING_TOOLMAKER, 30, SUMMER_DAY, 0, 1000)["tools"])
	_check(int(with_charcoal["iron"]) == -work and int(with_charcoal["charcoal"]) == -work and int(with_charcoal["tools"]) == work * EconomyBalance.TOOLS_PER_IRON, "split: a bar takes a charcoal at the forge: %s" % str(with_charcoal))
	var none: Dictionary = make_over(Building.BUILDING_TOOLMAKER, 30, SUMMER_DAY, 100, 1000, true, true)
	_check(int(none["iron"]) == 0 and int(none["tools"]) == work and int(none["wood_used"]) == 2 * work, "without charcoal it leaves the iron and works wood: %s" % str(none))
	_check(int(((none["city"] as City).iron_line.get("month", {}) as Dictionary).get("wait_charcoal", 0)) >= 1, "and the line note says the smith waited for charcoal")
	# A bar the bloomery supplied itself paid its forge's charcoal in its felling (C3a's balance).
	var city: City = make_over(Building.BUILDING_TOOLMAKER, 0, SUMMER_DAY, 0, 1000, true, true)["city"]
	city.resources["iron"] = 10
	city.iron_line[IronLine.FORGE_CREDIT] = 6
	var smith: Building = city.buildings[1]
	for _day in range(12):
		city.apply_building_production(smith)
	_check(int(city.resources["iron"]) == 4 and int(city.iron_line[IronLine.FORGE_CREDIT]) == 0, "six self-supplied bars are worked without charcoal, the rest wait: iron %d, credit %d" % [int(city.resources["iron"]), int(city.iron_line[IronLine.FORGE_CREDIT])])

# A pooled town on the reference land with a mine, a collier's hearth, a bloomery and a toolmaker, each a
# family's, in summer.
func line_split_town() -> City:
	var city: City = split_town()
	city.day_of_year = SUMMER_DAY
	give(city, city.households[0], Building.BUILDING_MINE, MINE_SITE)
	give(city, city.households[1], Building.BUILDING_COLLIER, COLLIER_SITE)
	give(city, city.households[2], Building.BUILDING_BLOOMERY, SMELTER_SITE)
	give(city, city.households[3], Building.BUILDING_TOOLMAKER, Vector2i(30, 16))
	# A bloomery at full pace burns three charcoal a bar with the forge's, more than one collier makes
	# (brief: 1.6 colliers to 0.4 bloomer): a stock to start from.
	city.resources["charcoal"] = 200
	return city

func bloomery_of(city: City) -> Building:
	for building: Building in city.buildings:
		if IronLine.is_bloomery(building):
			return building
	return null

func test_a_split_town_runs_and_breaks() -> void:
	var city: City = line_split_town()
	_check(SidebarOverviewPage.get_iron_line_card(city).is_empty(), "no card before the line has run")
	var made_before: int = IronLine.get_made_total(city)
	play(city, 40)
	var month: Dictionary = city.iron_line.get("month", {})
	var last: Dictionary = city.iron_line.get("last_month", {})
	var bought_days: int = int(month.get("bought_days", 0)) + int(last.get("bought_days", 0))
	var self_days: int = int(month.get("self_days", 0)) + int(last.get("self_days", 0))
	var made: int = IronLine.get_made_total(city) - made_before
	_check(int(city.iron_line.get("ore_made", 0)) > 0 and int(city.iron_line.get("charcoal_made", 0)) > 0, "the mine dug and the collier burnt: %s" % str(city.iron_line))
	_check(bought_days >= 30 and self_days <= 5, "with a mine and a collier the bloomery smelts bought inputs on most days: bought %d, own %d" % [bought_days, self_days])
	var full: float = float(made) / 40.0
	_check(SidebarOverviewPage.get_iron_line_card(city).is_empty(), "no stage held it up, so no card: %s" % str(IronLine.get_waits(city)))
	# The collier's family leaves: the charcoal runs out and the bloomery falls back to its own.
	var collier: Building = null
	for building: Building in city.buildings:
		if IronLine.is_collier(building):
			collier = building
	city.unassign_building_worker(city.buildings.find(collier))
	city.resources["charcoal"] = 0
	city.advance_household_lifecycle_month(0)
	var before: int = IronLine.get_made_total(city)
	play(city, 20)
	var after: float = float(IronLine.get_made_total(city) - before) / 20.0
	# At the family's own pace (its walk, its skill): the bought pace is six times the self pace.
	_check(after <= full / 4.0, "without the collier the bloomery falls to its own pace: %.2f a day against %.2f bought" % [after, full])
	var card: Dictionary = SidebarOverviewPage.get_iron_line_card(city)
	_check(not card.is_empty() and str(card["title"]).contains("charcoal"), "and within the month the Overview says the line is short of charcoal: %s" % str(card))
	_check(str(card["lines"]).contains("Charcoal: no one; the bloomery burns its own") and city.households.any(func(h: Household) -> bool: return str(card["lines"]).contains("Ore: %s" % city.get_household_label(h.id))), "one line a stage, naming who works it: %s" % str(card["lines"]))
	_check(IronLine.get_short_stages(city)[0] == IronLine.CHARCOAL, "the line note blames charcoal: %s" % str(IronLine.get_waits(city)))

func test_the_petition_names_the_short_stage() -> void:
	var city: City = split_town()
	city.day_of_year = SUMMER_DAY
	# A tool mender that can't keep up with twenty workplaces, and a smith that waited on the line.
	give(city, city.households[4], "tool_mender", Vector2i(30, 16))
	for i in range(20):
		city.add_building(Building.new(-1, Building.BUILDING_FARM, Vector2i(2 + 3 * (i % 10), 30 + 3 * (i / 10)), Vector2i(2, 2)))
	city.resources["tools"] = 20
	_check(ToolOutlook.is_short(ToolOutlook.read(city), EconomyBalance.TOOL_WORK_PETITION_MONTHS), "the tools outlook is short: %s" % str(ToolOutlook.read(city)))
	city.iron_line["month"] = {"wait_charcoal": 15, IronLine.SMITH_WAITS: 15}
	var record: Dictionary = TownPetitions.find_work(city, city.construction.day)
	_check(str(record.get("activity", "")) == IronLine.CHARCOAL, "a family is asked to take up charcoal burning: %s" % str(record))
	if not record.is_empty():
		var card: Dictionary = TownPetitions.describe(city, record, city.get_household_by_id(int(record["household"])))
		_check(str(card["title"]).contains("charcoal burning") and str(card["lines"]).contains("short of charcoal burning") and str(card["lines"]).contains("bloomery smelts bought ore"), "its card names the stage and what it unblocks: %s" % str(card))
		TownPetitions.apply_answer(city, record, TownPetitions.BACK)
		var household: Household = city.get_household_by_id(int(record["household"]))
		_check(has_reason(FamilyInitiative.get_work_desire(city, household, Building.BUILDING_COLLIER)["terms"], "the town backs it"), "backed, the family weighs the collier's work with the town's backing")
	city.iron_line["month"] = {"wait_ore": 15, IronLine.SMITH_WAITS: 15}
	_check(str(TownPetitions.find_work(city, city.construction.day).get("activity", "")) == IronLine.ORE, "short of ore, it asks for ore digging")
	city.iron_line["month"] = {"wait_ore": 15}
	_check(TownPetitions.find_work(city, city.construction.day).is_empty(), "only when the toolmakers waited on the line")
	# No ore on the land: an ore pit has nowhere to stand, so no petition asks for one.
	var bare: City = town(true, false)
	bare.set_meta(IronLine.META_LINE, true)
	give(bare, bare.households[4], "tool_mender", Vector2i(30, 16))
	for i in range(20):
		bare.add_building(Building.new(-1, Building.BUILDING_FARM, Vector2i(2 + 3 * (i % 10), 30 + 3 * (i / 10)), Vector2i(2, 2)))
	bare.resources["tools"] = 20
	bare.iron_line["month"] = {"wait_ore": 15, "wait_iron": 15, IronLine.SMITH_WAITS: 15}
	_check(TownPetitions.find_work(bare, bare.construction.day).is_empty(), "with no ore on the land neither ore digging nor smelting is asked for")
	# With the meta off, no petition comes for the line, whatever its tallies say.
	var off: City = town(true)
	give(off, off.households[4], "tool_mender", Vector2i(30, 16))
	for i in range(20):
		off.add_building(Building.new(-1, Building.BUILDING_FARM, Vector2i(2 + 3 * (i % 10), 30 + 3 * (i / 10)), Vector2i(2, 2)))
	off.resources["tools"] = 20
	off.iron_line["month"] = {"wait_charcoal": 15, IronLine.SMITH_WAITS: 15}
	var none: Dictionary = TownPetitions.find_work(off, off.construction.day)
	_check(not IronLine.is_line_good(str(none.get("activity", ""))), "with C3b's meta off no petition for the line comes: %s" % str(none))
	_check(SidebarOverviewPage.get_iron_line_card(off).is_empty() and IronLine.get_council_lines(off).is_empty(), "nor its card or council line")

# Saved mid-line (stage 2 latched, the line's tallies and forge credit), loaded without the metas, and
# played on 60 days alongside the original.
func test_split_saved_and_played_on() -> void:
	var city: City = line_split_town()
	TownCompact.set_preset(city, "shared")
	city.resources["food"] = 3000
	for i in range(4, city.households.size()):
		give(city, city.households[i], "forager_garden", Vector2i(10 + 4 * i, 38))
	city.day_of_year = -1
	play(city, 130)
	_check(city.iron_line_stage == IronLine.STAGE_SPLIT and int(city.iron_line.get("ore_made", 0)) > 0 and IronLine.get_made_total(city) > 0, "the line ran before the save: %s" % str(city.iron_line))
	_check(not IronLine.get_council_lines(city).is_empty() and str(IronLine.get_council_lines(city)).contains("iron made"), "the council's report has the line's month: %s" % str(IronLine.get_council_lines(city)))
	city.logistics.ensure_ready()
	var loaded: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	loaded.set_meta("hunger_horizon_only", true)
	_check(loaded.iron_line == city.iron_line and IronLine.is_split(loaded), "the stage and the line's tallies come back, split without the metas")
	city.remove_meta(IronLine.META)
	city.remove_meta(IronLine.META_LINE)
	play(city, 60)
	play(loaded, 60)
	city.logistics.ensure_ready()
	loaded.logistics.ensure_ready()
	_check(GameState.capture_city(loaded) == GameState.capture_city(city), "a loaded split town plays on as the original")
	var c3a_save: Dictionary = GameState.capture_city(town(false))
	(c3a_save["fields"] as Dictionary)["iron_line_stage"] = IronLine.STAGE_IRON
	var from_c3a: City = GameState.restore_city(c3a_save)
	_check(IronLine.is_on(from_c3a) and not IronLine.is_split(from_c3a), "a C3a save loads as C3a")
	from_c3a.resources["iron"] = 12
	IronLine.turn_on_split(from_c3a)
	_check(IronLine.is_split(from_c3a) and int(from_c3a.iron_line[IronLine.FORGE_CREDIT]) == 12, "the trial's split credits the iron C3a smelted")

# Within 8% of a rate over a run: older children's help adds a little on some days (City).
func near(actual: int, expected: float) -> bool:
	return absf(float(actual) - expected) <= 0.08 * expected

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
