class_name ProductLines
extends RefCounted

# The product lines (owner, 2026-12-22; docs/PRODUCTION_LINES_MAP.md, PRODUCTION_LINES_MATERIALS.md;
# what is built: docs/PRODUCTION_LINES_AS_BUILT.md). One switch for a town, off by default and saved on
# City.product_lines ("on"); the meta "product_lines" turns it on for harness runs. It brings the iron
# line, cloth and pottery with it.
#
# - Product families: one building makes a family of goods (LINE_RECIPES), and its level limits which:
#   hand work, a baseline workshop, then a specialised building of the family's choosing
#   (LineSpecialties, consider_specialising). A workshop out of tools works by
#   hand, at hand work's goods. Each day it makes the one good the town is nearest to lacking that it
#   can (choose_recipe, take_day), its trade's own good among them. A better input gives more; a
#   missing one never stops the plain way.
# - Families get better at the goods they make most, and lean toward them (get_craft).
# - By-products fall out of ordinary work (drop_by_products) with no family of their own.
# - Gear the town holds makes its trades more productive and wears out (get_gear_factor, wear).
# - Iron and bronze tools stand for several upkeeps (keep_with_better_tool); casks and baskets keep
#   food (get_kept_by_containers); the rest meets homes' needs (GoodsNeedBucketHelper).
# - Families take a trade up only where the land allows it, its inputs are at hand, its goods are
#   wanted, the town is large enough and its food is secure (refresh_offered, monthly). So a town takes
#   up the lines its place suits, and traders bring what it lacks (add_trader_goods).
#
# Numbers: EconomyBalance, Product lines.

const META: String = "product_lines"
const ON: String = "on"
const OFFERED: String = "offered"
const WAITS: String = "waits"
const LAST_WAITS: String = "last_waits"
const IDLE: String = "idle"
const CARRY: String = "carry"
const MADE: String = "made"
# How much gear and how many better tools the town's workplaces could use, counted once a month: every
# workplace asks for it every day.
const WANTED: String = "wanted"
const PERISHABLE: Array[String] = ["fish", "game", "meat", "fruit"]
# Raw goods a trader brings where the land has none.
const RAW_LAND: Array[String] = ["salt", "coal", "copper", "tin"]
const HAND_WORK: int = 1
const WORKSHOP: int = 2
const SPECIALISED: int = 3
const LEVEL_NAMES: Array[String] = ["", "hand work", "workshop", "specialised"]
# The specialised buildings, {building id: specialty}, and what those being built will be.
const WORKS: String = "works"
const PLANNED: String = "planned"
# Whether the lines' deposits have been laid on the town map.
const MAPPED: String = "mapped"
const CRAFT: String = "craft"
const LAND: String = "land"
# Trades a family of goods took in, by the building that now makes their goods. Standing ones turn
# into it (take_in_trades): the older single trades, and those of the lines' first build.
const TAKEN_IN: Dictionary = {
	"brickworks": "potter", "collier": "woodcutter", "stonecutter": "stoneworks", "mortar_yard": "stoneworks", "mason_yard": "stoneworks", "sculptor": "stoneworks", "paver_yard": "stoneworks",
	"lime_kiln": "limeworks", "tileworks": "limeworks", "carver": "joiner",
	"sawyer": "joiner", "wainwright": "joiner", "tar_kiln": "woodcutter", "chandlery": "tannery", "bakery": "miller", "brewery": "miller", "dairy": "miller", "smokehouse": "miller", "saltworks": "miller",
	"glassworks": "limeworks", "flax_field": "farm", "orchard": "farm", "linen_works": "weaver", "dyeworks": "weaver", "smithy": "toolmaker", "copper_mine": "coal_mine", "tin_mine": "coal_mine",
}
const TAKEN_IN_HAND: Dictionary = {
	"clay_pit": "potter", "charcoal_clamp": "woodcutter", "saw_pit": "joiner", "cart_shed": "joiner", "tar_pit": "woodcutter", "tallow_pot": "tannery", "hearth_oven": "miller", "brew_pot": "miller",
	"churn": "miller", "smoke_rack": "miller", "salt_pan": "miller", "glass_hearth": "limeworks", "flax_plot": "farm", "fruit_hedge": "farm", "retting_pit": "weaver", "dye_pot": "weaver", "open_forge": "toolmaker", "copper_pit": "coal_mine", "tin_pit": "coal_mine",
}

static func is_on(city: City) -> bool:
	return city != null and (not city.product_lines.is_empty() or city.has_meta(META))

# A trade only the lines have: its goods are all in LINE_RECIPES.
static func is_line_trade(base_type: String) -> bool:
	return EconomyBalance.LINE_HOMES.has(base_type)

static func get_recipes(base_type: String) -> Array:
	return EconomyBalance.LINE_RECIPES.get(EconomyBalance.LINE_STANDS_FOR.get(base_type, base_type), [])

# A trade's own good made the ordinary way ("" for the lines' own trades).
static func get_own_good(base_type: String) -> String:
	return "" if is_line_trade(base_type) else str((EconomyBalance.PRODUCTION.get(base_type, {}) as Dictionary).get("output", ""))

# The pace of a line trade's leading good, for families weighing the work.
static func get_base_output(building_type: String) -> float:
	return float(EconomyBalance.LINE_RATE.get(str((EconomyBalance.PRODUCTION.get(building_type, {}) as Dictionary).get("output", "")), 0.0)) if is_line_trade(building_type) else 0.0

# --- Levels --------------------------------------------------------------------------------------

static func get_level(city: City, building: Building) -> int:
	if building.is_tier0() or building.is_working_by_hand():
		return HAND_WORK
	return SPECIALISED if get_specialty(city, building) != "" else WORKSHOP

