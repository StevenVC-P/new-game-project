class_name EssentialsFirst
extends RefCounted

# Essentials first (2026-12-24; on by default, SprintDefaults; the meta "no_essentials_first" plays as
# before). Why: docs/FIRST_YEAR.md. A family working by hand makes a third of what a proper
# workplace makes, too little to feed itself. Founding towns starved in their first year beside
# families that wanted a farm and were refused its 4 wood and 1 tool, because the stores were "kept
# back" and the timber had gone into houses and brickworks; and those that got their farms wore out
# the founders' tools within months with no one making more.
#
# - The standing reserve never refuses the proper workplace of an essential the town lacks: food
#   while its work brings in less than it eats, its first woodcutter, its first toolmaker. What the
#   player holds back (TownRelease) still does.
# - What those missing workplaces will take is kept back from everything else: a family builds a hut
#   now and a house later, and the brickworks waits.
# - Families choosing work see the tools running out ahead (get_tool_foresight), not once they have.
# - While the tools run down, other workshops leave the toolmakers their wood (get_kept_for_tools).
# Nothing is given to anyone, and it asks nothing of a town that has its essentials.

const SWITCH: String = "essentials_first"
# How far ahead families look at a tool store no one is refilling.
const TOOL_FORESIGHT_DAYS: int = 240
# How many days of toolmaking the other workshops leave wood for.
const KEPT_WOOD_DAYS: float = 30.0
const TRADE_OF: Dictionary = {TownInfluence.ACTIVITY_FOOD: Building.BUILDING_FARM, TownInfluence.ACTIVITY_WOOD: Building.BUILDING_WOODCUTTER, TownInfluence.ACTIVITY_TOOLS: Building.BUILDING_TOOLMAKER}

static func is_on(city: City) -> bool:
	return SprintDefaults.is_on(city, SWITCH) and city.influence.enabled

# How many proper workplaces the town still lacks of an essential.
static func count_lacking(city: City, activity: String) -> int:
	if not is_on(city) or not TRADE_OF.has(activity):
		return 0
	if activity != TownInfluence.ACTIVITY_FOOD:
		return 0 if has_proper(city, activity) else 1
	var ratio: float = FamilyInitiative.get_food_ratio(city)
	if ratio >= 1.0:
		return 0
	# What its work falls short by at a farm's average yield, and no more than the families free to
	# work one (without work, or getting food by hand).
	var eats: float = float(city.get_food_consumption_for_population(city.get_total_population()))
	var could: int = 0
	for household: Household in city.households:
		if household.labor_capacity <= 0:
			continue
		var holding: Building = FamilyInitiative.get_holding(city, household)
		if holding == null or (holding.is_tier0() and FamilyInitiative.get_activity(holding.type) == activity and city.construction.get_upgrade_project(holding.id) == null):
			could += 1
	return mini(could, int(ceil(eats * (1.0 - ratio) / EconomyBalance.FARM_FOOD_PER_DAY)))

# A worked proper workplace of the activity, or one being built.
static func has_proper(city: City, activity: String) -> bool:
	for building: Building in city.buildings:
		if FamilyInitiative.get_activity(building.type) != activity:
			continue
		if building.is_tier0():
			if city.construction.get_upgrade_project(building.id) != null:
				return true
		elif building.has_worker():
			return true
	return false

# The reserve a family's project must leave in the store (see above).
static func adjust_reserve(city: City, reserve: Dictionary, activities: Array[String]) -> Dictionary:
	if not is_on(city):
		return reserve
	for activity: String in activities:
		if count_lacking(city, activity) > 0:
			var by_player: Dictionary = {}
			for material: String in reserve.keys():
				by_player[material] = TownRelease.get_held_back(city, material)
			return by_player
	var kept: Dictionary = reserve.duplicate()
	for activity: String in TRADE_OF.keys():
		var lacking: int = count_lacking(city, activity)
		if lacking <= 0:
			continue
		var cost: Dictionary = EconomyBalance.get_build_cost(str(TRADE_OF[activity]))
		for material: String in cost.keys():
			kept[material] = int(kept.get(material, 0)) + lacking * int(cost[material])
	return kept

# How short the tools will fall, 0 to 1, with no one making any: what the families' workplaces will
# wear out over TOOL_FORESIGHT_DAYS, one workplace a family, against the store.
static func get_tool_foresight(city: City) -> float:
	if not is_on(city):
		return 0.0
	var families: int = city.settle("working_families", func() -> int: return city.households.reduce(func(sum: int, household: Household) -> int: return sum + (1 if household.labor_capacity > 0 else 0), 0))
	var use: float = float(families * EconomyBalance.MAINTENANCE_TOOL_COST * (TOOL_FORESIGHT_DAYS - EconomyBalance.MAINTENANCE_GRACE_DAYS)) / float(EconomyBalance.MAINTENANCE_INTERVAL_DEFAULT_DAYS)
	return 0.0 if use <= 0.0 else clampf(1.0 - float(int(city.resources["tools"])) / use, 0.0, 1.0)

# The community's wood that workshops making what the town only goes without (bricks, carving) leave
# for its toolmakers, while its tools are running down. A brickworks burned the only toolmaker's wood
# until the town had no tools at all.
static func get_kept_for_tools(city: City, output_key: String, input_key: String) -> int:
	if input_key != "wood" or TRADE_OF.has(output_key) or get_tool_foresight(city) <= 0.0:
		return 0
	return city.settle("toolmakers_wood", count_toolmakers_wood.bind(city))

static func count_toolmakers_wood(city: City) -> int:
	var inputs: Dictionary = (EconomyBalance.PRODUCTION.get(Building.BUILDING_TOOLMAKER, {}) as Dictionary).get("inputs", {})
	var use: float = 0.0
	for building: Building in city.buildings:
		if BuildingTiers.get_base_type(building.type) == Building.BUILDING_TOOLMAKER and building.has_worker():
			use += city.get_base_building_output_amount(building.type) * float(inputs.get("wood", 0)) * KEPT_WOOD_DAYS
	return int(ceil(use))
