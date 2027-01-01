class_name MaterialChoice
extends RefCounted

# What a family builds its own home or workplace of (sprint S4b; owner D6: families choose the
# materials of their own buildings, the player those of communal ones). Timber, rough stone or
# dressed stone (EconomyBalance, Building materials), weighed like any other choice, with reasons
# and seeded noise:
#
# - only what the stores can supply now is open to it (stone where the town has quarried it);
# - what it takes from the stores, as scarce goods weigh (FamilyInitiative.get_spending_risk);
# - how much longer stone takes to raise, the more when the family needs shelter or food now
#   (survival: a roof this season before a lasting one);
# - what stone gives back: a workplace that needs fewer tools, a home that needs less firewood
#   where winters are cold;
# - what the land has taught: walls fall in a quake, and a family that saw it thinks twice (LocalMaterials);
# - its values: Perfectionist and Keepers of Craft want lasting work, Expedient the quick way,
#   Thrifty the cheaper one.
#
# Families that see no stone in store build of timber, or of earth where wood is dear: it takes a third of the wood and the most work.

const SPEND_WEIGHT: float = 2.0
const TIME_WEIGHT: float = 1.5
const LASTING_WEIGHT: float = 0.6
const WARMTH_WEIGHT: float = 1.2
const VALUE_WEIGHT: float = 0.6
const NOISE: float = 0.4
# How much of a stone home's saving in firewood an earthen one gives.
const EARTH_WARMTH: float = (1.0 - EconomyBalance.EARTH_HOME_FUEL_FACTOR) / (1.0 - EconomyBalance.STONE_HOME_FUEL_FACTOR)

# {"material", "terms" (of the chosen), "options": [{material, score, terms}]}. With `ignore_supply`,
# what the family would build of if every material could be had: what it would set out to make
# (FamilyInitiative, a family producing for its own home; sprint S4 review).
static func choose(city: City, household: Household, building_type: String, ignore_supply: bool = false) -> Dictionary:
	var options: Array[Dictionary] = []
	if not EconomyBalance.can_be_stone(building_type):
		return {"material": EconomyBalance.MATERIAL_TIMBER, "terms": [], "options": options}
	var urgency: float = get_urgency(city, household)
	var timber_days: float = EconomyBalance.get_build_work_days(building_type)
	for material: String in LocalMaterials.get_materials(city):
		# Nobody sets out to make what is dug at the door.
		if material == EconomyBalance.MATERIAL_EARTH and ignore_supply:
			continue
		var cost: Dictionary = EconomyBalance.get_build_cost(building_type, material)
		if material != EconomyBalance.MATERIAL_TIMBER and not ignore_supply and not city.construction.can_supply(cost, {}, household):
			continue
		var terms: Array = []
		var spending: float = 0.0 if ignore_supply else FamilyInitiative.get_spending_risk(city, cost, household)
		if spending > 0.0:
			FamilyInitiative.add(terms, -SPEND_WEIGHT * spending, "it would take scarce %s" % ", ".join(cost.keys().filter(func(k: String) -> bool: return int(cost[k]) > 0)))
		var extra: float = EconomyBalance.get_build_work_days(building_type, material) / timber_days - 1.0
		if extra > 0.0:
			FamilyInitiative.add(terms, -TIME_WEIGHT * extra * (1.0 + urgency), ("walls of earth take longer to raise" if material == EconomyBalance.MATERIAL_EARTH else "stone takes longer to raise") + (", and it needs shelter or food now" if urgency > 0.0 else ""))
		if material != EconomyBalance.MATERIAL_TIMBER and LocalMaterials.is_on(city) and LocalMaterials.has_been_shaken(city):
			FamilyInitiative.add(terms, -EconomyBalance.QUAKE_REMEMBERED, "it saw walls come down when the ground shook")
		if material == EconomyBalance.MATERIAL_EARTH:
			if BuildingTiers.get_base_type(building_type) == Building.BUILDING_HOUSE:
				var winter: float = TownFuel.get_need_over(city, Calendar.DAYS_PER_YEAR) / maxf(1.0, float(maxi(1, city.households.size())) * float(Calendar.DAYS_PER_YEAR))
				if winter > 0.0:
					FamilyInitiative.add(terms, WARMTH_WEIGHT * EARTH_WARMTH * minf(1.0, winter), "thick walls of earth need less firewood in the cold")
			add_value(terms, household, "thrifty", VALUE_WEIGHT, "earth costs nothing but work")
			add_value(terms, household, "expedient", -VALUE_WEIGHT, "it would rather build quickly")
		elif EconomyBalance.is_stone_material(material):
			if BuildingTiers.get_base_type(building_type) == Building.BUILDING_HOUSE:
				var cold: float = TownFuel.get_need_over(city, Calendar.DAYS_PER_YEAR) / maxf(1.0, float(maxi(1, city.households.size())) * float(Calendar.DAYS_PER_YEAR))
				if cold > 0.0:
					FamilyInitiative.add(terms, WARMTH_WEIGHT * minf(1.0, cold), "a stone home needs less firewood in the cold")
			else:
				FamilyInitiative.add(terms, LASTING_WEIGHT, "stone needs fewer tools to keep up")
			add_value(terms, household, "perfectionist", VALUE_WEIGHT, "it wants work that lasts")
			add_value(terms, household, "keepers_of_craft", VALUE_WEIGHT * (1.0 if material == EconomyBalance.MATERIAL_DRESSED else 0.5), "it values good craft")
			add_value(terms, household, "expedient", -VALUE_WEIGHT, "it would rather build quickly")
		if material == EconomyBalance.MATERIAL_DRESSED:
			add_value(terms, household, "thrifty", -VALUE_WEIGHT, "dressed stone is costly")
		var score: float = FamilyInitiative.sum(terms) + NOISE * FamilyInitiative.get_noise(city, household, "material_" + material + "_" + building_type)
		options.append({"material": material, "score": score, "terms": terms})
	options.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["score"]) > float(b["score"]) or (is_equal_approx(float(a["score"]), float(b["score"])) and EconomyBalance.get_build_work_days(building_type, str(a["material"])) < EconomyBalance.get_build_work_days(building_type, str(b["material"]))))
	return {"material": str(options[0]["material"]), "terms": options[0]["terms"], "options": options}

# How pressed the family is for shelter or food now, 0 to 1.
static func get_urgency(city: City, household: Household) -> float:
	var urgency: float = 0.0
	if household.housing_status != Household.RESIDENCE_HOUSED or city.is_household_in_rough_housing(household):
		urgency += 0.5
	urgency += 0.5 * clampf(float(FamilyInitiative.get_hardship(city, household)["level"]), 0.0, 1.0)
	return minf(1.0, urgency)

static func add_value(terms: Array, household: Household, value_id: String, weight: float, reason: String) -> void:
	var strength: int = HouseholdCharacter.get_strength(household, value_id)
	if strength > 0:
		FamilyInitiative.add(terms, weight * float(strength), reason)
