class_name WarCulture
extends RefCounted

# Culture in a fight (docs/MILITARY_UNITS_AND_BATTLES_PROPOSAL.md, M3; the table is EconomyBalance.WAR_VALUES).
# A family fights as it lives. Each value it holds shifts its fighter's blows, staying power and losses a
# little, always with a cost, and how those who stand together feel about each other moves where they break.
# A fighter's shifts are its "temper": {part: factor}, "steady" added. TownBattle averages them over a cohort,
# so the fight itself still never looks at a family; a side without one fights as it did.

const PARTS: Array[String] = ["volley", "charge", "clash", "grind", "guard", "pursuit", "escape", "killed", "gear", "luck"]
const TOGETHER_VALUES: Array[String] = ["shield", "communal_labor"]

# --- One family --------------------------------------------------------------------------------------------

static func make_temper() -> Dictionary:
	var temper: Dictionary = {"steady": 0.0}
	for part: String in PARTS:
		temper[part] = 1.0
	return temper

# What its values make of a family's fighter under these conditions.
static func get_temper(household: Household, conditions: Array[String]) -> Dictionary:
	var temper: Dictionary = make_temper()
	if household == null:
		return temper
	for value: String in EconomyBalance.WAR_VALUES:
		var weight: float = get_weight(household, value)
		if weight <= 0.0:
			continue
		var effects: Dictionary = get_effects(value, conditions)
		for part: String in effects:
			if part == "steady":
				temper[part] = float(temper[part]) + float(effects[part]) * weight
			else:
				temper[part] = float(temper[part]) * (1.0 + (float(effects[part]) - 1.0) * weight)
	for part: String in PARTS:
		temper[part] = clampf(float(temper[part]), EconomyBalance.WAR_VALUE_CAP[0], EconomyBalance.WAR_VALUE_CAP[1])
	return temper

static func get_weight(household: Household, value: String) -> float:
	var strength: int = HouseholdCharacter.get_strength(household, value)
	return 0.0 if strength <= 0 else (EconomyBalance.WAR_VALUE_STRONG if strength >= 2 else 1.0)

# A value's effects under these conditions, {part: number}.
static func get_effects(value: String, conditions: Array[String]) -> Dictionary:
	var row: Dictionary = EconomyBalance.WAR_VALUES[value]
	var effects: Dictionary = {}
	for source: Dictionary in [row] + (row.get("when", {}) as Dictionary).keys().filter(func(when: String) -> bool: return conditions.has(when)).map(func(when: String) -> Dictionary: return row["when"][when]):
		for part: String in source:
			if part == "steady":
				effects[part] = float(effects.get(part, 0.0)) + float(source[part])
			elif PARTS.has(part):
				effects[part] = float(effects.get(part, 1.0)) * float(source[part])
	return effects

# --- A side -------------------------------------------------------------------------------------------------

# Gives each of the town's fighters its temper, and returns what they are as a body: {"steady": how much more
# they lose before they break, "bond": how they feel about each other, -3 to 3, "told": what their culture did,
# for the report}.
static func prepare(city: City, fighters: Array[Dictionary], paid: bool, away: bool = false) -> Dictionary:
	var families: Array[Household] = []
	for fighter: Dictionary in fighters:
		var household: Household = city.get_household_by_id(fighter["household_id"])
		if household != null:
			families.append(household)
	var shared: Array[String] = get_conditions(city, families, paid, away)
	var steady: float = 0.0
	for fighter: Dictionary in fighters:
		var conditions: Array[String] = shared.duplicate()
		if fighter["role"] == "engine_crew" or fighter["role"] == "siege_crew":
			conditions.append("engines")
		elif fighter["role"] == "hearth_levy":
			conditions.append("ill_armed")
		fighter["temper"] = get_temper(city.get_household_by_id(fighter["household_id"]), conditions)
		steady += float(fighter["temper"]["steady"]) / float(fighters.size())
	var bond: float = get_bond(families)
	return {"steady": clampf(steady + bond * EconomyBalance.WAR_BOND, -EconomyBalance.WAR_STEADY_CAP, EconomyBalance.WAR_STEADY_CAP), "bond": bond, "told": tell(families, shared, bond)}

# How things stand for the whole side: the ground, whose land it is, whether it stands together, how its last
# fight went, and whether those who fight for pay are paid. Without coin no one expects any.
static func get_conditions(city: City, families: Array[Household], paid: bool, away: bool = false) -> Array[String]:
	var conditions: Array[String] = ["away" if away else "home", str(city.defense.camp["ground"]) if away and not city.defense.camp.is_empty() else TownBattle.get_ground(city)]
	var close: int = families.filter(func(household: Household) -> bool: return TOGETHER_VALUES.any(func(value: String) -> bool: return get_weight(household, value) > 0.0)).size()
	conditions.append("together" if close >= 2 and float(close) >= EconomyBalance.WAR_TOGETHER * float(families.size()) else "alone")
	if not city.defense.battle_reports.is_empty():
		conditions.append("won_last" if bool(city.defense.battle_reports.back()["won"]) else "lost_last")
	if NationCoin.is_on(city):
		conditions.append("paid" if paid else "unpaid")
	return conditions

