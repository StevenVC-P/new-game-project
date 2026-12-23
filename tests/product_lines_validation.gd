extends SceneTree

# The product lines (ProductLines; docs/PRODUCTION_LINES_AS_BUILT.md). Off: no line trade is offered and
# nothing is held (the pinned reference towns prove play is unchanged). On: every input can be had, every
# good has a use, every way of making every good works, a better input gives more and a missing one never
# stops the plain way, by-products fall out of ordinary work, gear helps and wears, better tools last,
# food is worked but never conjured out of nothing by a smokehouse, traders bring what the land lacks, and
# a town left to itself takes lines up, saves, and plays on as the original does.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const Reference = preload("res://tests/iron_line_reference_town.gd")

var failure_count: int = 0
var reached_the_end: bool = false # a script error ends a check early without failing it

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_off_offers_nothing()
	test_every_input_can_be_had()
	test_every_good_has_a_use()
	test_every_trade_is_whole()
	test_every_recipe_works()
	test_plain_ways_never_stop()
	test_by_products_and_logs()
	test_food_is_worked_honestly()
	test_gear_helps_and_wears()
	test_better_tools_last()
	test_casks_keep_food()
	test_the_land_decides()
	test_traders_bring_what_the_land_lacks()
	test_idle_work_frees_the_family()
	test_a_town_takes_them_up_and_saves()
	_check(reached_the_end, "the last check ran to its end")
	if failure_count > 0:
		push_error("Product lines validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Product lines validation passed.")
	quit()

