class_name ProductLines
extends RefCounted

# The product lines (owner, 2026-12-22; docs/PRODUCTION_LINES_MAP.md, PRODUCTION_LINES_MATERIALS.md;
# what is built: docs/PRODUCTION_LINES_AS_BUILT.md). One switch for a town, off by default and saved on
# City.product_lines ("on"); the meta "product_lines" turns it on for harness runs. It brings the iron
# line, cloth and pottery with it.
#
# - Trades: each starts as hand work and grows into a workshop (BuildingTiers), and may make several
#   goods. Each day it makes the one the town holds least of, for its need, that it has inputs for
#   (choose_recipe). A better input gives more; a missing one never stops the plain way.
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
const RAW_LAND: Dictionary = {"salt": "saltworks", "coal": "coal_mine", "copper": "copper_mine", "tin": "tin_mine"}

static func is_on(city: City) -> bool:
	return city != null and (not city.product_lines.is_empty() or city.has_meta(META))

static func is_line_trade(base_type: String) -> bool:
	return EconomyBalance.LINE_RECIPES.has(base_type)

static func turn_on(city: City) -> void:
	if bool(city.product_lines.get(ON, false)):
		return
	IronLine.turn_on_split(city)
	city.product_lines[ON] = true
	refresh_offered(city)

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
	for trade: String in EconomyBalance.LINE_RECIPES:
		if worked.has(trade) or (room and secure and city.households.size() >= int(EconomyBalance.LINE_HOMES[trade]) and land_allows(city, trade) and has_work(city, trade)):
			offered.append(trade)
	city.product_lines[OFFERED] = offered

# Whether some good of the trade is wanted and its inputs are held or being made here.
static func has_work(city: City, trade: String) -> bool:
	for recipe: Dictionary in EconomyBalance.LINE_RECIPES[trade]:
		if get_fill(city, recipe) >= 1.0:
			continue
		if (recipe["inputs"] as Dictionary).keys().all(func(good: String) -> bool: return get_stock(city, good) >= int(recipe["inputs"][good]) or is_made_here(city, good)):
			return true
	return false

# Whether a family's work here makes a good, as its main good, one of several, or a by-product.
static func is_made_here(city: City, good: String) -> bool:
	for building: Building in city.buildings:
		if building.assigned_household_id < 0:
			continue
		var base: String = BuildingTiers.get_base_type(building.type)
		if str((EconomyBalance.PRODUCTION.get(base, {}) as Dictionary).get("output", "")) == good or (EconomyBalance.LINE_BY_PRODUCTS.get(base, {}) as Dictionary).has(good):
			return true
		if good == "logs" and building.type == Building.BUILDING_WOODCUTTER:
			return true
		for recipe: Dictionary in EconomyBalance.LINE_RECIPES.get(base, []):
			if str(recipe["good"]) == good:
				return true
	return false

static func land_allows(city: City, trade: String) -> bool:
	var land: String = str(EconomyBalance.LINE_LAND.get(trade, ""))
	if land == "" or city.local_map.is_empty():
		return true
	if EconomyBalance.LINE_MINERAL_CHANCE.has(land) and land != "salt":
		return has_mineral(city, land) and has_tile(city, func(tile: Dictionary) -> bool: return TownDeposits.is_stone(tile))
	match land:
		"salt":
			return has_mineral(city, "salt") or has_tile(city, func(tile: Dictionary) -> bool: return str(tile.get("water_kind", "")) == "sea")
		"limestone":
			return has_tile(city, func(tile: Dictionary) -> bool: return str(tile.get("stone_kind", "")) == TownDeposits.LIMESTONE)
		"fertile":
			return has_tile(city, func(tile: Dictionary) -> bool: return tile.get("is_fertile", false) == true)
	return true

static func has_tile(city: City, test: Callable) -> bool:
	for row: Array in city.local_map:
		for tile: Dictionary in row:
			if test.call(tile):
				return true
	return false

# Which minerals lie under a town follows from its place alone, so it is never saved and never rolled.
static func has_mineral(city: City, mineral: String) -> bool:
	return absi(hash([int(city.tile.x), int(city.tile.y), mineral])) % 100 < int(EconomyBalance.LINE_MINERAL_CHANCE.get(mineral, 0))

