extends SceneTree

# The product lines (ProductLines; docs/PRODUCTION_LINES_AS_BUILT.md). One building makes a family of
# goods and its level limits which. Off: no line trade is offered and
# nothing is held (the pinned reference towns prove play is unchanged). On: every input can be had, every
# good has a use, every way of making every good works, a better input gives more and a missing one never
# stops the plain way, by-products fall out of ordinary work, gear helps and wears, better tools last,
# food is worked but never conjured out of nothing by a smokehouse, traders bring what the land lacks, and
# a town left to itself takes lines up, saves, and plays on as the original does.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const Reference = preload("res://tests/iron_line_reference_town.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

const TESTS: Array[String] = [
	"test_off_offers_nothing",
	"test_no_two_share_a_name",
	"test_every_input_can_be_had",
	"test_every_good_has_a_use",
	"test_every_trade_is_whole",
	"test_every_recipe_works",
	"test_levels_limit_the_goods",
	"test_specialties",
	"test_families_choose_what_to_become",
	"test_goods_are_worth_making", "test_dear_wood_is_felled_not_burned", "test_enough_is_enough",
	"test_families_specialise",
	"test_specialised_buildings_are_built",
	"test_taken_in_trades_turn_over",
	"test_plain_ways_never_stop",
	"test_by_products_and_logs",
	"test_food_is_worked_honestly",
	"test_gear_helps_and_wears",
	"test_better_tools_last",
	"test_casks_keep_food",
	"test_the_land_decides",
	"test_deposits_lie_on_the_map",
	"test_a_mine_digs_what_lies_under_it",
	"test_every_lock_opens_from_hand_work",
	"test_a_workshop_waits_for_what_it_is_built_of",
	"test_a_mine_needs_its_roof_held_up",
	"test_traders_bring_what_the_land_lacks",
	"test_idle_work_frees_the_family",
	"test_a_town_takes_them_up_and_saves",
]

# A script error ends a check early without failing it, so each must return true from its end.
func run_all() -> void:
	for test: String in TESTS:
		_check(call(test) == true, test + " ran to its end")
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
	# The game as it is played: a save keeps no off switch, so a town with one would part from itself once loaded.
	city.remove_meta(SprintDefaults.get_off_meta(LocalMaterials.SWITCH))
	if on:
		ProductLines.turn_on(city)
	return city

# Several systems keep their own table in City.product_lines, each under its KEY. On 2026-12-28 a new one took the name taken
# towns use, and every town was treated as conquered.
func test_no_two_share_a_name() -> bool:
	var keys: Dictionary = {}
	for file: String in DirAccess.get_files_at("res://scripts/domain"):
		if not file.ends_with(".gd"):
			continue
		var text: String = FileAccess.get_file_as_string("res://scripts/domain/" + file)
		if not text.contains("product_lines[KEY]") and not text.contains("get_table(city, KEY)") and not text.contains("product_lines.get(KEY"):
			continue
		var found: RegExMatch = RegEx.create_from_string("(?m)^const KEY: String = \"([a-z_]+)\"").search(text)
		if found == null:
			continue
		_check(not keys.has(found.get_string(1)), "%s and %s both keep their table under \"%s\"" % [file, keys.get(found.get_string(1), ""), found.get_string(1)])
		keys[found.get_string(1)] = file
	_check(keys.has("beliefs") and keys.has("lived") and keys.has("great"), "the tables are found: %s" % [keys])
	return true

func test_off_offers_nothing() -> bool:
	var city: City = town(false)
	for trade: String in EconomyBalance.LINE_HOMES:
		_check(not Industries.is_offered(city, trade), "off: %s is not offered" % trade)
	ProductLines.advance_month(city)
	_check(city.product_lines.is_empty() and city.iron_line_stage == 0, "off: nothing is kept")
	Reference.play(city, 35)
	_check(not EconomyBalance.LINE_FOODS.any(func(kind: String) -> bool: return city.food_mix.has(kind)), "off: no line food is written into the store's records")
	return true

func test_every_input_can_be_had() -> bool:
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
	return true