# What a building specialises in, whether or not it has the tools today ("" for none).
static func get_specialty(city: City, building: Building) -> String:
	return str((city.product_lines.get(WORKS, {}) as Dictionary).get(str(building.id), "")) if city != null and not city.product_lines.is_empty() else ""

# Whether a workplace's level allows a recipe: hand work's goods anywhere, a workshop's in a baseline
# workshop, and in a specialised building only its own and what it works them from.
static func can_make(city: City, building: Building, recipe: Dictionary) -> bool:
	var needs: int = int(recipe["level"])
	var level: int = get_level(city, building)
	if needs <= HAND_WORK or level <= WORKSHOP:
		return needs <= level
	var base: String = BuildingTiers.get_base_type(building.type)
	return LineSpecialties.get_goods(base, get_specialty(city, building)).has(str(recipe["good"])) or (needs == WORKSHOP and get_recipes(base).any(func(r: Dictionary) -> bool: return r["good"] == recipe["good"] and int(r["level"]) == HAND_WORK))

static func is_specialty_good(city: City, building: Building, good: String) -> bool:
	return get_level(city, building) == SPECIALISED and (LineSpecialties.get_entry(BuildingTiers.get_base_type(building.type), get_specialty(city, building)).get("goods", []) as Array).has(good)

static func specialise(city: City, building: Building, specialty: String) -> void:
	get_table(city, PLANNED).erase(str(building.id))
	get_table(city, WORKS)[str(building.id)] = specialty
	building.maintenance_level = 100
	building.maintenance_timer = 0

# Whether and into what a family turns its baseline workshop: once it knows its trade, by what the
# town lacks, its own craft and values, its temperament and what the stores can spare.
static func consider_specialising(city: City, household: Household, holding: Building) -> ConstructionProject:
	if get_level(city, holding) != WORKSHOP or city.households.size() < EconomyBalance.LINE_WORKS_HOMES or city.construction.get_upgrade_project(holding.id) != null:
		return null
	if HouseholdEconomy.is_on(city) and HouseholdEconomy.get_level(household, holding.type) < HouseholdEconomy.ESTABLISHED:
		return null
	if FamilyInitiative.get_food_insecurity(city) > EconomyBalance.LINE_FOOD_INSECURITY_MAX:
		return null
	var choice: Dictionary = LineSpecialties.choose(city, household, holding)
	if choice.is_empty():
		return null
	var score: float = float(choice["score"]) + 0.75 * HouseholdCharacter.get_axis(household, HouseholdCharacter.AMBITION) + 0.75 * HouseholdCharacter.get_axis(household, HouseholdCharacter.RISK)
	score -= FamilyInitiative.get_spending_risk(city, EconomyBalance.LINE_WORKS_COST, household)
	if score < FamilyInitiative.IMPROVE_THRESHOLD:
		return null
	if city.influence.get_funding_block(EconomyBalance.LINE_WORKS_COST, [FamilyInitiative.get_activity(holding.type), TownInfluence.ACTIVITY_IMPROVE] as Array[String], household) != "":
		return null
	var project: ConstructionProject = city.construction.request_specialising(holding.id, household.id, str(choice["specialty"]))
	if project != null:
		city.influence.improvements_started += 1
		FamilyInitiative.note(city, household, "Making its %s into a %s (%s)" % [FamilyInitiative.describe_type(holding.type, false), LineSpecialties.get_title(BuildingTiers.get_base_type(holding.type), str(choice["specialty"])).to_lower(), "; ".join(FamilyInitiative.get_reasons(choice["terms"], true))])
	return project

# --- What a family is good at --------------------------------------------------------------------

# How well a family makes a good, 0 to 1, from the days it has given it.
static func get_craft(city: City, household_id: int, good: String) -> float:
	var days: float = float(((city.product_lines.get(CRAFT, {}) as Dictionary).get(str(household_id), {}) as Dictionary).get(good, 0))
	return days / (days + EconomyBalance.LINE_CRAFT_DAYS)

static func practise(city: City, household_id: int, good: String) -> void:
	if household_id < 0:
		return
	var craft: Dictionary = get_table(city, CRAFT)
	var key: String = str(household_id)
	if not craft.has(key):
		craft[key] = {}
	craft[key][good] = int(craft[key].get(good, 0)) + 1

# The good a family is known for making ("" for none).
static func get_known_for(city: City, household_id: int) -> String:
	var best: String = ""
	for good: String in (city.product_lines.get(CRAFT, {}) as Dictionary).get(str(household_id), {}):
		if get_craft(city, household_id, good) >= maxf(EconomyBalance.LINE_KNOWN_FOR, get_craft(city, household_id, best)):
			best = good
	return best

static func forget_gone_families(city: City) -> void:
	var craft: Dictionary = get_table(city, CRAFT)
	for key: String in craft.keys():
		if city.get_household_by_id(int(key)) == null:
			craft.erase(key)

static func forget_dropped_plans(city: City) -> void:
	var planned: Dictionary = get_table(city, PLANNED)
	for key: String in planned.keys():
		if city.construction.get_upgrade_project(int(key)) == null:
			planned.erase(key)

# Workplaces of trades a family of goods took in become that family's.
static func take_in_trades(city: City) -> void:
	for building: Building in city.buildings:
		building.type = get_converted(building.type)
		# Large works from before specialties take up the first of their trade's.
		var works: Dictionary = city.product_lines.get(WORKS, {})
		if works.has(str(building.id)) and not works[str(building.id)] is String:
			works[str(building.id)] = str((LineSpecialties.get_all(BuildingTiers.get_base_type(building.type)).keys() + [""])[0])
	for project: ConstructionProject in city.construction.projects:
		project.building_type = get_converted(project.building_type)

