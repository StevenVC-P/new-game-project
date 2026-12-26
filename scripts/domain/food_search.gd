class_name FoodSearch
extends RefCounted

# Hungry families look for food (docs/HUNGRY_FAMILIES.md). A toolmaker with nothing to eat went on making tools: a
# garden takes months to come to anything, and other work longer. Here a family that went short, and isn't already at
# food work, gives half its day to what grows and lives wild: roots, nuts, berries, snares, a line in the water.
#
# - It keeps on until it holds KEEP_DAYS of food, so it isn't hungry again the day after.
# - What it finds follows the land and the year: the town's woods and water, what game and fish are left in them, the
#   season, and how many families share them. It is never as good as working for food, and least in winter.
# - Its own work loses that half day, so the town pays for hunger in tools and wood.
# - What it finds is its own. Half of what comes from the woods is game, and all from the water is fish, so it wears
#   down what hunters and fishers live by.
#
# It keeps no state of its own: who looks today follows from who is short. On with the product lines, once chosen:
# kept in City.product_lines[KEY], so it is saved. The harness's meta is the same word.

const KEY: String = "food_search"

static func is_on(city: City) -> bool:
	return ProductLines.is_on(city) and (bool(city.product_lines.get(KEY, false)) or city.has_meta(KEY))

static func turn_on(city: City) -> void:
	city.product_lines[KEY] = true

static func is_food_work(city: City, household: Household) -> bool:
	var holding: Building = FamilyInitiative.get_holding(city, household)
	return holding != null and holding.can_produce() and FamilyInitiative.get_activity(holding.type) == TownInfluence.ACTIVITY_FOOD

static func is_looking(city: City, household: Household) -> bool:
	if household.labor_capacity <= 0 or household.short_days_this_month <= 0 or city.defense.is_called_up(household.id) or is_food_work(city, household):
		return false
	return household.short_today or HouseholdEconomy.get_own_food(household) < EconomyBalance.FOOD_SEARCH_KEEP_DAYS * HouseholdEconomy.get_daily_need(household)

# Before the day's work (HouseholdEconomy.plan_day).
static func plan_day(city: City) -> void:
	city.influence._search_today.clear()
	if not is_on(city):
		return
	for household: Household in city.households:
		if is_looking(city, household):
			city.influence._search_today[household.id] = EconomyBalance.FOOD_SEARCH_SHARE

static func get_share_of(city: City, household_id: int) -> float:
	return float(city.influence._search_today.get(household_id, 0.0))

# The wild ground the town's families have to look over, in tiles of full woods. Water is worth more.
static func get_wild_woods(city: City) -> float:
	return city.land.get_capacity("game") / EconomyBalance.GAME_STOCK_PER_WOODS_TILE * (0.5 + 0.5 * city.land.game_stock)

static func get_wild_water(city: City) -> float:
	return city.land.get_capacity("fish") / EconomyBalance.FISH_STOCK_PER_WATER_TILE * city.land.fish_stock * EconomyBalance.FOOD_SEARCH_WATER_WORTH

# The share of a full find each of `families` looking today can make.
static func get_land_factor(city: City, families: int) -> float:
	if not city.land.has_map():
		return 1.0
	return clampf((get_wild_woods(city) + get_wild_water(city)) / (EconomyBalance.FOOD_SEARCH_TILES * maxf(1.0, families)), 0.0, 1.0)

# What a full family would find in `share` of today.
static func get_find(city: City, share: float, families: int) -> float:
	return EconomyBalance.FOOD_SEARCH_PER_DAY * share * EconomyBalance.FOOD_SEARCH_SEASON[city.get_season_index()] * get_land_factor(city, families)

# After the day's work (HouseholdEconomy.work_day): into the larder, for tomorrow.
static func work_day(city: City) -> void:
	var looking: Dictionary = city.influence._search_today
	if looking.is_empty():
		return
	var found: float = 0.0
	for household: Household in city.households:
		if looking.has(household.id):
			var share: float = float(looking[household.id])
			var amount: float = get_find(city, share, looking.size()) * city.get_family_labor_factor(household)
			household.larder += amount
			found += amount
			city.influence.secondary_share_days[KEY] = float(city.influence.secondary_share_days.get(KEY, 0.0)) + share
	city.influence.secondary_output[KEY] = float(city.influence.secondary_output.get(KEY, 0.0)) + found
	take_from_the_land(city, found)

static func take_from_the_land(city: City, found: float) -> void:
	if not city.land.has_map() or found <= 0.0:
		return
	var woods: float = get_wild_woods(city)
	var water: float = get_wild_water(city)
	var from_water: float = found * water / maxf(1.0, woods + water)
	var game: float = (found - from_water) * 0.5
	if water > 0.0:
		city.land.fish_stock = maxf(0.0, city.land.fish_stock - from_water / city.land.get_capacity("fish"))
	if woods > 0.0:
		city.land.game_stock = maxf(0.0, city.land.game_stock - game / city.land.get_capacity("game"))

# For the family's card: "" when it isn't looking.
static func describe(city: City, household: Household) -> String:
	if not is_on(city) or not is_looking(city, household):
		return ""
	var find: float = get_find(city, EconomyBalance.FOOD_SEARCH_SHARE, maxi(1, city.influence._search_today.size())) * city.get_family_labor_factor(household)
	return "It is short of food, and gives half its day to what it can find in the woods and water: enough for %d of its %d today." % [floori(find * EconomyBalance.PEOPLE_FED_PER_FOOD), household.total_population]