# --- The day's work ------------------------------------------------------------------------------

# How much of a good the town wants in store.
static func get_target(city: City, good: String) -> float:
	if EconomyBalance.LINE_GEAR.has(good):
		return get_gear_wanted(city, good) + 2.0
	if EconomyBalance.LINE_TOOL_LIFE.has(good):
		return maxf(4.0, get_gear_wanted(city, good))
	return maxf(float(EconomyBalance.LINE_STOCK_MIN), float(city.households.size()) * EconomyBalance.LINE_STOCK_PER_HOME) * float(EconomyBalance.LINE_STOCK_FACTOR.get(good, 1.0))

# How near the town is to all it wants of a recipe's good, 0 to 1; food is always wanted.
static func get_fill(city: City, recipe: Dictionary) -> float:
	if bool(recipe.get("food", false)):
		return 0.0
	return clampf(float(get_stock(city, str(recipe["good"]))) / maxf(1.0, get_target(city, str(recipe["good"]))), 0.0, 1.0)

# Runs of a recipe the inputs in the family's reach allow: its own share and the community's beyond
# the hearths' reserve, as for every workshop (City.apply_input_output_production).
static func get_runs(city: City, building: Building, recipe: Dictionary, runs: int) -> int:
	var worker: Household = city.get_household_by_id(building.assigned_household_id)
	for good: String in recipe["inputs"]:
		var usable: int = maxi(0, TownLedger.get_community(city, good) - TownFuel.get_reserve(city, good))
		if worker != null:
			usable += TownLedger.get_share(worker, good)
		if good == "food":
			usable = mini(usable, get_workable_food(city, recipe))
		runs = mini(runs, usable / int(recipe["inputs"][good]))
	return maxi(0, runs)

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

# The recipe for today: the good the town is shortest of that can be made, the better way of making
# it first. Empty when there is nothing to work; what was missing is noted (WAITS).
static func choose_recipe(city: City, building: Building) -> Dictionary:
	var best: Dictionary = {}
	var best_fill: float = 1.0
	for recipe: Dictionary in EconomyBalance.LINE_RECIPES[BuildingTiers.get_base_type(building.type)]:
		var fill: float = get_fill(city, recipe)
		if fill < best_fill and get_runs(city, building, recipe, 1) > 0:
			best = recipe
			best_fill = fill
	return best

static func note_missing(city: City, building: Building) -> void:
	var waits: Dictionary = get_table(city, WAITS)
	var noted: Dictionary = {}
	for recipe: Dictionary in EconomyBalance.LINE_RECIPES[BuildingTiers.get_base_type(building.type)]:
		if get_fill(city, recipe) >= 1.0:
			continue
		for good: String in recipe["inputs"]:
			if get_stock(city, good) < int(recipe["inputs"][good]) and not noted.has(good):
				noted[good] = true
				waits[good] = int(waits.get(good, 0)) + 1

# A day's work of `runs` runs. Returns the goods made.
static func work(city: City, building: Building, runs: int) -> int:
	var idle: Dictionary = get_table(city, IDLE)
	var key: String = str(building.id)
	var recipe: Dictionary = choose_recipe(city, building) if is_on(city) else {}
	if recipe.is_empty():
		idle[key] = int(idle.get(key, 0)) + 1
		if is_on(city):
			note_missing(city, building)
		return 0
	var is_food: bool = bool(recipe.get("food", false))
	var good: String = "food" if is_food else str(recipe["good"])
	runs = get_runs(city, building, recipe, runs)
	var done: int = city.apply_input_output_production(good, runs, recipe["inputs"], building)
	if done <= 0:
		idle[key] = int(idle.get(key, 0)) + 1
		return 0
	idle.erase(key)
	var made: int = done * int(recipe.get("yield", 1))
	TownCompact.deliver_output(city, building, good, made - done, {})
	var food_used: float = float(done * int((recipe["inputs"] as Dictionary).get("food", 0)))
	if food_used > 0.0:
		take_from_mix(city, food_used, PERISHABLE if is_food else ([TownFood.GRAIN] as Array[String]))
	if is_food:
		city.food_mix[str(recipe["good"])] = float(city.food_mix.get(str(recipe["good"]), 0.0)) + float(made)
	var tally: Dictionary = get_table(city, MADE)
	tally[str(recipe["good"])] = int(tally.get(str(recipe["good"]), 0)) + made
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
	var factor: float = 1.0
	var base: String = BuildingTiers.get_base_type(building.type)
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
	for recipe: Dictionary in EconomyBalance.LINE_RECIPES.get(occupation, []):
		goods.append(str(recipe["good"]))
	var most: String = ""
	for good: String in goods:
		if int(waits.get(good, 0)) > int(waits.get(most, 0)):
			most = good
	if most != "":
		FamilyInitiative.add(terms, EconomyBalance.LINE_WAITS_WEIGHT * comfort * minf(1.0, float(waits[most]) / float(EconomyBalance.LINE_WAITS_FULL_DAYS)), "a workshop waits for " + GoodsNeedBucketHelper.get_good_display_name(most).to_lower())