# The trade that makes a trade's goods in this town: itself with the lines off.
static func get_trade_for(city: City, trade: String) -> String:
	return get_converted(trade) if is_on(city) else trade

static func get_converted(building_type: String) -> String:
	if TAKEN_IN_HAND.has(building_type):
		return BuildingTiers.get_hand_work_type(str(TAKEN_IN_HAND[building_type]))
	return str(TAKEN_IN.get(building_type, building_type))

static func turn_on(city: City) -> void:
	if bool(city.product_lines.get(ON, false)):
		return
	IronLine.turn_on_split(city)
	city.product_lines[ON] = true
	take_in_trades(city)
	lay_deposits(city)
	refresh_offered(city)

# The land's deposits, laid once (MineralDeposits). A mine from before they were on the map keeps its
# place: what lies under it is coal.
static func lay_deposits(city: City) -> void:
	if bool(city.product_lines.get(MAPPED, false)) or city.local_map.is_empty():
		return
	city.product_lines[MAPPED] = true
	for building: Building in city.buildings:
		if BuildingTiers.get_base_type(building.type) != "coal_mine":
			continue
		for y in range(building.tile.y, building.tile.y + building.size.y):
			for x in range(building.tile.x, building.tile.x + building.size.x):
				city.local_map[y][x]["resource"] = "coal"
				city.local_map[y][x].erase("stone_kind")
				city.local_map[y][x].erase("deposit_left")
	MineralDeposits.lay(city.local_map, city.global_site if city.global_site.x >= 0 else Vector2i(city.tile), city.site_profile.climate if city.site_profile != null else {})
	city.logistics.mark_layout_changed()

static func is_offered(city: City, base_type: String) -> bool:
	return is_on(city) and (city.product_lines.get(OFFERED, []) as Array).has(base_type)

static func get_table(city: City, key: String) -> Dictionary:
	if not city.product_lines.has(key):
		city.product_lines[key] = {}
	return city.product_lines[key]

static func get_stock(city: City, good: String) -> int:
	return int(city.resources.get(good, 0))

# --- The month -----------------------------------------------------------------------------------

static func advance_month(city: City) -> void:
	if not is_on(city):
		return
	turn_on(city)
	# A town whose lines were on before one building made a family of goods.
	take_in_trades(city)
	lay_deposits(city)
	forget_gone_families(city)
	forget_dropped_plans(city)
	wear(city)
	free_idle_families(city)
	city.product_lines[LAST_WAITS] = get_table(city, WAITS).duplicate()
	city.product_lines[WAITS] = {}
	refresh_offered(city)

# Gear and containers wear out, everyone's alike (TownLedger.lose); fractions carry.
static func wear(city: City) -> void:
	var rates: Dictionary = {}
	for good: String in EconomyBalance.LINE_GEAR:
		rates[good] = float(EconomyBalance.LINE_GEAR[good]["wear"])
	for good: String in EconomyBalance.LINE_ARMS:
		if not rates.has(good):
			rates[good] = float(EconomyBalance.LINE_ARMS[good]["wear"])
	for good: String in EconomyBalance.LINE_KEEPERS:
		rates[good] = float(EconomyBalance.LINE_KEEPERS[good]["wear"])
	for good: String in rates:
		var stock: int = get_stock(city, good)
		if stock > 0:
			var worn: int = mini(stock, take_whole(city, "wear:" + good, float(stock) * float(rates[good]) / float(Calendar.MONTHS_PER_YEAR)))
			TownLedger.lose(city, good, worn, "worn")

# The whole units of a running fraction, the rest carried under `key`.
static func take_whole(city: City, key: String, amount: float) -> int:
	var carry: Dictionary = get_table(city, CARRY)
	var owed: float = float(carry.get(key, 0.0)) + amount
	var whole: int = int(floor(owed + 0.000001))
	carry[key] = owed - float(whole)
	return whole

# A workplace with nothing to work for LINE_IDLE_DAYS lets its family go, as a worked-out pit does.
static func free_idle_families(city: City) -> void:
	var idle: Dictionary = get_table(city, IDLE)
	for index in range(city.buildings.size()):
		var building: Building = city.buildings[index]
		if building.assigned_household_id >= 0 and int(idle.get(str(building.id), 0)) >= EconomyBalance.LINE_IDLE_DAYS:
			city.log_household_lifecycle_event(0, building.assigned_household_id, "NothingToWork", "building=" + str(building.id))
			city.unassign_building_worker(index)
			idle.erase(str(building.id))

# --- Which trades are open -----------------------------------------------------------------------

static func refresh_offered(city: City) -> void:
	survey_land(city)
	count_wanted(city)
	var worked: Dictionary = {}
	var families: int = 0
	for building: Building in city.buildings:
		var base: String = BuildingTiers.get_base_type(building.type)
		if is_line_trade(base) and building.assigned_household_id >= 0:
			worked[base] = true
			families += 1
	var room: bool = float(families) < float(city.households.size()) * EconomyBalance.LINE_FAMILY_SHARE
	var secure: bool = FamilyInitiative.get_food_insecurity(city) <= EconomyBalance.LINE_FOOD_INSECURITY_MAX
	var offered: Array[String] = []
	for trade: String in EconomyBalance.LINE_HOMES:
		if worked.has(trade) or (TownMasters.opens(city, trade) and land_allows(city, trade)) or (room and secure and city.households.size() >= int(EconomyBalance.LINE_HOMES[trade]) and land_allows(city, trade) and has_work(city, trade)):
			offered.append(trade)
	city.product_lines[OFFERED] = offered

