extends SceneTree

# Winter options (WIN1a; docs/sprint/briefs/WIN1_winter_options.md; WinterOptions): the player's choices
# on what the community keeps for winter (W1 tool_reserve, W2 community_buys_wood, W4 fuel_reserve_ahead),
# each a saved field that its city meta of the same name also turns on (comparison runs), locked until a
# problem opens it. With every option off, FUEL1's and TOOLR's reference towns play exactly as before
# (field for field, bar the new saved fields, which SprintAddedFields strips). Also: the stance order of
# partial warming (meta hearths_warm_by_stance), the warmth counters and cold reasons, and the saves.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const FuelReference = preload("res://tests/winter_wood_reference_town.gd")
const ToolReference = preload("res://tests/tool_reserve_reference_town.gd")
const SprintAddedFields = preload("res://tests/support/sprint_added_fields.gd")

const NEAR_WOODS: Vector2i = Vector2i(52, 20)

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_off_is_unchanged()
	test_meta_equals_field()
	test_signals()
	test_set_option_needs_unlock()
	test_stance_order()
	test_warmth_counters()
	test_cold_reasons()
	test_reasons_are_told_apart()
	test_wait_counters()
	test_save_mid_autumn()
	test_old_save_loads_locked()
	test_review_fixes()
	test_save_with_market_tally()
	if failure_count > 0:
		push_error("Winter options validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Winter options validation passed.")
	quit()

# A shared-compact town on winter's first day, release open, no values, with a toolmaker (family 0).
func town() -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.resources["wood"] = 0
	city.resources["tools"] = 0
	TownCompact.set_preset(city, "shared")
	city.release = 1.0
	city.winter_short_mark = 0
	for household: Household in city.households:
		household.larder = 0.0
		household.values = {}
		household.value_strengths = {}
	return city

func place(city: City, type: String, tile: Vector2i, household: Household) -> Building:
	var building: Building = Building.new(-1, type, tile, city.construction.get_size(type))
	city.add_building(building, household)
	return building

func test_off_is_unchanged() -> void:
	var fuel: City = FuelReference.make()
	FuelReference.play(fuel)
	_check(FuelReference.fingerprint(fuel) == FuelReference.REFERENCE_MD5, "with every option off FUEL1's reference town plays exactly as before: %s" % FuelReference.fingerprint(fuel))
	var tools: City = ToolReference.make()
	ToolReference.play(tools)
	_check(ToolReference.fingerprint(tools) == ToolReference.REFERENCE_MD5, "and TOOLR's reference town too: %s" % ToolReference.fingerprint(tools))
	# The month steps read their signals but touch nothing that plays: the options stay off.
	for id: String in WinterOptions.IDS:
		_check(not WinterOptions.is_on(fuel, id), "%s stays off when nobody turns it on" % id)

# The field and the meta play the same: W4 on the FUEL1 town, W1 on the TOOLR town.
func test_meta_equals_field() -> void:
	var by_meta: City = FuelReference.make()
	by_meta.set_meta(WinterOptions.W4, true)
	var by_field: City = FuelReference.make()
	by_field.winter_bank_wood = true
	FuelReference.play(by_meta)
	FuelReference.play(by_field)
	_check(FuelReference.fingerprint(by_meta) == FuelReference.fingerprint(by_field), "W4 by meta plays as W4 by field")
	_check(FuelReference.fingerprint(by_field) != FuelReference.REFERENCE_MD5, "W4 on changes the FUEL1 town, so the check meets what it switches")
	_check(by_meta.winter_bank_wood and WinterOptions.is_unlocked(by_meta, WinterOptions.W4), "the month step copies the meta into the field and unlocks it")
	var tool_meta: City = ToolReference.make()
	tool_meta.set_meta(WinterOptions.W1, true)
	var tool_field: City = ToolReference.make()
	tool_field.winter_tool_reserve = true
	ToolReference.play(tool_meta)
	ToolReference.play(tool_field)
	_check(ToolReference.fingerprint(tool_meta) == ToolReference.fingerprint(tool_field) and ToolReference.fingerprint(tool_field) != ToolReference.REFERENCE_MD5, "W1 by meta plays as W1 by field, and differently from off")
	var buys_meta: City = FuelReference.make()
	buys_meta.set_meta(WinterOptions.W2, true)
	var buys_field: City = FuelReference.make()
	buys_field.winter_buys_wood = true
	FuelReference.play(buys_meta, 90)
	FuelReference.play(buys_field, 90)
	_check(FuelReference.fingerprint(buys_meta) == FuelReference.fingerprint(buys_field), "W2 by meta plays as W2 by field")