# How those who stand together feel about each other, on average: kin and old friends, or old grudges.
static func get_bond(families: Array[Household]) -> float:
	var total: float = 0.0
	var pairs: int = 0
	for one: Household in families:
		for other: Household in families:
			if one != other:
				total += float(HouseholdMemory.get_disposition(one, other.id))
				pairs += 1
	return total / float(maxi(1, pairs))

# The one or two things about the fighters' culture that mattered most, in words.
static func tell(families: Array[Household], conditions: Array[String], bond: float) -> Array[String]:
	var lines: Array[String] = []
	var leading: Array[Dictionary] = get_leading(families, conditions)
	if not leading.is_empty():
		var row: Dictionary = EconomyBalance.WAR_VALUES[leading[0]["value"]]
		lines.append(str(row.get("told_away", row["told"]) if conditions.has("away") else row["told"]))
	if bond >= 1.0:
		lines.append("Those on guard trusted each other, and stood longer for it.")
	elif bond <= -1.0:
		lines.append("Old grudges stood in the line, and no one trusted the next.")
	return lines

# The values at least half of these families hold, those that count for most in a fight first.
static func get_leading(families: Array[Household], conditions: Array[String]) -> Array[Dictionary]:
	var leading: Array[Dictionary] = []
	for value: String in EconomyBalance.WAR_VALUES:
		var held: float = 0.0
		var holders: int = 0
		for household: Household in families:
			held += get_weight(household, value)
			holders += 1 if get_weight(household, value) > 0.0 else 0
		if holders == 0 or holders * 2 < families.size():
			continue
		var effects: Dictionary = get_effects(value, conditions)
		var matters: float = 0.0
		for part: String in effects:
			matters += absf(float(effects[part])) * 2.0 if part == "steady" else absf(float(effects[part]) - 1.0)
		if matters > 0.0:
			leading.append({"value": value, "holders": holders, "matters": matters * held})
	leading.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["matters"]) > float(b["matters"]) if a["matters"] != b["matters"] else str(a["value"]) < str(b["value"]))
	return leading

# --- Pay and peace ------------------------------------------------------------------------------------------

# Pays these families' fighters from the community's chest, if it can pay them all. Returns whether it did.
static func pay(city: City, household_ids: Array[int], worth: float) -> bool:
	var families: Array[Household] = []
	for household_id: int in household_ids:
		var household: Household = city.get_household_by_id(household_id)
		if household != null:
			families.append(household)
	if not city.defense.pays or not NationCoin.is_on(city) or families.is_empty():
		return false
	var coins: int = NationCoin.to_coins(city, worth)
	if TownLedger.get_community(city, NationCoin.COIN) < coins * families.size():
		return false
	for household: Household in families:
		TownLedger.set_share(household, NationCoin.COIN, NationCoin.get_purse(household) + coins)
	return true

# At each season's start: a town that has long neither fought nor mustered bores those who live for it.
static func advance_day(city: City) -> void:
	if (city.get_day_of_year() - 1) % EconomyBalance.MILITARY_SEASON_DAYS != 0 or city.defense.musters:
		return
	var last: int = int(city.defense.battle_reports.back()["day"]) if not city.defense.battle_reports.is_empty() else 0
	if city.construction.day - last < EconomyBalance.WAR_PEACE_DAYS:
		return
	for household: Household in city.households:
		if get_weight(household, "martial") > 0.0 or get_weight(household, "conquerors") > 0.0:
			household.contentment = maxi(0, household.contentment - 1)

# --- For the player ----------------------------------------------------------------------------------------

# "Will not give ground, and die for it": how a family fights, by its strongest value for war.
static func describe(household: Household) -> String:
	var words: Array[String] = []
	for value: String in EconomyBalance.WAR_VALUES:
		if get_weight(household, value) > 0.0:
			words.append("%s: they %s" % [CultureValues.get_display_name(value), EconomyBalance.WAR_VALUES[value]["ways"]])
	return "; ".join(words.slice(0, 2))

# How those who would fight today would fight.
static func get_lines(city: City) -> Array[String]:
	var families: Array[Household] = []
	for household_id: int in FightingTradition.get_fighting_ids(city):
		families.append(city.get_household_by_id(household_id))
	var lines: Array[String] = []
	for row: Dictionary in get_leading(families, get_conditions(city, families, city.defense.pays)).slice(0, 3):
		lines.append("%d of the %d who would fight are %s: they %s." % [row["holders"], families.size(), CultureValues.get_display_name(row["value"]), EconomyBalance.WAR_VALUES[row["value"]]["ways"]])
	if lines.is_empty():
		lines.append("The %d families who would fight share no way of fighting." % families.size())
	var bond: float = get_bond(families)
	if bond >= 1.0:
		lines.append("They trust each other, and will stand longer for it.")
	elif bond <= -1.0:
		lines.append("Old grudges among them will break the line sooner.")
	return lines