func test_every_good_has_a_use() -> bool:
	var used: Dictionary = {}
	for recipes: Array in EconomyBalance.LINE_RECIPES.values():
		for recipe: Dictionary in recipes:
			for good: String in recipe["inputs"]:
				used[good] = true
	for table: Dictionary in [EconomyBalance.LINE_GEAR, EconomyBalance.LINE_KEEPERS, EconomyBalance.LINE_TOOL_LIFE, EconomyBalance.LINE_ARMS]:
		for good: String in table:
			used[good] = true
	for good: String in EconomyBalance.LINE_HOME_GOODS + EconomyBalance.LINE_CLOTHING:
		_check(GoodsNeedBucketHelper.CURRENT_GOOD_IDS.has(good) and GoodsNeedBucketHelper.GOOD_TO_NEED_BUCKETS.has(good), "homes draw %s" % good)
		used[good] = true
	for good: String in EconomyBalance.LINE_VALUE_IN_GRAIN:
		_check(used.has(good), "%s has a use" % good)
	_check(used.has("paving_stones"), "paving stones are a dead end no longer")
	return true

func test_every_trade_is_whole() -> bool:
	for trade: String in EconomyBalance.LINE_HOMES:
		var hand: String = BuildingTiers.get_hand_work_type(trade)
		_check(hand != "" and EconomyBalance.get_build_cost(hand).is_empty(), "%s starts as free hand work" % trade)
		_check(EconomyBalance.BUILD_COSTS.has(trade) and CultureEffects.BUILDING_CALLINGS.has(trade) and HouseholdEconomy.TRADES.has(trade) and BuildingVisuals.PROFILES.has(trade), "%s has its cost, callings and look" % trade)
		_check(ProductLines.get_recipes(trade).any(func(r: Dictionary) -> bool: return int(r["level"]) == 1), "%s has something to make by hand" % trade)
	for trade: String in EconomyBalance.LINE_RECIPES:
		_check(BuildingTiers.get_hand_work_type(trade) != "", "%s is a trade families take up" % trade)
		for recipe: Dictionary in EconomyBalance.LINE_RECIPES[trade]:
			_check(EconomyBalance.LINE_RATE.has(recipe["good"]) and int(recipe["level"]) in [1, 2, 3], "%s has its pace and level" % recipe["good"])
	# What each good is made in: one family of goods, but for the plain keeping of fish and game.
	var home: Dictionary = {}
	for trade: String in EconomyBalance.LINE_RECIPES:
		for recipe: Dictionary in EconomyBalance.LINE_RECIPES[trade]:
			_check(recipe["good"] in ["preserves", "lamp_oil", "salt"] or home.get(recipe["good"], trade) == trade, "%s belongs to one building" % recipe["good"])
			home[recipe["good"]] = trade
	for trade: String in ProductLines.TAKEN_IN:
		_check(not Industries.is_offered(town(), trade), "%s is taken in" % trade)
		_check(BuildingTiers.get_hand_work_type(str(ProductLines.TAKEN_IN[trade])) != "", "%s has a new home" % trade)
	return true

# A workplace at a level, worked by the fifth family, with only `goods` in store and every land.

func bench(trade: String, level: int, goods: Dictionary = {}, specialty: String = "") -> Array:
	var city: City = town()
	for good: String in city.resources.keys():
		if city.resources[good] is int and not good in ["total_labor_capacity", "assigned_workers", "production_tick_count"]:
			city.resources[good] = 0
	city.food_mix = {}
	for good: String in goods:
		city.resources[good] = goods[good]
	for kind: String in city.product_lines[ProductLines.LAND]:
		city.product_lines[ProductLines.LAND][kind] = true
	city.day_of_year = 120
	var building: Building = Building.new(city.buildings.size(), BuildingTiers.get_hand_work_type(trade) if level == 1 else trade, Vector2i(22, 31) if trade == "farm" else Vector2i(10, 10), Vector2i(2, 2))
	city.buildings.append(building)
	building.assign_household(city.households[4])
	if level == 3:
		ProductLines.specialise(city, building, specialty)
	return [city, building]