func _check(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error("FAILED: " + message)

func town(on: bool = true) -> City:
	var city: City = Reference.make()
	if on:
		ProductLines.turn_on(city)
	return city

func workshop(city: City, type: String) -> Building:
	return Reference.place(city, type, Vector2i(10, 10), city.households[4])

func test_off_offers_nothing() -> void:
	var city: City = town(false)
	for trade: String in EconomyBalance.LINE_RECIPES:
		_check(not Industries.is_offered(city, trade), "off: %s is not offered" % trade)
	ProductLines.advance_month(city)
	_check(city.product_lines.is_empty() and city.iron_line_stage == 0, "off: nothing is kept")
	Reference.play(city, 35)
	_check(not EconomyBalance.LINE_FOODS.any(func(kind: String) -> bool: return city.food_mix.has(kind)), "off: no line food is written into the store's records")

func test_every_input_can_be_had() -> void:
	var made: Dictionary = {}
	for chain: Dictionary in EconomyBalance.PRODUCTION.values():
		made[chain["output"]] = true
	for recipes: Array in EconomyBalance.LINE_RECIPES.values():
		for recipe: Dictionary in recipes:
			made[recipe["good"]] = true
	for drops: Dictionary in EconomyBalance.LINE_BY_PRODUCTS.values():
		for good: String in drops:
			made[good] = true
	made["logs"] = true
	for trade: String in EconomyBalance.LINE_RECIPES:
		for recipe: Dictionary in EconomyBalance.LINE_RECIPES[trade]:
			for good: String in recipe["inputs"]:
				_check(made.has(good), "%s's %s can be had" % [trade, good])

func test_every_good_has_a_use() -> void:
	var used: Dictionary = {}
	for recipes: Array in EconomyBalance.LINE_RECIPES.values():
		for recipe: Dictionary in recipes:
			for good: String in recipe["inputs"]:
				used[good] = true
	for table: Dictionary in [EconomyBalance.LINE_GEAR, EconomyBalance.LINE_KEEPERS, EconomyBalance.LINE_TOOL_LIFE]:
		for good: String in table:
			used[good] = true
	for good: String in EconomyBalance.LINE_HOME_GOODS + EconomyBalance.LINE_CLOTHING:
		_check(GoodsNeedBucketHelper.CURRENT_GOOD_IDS.has(good) and GoodsNeedBucketHelper.GOOD_TO_NEED_BUCKETS.has(good), "homes draw %s" % good)
		used[good] = true
	for good: String in EconomyBalance.LINE_VALUE_IN_GRAIN:
		_check(used.has(good), "%s has a use" % good)
	_check(used.has("paving_stones"), "paving stones are a dead end no longer")

func test_every_trade_is_whole() -> void:
	for trade: String in EconomyBalance.LINE_RECIPES:
		var hand: String = BuildingTiers.get_hand_work_type(trade)
		_check(hand != "" and EconomyBalance.get_build_cost(hand).is_empty(), "%s starts as free hand work" % trade)
		_check(EconomyBalance.BUILD_COSTS.has(trade) and EconomyBalance.LINE_RATE.has(trade) and EconomyBalance.LINE_HOMES.has(trade) and CultureEffects.BUILDING_CALLINGS.has(trade) and HouseholdEconomy.TRADES.has(trade) and BuildingVisuals.PROFILES.has(trade), "%s has its cost, pace, callings and look" % trade)
		_check((EconomyBalance.LINE_RECIPES[trade] as Array).any(func(r: Dictionary) -> bool: return r["good"] == EconomyBalance.PRODUCTION[trade]["output"]), "%s makes what it is known by" % trade)
		for recipe: Dictionary in EconomyBalance.LINE_RECIPES[trade]:
			var good: String = recipe["good"]
			_check(EconomyBalance.FOOD_SPOIL_PER_DAY.has(good) if recipe.get("food", false) else TownCompact.get_value(good) != 1.0 or good in ["bark", "milk"], "%s has a worth or a keeping" % good)

func test_every_recipe_works() -> void:
	var city: City = town()
	for trade: String in EconomyBalance.LINE_RECIPES:
		var building: Building = Building.new(500, trade, Vector2i(10, 10), Vector2i(2, 2))
		building.assign_household(city.households[4])
		for recipe: Dictionary in EconomyBalance.LINE_RECIPES[trade]:
			for good: String in EconomyBalance.LINE_VALUE_IN_GRAIN:
				city.resources[good] = 0
			city.resources["wood"] = 0
			for good: String in ["iron", "charcoal", "lime", "mortar", "clothing", "cut_stone", "stone_blocks", "masonry", "paving_stones"]:
				city.resources[good] = 0
			city.resources["food"] = 1500
			city.food_mix = {"grain": 1400.0, "fish": 100.0}
			for good: String in recipe["inputs"]:
				if good != "food":
					city.resources[good] = 100
			for other: Dictionary in EconomyBalance.LINE_RECIPES[trade]:
				if other["good"] != recipe["good"] and not other.get("food", false):
					city.resources[other["good"]] = 1000
			city.day_of_year = 120
			var chosen: Dictionary = ProductLines.choose_recipe(city, building)
			_check(chosen.get("good", "") == recipe["good"], "%s can make %s from %s" % [trade, recipe["good"], recipe["inputs"]])
			_check(ProductLines.work(city, building, 1) > 0, "and does (%s, %s)" % [trade, recipe["good"]])

func test_plain_ways_never_stop() -> void:
	for pair: Array in [["tannery", {"hides": 20}, "bark"], ["wainwright", {"beams": 20, "planks": 0}, "iron"], ["dairy", {"milk": 60}, "salt"]]:
		var plain: City = town()
		var better: City = town()
		var made: Array[int] = []
		for city: City in [plain, better]:
			for good: String in pair[1]:
				city.resources[good] = pair[1][good]
			city.resources["iron"] = 0
			if city == better:
				city.resources[pair[2]] = 20
			var building: Building = Building.new(500, pair[0], Vector2i(10, 10), Vector2i(2, 2))
			building.assign_household(city.households[4])
			made.append(ProductLines.work(city, building, 2))
		_check(made[0] > 0 and made[1] > made[0], "%s works without %s and makes more with it (%s)" % [pair[0], pair[2], made])

func test_by_products_and_logs() -> void:
	var city: City = town()
	city.resources["wood"] = 5000
	var cutter: Building = city.buildings.filter(func(b: Building) -> bool: return b.type == Building.BUILDING_WOODCUTTER)[0]
	var left: int = ProductLines.set_logs_aside(city, cutter, 100)
	_check(left == 70 and ProductLines.get_stock(city, "logs") == 30, "three in ten of what a woodcutter fells are logs, not added wood")
	city.resources["wood"] = 0
	_check(ProductLines.set_logs_aside(city, cutter, 100) == 100, "none while the town's fires need the wood")
	ProductLines.drop_by_products(city, cutter, 100)
	_check(ProductLines.get_stock(city, "bark") == 10, "felling leaves bark")
	var off: City = town(false)
	ProductLines.drop_by_products(off, off.buildings[2], 100)
	_check(ProductLines.get_stock(off, "bark") == 0 and ProductLines.set_logs_aside(off, off.buildings[2], 100) == 100, "off, neither")

func test_food_is_worked_honestly() -> void:
	var city: City = town()
	city.resources["food"] = 1000
	city.resources["salt"] = 10
	city.food_mix = {"grain": 900.0, "fish": 100.0}
	var smoke: Building = Building.new(500, "smokehouse", Vector2i(10, 10), Vector2i(2, 2))
	smoke.assign_household(city.households[4])
	ProductLines.work(city, smoke, 2)
	_check(int(city.resources["food"]) == 1000 and is_equal_approx(float(city.food_mix["fish"]), 84.0) and is_equal_approx(float(city.food_mix["preserves"]), 16.0), "a smokehouse turns fish into food that keeps, no more and no less")
	var mill: Building = Building.new(501, "miller", Vector2i(10, 10), Vector2i(2, 2))
	mill.assign_household(city.households[4])
	ProductLines.work(city, mill, 8)
	_check(int(city.resources["food"]) == 992 and ProductLines.get_stock(city, "flour") == 8, "a mill turns grain into flour")
	city.resources["food"] = 20
	_check(ProductLines.choose_recipe(city, mill).is_empty(), "and leaves a hungry town its grain")

func test_gear_helps_and_wears() -> void:
	var city: City = town()
	var farm: Building = city.buildings.filter(func(b: Building) -> bool: return b.type == Building.BUILDING_FARM)[0]
	_check(ProductLines.get_gear_factor(city, farm) == 1.0, "no gear, no help")
	city.resources["ploughs"] = 100
	_check(is_equal_approx(ProductLines.get_gear_factor(city, farm), 1.15), "ploughs help the fields")
	for month in range(12):
		ProductLines.wear(city)
	_check(ProductLines.get_stock(city, "ploughs") < 85 and ProductLines.get_stock(city, "ploughs") > 70, "and wear out over the years")

func test_better_tools_last() -> void:
	var city: City = town()
	var farm: Building = city.buildings.filter(func(b: Building) -> bool: return b.type == Building.BUILDING_FARM)[0]
	city.resources["iron_tools"] = 1
	var tools: int = int(city.resources["tools"])
	var interval: int = farm.get_maintenance_interval()
	farm.maintenance_timer = interval - 1
	for day in range(interval * 5 - 1):
		city.update_building_maintenance(farm)
	_check(int(city.resources["iron_tools"]) == 0 and int(city.resources["tools"]) == tools and farm.maintenance_level == 100, "one iron tool stands for five upkeeps")
	_check(FamilyInitiative.count_use(city, "tools", 1) >= 0.0, "and never counts as negative use")

func test_casks_keep_food() -> void:
	var city: City = town()
	city.food_mix = {"fish": 400.0}
	var open: float = TownFood.get_kept_factor(city)
	city.resources["casks"] = 5
	_check(TownFood.get_kept_factor(city) < open and TownFood.get_kept_factor(city) > 0.0, "casks slow the spoiling")

func test_the_land_decides() -> void:
	var city: City = town()
	_check(not ProductLines.land_allows(city, "limeworks"), "no limestone, no lime")
	_check(ProductLines.land_allows(city, "flax_field"), "fertile land grows flax")
	var with_coal: int = 0
	for x in range(400):
		city.tile = Vector2(x * 7, 31)
		with_coal += 1 if ProductLines.has_mineral(city, "coal") else 0
	_check(with_coal > 100 and with_coal < 220, "some towns have coal and most don't (%d of 400)" % with_coal)

func test_traders_bring_what_the_land_lacks() -> void:
	var city: City = town()
	city.resources["planks"] = 40
	city.trade.arrive(200, TownTrade.LINK_ROAD)
	_check(ProductLines.RAW_LAND.keys().any(func(g: String) -> bool: return city.trade.offers.has(g)), "a trader brings a raw good this land lacks: %s" % [city.trade.offers])
	_check(city.trade.wants.has("planks"), "and buys what the town makes: %s" % [city.trade.wants])
	for lot in range(city.trade.get_lots().size()):
		city.trade.accept_lot(0)

func test_idle_work_frees_the_family() -> void:
	var city: City = town()
	var building: Building = workshop(city, "glassworks")
	for day in range(EconomyBalance.LINE_IDLE_DAYS):
		ProductLines.work(city, building, 1)
	ProductLines.advance_month(city)
	_check(building.assigned_household_id < 0, "a workshop with nothing to work lets its family go")
	_check(int((city.product_lines[ProductLines.LAST_WAITS] as Dictionary).get("potash", 0)) > 0, "and what it waited for was noted")

func grown_town() -> City:
	var city: City = town(false)
	for i in range(14):
		var household: Household = Household.new(100 + i)
		household.set_values(Reference.profile(["hearth", "forest", "forge_bench", "loom", "soil", "water", "stone"][i % 7]))
		city.households.append(household)
	city.resources["food"] = 30000
	city.resources["wood"] = 4000
	city.resources["tools"] = 400
	ProductLines.turn_on(city)
	return city

func test_a_town_takes_them_up_and_saves() -> void:
	var city: City = grown_town()
	Reference.play(city, 240)
	var trades: Dictionary = {}
	for building: Building in city.buildings:
		if ProductLines.is_line_trade(BuildingTiers.get_base_type(building.type)):
			trades[building.type] = int(trades.get(building.type, 0)) + 1
	print("Product lines taken up in 240 days: %s; made: %s; offered: %s" % [trades, city.product_lines.get(ProductLines.MADE, {}), city.product_lines[ProductLines.OFFERED]])
	_check(not trades.is_empty() and not (city.product_lines.get(ProductLines.MADE, {}) as Dictionary).is_empty(), "families take lines up unasked and make their goods")
	for good: String in city.resources:
		_check(not (city.resources[good] is int) or int(city.resources[good]) >= 0, "%s never goes below none" % good)
	city.logistics.ensure_ready()
	var loaded: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	_check(ProductLines.is_on(loaded) and loaded.product_lines == city.product_lines, "the save keeps the lines")
	Reference.play(city, 60)
	Reference.play(loaded, 60)
	_check(full_print(city) == full_print(loaded), "and a loaded town plays on as the original does")
	reached_the_end = true

func full_print(city: City) -> String:
	city.logistics.ensure_ready()
	return var_to_str(GameState.capture_city(city)).md5_text()
