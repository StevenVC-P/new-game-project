class_name MilitarySkill
extends RefCounted

# What families know of fighting, and how they learn it (docs/MILITARY_UNITS_AND_BATTLES_PROPOSAL.md,
# Section 5; numbers in EconomyBalance, Military skill). Works only where raids are fought out
# (TownBattle.is_on). Kept apart from trades, in Household.military_proficiency (skill -> 0-1).
#
# - Each role in a fight calls on one skill, and everyone on `formation`: keeping together.
# - Some trades give a head start, never stored: hunters shoot, herders and carters ride, makers of tools and
#   timber work engines, families of the shield hold a line.
# - Skill grows most in a fight, slowly on watch, and by drill. Unused, it rusts.
# - Drill is the town's own policy (TownDefense): `drill` for the families keeping its watch posts, and
#   `musters`, a few days each season for the militia. It costs the work of those days, practice arrows and
#   worn arms. Without arms a family can only learn to stand together.

const SPEAR: String = "spear_drill"
const BLADE: String = "bladework"
const ARCHERY: String = "archery"
const CROSSBOW: String = "crossbow"
const RIDING: String = "riding"
const SIEGE: String = "siegecraft"
const FORMATION: String = "formation"
const NAMES: Dictionary = {SPEAR: "the spear", BLADE: "the sword", ARCHERY: "the bow", CROSSBOW: "the crossbow", RIDING: "riding", SIEGE: "engines", FORMATION: "holding a line"}
const ROLE_SKILLS: Dictionary = {
	"spear_levy": SPEAR, "footmen": BLADE, "archers": ARCHERY, "crossbowmen": CROSSBOW, "skirmishers": ARCHERY,
	"light_horse": RIDING, "heavy_horse": RIDING, "engine_crew": SIEGE, "siege_crew": SIEGE,
}
const BANDS: Array[String] = ["green", "drilled", "seasoned", "veteran"]

const NO_DRILL: String = "none"
const LIGHT: String = "light"
const REGULAR: String = "regular"
const STANCES: Array[String] = [NO_DRILL, LIGHT, REGULAR]

# --- What a family knows -----------------------------------------------------------------------------------

static func get_level(city: City, household: Household, skill: String) -> float:
	if household == null or skill == "":
		return 0.0
	return maxf(float(household.military_proficiency.get(skill, 0.0)), get_head_start(city, household, skill))

# What its trades and calling already teach it.
static func get_head_start(city: City, household: Household, skill: String) -> float:
	var known: float = 0.0
	for trade: String in EconomyBalance.MILITARY_FROM_TRADES.get(skill, []):
		known = maxf(known, float(household.proficiency.get(trade, 0.0)))
	for good: String in EconomyBalance.MILITARY_FROM_CRAFTS.get(skill, []):
		known = maxf(known, ProductLines.get_craft(city, household.id, good))
	if skill == FORMATION and HouseholdCharacter.get_strength(household, "shield") > 0:
		known = 1.0
	return known * EconomyBalance.MILITARY_HEAD_START

# How much better than a green fighter one of the family fights in a role.
static func get_factor(city: City, household: Household, role: String) -> float:
	return 1.0 + EconomyBalance.MILITARY_SKILL_BONUS * get_level(city, household, str(ROLE_SKILLS.get(role, ""))) + EconomyBalance.MILITARY_FORMATION_BONUS * get_level(city, household, FORMATION)

static func get_band(level: float) -> String:
	return BANDS[EconomyBalance.MILITARY_BANDS.filter(func(from: float) -> bool: return level >= from).size()]

static func is_trained(household: Household) -> bool:
	return household.military_proficiency.values().any(func(level: float) -> bool: return level >= EconomyBalance.MILITARY_BANDS[0])

# --- Learning and forgetting ------------------------------------------------------------------------------

# Learns toward 1, faster the less it knows. The first lesson starts from its head start.
static func learn(city: City, household: Household, skill: String, share: float) -> void:
	if skill == "":
		return
	var level: float = get_level(city, household, skill)
	household.military_proficiency[skill] = minf(1.0, level + share * (1.0 - level))

static func learn_fighting(city: City, household: Household, role: String) -> void:
	learn(city, household, str(ROLE_SKILLS.get(role, "")), EconomyBalance.MILITARY_FIGHT_GAIN)
	learn(city, household, FORMATION, EconomyBalance.MILITARY_FIGHT_GAIN)

# A day without use: skill rusts, faster what is above seasoned and slower the last of it.
static func rust(household: Household) -> void:
	for skill: String in household.military_proficiency.keys():
		var level: float = float(household.military_proficiency[skill])
		var pace: float = 2.0 if level >= EconomyBalance.MILITARY_BANDS[1] else (0.5 if level < EconomyBalance.MILITARY_BANDS[0] else 1.0)
		level -= level * pace / EconomyBalance.MILITARY_RUST_DAYS
		if level < EconomyBalance.MILITARY_FORGOTTEN:
			household.military_proficiency.erase(skill)
		else:
			household.military_proficiency[skill] = level

# A new family brings part of what its parents know (HouseholdEconomy.ensure_seeded).
static func inherit(parent: Household, household: Household) -> void:
	for skill: String in parent.military_proficiency:
		var level: float = float(parent.military_proficiency[skill]) * EconomyBalance.MILITARY_INHERITED
		if level >= EconomyBalance.MILITARY_FORGOTTEN:
			household.military_proficiency[skill] = maxf(float(household.military_proficiency.get(skill, 0.0)), level)