func test_signals() -> void:
	# W2: a cold month under a compact while families' own wood exceeds the community's.
	var cold: City = town()
	TownLedger.credit(cold, cold.households[1], "wood", 500, "made")
	cold.fuel_short_days = EconomyBalance.WINTER_COLD_MONTH_DAYS
	WinterOptions.advance_month(cold)
	_check(WinterOptions.is_unlocked(cold, WinterOptions.W2) and WinterOptions.get_state(cold, WinterOptions.W2) == WinterOptions.OFF, "a cold month while families hold more wood than the community unlocks W2, off")
	_check(not WinterOptions.is_unlocked(cold, WinterOptions.W4) and not WinterOptions.is_unlocked(cold, WinterOptions.W1), "and unlocks nothing else with no toolmaker or carver")
	_check(WinterOptions.get_notice(cold, WinterOptions.W2).ends_with("Community, Winter stores") and "500" in WinterOptions.get_notice(cold, WinterOptions.W2), "its notice names the problem and where to act: %s" % WinterOptions.get_notice(cold, WinterOptions.W2))
	cold.fuel_short_days += EconomyBalance.WINTER_COLD_MONTH_DAYS - 1
	var warm: City = town()
	TownLedger.credit(warm, warm.households[1], "wood", 500, "made")
	warm.fuel_short_days = EconomyBalance.WINTER_COLD_MONTH_DAYS - 1
	WinterOptions.advance_month(warm)
	_check(not WinterOptions.is_unlocked(warm, WinterOptions.W2), "a month a day short of cold unlocks nothing")
	# The mark: the next month counts from where this one ended.
	warm.fuel_short_days += EconomyBalance.WINTER_COLD_MONTH_DAYS - 1
	WinterOptions.advance_month(warm)
	_check(not WinterOptions.is_unlocked(warm, WinterOptions.W2), "the short days count month by month, not in total")
	var held: City = town()
	held.resources["wood"] = 900
	TownLedger.credit(held, held.households[1], "wood", 100, "made")
	held.fuel_short_days = 30
	WinterOptions.advance_month(held)
	_check(not WinterOptions.is_unlocked(held, WinterOptions.W2), "the community holding more than families does not open W2")
	# W4: a cold month in winter while a toolmaker is staffed.
	var maker: City = town()
	place(maker, Building.BUILDING_TOOLMAKER, Vector2i(12, 12), maker.households[0])
	maker.fuel_short_days = EconomyBalance.WINTER_COLD_MONTH_DAYS
	WinterOptions.advance_month(maker)
	_check(maker.get_season_index() == 3 and WinterOptions.is_unlocked(maker, WinterOptions.W4), "a cold winter month with a toolmaker working unlocks W4")
	var idle: City = town()
	idle.fuel_short_days = 30
	WinterOptions.advance_month(idle)
	_check(not WinterOptions.is_unlocked(idle, WinterOptions.W4), "with no toolmaker W4 stays locked")
	# W1: in autumn or winter, a food workplace by hand while a carver is staffed.
	var carving: City = town()
	var farm: Building = place(carving, Building.BUILDING_FARM, Vector2i(28, 4), carving.households[1])
	place(carving, Building.BUILDING_CARVER, Vector2i(16, 16), carving.households[2])
	WinterOptions.advance_month(carving)
	_check(not WinterOptions.is_unlocked(carving, WinterOptions.W1), "a farm kept up while carvers carve does not open W1")
	farm.works_by_hand_without_tools = true
	farm.maintenance_level = 0
	WinterOptions.advance_month(carving)
	_check(WinterOptions.is_unlocked(carving, WinterOptions.W1) and WinterOptions.get_notice(carving, WinterOptions.W1) != "", "a farm by hand while a carver works opens W1")
	# An unlock is earned and stays.
	farm.works_by_hand_without_tools = false
	farm.maintenance_level = 100
	WinterOptions.advance_month(carving)
	_check(WinterOptions.is_unlocked(carving, WinterOptions.W1), "an unlock stays when the problem passes")