# Whether a family starting the trade by hand would have something to make: a good that is wanted,
# whose inputs are held or being made here.
static func has_work(city: City, trade: String) -> bool:
	return get_recipes(trade).any(func(recipe: Dictionary) -> bool: return int(recipe["level"]) == HAND_WORK and has_land(city, recipe) and get_fill(city, recipe) < 1.0 and has_inputs(city, recipe) and (not recipe.has("digs") or (TownDeposits.matches(str(recipe["digs"]), TownDeposits.get_deposit_kind(trade)) and has_taker(city, str(recipe["good"])))))

# Whether anyone here could work a raw good: a family's workplace at its level, or hand work the town could
# start, with the recipe's other inputs at hand and its good wanted. Nobody digs for a heap: without this a
# family left the woods for coal no one could burn, and its town ran out of wood, then tools, then food.
static func has_taker(city: City, good: String) -> bool:
	var could_use: Callable = func(recipe: Dictionary) -> bool:
		var inputs: Dictionary = (recipe["inputs"] as Dictionary).duplicate()
		return inputs.erase(good) and get_fill(city, recipe) < 1.0 and has_inputs(city, {"inputs": inputs})
	for building: Building in city.buildings:
		if building.assigned_household_id >= 0 and get_recipes(BuildingTiers.get_base_type(building.type)).any(func(r: Dictionary) -> bool: return can_make(city, building, r) and could_use.call(r)):
			return true
	return EconomyBalance.LINE_RECIPES.values().any(func(recipes: Array) -> bool: return recipes.any(func(r: Dictionary) -> bool: return int(r["level"]) == HAND_WORK and could_use.call(r)))

static func has_inputs(city: City, recipe: Dictionary) -> bool:
	return (recipe["inputs"] as Dictionary).keys().all(func(good: String) -> bool: return get_stock(city, good) >= int(recipe["inputs"][good]) or is_made_here(city, good))

static func has_land(city: City, recipe: Dictionary) -> bool:
	return not recipe.has("land") or bool((city.product_lines.get(LAND, {}) as Dictionary).get(recipe["land"], false))

# Whether this workplace could make it, its level aside: the land has it, and a deposit underfoot.
static func is_in_reach(city: City, building: Building, recipe: Dictionary) -> bool:
	if recipe.has("digs"):
		if city.local_map.is_empty():
			return TownDeposits.matches(str(recipe["digs"]), TownDeposits.get_deposit_kind(building.type))
		if TownDeposits.get_left_under(city, building, str(recipe["digs"])) <= 0:
			return false
	# Stock it breeds from, which it does not use up.
	for good: String in recipe.get("keeps", {}):
		if get_stock(city, good) < int(recipe["keeps"][good]):
			return false
	return has_land(city, recipe)

# Whether a family's work here makes a good, as its own good, one of its family, or a by-product.
static func is_made_here(city: City, good: String) -> bool:
	for building: Building in city.buildings:
		if building.assigned_household_id < 0:
			continue
		var base: String = BuildingTiers.get_base_type(building.type)
		if get_own_good(base) == good or KeptCatch.get_good(city, base) == good or (EconomyBalance.LINE_BY_PRODUCTS.get(base, {}) as Dictionary).has(good):
			return true
		if good == "logs" and building.type == Building.BUILDING_WOODCUTTER:
			return true
		for recipe: Dictionary in get_recipes(base):
			if str(recipe["good"]) == good and can_make(city, building, recipe) and is_in_reach(city, building, recipe):
				return true
	return false

# What the town's land holds, looked over once a month. Without a town map it holds everything.
static func survey_land(city: City) -> void:
	var land: Dictionary = {}
	var anywhere: bool = city.local_map.is_empty()
	var counts: Dictionary = MineralDeposits.count(city.local_map)
	for kind: String in TownDeposits.MINERALS + [TownDeposits.SAND, TownDeposits.LIMESTONE, TownDeposits.IRON, TownDeposits.CLAY, TownDeposits.STONE]:
		land[kind] = anywhere or counts.has(kind)
	land["sea"] = anywhere or has_tile(city, func(tile: Dictionary) -> bool: return str(tile.get("water_kind", "")) == "sea")
	land["fertile"] = anywhere or has_tile(city, func(tile: Dictionary) -> bool: return tile.get("is_fertile", false) == true)
	land[HorseCountry.LAND] = HorseCountry.get_level(city) > HorseCountry.NONE
	city.product_lines[LAND] = land

# A workplace that stands for another is opened only where the land lacks what the other needs.
static func land_allows(city: City, trade: String) -> bool:
	return not EconomyBalance.LINE_STANDS_WITHOUT.has(trade) or not bool((city.product_lines.get(LAND, {}) as Dictionary).get(EconomyBalance.LINE_STANDS_WITHOUT[trade], false))

static func has_tile(city: City, test: Callable) -> bool:
	for row: Array in city.local_map:
		for tile: Dictionary in row:
			if test.call(tile):
				return true
	return false

# --- The day's work ------------------------------------------------------------------------------

# How much of a good the town wants in store, its order's months ahead among it (TownOrders).
static func get_target(city: City, good: String) -> float:
	var settled: Variant = city._notes.get(TARGETS)
	if settled == null:
		return get_own_target(city, good) + TownOrders.get_wanted(city, good)
	if not (settled as Dictionary).has(good):
		settled[good] = get_own_target(city, good) + TownOrders.get_wanted(city, good)
	return float(settled[good])

# What the town wants of each good is settled once for the day's work (City.run_workplaces): every workshop asks it of all
# it could make.
const TARGETS: String = "targets"