func test_every_recipe_works() -> bool:
	for trade: String in EconomyBalance.LINE_RECIPES:
		for recipe: Dictionary in EconomyBalance.LINE_RECIPES[trade]:
			var specialty: String = ""
			if int(recipe["level"]) == 3:
				for candidate: String in LineSpecialties.get_all(trade):
					if (LineSpecialties.get_entry(trade, candidate)["goods"] as Array).has(recipe["good"]):
						specialty = candidate
				_check(specialty != "", "%s has a building specialised in it" % recipe["good"])
			# Minerals other than iron are dug by the mine that stands on them.
			var set_up: Array = bench("coal_mine" if trade == "mine" else trade, int(recipe["level"]), {"food": 1500, "beams": 20 if trade == "mine" else 0}, specialty)
			var city: City = set_up[0]
			var building: Building = set_up[1]
			city.food_mix = {"grain": 1300.0, "fish": 200.0}
			if TownArms.is_arms(recipe["good"]):
				# Somebody wants every kind of arms while the nation is at war.
				city.nation = {"event": NationPolicy.WAR}
			var own: String = ProductLines.get_own_good(trade)
			if own != "" and own != "food":
				city.resources[own] = 5000
			for other: Dictionary in EconomyBalance.LINE_RECIPES[trade]:
				if other["good"] != recipe["good"]:
					if other.get("food", false):
						city.food_mix[other["good"]] = 5000.0
					else:
						city.resources[other["good"]] = 5000
			for good: String in recipe["inputs"]:
				if good != "food":
					city.resources[good] = 5000
			if recipe.has("digs"):
				city.local_map = []
			# Horse country, or a pair to breed from where there is none.
			ProductLines.get_table(city, ProductLines.LAND)["horses"] = recipe.get("land", "") == "horses"
			for good: String in recipe.get("keeps", {}):
				city.resources[good] = int(recipe["keeps"][good])
			if recipe.has("seasons"):
				city.day_of_year = int(recipe["seasons"][0]) * 90 + 30
			var chosen: Dictionary = ProductLines.choose_recipe(city, building)
			_check(chosen.get("good", "") == recipe["good"], "%s can make %s from %s (chose %s)" % [trade, recipe["good"], recipe["inputs"], chosen.get("good", "its own")])
			_check(ProductLines.work(city, building, recipe, 1) > 0, "and does (%s, %s)" % [trade, recipe["good"]])
	return true

func test_levels_limit_the_goods() -> bool:
	var goods: Dictionary = {"wood": 5000, "logs": 500, "planks": 500, "baskets": 500, "beams": 500, "casks": 500, "furniture": 500, "ploughs": 500, "shields": 500, "tools": 500}
	for level: int in [1, 2, 3]:
		var set_up: Array = bench("joiner", level, goods, "boatyard")
		var chosen: Dictionary = ProductLines.choose_recipe(set_up[0], set_up[1])
		_check(ProductLines.get_level(set_up[0], set_up[1]) == level, "a building at level %d" % level)
		_check(chosen.is_empty() if level < 3 else chosen["good"] == "boats", "boats wait for a boatyard (level %d: %s)" % [level, chosen.get("good", "")])
	var hand: Array = bench("joiner", 1, {"wood": 5000})
	_check(ProductLines.choose_recipe(hand[0], hand[1])["good"] == "baskets", "by hand a carpenter makes baskets")
	var shop: Array = bench("joiner", 2, {"wood": 5000, "baskets": 500})
	_check(ProductLines.choose_recipe(shop[0], shop[1])["good"] == "planks", "a workshop saws planks")
	(shop[1] as Building).works_by_hand_without_tools = true
	(shop[1] as Building).maintenance_level = 0
	_check(ProductLines.get_level(shop[0], shop[1]) == 1, "and out of tools falls back to hand work's goods")
	var lines: Array[String] = ProductLines.get_building_lines(hand[0], hand[1])
	_check(lines[0].begins_with("Level 1 of 3") and lines.any(func(l: String) -> bool: return l.contains("could become") and l.contains("boatyard")), "its card says so: %s" % [lines])
	return true

func test_specialties() -> bool:
	var names: Dictionary = {}
	for trade: String in LineSpecialties.BY_TRADE:
		_check(EconomyBalance.LINE_RECIPES.has(trade) and LineSpecialties.get_all(trade).size() >= 3, "%s has a choice of what to become" % trade)
		for specialty: String in LineSpecialties.get_all(trade):
			var entry: Dictionary = LineSpecialties.get_entry(trade, specialty)
			_check(not names.has(entry["name"]), "%s is a building of its own" % entry["name"])
			names[entry["name"]] = true
			for good: String in entry["goods"]:
				_check(good == "logs" or good == ProductLines.get_own_good(trade) or ProductLines.get_recipes(trade).any(func(r: Dictionary) -> bool: return r["good"] == good), "a %s can make %s" % [entry["name"], good])
	_check(names.size() >= 65, "there are many of them (%d)" % names.size())
	# Specialising gives something up: a cooper still saws its own planks, but makes no furniture.
	var set_up: Array = bench("joiner", 3, {"wood": 5000}, "cooperage")
	var can: Dictionary = {}
	for recipe: Dictionary in EconomyBalance.LINE_RECIPES["joiner"]:
		if ProductLines.can_make(set_up[0], set_up[1], recipe):
			can[recipe["good"]] = true
	_check(can.has("casks") and can.has("buckets") and can.has("planks") and can.has("baskets") and not can.has("furniture") and not can.has("boats"), "a cooperage makes casks and what they are made from: %s" % [can.keys()])
	_check(LineSpecialties.get_building_name(set_up[0], set_up[1]) == "Cooperage" and LineSpecialties.get_profile(set_up[0], set_up[1]).has("drawing"), "under its own name and look")
	var pace: Array[int] = []
	for level: int in [2, 3]:
		var shop: Array = bench("joiner", level, {}, "cooperage")
		(shop[1] as Building).output_carry = 0.0
		var total: int = 0
		for day in range(60):
			total += ProductLines.get_day_runs(shop[0], shop[1], {"good": "casks"})
		pace.append(total)
	_check(pace[1] > pace[0] and pace[0] > 0, "and makes them faster than a workshop (%s)" % [pace])
	return true