func test_set_option_needs_unlock() -> void:
	var city: City = town()
	_check(WinterOptions.get_state(city, WinterOptions.W4) == WinterOptions.LOCKED and not WinterOptions.set_option(city, WinterOptions.W4, true) and not city.winter_bank_wood, "a locked option cannot be set")
	WinterOptions.unlock(city, WinterOptions.W4, "test", {})
	_check(WinterOptions.set_option(city, WinterOptions.W4, true) and WinterOptions.is_on(city, WinterOptions.W4) and WinterOptions.get_state(city, WinterOptions.W4) == WinterOptions.ON, "an unlocked option turns on")
	_check(not WinterOptions.set_option(city, WinterOptions.W4, true), "setting it again changes nothing")
	_check(WinterOptions.set_option(city, WinterOptions.W4, false) and WinterOptions.get_state(city, WinterOptions.W4) == WinterOptions.OFF, "and turns off, still unlocked")
	WinterOptions.unlock(city, WinterOptions.W2, "test", {})
	city.winter_buys_wood = true
	_check(WinterOptions.get_state(city, WinterOptions.W2) == WinterOptions.ON, "W2 is on under a compact")
	var pooled: City = ConstructionTest.make_city()
	WinterOptions.unlock(pooled, WinterOptions.W2, "test", {})
	pooled.winter_buys_wood = true
	_check(WinterOptions.get_state(pooled, WinterOptions.W2) == WinterOptions.PAUSED, "W2 without a compact is paused")
	_check(not WinterOptions.set_option(city, "no_such_option", true), "an unknown id is refused")

# Partial warming by stance (meta hearths_warm_by_stance): of two hearths one day's wood covers one,
# the ordinary one is warmed before the proud one that has been cold longer; without the meta the
# longer-cold one goes first (FUEL1's order).
func test_stance_order() -> void:
	var city: City = town()
	var ordinary: Household = city.households[0]
	var proud: Household = city.households[1]
	proud.value_strengths = {"proud": 3}
	proud.cold_days_this_month = 2
	_check(TownRelease.get_stance(city, proud) == TownRelease.PROUD and TownRelease.get_stance(city, ordinary) == TownRelease.ORDINARY, "the test families' stances are proud and ordinary")
	var needy: Array[Household] = [ordinary, proud]
	var needs: Array[float] = [1.0, 1.0]
	var none: Array[Household] = []
	var fifo: Dictionary = TownFuel.warm_in_part(needy, needs, none, 0.5, city)
	_check((fifo["cold"] as Array).size() == 1 and (fifo["cold"] as Array)[0] == ordinary, "without the meta the family cold longest is warmed first")
	city.set_meta(TownFuel.WARM_BY_STANCE, true)
	var stanced: Dictionary = TownFuel.warm_in_part(needy, needs, none, 0.5, city)
	_check((stanced["cold"] as Array).size() == 1 and (stanced["cold"] as Array)[0] == proud, "with it the ordinary family is warmed before the proud one")
	# Danger still comes first.
	var danger: City = town()
	danger.set_meta(TownFuel.WARM_BY_STANCE, true)
	var careful: Household = danger.households[1]
	careful.value_strengths = {"proud": 3}
	careful.short_days_this_month = 30
	var plain: Household = danger.households[0]
	var in_danger: bool = TownCommons.is_in_danger(careful)
	if in_danger:
		var result: Dictionary = TownFuel.warm_in_part([plain, careful] as Array[Household], [1.0, 1.0] as Array[float], none, 0.5, danger)
		_check((result["cold"] as Array)[0] == plain, "a hearth in danger is warmed before the stance order")
	# In burn: the meta turns warming in part on by itself.
	var burn: City = town()
	burn.set_meta(TownFuel.WARM_BY_STANCE, true)
	var small: float = TownFuel.get_daily_need(burn)
	burn.resources["wood"] = int(floor(small * 0.5))
	TownFuel.burn(burn)
	var warmed: int = burn.households.filter(func(h: Household) -> bool: return not h.cold_today).size()
	_check(warmed > 0 and warmed < burn.households.size(), "on a short day the stance meta warms the hearths the wood covers, not all or none (%d of %d)" % [warmed, burn.households.size()])