# --- The day (TownDefense.advance_day) --------------------------------------------------------------------

# Who drills tomorrow, and what those who drilled today learned and used. The rest rust.
static func advance_day(city: City) -> void:
	var defense: TownDefense = city.defense
	var keepers: Array[int] = defense.get_keepers()
	var keeps: bool = TownHalls.keeps_skill(city)
	for household: Household in city.households:
		if not keeps and not defense.drilling_household_ids.has(household.id):
			rust(household)
	for household_id: int in keepers:
		var keeper: Household = city.get_household_by_id(household_id)
		if keeper != null:
			learn(city, keeper, FORMATION, EconomyBalance.MILITARY_WATCH_GAIN)
			learn(city, keeper, SPEAR, EconomyBalance.MILITARY_WATCH_GAIN)
	if not defense.drilling_household_ids.is_empty():
		drill(city, defense.drilling_household_ids)
	defense.drilling_household_ids = choose_drilling(city, keepers)

# The watch on its drill days, and the militia through a muster's days: the families that would be called up,
# chosen on its first day. No muster while a band is on the road.
static func choose_drilling(city: City, keepers: Array[int]) -> Array[int]:
	var defense: TownDefense = city.defense
	var chosen: Array[int] = []
	var every: int = int(EconomyBalance.MILITARY_DRILL_EVERY.get(defense.drill, 0))
	if every > 0 and city.construction.day % every == 0:
		for household_id: int in keepers:
			if household_id >= 0:
				chosen.append(household_id)
	var day: int = (city.get_day_of_year() - 1) % EconomyBalance.MILITARY_SEASON_DAYS
	if day >= EconomyBalance.MILITARY_MUSTER_DAYS or not defense.musters or defense.is_band_coming():
		defense.mustered_household_ids.clear()
	elif day == 0:
		defense.mustered_household_ids = defense.choose_militia()
		var paid: bool = WarCulture.pay(city, defense.mustered_household_ids, EconomyBalance.WAR_PAY_MUSTER)
		for household_id: int in defense.mustered_household_ids:
			resent_muster(city.get_household_by_id(household_id), paid)
	for household_id: int in defense.mustered_household_ids:
		var household: Household = city.get_household_by_id(household_id)
		if household != null and not household.is_laid_up() and not chosen.has(household_id):
			chosen.append(household_id)
	return chosen

# Families who prize their work or their rest resent the days; those of the shield go gladly,
# and anyone will for pay but the peaceable.
static func resent_muster(household: Household, paid: bool = false) -> void:
	if HouseholdCharacter.get_strength(household, "shield") > 0 or HouseholdCharacter.get_strength(household, "martial") > 0:
		return
	if HouseholdCharacter.get_strength(household, "peaceable") > 0 or (not paid and (HouseholdCharacter.get_strength(household, "industrious") > 0 or HouseholdCharacter.get_strength(household, "leisurely") > 0)):
		household.contentment = maxi(0, household.contentment - EconomyBalance.MILITARY_MUSTER_RESENTED)

# One day's drill, each with the arm it would fight with, so long as the town holds it.
static func drill(city: City, household_ids: Array[int]) -> void:
	var keepers: Array[int] = []
	var militia: Array[int] = []
	for household_id: int in household_ids:
		if city.get_household_by_id(household_id) != null:
			(keepers if city.defense.get_keepers().has(household_id) else militia).append(household_id)
	var fighters: Array[Dictionary] = TownBattle.assign(city, keepers, militia)
	var taught: bool = fighters.any(func(fighter: Dictionary) -> bool: return HouseholdCharacter.get_strength(city.get_household_by_id(fighter["household_id"]), "teachers") > 0)
	var gain: float = EconomyBalance.MILITARY_DRILL_GAIN * (EconomyBalance.MILITARY_TAUGHT if taught else 1.0) * TownHalls.get_drill(city) * (1.0 + EconomyBalance.HOUSE_DRILLS * HouseInfluence.get_front(city, household_ids))
	var archers: int = 0
	for fighter: Dictionary in fighters:
		var household: Household = city.get_household_by_id(fighter["household_id"])
		learn(city, household, str(ROLE_SKILLS.get(fighter["role"], "")), gain * NationArms.get_drill_pace(city, str(ROLE_SKILLS.get(fighter["role"], ""))))
		learn(city, household, FORMATION, gain)
		archers += 1 if int(fighter["ammo_use"]) > 0 else 0
	TownArms.lose_in_fight(city, TownBattle.get_gear(fighters), archers * EconomyBalance.MILITARY_DRILL_ARROWS, EconomyBalance.MILITARY_DRILL_WEAR, "drilled")

# --- For the player ----------------------------------------------------------------------------------------

# "The bow (drilled), holding a line (green)": the family's best three.
static func describe(city: City, household: Household) -> String:
	var known: Array[String] = []
	var skills: Array = NAMES.keys().filter(func(skill: String) -> bool: return get_level(city, household, skill) >= EconomyBalance.MILITARY_WORTH_NAMING)
	skills.sort_custom(func(a: String, b: String) -> bool: return get_level(city, household, a) > get_level(city, household, b))
	for skill: String in skills.slice(0, 3):
		known.append("%s (%s)" % [NAMES[skill], get_band(get_level(city, household, skill))])
	return ", ".join(known)

static func describe_stance(stance: String) -> String:
	var every: int = int(EconomyBalance.MILITARY_DRILL_EVERY.get(stance, 0))
	return "The watch does not drill; its skill rusts." if every <= 0 else "Families keeping the watch posts drill one day in %d, and do no other work that day." % every