func test_families_choose_what_to_become() -> bool:
	var set_up: Array = bench("joiner", 2, {"wood": 5000, "tools": 500, "rope": 50, "beams": 50})
	var city: City = set_up[0]
	var family: Household = city.households[4]
	for day in range(2000):
		ProductLines.practise(city, family.id, "casks")
	_check(LineSpecialties.choose(city, family, set_up[1])["specialty"] == "cooperage", "a family that makes casks well becomes a cooper")
	for i in range(4):
		ProductLines.get_table(city, ProductLines.WORKS)[str(900 + i)] = "cooperage"
	_check(LineSpecialties.choose(city, family, set_up[1])["specialty"] != "cooperage", "but not where four others are")
	for good: String in ["casks", "buckets", "planks", "beams", "furniture", "lacquerware", "carts", "ploughs", "boats", "treenware", "carved_goods", "baskets", "mats", "shields", "ballistas"]:
		city.resources[good] = 5000
	_check(LineSpecialties.choose(city, family, set_up[1]).is_empty(), "and with all of it in store there is nothing to become")
	return true

# At plain prices every good can be made at a gain, by one of its ways. Carving is the exception: it uses up a tool,
# and waits until tools are cheap (FamilyMarket.inputs_outworth).
func test_goods_are_worth_making() -> bool:
	var ways: Dictionary = {}
	for trade: String in EconomyBalance.LINE_RECIPES:
		for recipe: Dictionary in ProductLines.get_recipes(trade):
			var output: String = ProductLines.get_output_key(recipe)
			var cost: float = 0.0
			for input: String in recipe["inputs"]:
				if output != "food" or not (input in ["food", "milk"]):
					cost += TownMarket.get_base_price(input) * float(recipe["inputs"][input])
			var good: String = str(recipe["good"])
			ways[good] = bool(ways.get(good, false)) or cost <= TownMarket.get_base_price(output) * float(recipe.get("yield", 1))
	var dear: Array = ways.keys().filter(func(good: String) -> bool: return not ways[good] and good != "carved_goods")
	_check(dear.is_empty(), "goods worth less than what goes into them: %s" % str(dear))
	return true

# A family never gives its day to a good the worth rule then refuses. With wood dear, a woodcutter fells.
func test_dear_wood_is_felled_not_burned() -> bool:
	for dear: bool in [true, false]:
		var set_up: Array = bench("woodcutter", 2, {"wood": 200})
		var city: City = set_up[0]
		var building: Building = set_up[1]
		city.set_meta(FamilyMarket.META, true)
		city.set_meta(FamilyMarket.META_WORTH, true)
		city.market_prices["wood"] = 5.0 if dear else 1.0
		city.market_prices["potash"] = 5.0
		city.market_prices["pitch"] = 5.0
		city.market_prices["charcoal"] = 7.0
		var recipe: Dictionary = ProductLines.choose_recipe(city, building)
		_check(recipe.is_empty() == dear, "wood %s: the woodcutter would make %s" % ["dear" if dear else "cheap", str(recipe)])
		_check(ProductLines.take_day(city, building) != dear, "wood %s: its day" % ("dear" if dear else "cheap"))
	return true

func test_enough_is_enough() -> bool:
	var set_up: Array = bench("toolmaker", 1, {"wood": 5000, "tools": 5000})
	var city: City = set_up[0]
	city.resources["food"] = 5000
	_check(ProductLines.take_day(city, set_up[1]) and int(city.resources["wood"]) == 5000 and int(city.resources["tools"]) == 5000, "a toolmaker with plenty of tools in store burns no more wood on them")
	city.resources["tools"] = 0
	_check(not ProductLines.take_day(city, set_up[1]), "and makes tools first when they are short")
	return true