func test_warmth_counters() -> void:
	var city: City = town()
	city.resources["wood"] = 100000
	TownLedger.credit(city, city.households[1], "wood", 100000, "made")
	city.households[1].total_population = 1
	var own_household: Household = city.households[1]
	TownFuel.burn(city)
	var season: int = city.get_season_index()
	var own_need: float = TownFuel.get_household_need(city, own_household, season)
	_check(is_equal_approx(own_household.warmth_own_month, own_need) and is_equal_approx(own_household.warmth_store_month, 0.0), "a family with wood of its own burns it first: own %.2f store %.2f of %.2f" % [own_household.warmth_own_month, own_household.warmth_store_month, own_need])
	var other: Household = city.households[0]
	_check(is_equal_approx(other.warmth_store_month, TownFuel.get_household_need(city, other, season)) and other.warmth_own_month == 0.0, "a family without wood is warmed from the store")
	# A short day takes back what the store did not warm.
	var short: City = town()
	short.resources["wood"] = 0
	TownFuel.burn(short)
	_check(short.households.all(func(h: Household) -> bool: return h.cold_today and is_equal_approx(h.warmth_store_month, 0.0)), "a day with no wood warms no one from the store, and counts none")
	# The month step keeps the figures for the cards and clears the counters.
	WinterOptions.advance_month(city)
	var homes: Dictionary = city.winter_tally["homes"]
	_check(float(homes[str(other.id)][1]) > 0.0 and other.warmth_store_month == 0.0, "the month step reads the warmth into the tally and clears the family's counter")
	_check(WinterOptions.get_warmth_line(city).begins_with("Last month homes burned"), "the warmth line reads: %s" % WinterOptions.get_warmth_line(city))

func test_cold_reasons() -> void:
	var city: City = town()
	var household: Household = city.households[0]
	place(city, Building.BUILDING_HOUSE, NEAR_WOODS, household)
	place(city, Building.BUILDING_FARM, Vector2i(28, 4), household)
	household.cold_days_this_month = 5
	var woods: float = HouseholdEconomy.get_woods_land(city, household)
	household.secondary_activity = ""
	var expected_other: String = WinterOptions.OTHER_WORK if woods > 0.0 else WinterOptions.NO_WOODS
	_check(WinterOptions.get_cold_reason(city, household) == expected_other, "a cold home with no wood work reads %s" % expected_other)
	household.secondary_activity = TownInfluence.ACTIVITY_WOOD
	var expected_short: String = WinterOptions.STORE_SHORT if woods > 0.0 else WinterOptions.NO_WOODS
	_check(WinterOptions.get_cold_reason(city, household) == expected_short, "a home gathering wood that is still cold reads %s" % expected_short)
	WinterOptions.advance_month(city)
	_check(WinterOptions.get_count(city, "cold_" + expected_short) == 1, "the month step tallies the reason")