# What the lines' working workshops use of a good, each good they make taken as an even share of
# their days. Food is left to its own reckoning (get_workable_food keeps the town's eating back).
static func get_use(city: City, good: String, days: int) -> float:
	if not is_on(city) or good == "food":
		return 0.0
	var use: float = 0.0
	for building: Building in city.buildings:
		var recipes: Array = EconomyBalance.LINE_RECIPES.get(BuildingTiers.get_base_type(building.type), [])
		if recipes.is_empty() or not building.can_produce():
			continue
		var per_good: Dictionary = {}
		for recipe: Dictionary in recipes:
			per_good[recipe["good"]] = maxf(float(per_good.get(recipe["good"], 0.0)), float((recipe["inputs"] as Dictionary).get(good, 0)))
		for made: String in per_good:
			use += city.get_base_building_output_amount(building.type) * float(per_good[made]) / float(per_good.size()) * days
	return use

# The lines' goods in store, for the stores' list and the market.
static func get_held_goods(city: City) -> Array[String]:
	var goods: Array[String] = []
	if is_on(city):
		for good: String in EconomyBalance.LINE_VALUE_IN_GRAIN:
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
		if not land_allows(city, str(RAW_LAND[good])) and not offers.has(good):
			lacked.append(good)
	var made_elsewhere: Array[String] = []
	for good: String in EconomyBalance.LINE_VALUE_IN_GRAIN:
		if not held.has(good) and not RAW_LAND.has(good) and not offers.has(good):
			made_elsewhere.append(good)
	var none: Dictionary = {}
	offers.merge(trade.choose_goods(lacked, 1, none, "line_raw"))
	offers.merge(trade.choose_goods(made_elsewhere, EconomyBalance.LINE_TRADER_EXTRA_KINDS - 1, none, "line_offers"))
	wants.merge(trade.choose_goods(held, EconomyBalance.LINE_TRADER_EXTRA_KINDS, offers, "line_wants"))

# What a workplace can make, and today's goods it lacks inputs for (ProductionRequirementHelper).
static func get_building_lines(city: City, building: Building) -> Array[String]:
	var lines: Array[String] = []
	if not is_on(city):
		return lines
	var seen: Dictionary = {}
	for recipe: Dictionary in EconomyBalance.LINE_RECIPES.get(BuildingTiers.get_base_type(building.type), []):
		if seen.has(recipe["good"]):
			continue
		seen[recipe["good"]] = true
		var ways: Array[String] = []
		for way: Dictionary in EconomyBalance.LINE_RECIPES[BuildingTiers.get_base_type(building.type)]:
			if way["good"] == recipe["good"]:
				var parts: Array[String] = []
				for good: String in way["inputs"]:
					parts.append("%d %s" % [int(way["inputs"][good]), GoodsNeedBucketHelper.get_good_display_name(good).to_lower()])
				ways.append(" + ".join(parts) if not parts.is_empty() else "the land")
		lines.append("Makes %s from %s" % [GoodsNeedBucketHelper.get_good_display_name(str(recipe["good"])).to_lower(), ", or ".join(ways)])
	if not lines.is_empty() and building.assigned_household_id >= 0 and choose_recipe(city, building).is_empty():
		lines.append("Nothing to work now: its inputs are short, or the town has enough of its goods")
	return lines