func test_families_specialise() -> bool:
	var set_up: Array = bench("joiner", 2, {"wood": 5000})
	var city: City = set_up[0]
	var family: int = (set_up[1] as Building).assigned_household_id
	for day in range(200):
		ProductLines.practise(city, family, "beams")
	city.resources["logs"] = 100
	_check(ProductLines.get_known_for(city, family) == "beams" and ProductLines.choose_recipe(city, set_up[1])["good"] == "beams", "a family leans to what it makes well and is known for it")
	_check(ProductLines.get_craft(city, family, "beams") > 0.5 and ProductLines.get_craft(city, family, "planks") == 0.0, "and is better at that alone")
	ProductLines.practise(city, 9999, "beams")
	ProductLines.forget_gone_families(city)
	_check(not (city.product_lines[ProductLines.CRAFT] as Dictionary).has("9999"), "a gone family's craft goes with it")
	return true

func test_specialised_buildings_are_built() -> bool:
	var city: City = town()
	var building: Building = Reference.place(city, "joiner", Vector2i(10, 10), city.households[4])
	building.assign_household(city.households[4])
	city.resources["wood"] = 2000
	city.resources["tools"] = 500
	city.resources["beams"] = 20
	city.resources["rope"] = 20
	_check(city.construction.request_specialising(building.id, city.households[4].id, "bakehouse") == null, "a carpenter's shop can't become a bakehouse")
	var project: ConstructionProject = city.construction.request_specialising(building.id, city.households[4].id, "boatyard")
	_check(project != null and ConstructionTest.run_until_built(city, project, 200) > 1, "specialising takes materials and time")
	_check(ProductLines.get_level(city, building) == 3 and building.type == "joiner" and ProductLines.get_specialty(city, building) == "boatyard", "and the same plot holds a boatyard")
	_check(ProductLines.get_table(city, ProductLines.PLANNED).is_empty(), "with no plan left over")
	_check(city.construction.request_specialising(building.id, city.households[4].id, "sawmill") == null, "it doesn't change its mind")
	return true

func test_taken_in_trades_turn_over() -> bool:
	var city: City = town(false)
	var works: Building = Reference.place(city, "brickworks", Vector2i(10, 10), city.households[4])
	var clamp_pit: Building = Reference.place(city, "saw_pit", Vector2i(14, 10), city.households[5])
	ProductLines.turn_on(city)
	_check(works.type == "potter" and clamp_pit.type == BuildingTiers.get_hand_work_type("joiner"), "workplaces of trades taken in become the family's: %s, %s" % [works.type, clamp_pit.type])
	return true

func test_plain_ways_never_stop() -> bool:
	for pair: Array in [["tannery", {"hides": 20, "candles": 500, "soap": 500}, "bark", "leather"], ["joiner", {"planks": 500, "beams": 500, "baskets": 500, "furniture": 500, "ploughs": 500}, "pitch", "casks"], ["herder", {"milk": 60, "wool": 500}, "salt", "cheese"]]:
		var made: Array[int] = []
		for better: bool in [false, true]:
			var set_up: Array = bench(pair[0], 2, pair[1])
			if better:
				set_up[0].resources[pair[2]] = 20
			var recipe: Dictionary = ProductLines.choose_recipe(set_up[0], set_up[1])
			_check(recipe.get("good", "") == pair[3], "%s makes %s (chose %s)" % [pair[0], pair[3], recipe.get("good", "")])
			made.append(ProductLines.work(set_up[0], set_up[1], recipe, 2) if not recipe.is_empty() else 0)
		_check(made[0] > 0 and made[1] > made[0], "%s works without %s and makes more with it (%s)" % [pair[0], pair[2], made])
	return true

func test_by_products_and_logs() -> bool:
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
	return true