# No home, no work to give side time from, and no woods a family may cut are three different reasons, and
# woods the town keeps are not woods in reach: a family beside them would plan to gather and get nothing.
func test_reasons_are_told_apart() -> void:
	var city: City = town()
	var homeless: Household = city.households[1]
	place(city, Building.BUILDING_FARM, Vector2i(28, 4), homeless)
	homeless.residence_building_id = -1
	_check(WinterOptions.get_cold_reason(city, homeless) == WinterOptions.NO_HOME, "a cold family with no home reads no_home: %s" % WinterOptions.get_cold_reason(city, homeless))
	var idle: Household = city.households[2]
	place(city, Building.BUILDING_HOUSE, NEAR_WOODS, idle)
	_check(WinterOptions.get_cold_reason(city, idle) == WinterOptions.NO_SIDE_TIME, "one with no work reads no_side_time: %s" % WinterOptions.get_cold_reason(city, idle))
	var keeper: Household = city.households[3]
	place(city, Building.BUILDING_HOUSE, NEAR_WOODS, keeper)
	place(city, Building.BUILDING_FARM, Vector2i(28, 4), keeper)
	_check(HouseholdEconomy.get_woods_land(city, keeper) > 0.0, "there are woods by its home")
	var home: Vector2i = city.logistics.get_home_tile(keeper)
	var reach: int = HouseholdEconomy.WOODS_REACH
	for y in range(home.y - reach, home.y + reach + 1, 3):
		for x in range(home.x - reach, home.x + reach + 1, 3):
			city.woodland.protect_block(Vector2i(x, y), Vector2i(x + 2, y + 2))
	_check(city.land.count_near(home, Vector2i.ONE, reach, "woods") > 0, "kept, they still stand")
	_check(HouseholdEconomy.get_woods_land(city, keeper) == 0.0 and WinterOptions.get_cold_reason(city, keeper) == WinterOptions.NO_WOODS, "and no longer count as woods in reach: %s" % WinterOptions.get_cold_reason(city, keeper))

# The count-only waits: a carver kept off the reserved tools, a toolmaker short of wood.
func test_wait_counters() -> void:
	var city: City = town()
	city.set_meta(WinterOptions.W1, true)
	var carver: Building = place(city, Building.BUILDING_CARVER, Vector2i(16, 16), city.households[0])
	place(city, Building.BUILDING_FARM, Vector2i(28, 4), city.households[1])
	city.add_resource("tools", 1, "made")
	var made: int = city.apply_input_output_production("carved_goods", 5, {"wood": 1, "tools": 1}, carver)
	_check(made == 0 and WinterOptions.get_count(city, "carving_waited") == 1, "W1: a carver kept to the reserve counts a day waited (%d)" % WinterOptions.get_count(city, "carving_waited"))
	var off: City = town()
	var off_carver: Building = place(off, Building.BUILDING_CARVER, Vector2i(16, 16), off.households[0])
	off.apply_input_output_production("carved_goods", 5, {"wood": 1, "tools": 1}, off_carver)
	_check(WinterOptions.get_count(off, "carving_waited") == 0, "with W1 off nothing is counted")

# W4 on, saved mid-autumn: the loaded town plays the next 60 days as the original does.
func test_save_mid_autumn() -> void:
	var original: City = FuelReference.make()
	original.winter_bank_wood = true
	WinterOptions.unlock(original, WinterOptions.W4, "test", {})
	FuelReference.play(original, 60)
	var loaded: City = GameState.restore_city(GameState.capture_city(original))
	SprintDefaults.turn_all_off(loaded)
	_check(loaded.winter_bank_wood and WinterOptions.is_unlocked(loaded, WinterOptions.W4) and loaded.winter_short_mark == original.winter_short_mark, "the option, its unlock and the mark are saved")
	FuelReference.play(original, 60)
	FuelReference.play(loaded, 60)
	_check(FuelReference.fingerprint(loaded) == FuelReference.fingerprint(original), "a town loaded in mid-autumn with W4 on plays the next 60 days as the original")
	_check(var_to_str(loaded.winter_tally) == var_to_str(original.winter_tally) and loaded.winter_unlocked == original.winter_unlocked, "and keeps the same tallies and unlocks")