static func get_own_target(city: City, good: String) -> float:
	var arms: float = float(TownArms.get_wanted(city, good)) if TownArms.is_arms(good) else 0.0
	if EconomyBalance.LINE_GEAR.has(good):
		return get_gear_wanted(city, good) + 2.0 + arms + (TownArms.get_riders(city) if good == TownArms.HARNESS else 0)
	if TownArms.is_arms(good):
		return arms
	if EconomyBalance.LINE_TOOL_LIFE.has(good):
		return maxf(4.0, get_gear_wanted(city, good))
	var building: float = float(((city.product_lines.get(WANTED, {}) as Dictionary).get("building", {}) as Dictionary).get(good, 0))
	if good in FamilyInitiative.ACTIVITIES:
		return get_gear_wanted(city, good) + building
	return building + maxf(float(EconomyBalance.LINE_STOCK_MIN), float(city.households.size()) * EconomyBalance.LINE_STOCK_PER_HOME) * float(EconomyBalance.LINE_STOCK_FACTOR.get(good, 1.0)) * WayOfLife.get_making(city, good) + TownHalls.get_wanted(city, good)

# How near the town is to all it wants of a recipe's good, 0 to 1.
static func get_fill(city: City, recipe: Dictionary) -> float:
	if bool(recipe.get("food", false)):
		return clampf(float(city.food_mix.get(str(recipe["good"]), 0.0)) / maxf(1.0, float(city.households.size()) * EconomyBalance.LINE_MADE_FOOD_PER_HOME), 0.0, 1.0)
	return get_good_fill(city, str(recipe["good"]))

static func get_good_fill(city: City, good: String) -> float:
	var target: float = get_target(city, good)
	return clampf(float(get_stock(city, good)) / maxf(1.0, target), 0.0, 1.0) if target > 0.0 else 1.0

# Runs of a recipe the family would really work: none when its inputs are worth more than what they make, else
# what City.get_drawable_output allows. Choosing and working must agree. When choosing asked only whether wood was
# held, every woodcutter gave its days to charcoal that the worth rule then refused, felled nothing, and so kept
# wood dear (docs/M1_BALANCE.md, section 9).
static func get_runs(city: City, building: Building, recipe: Dictionary, runs: int) -> int:
	var good: String = get_output_key(recipe)
	if FamilyMarket.inputs_outworth(city, good, recipe["inputs"], int(recipe.get("yield", 1))):
		return 0
	if (recipe["inputs"] as Dictionary).has("food"):
		runs = mini(runs, get_workable_food(city, recipe) / int(recipe["inputs"]["food"]))
	return city.get_drawable_output(good, runs, recipe["inputs"], city.get_household_by_id(building.assigned_household_id))

# What a recipe adds to the store: a kind of food is food.
static func get_output_key(recipe: Dictionary) -> String:
	return "food" if bool(recipe.get("food", false)) else str(recipe["good"])

# The food a recipe may work: a smokehouse what spoils soonest; a mill or brewery grain, and only
# beyond LINE_FOOD_LEFT_DAYS of the town's eating.
static func get_workable_food(city: City, recipe: Dictionary) -> int:
	if bool(recipe.get("food", false)):
		var perishable: float = 0.0
		for kind: String in PERISHABLE:
			perishable += float(city.food_mix.get(kind, 0.0))
		return int(perishable)
	var kept: float = float(city.get_food_consumption_for_population(city.get_total_population())) * EconomyBalance.LINE_FOOD_LEFT_DAYS
	return maxi(0, mini(int(city.food_mix.get(TownFood.GRAIN, 0.0)), get_stock(city, "food") - int(kept)))

# The recipe for today: the good the town is nearest to lacking that this workplace's level, land and
# inputs allow, leaning toward what its family makes well, the better way of making it first. Empty
# when its trade's own good comes first, or there is nothing to make.
static func choose_recipe(city: City, building: Building) -> Dictionary:
	var base: String = BuildingTiers.get_base_type(building.type)
	var family: int = building.assigned_household_id
	var own: String = get_own_good(base)
	var best: Dictionary = {}
	var best_need: float = 1.0
	if own != "":
		var fill: float = get_good_fill(city, own)
		if own in FamilyInitiative.ACTIVITIES and fill < EconomyBalance.LINE_ESSENTIAL_FIRST:
			return {}
		best_need = 1.0 if fill >= 1.0 else fill - EconomyBalance.LINE_CRAFT_BONUS * get_craft(city, family, own) - (EconomyBalance.LINE_SPECIALTY_LEAN if is_specialty_good(city, building, own) else 0.0)
	for recipe: Dictionary in get_recipes(base):
		if not can_make(city, building, recipe) or (recipe.has("seasons") and not (recipe["seasons"] as Array).has(city.get_season_index())) or not is_in_reach(city, building, recipe):
			continue
		var fill: float = get_fill(city, recipe)
		if fill >= 1.0:
			continue
		var need: float = fill - EconomyBalance.LINE_CRAFT_BONUS * get_craft(city, family, str(recipe["good"])) - (EconomyBalance.LINE_SPECIALTY_LEAN if is_specialty_good(city, building, str(recipe["good"])) else 0.0)
		if need < best_need and get_runs(city, building, recipe, 1) > 0:
			best = recipe
			best_need = need
	return best

static func note_missing(city: City, building: Building) -> void:
	var waits: Dictionary = get_table(city, WAITS)
	var noted: Dictionary = {}
	for recipe: Dictionary in get_recipes(BuildingTiers.get_base_type(building.type)):
		if not can_make(city, building, recipe) or not is_in_reach(city, building, recipe) or get_fill(city, recipe) >= 1.0:
			continue
		for good: String in recipe["inputs"]:
			if get_stock(city, good) < int(recipe["inputs"][good]) and not noted.has(good):
				noted[good] = true
				waits[good] = int(waits.get(good, 0)) + 1