func test_food_is_worked_honestly() -> bool:
	var set_up: Array = bench("fisher", 2, {"food": 1000, "salt": 10})
	var city: City = set_up[0]
	city.food_mix = {"grain": 900.0, "fish": 100.0}
	ProductLines.work(city, set_up[1], EconomyBalance.LINE_RECIPES["fisher"][0], 2)
	_check(int(city.resources["food"]) == 1000 and is_equal_approx(float(city.food_mix["fish"]), 84.0) and is_equal_approx(float(city.food_mix["preserves"]), 16.0), "salting turns fish into food that keeps, no more and no less")
	var mill: Array = bench("miller", 1, {"food": 1000})
	mill[0].food_mix = {"grain": 1000.0}
	ProductLines.work(mill[0], mill[1], ProductLines.choose_recipe(mill[0], mill[1]), 8)
	_check(int(mill[0].resources["food"]) == 992 and ProductLines.get_stock(mill[0], "flour") == 8, "a mill turns grain into flour")
	mill[0].resources["food"] = 20
	_check(ProductLines.choose_recipe(mill[0], mill[1]).is_empty(), "and leaves a hungry town its grain")
	return true

func test_gear_helps_and_wears() -> bool:
	var city: City = town()
	var farm: Building = city.buildings.filter(func(b: Building) -> bool: return b.type == Building.BUILDING_FARM)[0]
	_check(ProductLines.get_gear_factor(city, farm) == 1.0, "no gear, no help")
	city.resources["ploughs"] = 100
	_check(is_equal_approx(ProductLines.get_gear_factor(city, farm), 1.15), "ploughs help the fields")
	for month in range(12):
		ProductLines.wear(city)
	_check(ProductLines.get_stock(city, "ploughs") < 85 and ProductLines.get_stock(city, "ploughs") > 70, "and wear out over the years")
	return true

func test_better_tools_last() -> bool:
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
	return true

func test_casks_keep_food() -> bool:
	var city: City = town()
	city.food_mix = {"fish": 400.0}
	var open: float = TownFood.get_kept_factor(city)
	city.resources["casks"] = 5
	_check(TownFood.get_kept_factor(city) < open and TownFood.get_kept_factor(city) > 0.0, "casks slow the spoiling")
	return true

func test_the_land_decides() -> bool:
	var city: City = town()
	var land: Dictionary = city.product_lines[ProductLines.LAND]
	_check(land["fertile"] and land["iron"] and not land["sea"], "the month's look over the land: %s" % land)
	for y in range(city.local_map.size()):
		for x in range((city.local_map[y] as Array).size()):
			if TownDeposits.MINERALS.has(str(city.local_map[y][x]["resource"])) or str(city.local_map[y][x]["resource"]) == TownDeposits.SAND:
				city.local_map[y][x]["resource"] = "none"
	ProductLines.survey_land(city)
	_check(not ProductLines.land_allows(city, "bronze_foundry") and not ProductLines.has_work(city, "coal_mine"), "no mining pit where nothing lies, and the furnace stands on its ore")
	city.local_map[5][5]["resource"] = "copper"
	ProductLines.survey_land(city)
	for building: Building in city.buildings:
		if BuildingTiers.get_base_type(building.type) == "toolmaker":
			building.assigned_household_id = -1
	_check(not ProductLines.has_work(city, "coal_mine"), "nobody digs copper no one can work")
	Reference.place(city, "toolmaker", Vector2i(14, 10), city.households[5]).assign_household(city.households[5])
	_check(ProductLines.has_work(city, "coal_mine"), "with a smith to work it, copper on the map gives a pit work")
	return true

func test_deposits_lie_on_the_map() -> bool:
	var seen: Dictionary = {}
	var towns: int = 0
	for site in range(60):
		# Half hillside, half level, a sea along the south.
		var maps: Array = []
		for again in range(2):
			var map: Array = Reference.land()
			for y in range(map.size()):
				for x in range((map[y] as Array).size()):
					map[y][x]["resource"] = "none"
					map[y][x]["is_hill"] = x < 32
					if y >= map.size() - 2:
						map[y][x]["type"] = "water"
						map[y][x]["water_kind"] = "sea"
			MineralDeposits.lay(map, Vector2i(400 + site * 61, 300 + site * 17))
			maps.append(map)
		_check(maps[0] == maps[1], "the same place always holds the same")
		towns += 1
		for kind: String in MineralDeposits.count(maps[0]):
			seen[kind] = int(seen.get(kind, 0)) + 1
		for y in range(maps[0].size()):
			for x in range((maps[0][y] as Array).size()):
				var tile: Dictionary = maps[0][y][x]
				if tile["type"] == "water" and tile["resource"] != "none":
					_check(false, "nothing lies under water")
				if str(tile["resource"]) in ["tin", "copper", "iron", "stone"] and not tile["is_hill"] and tile["type"] != "rough":
					_check(false, "metals and stone lie in the hills")
	for kind: String in EconomyBalance.LINE_DEPOSITS:
		_check(int(seen.get(kind, 0)) > 0 and (int(seen.get(kind, 0)) < towns or kind == "sand"), "some towns have %s and some don't (%d of %d)" % [kind, int(seen.get(kind, 0)), towns])
	var plain: City = town(false)
	var before: String = var_to_str(plain.local_map)
	MineralDeposits.describe_site(plain.local_map, Vector2i(500, 400))
	_check(var_to_str(plain.local_map) == before, "a survey leaves the map alone")
	ProductLines.turn_on(plain)
	var laid: String = var_to_str(plain.local_map)
	ProductLines.advance_month(plain)
	_check(var_to_str(plain.local_map) == laid, "deposits are laid once")
	return true