# A save from before WIN1 has none of the fields: it loads with every option locked and off.
func test_old_save_loads_locked() -> void:
	var city: City = FuelReference.make()
	FuelReference.play(city, 40)
	var old: Dictionary = SprintAddedFields.strip(GameState.capture_city(city))
	var loaded: City = GameState.restore_city(old)
	for id: String in WinterOptions.IDS:
		_check(WinterOptions.get_state(loaded, id) == WinterOptions.LOCKED and not WinterOptions.is_on(loaded, id), "%s loads locked and off from an old save" % id)
	# Its history of short days is not a cold month: the first month step sets the mark.
	loaded.fuel_short_days = 200
	FuelReference.play(loaded, 40)
	_check(loaded.winter_short_mark >= 200, "an old save's first month step takes its short-day history as the mark (%d)" % loaded.winter_short_mark)
	if loaded.fuel_short_days - 200 < EconomyBalance.WINTER_COLD_MONTH_DAYS:
		_check(not WinterOptions.is_unlocked(loaded, WinterOptions.W2) and not WinterOptions.is_unlocked(loaded, WinterOptions.W4), "and the history unlocks nothing with a false notice")

# Review fixes: the tally rolls with the season, the sell price reads back, set_option reports the effective
# state, a meta never overwrites a real unlock's signal.
func test_review_fixes() -> void:
	var city: City = town()
	WinterOptions.note(city, "wood_sold", 5)
	city.day_of_year = 100
	WinterOptions.note(city, "wood_sold", 2)
	_check(WinterOptions.get_count(city, "wood_sold") == 2 and WinterOptions.get_count(city, "wood_sold", true) == 5, "a new season's first count rolls the tally: this %d, last %d" % [WinterOptions.get_count(city, "wood_sold"), WinterOptions.get_count(city, "wood_sold", true)])
	var meta: City = town()
	WinterOptions.unlock(meta, WinterOptions.W4, "real_signal", {})
	meta.set_meta(WinterOptions.W4, true)
	WinterOptions.advance_month(meta)
	_check(str((meta.winter_unlocked[WinterOptions.W4] as Dictionary)["signal"]) == "real_signal", "copying a meta keeps an existing unlock's signal")
	_check(not WinterOptions.set_option(meta, WinterOptions.W4, false) and WinterOptions.is_on(meta, WinterOptions.W4), "switching off an option a meta keeps on changes nothing, and says so")
	var plain: City = town()
	WinterOptions.unlock(plain, WinterOptions.W1, "t", {})
	_check(WinterOptions.set_option(plain, WinterOptions.W1, true) and WinterOptions.set_option(plain, WinterOptions.W1, false), "without a meta the switch reports its change")

# A save in mid-season with selling on and the tally populated plays on as the original.
func test_save_with_market_tally() -> void:
	var original: City = FuelReference.make()
	original.winter_sells_wood = true
	WinterOptions.unlock(original, WinterOptions.SELL, "test", {})
	original.wood_barter_for = "tools"
	WinterOptions.unlock(original, WinterOptions.BARTER, "test", {})
	FuelReference.play(original, 50)
	WinterOptions.note(original, "wood_sold", 7)
	(WinterOptions.get_tally(original)["this"] as Dictionary)["sell_price"] = 150
	var loaded: City = GameState.restore_city(GameState.capture_city(original))
	SprintDefaults.turn_all_off(loaded)
	_check(var_to_str(loaded.winter_tally) == var_to_str(original.winter_tally) and loaded.wood_barter_for == "tools" and loaded.winter_sells_wood, "sell, barter and the populated tally are saved")
	FuelReference.play(original, 60)
	FuelReference.play(loaded, 60)
	_check(FuelReference.fingerprint(loaded) == FuelReference.fingerprint(original) and var_to_str(loaded.winter_tally) == var_to_str(original.winter_tally), "and the loaded town plays on as the original, tally included")

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