# The day of a workplace in the lines (City.apply_building_production). True when it is spent: on one
# of its family of goods, or on nothing, with enough of all it can make. False leaves the day to its
# trade's own good.
static func take_day(city: City, building: Building) -> bool:
	if not is_on(city):
		return false
	building.type = get_converted(building.type)
	var base: String = BuildingTiers.get_base_type(building.type)
	var own: String = get_own_good(base)
	if get_recipes(base).is_empty() or not building.can_produce():
		return false
	var recipe: Dictionary = choose_recipe(city, building)
	if not recipe.is_empty():
		work(city, building, recipe, get_day_runs(city, building, recipe))
		return true
	if own == "":
		var idle: Dictionary = get_table(city, IDLE)
		idle[str(building.id)] = int(idle.get(str(building.id), 0)) + 1
		note_missing(city, building)
		return true
	# Enough is enough: a workshop uses up nothing on goods the town has no room for.
	if get_good_fill(city, own) >= 1.0 and not (EconomyBalance.PRODUCTION[base]["inputs"] as Dictionary).is_empty():
		return true
	practise(city, building.assigned_household_id, own)
	return false

static func get_day_runs(city: City, building: Building, recipe: Dictionary) -> int:
	var good: String = str(recipe["good"])
	var pace: float = float(EconomyBalance.LINE_RATE[good]) * (1.0 + EconomyBalance.LINE_CRAFT_BONUS * get_craft(city, building.assigned_household_id, good)) * float(recipe.get("pace", 1.0))
	if str(recipe.get("land", "")) == HorseCountry.LAND:
		pace *= HorseCountry.get_pace(city)
	if is_specialty_good(city, building, good):
		pace *= 1.0 + EconomyBalance.LINE_SPECIALTY_BONUS
	if building.is_tier0():
		pace *= EconomyBalance.TIER0_OUTPUT_FRACTION
	return city.get_current_building_output_amount(building, pace)

# `runs` runs of a recipe. Returns the goods made.
static func work(city: City, building: Building, recipe: Dictionary, runs: int) -> int:
	get_table(city, IDLE).erase(str(building.id))
	practise(city, building.assigned_household_id, str(recipe["good"]))
	runs = get_runs(city, building, recipe, runs)
	var digs: bool = recipe.has("digs") and not city.local_map.is_empty()
	if digs:
		runs = mini(runs, TownDeposits.get_left_under(city, building, str(recipe["digs"])))
	if runs <= 0:
		return 0
	var is_food: bool = bool(recipe.get("food", false))
	var good: String = get_output_key(recipe)
	var done: int = city.apply_input_output_production(good, runs, recipe["inputs"], building, int(recipe.get("yield", 1)))
	if done <= 0:
		return 0
	if digs:
		TownDeposits.extract(city, building, done, str(recipe["digs"]))
	elif recipe.has("gathers"):
		TownDeposits.gather(city, done, str(recipe["gathers"]))
	var made: int = done * int(recipe.get("yield", 1))
	TownCompact.deliver_output(city, building, good, made - done, {})
	var food_used: float = float(done * int((recipe["inputs"] as Dictionary).get("food", 0)))
	if food_used > 0.0:
		take_from_mix(city, food_used, PERISHABLE if is_food else ([TownFood.GRAIN] as Array[String]))
	if is_food:
		city.food_mix[str(recipe["good"])] = float(city.food_mix.get(str(recipe["good"]), 0.0)) + float(made)
	var tally: Dictionary = get_table(city, MADE)
	tally[str(recipe["good"])] = int(tally.get(str(recipe["good"]), 0)) + made
	if good == IronLine.CHARCOAL:
		IronLine.note_stage_made(city, good, made)
	return made

static func take_from_mix(city: City, amount: float, kinds: Array[String]) -> void:
	for kind: String in kinds:
		var taken: float = minf(amount, float(city.food_mix.get(kind, 0.0)))
		if taken > 0.0:
			city.food_mix[kind] = float(city.food_mix[kind]) - taken
			amount -= taken

# What falls out of a day's work (EconomyBalance.LINE_BY_PRODUCTS), while the town has room for it.
static func drop_by_products(city: City, building: Building, made: int) -> void:
	if made <= 0 or not is_on(city):
		return
	var drops: Dictionary = EconomyBalance.LINE_BY_PRODUCTS.get(BuildingTiers.get_base_type(building.type), {})
	for good: String in drops:
		if good != "wood" and float(get_stock(city, good)) >= get_target(city, good) * 2.0:
			continue
		var amount: int = take_whole(city, "%d:%s" % [building.id, good], float(made) * float(drops[good]))
		TownCompact.deliver_output(city, building, good, amount, {})

# A proper woodcutter's straightest trunks go to the store as logs, out of what it felled, once the
# town's fires and building are provided for. Returns the wood left.
static func set_logs_aside(city: City, building: Building, felled: int) -> int:
	if felled <= 0 or not is_on(city) or building.is_tier0() or float(get_stock(city, "logs")) >= get_target(city, "logs"):
		return felled
	var needed: float = TownFuel.get_need_over(city, EconomyBalance.LINE_LOG_WOOD_DAYS) + float(int(city.construction.get_committed_materials().get("wood", 0)))
	if float(get_stock(city, "wood")) < needed:
		return felled
	var logs: int = mini(felled, take_whole(city, "%d:logs" % building.id, float(felled) * EconomyBalance.LINE_LOG_SHARE))
	TownCompact.deliver_output(city, building, "logs", logs, {})
	return felled - logs

# --- What the goods do ---------------------------------------------------------------------------

static func helps(gear: Dictionary, base_type: String) -> bool:
	return (gear["trades"] as Array).is_empty() or (gear["trades"] as Array).has(base_type)

static func get_gear_wanted(city: City, good: String) -> float:
	return float((city.product_lines.get(WANTED, {}) as Dictionary).get(good, 0.0))