func test_a_mine_digs_what_lies_under_it() -> bool:
	var set_up: Array = bench("coal_mine", 2, {"beams": 50})
	var city: City = set_up[0]
	var mine: Building = set_up[1]
	var recipes: Array = ProductLines.get_recipes("coal_mine")
	for y in range(10, 12):
		for x in range(10, 12):
			city.local_map[y][x]["resource"] = "copper"
			city.local_map[y][x]["deposit_left"] = 5
	_check(recipes.filter(func(r: Dictionary) -> bool: return ProductLines.is_in_reach(city, mine, r)).map(func(r: Dictionary) -> String: return r["good"]) == ["copper"], "a mine on copper digs copper alone")
	var dug: int = 0
	for day in range(60):
		dug += ProductLines.work(city, mine, recipes[1], 1)
	_check(dug == 20 and int(city.resources["copper"]) == 20, "and no more than lies there (%d)" % dug)
	_check(TownDeposits.is_worked_out(city, mine), "then it is worked out")
	city.local_map[3][3]["resource"] = "sand"
	TownDeposits.gather(city, 150, TownDeposits.SAND)
	_check(TownDeposits.get_left(city.local_map[3][3], TownDeposits.SAND) <= int(EconomyBalance.LINE_DEPOSIT_UNITS["sand"]), "sand carried off is gone")
	return true

# From hand work alone, with every kind of land, all goods and buildings come within reach: no lock waits on
# something behind itself.
func test_every_lock_opens_from_hand_work() -> bool:
	var have: Dictionary = {"wood": true, "tools": true, "food": true}
	var level_of: Dictionary = {}
	var open: Dictionary = {}
	var trades: Array = EconomyBalance.LINE_RECIPES.keys()
	trades.append_array(["coal_mine", "limeworks", "bronze_foundry"])
	var met: Callable = func(options: Array) -> bool: return options.is_empty() or options.any(func(needs: Dictionary) -> bool: return needs.keys().all(func(g: String) -> bool: return have.has(g)))
	var grew: bool = true
	while grew:
		grew = false
		for trade: String in trades:
			if not level_of.has(trade):
				level_of[trade] = 1
				grew = true
			if level_of[trade] == 1 and met.call(LineNeeds.get_options(trade)):
				level_of[trade] = 2
				grew = true
			for specialty: String in LineSpecialties.get_all(trade):
				if level_of[trade] == 2 and not open.has(specialty) and met.call(LineNeeds.get_options(trade, specialty)):
					open[specialty] = true
					grew = true
			var gives: Array[String] = []
			var chain: Dictionary = EconomyBalance.PRODUCTION.get(trade, {})
			if ProductLines.get_own_good(trade) != "" and (chain["inputs"] as Dictionary).keys().all(func(g: String) -> bool: return have.has(g)):
				gives.append(ProductLines.get_own_good(trade))
				gives.assign(gives + (EconomyBalance.LINE_BY_PRODUCTS.get(trade, {}) as Dictionary).keys())
			if trade == "woodcutter" and level_of[trade] == 2:
				gives.append("logs")
			for recipe: Dictionary in ProductLines.get_recipes(trade):
				var allowed: bool = int(recipe["level"]) <= int(level_of[trade]) or (int(recipe["level"]) == 3 and LineSpecialties.get_all(trade).keys().any(func(k: String) -> bool: return open.has(k) and LineSpecialties.get_goods(trade, k).has(recipe["good"])))
				if allowed and (recipe["inputs"] as Dictionary).keys().all(func(g: String) -> bool: return have.has(g)):
					gives.append(str(recipe["good"]))
			for good: String in gives:
				if not have.has(good):
					have[good] = true
					grew = true
	for trade: String in trades:
		_check(level_of[trade] == 2, "%s can become a workshop" % trade)
		for specialty: String in LineSpecialties.get_all(trade):
			_check(open.has(specialty), "%s can be built" % specialty)
		for recipe: Dictionary in ProductLines.get_recipes(trade):
			_check(have.has(recipe["good"]), "%s can be made" % recipe["good"])
	for specialty: String in EconomyBalance.LINE_SPECIALTY_NEEDS:
		_check(trades.any(func(t: String) -> bool: return LineSpecialties.get_all(t).has(specialty)), "%s is a building" % specialty)
	return true