static func count_wanted(city: City) -> void:
	var wanted: Dictionary = {}
	for good: String in EconomyBalance.LINE_GEAR:
		wanted[good] = count_gear_wanted(city, good)
	var kept_up: int = city.buildings.filter(func(b: Building) -> bool: return b.needs_maintenance()).size()
	for good: String in EconomyBalance.LINE_TOOL_LIFE:
		wanted[good] = float(kept_up) * 0.5
	wanted["wood"] = TownFuel.get_need_over(city, EconomyBalance.LINE_LOG_WOOD_DAYS)
	wanted["tools"] = maxf(10.0, FamilyInitiative.get_use(city, "tools", EconomyBalance.LINE_TOOLS_WANTED_DAYS))
	wanted["food"] = float(city.get_food_consumption_for_population(city.get_total_population())) * EconomyBalance.LINE_FOOD_WANTED_DAYS
	# What the town's building waits for, over what it keeps anyway.
	wanted["building"] = city.construction.get_committed_materials().duplicate()
	city.product_lines[WANTED] = wanted

static func count_gear_wanted(city: City, good: String) -> float:
	var gear: Dictionary = EconomyBalance.LINE_GEAR[good]
	var workplaces: int = 0
	for building: Building in city.buildings:
		if building.assigned_household_id >= 0 and building.is_production_building() and helps(gear, BuildingTiers.get_base_type(building.type)):
			workplaces += 1
	return float(workplaces) * float(gear["per"])

# How much more a workplace makes with the gear the town holds, shared evenly among those it helps.
static func get_gear_factor(city: City, building: Building) -> float:
	if not is_on(city):
		return 1.0
	# A specialised building at its trade's own good; its other goods have theirs in get_day_runs.
	var factor: float = 1.0
	if is_specialty_good(city, building, get_own_good(BuildingTiers.get_base_type(building.type))) and choose_recipe(city, building).is_empty():
		factor += EconomyBalance.LINE_SPECIALTY_BONUS
	var base: String = BuildingTiers.get_base_type(building.type)
	if LineNeeds.lacks_props(city, building):
		factor *= EconomyBalance.TIER0_OUTPUT_FRACTION
	for good: String in EconomyBalance.LINE_GEAR:
		var stock: int = get_stock(city, good)
		if stock > 0 and helps(EconomyBalance.LINE_GEAR[good], base):
			factor += float(EconomyBalance.LINE_GEAR[good]["bonus"]) * clampf(float(stock) / maxf(1.0, get_gear_wanted(city, good)), 0.0, 1.0)
	return factor

# Keeps a workplace up with an iron or bronze tool, which then lasts several upkeeps: its payer's or
# the community's, else the working family's own.
static func keep_with_better_tool(city: City, building: Building, interval: int) -> bool:
	if not is_on(city):
		return false
	for good: String in EconomyBalance.LINE_TOOL_LIFE:
		for payer: Household in [city.get_upkeep_payer(building), city.get_household_by_id(building.assigned_household_id)]:
			if TownLedger.get_available(city, payer, good) >= 1:
				city.remove_resource(good, 1, "upkeep")
				TownLedger.charge(payer, good, 1)
				building.maintenance_timer = -interval * (int(EconomyBalance.LINE_TOOL_LIFE[good]) - 1)
				return true
	return false

# What casks and baskets leave of the food that lies open.
static func get_left_open(city: City, open: float) -> float:
	if is_on(city):
		for good: String in EconomyBalance.LINE_KEEPERS:
			open -= minf(open, float(get_stock(city, good)) * float(EconomyBalance.LINE_KEEPERS[good]["holds"]))
	return open

# The share of the store's spoiling that casks and baskets save, on the food roofs and jars leave open.
static func get_kept_by_containers(city: City, total: float) -> float:
	if not is_on(city) or total <= 0.0:
		return 0.0
	var open: float = maxf(0.0, total - TownFood.get_roofed(city) - float(TownFood.get_jars_in_use(city)) * EconomyBalance.JAR_FOOD_KEPT)
	var saved: float = 0.0
	for good: String in EconomyBalance.LINE_KEEPERS:
		var held: float = minf(open, float(get_stock(city, good)) * float(EconomyBalance.LINE_KEEPERS[good]["holds"]))
		open -= held
		saved += held / total * (1.0 - float(EconomyBalance.LINE_KEEPERS[good]["rate"]))
	return saved

# --- What families and traders see ---------------------------------------------------------------

# A trade whose goods another workshop waited for last month has that reason too.
static func add_terms(city: City, occupation: String, terms: Array, comfort: float) -> void:
	if not is_on(city) or comfort <= 0.0:
		return
	var waits: Dictionary = city.product_lines.get(LAST_WAITS, {})
	var goods: Array[String] = [str((EconomyBalance.PRODUCTION.get(occupation, {}) as Dictionary).get("output", ""))]
	for recipe: Dictionary in get_recipes(occupation):
		goods.append(str(recipe["good"]))
	var most: String = ""
	for good: String in goods:
		if int(waits.get(good, 0)) > int(waits.get(most, 0)):
			most = good
	if most != "":
		FamilyInitiative.add(terms, EconomyBalance.LINE_WAITS_WEIGHT * comfort * minf(1.0, float(waits[most]) / float(EconomyBalance.LINE_WAITS_FULL_DAYS)), "a workshop waits for " + GoodsNeedBucketHelper.get_good_display_name(most).to_lower())

# The trades with a recipe that uses a good: {trade: true}, found once for all goods (DayRunner.fill_tables).
static var _workers_of: Dictionary = {}

static func get_workers_of(good: String) -> Dictionary:
	if _workers_of.is_empty():
		var found: Dictionary = {}
		for trades: Array in [EconomyBalance.LINE_RECIPES.keys(), EconomyBalance.LINE_STANDS_FOR.keys()]:
			for trade: String in trades:
				for recipe: Dictionary in get_recipes(trade):
					for input: String in recipe["inputs"]:
						(found.get_or_add(input, {}) as Dictionary)[trade] = true
		_workers_of = found
	return _workers_of.get(good, {})