func test_a_workshop_waits_for_what_it_is_built_of() -> bool:
	var set_up: Array = bench("coal_mine", 1, {"wood": 5000, "tools": 500})
	var city: City = set_up[0]
	var options: Array = LineNeeds.get_options("coal_mine")
	_check(LineNeeds.is_locked(city, options), "no mine without beams and rope")
	LineNeeds.note_waiting(city, options)
	_check(not ProductLines.get_table(city, ProductLines.WAITS).has("beams"), "a hungry town has nobody to spare for them")
	city.resources["food"] = 20000
	LineNeeds.note_waiting(city, options)
	_check(int(ProductLines.get_table(city, ProductLines.WAITS).get("beams", 0)) > 0, "and what it waits for is noted")
	_check(ProductLines.get_building_lines(city, set_up[1]).any(func(l: String) -> bool: return l.contains("beams") and l.contains("can't get")), "its card says so")
	city.resources["beams"] = 10
	city.resources["rope"] = 10
	_check(not LineNeeds.is_locked(city, options), "with them in store it can be built")
	var project: ConstructionProject = city.construction.request_upgrade((set_up[1] as Building).id)
	_check(int(project.materials_needed["beams"]) == 6 and int(project.materials_needed["rope"]) == 2, "and takes them: %s" % project.materials_needed)
	var plain: City = town(false)
	_check(not LineNeeds.is_locked(plain, options) and LineNeeds.add_to_cost(plain, "coal_mine", {"wood": 1}) == {"wood": 1}, "nothing is locked with the lines off")
	return true

func test_a_mine_needs_its_roof_held_up() -> bool:
	var pace: Array[float] = []
	for beams: int in [0, 1]:
		var set_up: Array = bench("coal_mine", 2, {"beams": beams})
		pace.append(ProductLines.get_gear_factor(set_up[0], set_up[1]))
	_check(pace[0] <= pace[1] * EconomyBalance.TIER0_OUTPUT_FRACTION + 0.001, "a mine out of beams digs at a pit's pace (%s)" % [pace])
	_check(LineNeeds.lacks_props(bench("coal_mine", 2)[0], bench("coal_mine", 2)[1]) and not LineNeeds.lacks_props(bench("coal_mine", 1)[0], bench("coal_mine", 1)[1]), "a pit dug by hand needs none")
	return true

func test_traders_bring_what_the_land_lacks() -> bool:
	var city: City = town()
	city.resources["planks"] = 40
	city.trade.arrive(200, TownTrade.LINK_ROAD)
	_check(ProductLines.RAW_LAND.any(func(g: String) -> bool: return city.trade.offers.has(g)), "a trader brings a raw good this land lacks: %s" % [city.trade.offers])
	_check(city.trade.wants.has("planks"), "and buys what the town makes: %s" % [city.trade.wants])
	for lot in range(city.trade.get_lots().size()):
		city.trade.accept_lot(0)
	return true

func test_idle_work_frees_the_family() -> bool:
	var set_up: Array = bench("tannery", 1)
	var city: City = set_up[0]
	for day in range(EconomyBalance.LINE_IDLE_DAYS):
		ProductLines.take_day(city, set_up[1])
	ProductLines.advance_month(city)
	_check((set_up[1] as Building).assigned_household_id < 0, "a workshop with nothing to work lets its family go")
	_check(int((city.product_lines[ProductLines.LAST_WAITS] as Dictionary).get("hides", 0)) > 0, "and what it waited for was noted")
	return true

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

func test_a_town_takes_them_up_and_saves() -> bool:
	var city: City = grown_town()
	Reference.play(city, 240)
	var trades: Dictionary = {}
	for building: Building in city.buildings:
		if not ProductLines.get_recipes(BuildingTiers.get_base_type(building.type)).is_empty():
			var name: String = LineSpecialties.get_building_name(city, building)
			trades[name] = int(trades.get(name, 0)) + 1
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
	return true

func full_print(city: City) -> String:
	city.logistics.ensure_ready()
	return var_to_str(GameState.capture_city(city)).md5_text()