# What the lines' working workshops use of a good, an even share of their days to each good they can
# make and the town still wants. Food is left to its own reckoning (get_workable_food), and so is what
# a family makes from its own trade's good, which it turns to only with plenty of it.
static func get_use(city: City, good: String, days: int) -> float:
	if not is_on(city) or good == "food":
		return 0.0
	var use: float = 0.0
	var workers_of: Dictionary = get_workers_of(good)
	if workers_of.is_empty():
		return use
	for building: Building in city.buildings:
		var base: String = BuildingTiers.get_base_type(building.type)
		if not workers_of.has(base) or get_own_good(base) == good or not building.can_produce():
			continue
		var level: int = get_level(city, building)
		var per_good: Dictionary = {} if get_own_good(base) == "" else {get_own_good(base): 0.0}
		for recipe: Dictionary in get_recipes(base):
			if can_make(city, building, recipe) and is_in_reach(city, building, recipe) and get_fill(city, recipe) < 1.0:
				per_good[recipe["good"]] = maxf(float(per_good.get(recipe["good"], 0.0)), float((recipe["inputs"] as Dictionary).get(good, 0)) * float(EconomyBalance.LINE_RATE[recipe["good"]]))
		for made: String in per_good:
			use += float(per_good[made]) * (EconomyBalance.TIER0_OUTPUT_FRACTION if level == HAND_WORK else 1.0) / float(per_good.size()) * days
	return use

# The lines' goods in store, for the stores' list and the market.
static func get_held_goods(city: City) -> Array[String]:
	var goods: Array[String] = []
	if is_on(city):
		for good: String in KeptCatch.get_line_goods(city):
			if get_stock(city, good) > 0:
				goods.append(good)
	return goods

# Traders buy what the town makes, and bring first the raw goods its land lacks, then finished goods
# it has none of: how one town's products meet another's need.
static func add_trader_goods(trade: TownTrade, wants: Dictionary, offers: Dictionary) -> void:
	var city: City = trade.city
	if not is_on(city):
		return
	var held: Array[String] = get_held_goods(city)
	var lacked: Array[String] = []
	for good: String in RAW_LAND:
		var land: Dictionary = city.product_lines.get(LAND, {})
		if not bool(land.get(good, false)) and not (good == "salt" and bool(land.get("sea", false))) and not offers.has(good):
			lacked.append(good)
	var made_elsewhere: Array[String] = []
	for good: String in KeptCatch.get_line_goods(city):
		if not held.has(good) and not RAW_LAND.has(good) and not offers.has(good):
			made_elsewhere.append(good)
	var none: Dictionary = {}
	offers.merge(trade.choose_goods(lacked, 1, none, "line_raw"))
	offers.merge(trade.choose_goods(made_elsewhere, EconomyBalance.LINE_TRADER_EXTRA_KINDS - 1, none, "line_offers"))
	wants.merge(trade.choose_goods(held, EconomyBalance.LINE_TRADER_EXTRA_KINDS, offers, "line_wants"))

# What a workplace makes at its level, what a better one would add, and what its family is known for
# (ProductionRequirementHelper).
static func get_building_lines(city: City, building: Building) -> Array[String]:
	var lines: Array[String] = []
	var base: String = BuildingTiers.get_base_type(building.type)
	if not is_on(city) or get_recipes(base).is_empty():
		return lines
	var level: int = get_level(city, building)
	var now: Array[String] = []
	if get_own_good(base) != "":
		now.append(name_good(get_own_good(base)))
	if KeptCatch.get_good(city, base) != "":
		now.append(name_good(KeptCatch.get_good(city, base)))
	var workshop: Array[String] = []
	for recipe: Dictionary in get_recipes(base):
		var name: String = name_good(str(recipe["good"]))
		if not is_in_reach(city, building, recipe) or now.has(name):
			continue
		if can_make(city, building, recipe):
			now.append(name)
		elif int(recipe["level"]) == WORKSHOP and not workshop.has(name):
			workshop.append(name)
	lines.append("Level %d of 3, %s. Makes: %s" % [level, LEVEL_NAMES[level], ", ".join(now)])
	if level == HAND_WORK and not workshop.is_empty():
		lines.append("As a workshop it could also make: " + ", ".join(workshop))
	if get_specialty(city, building) == "":
		var becomes: Array[String] = []
		for specialty: String in LineSpecialties.get_all(base):
			becomes.append(LineSpecialties.get_title(base, specialty).to_lower())
		lines.append("%s it could become: %s" % ["Then" if level == HAND_WORK else "Next", ", ".join(becomes)])
	var needs: Array = LineNeeds.get_options(base)
	if building.is_tier0() and not needs.is_empty():
		lines.append("To build the workshop it needs %s%s" % [LineNeeds.describe(needs), " (the town can't get these yet)" if LineNeeds.is_locked(city, needs) else ""])
	if LineNeeds.lacks_props(city, building):
		lines.append("No beams to hold the roof up: it digs only as a hand pit does")
	if building.assigned_household_id >= 0:
		var known: String = get_known_for(city, building.assigned_household_id)
		if known != "":
			lines.append("The family is known for its " + name_good(known))
		var today: Dictionary = choose_recipe(city, building)
		if not today.is_empty():
			lines.append("Working on: " + name_good(str(today["good"])))
		elif get_own_good(base) == "":
			lines.append("Nothing to work now: its inputs are short, or the town has enough of its goods")
	return lines

static func name_good(good: String) -> String:
	return GoodsNeedBucketHelper.get_good_display_name(good).to_lower()
