class_name FightingTradition
extends RefCounted

# The names towns earn for how they fight (docs/MILITARY_UNITS_AND_BATTLES_PROPOSAL.md, Section 4; the table is
# EconomyBalance.WAR_TRADITIONS). Nobody chooses one. Each year, and at each fight, the town looks at those who
# would fight for it: what they take up, what they hold dear, what they are practised in, and the ground. What
# fits is counted, and a way that has shown itself often enough is named. It is forgotten as slowly.
#
# A name changes no blow. It is what the town is known for, its fighters' families are proud of it, and the
# town goes on keeping the arms that belong to it (TownArms.get_wanted), so it tends to last.
#
# Kept in TownDefense.tradition: "name" ("" for none), "since" (day) and "points" ({id: how often shown}).

static func get_id(city: City) -> String:
	return str(city.defense.tradition.get("name", ""))

# "the Woodland Bowmen of Ashford"; "" for none.
static func get_title(city: City) -> String:
	return "" if get_id(city) == "" else "%s of %s" % [EconomyBalance.WAR_TRADITIONS[get_id(city)]["name"], city.name]

# The families who would fight today: the watch, and the militia called or who would be.
static func get_fighting_ids(city: City) -> Array[int]:
	var ids: Array[int] = []
	for household_id: int in city.defense.get_keepers() + (city.defense.choose_militia() if city.defense.called_household_ids.is_empty() else city.defense.called_household_ids):
		var household: Household = city.get_household_by_id(household_id)
		if household != null and not household.is_laid_up() and not ids.has(household_id):
			ids.append(household_id)
	return ids

# --- What fits ----------------------------------------------------------------------------------------------

# The traditions these fighters show now.
static func find(city: City, fighters: Array[Dictionary]) -> Array[String]:
	var shown: Array[String] = []
	var known: Array[Dictionary] = fighters.filter(func(fighter: Dictionary) -> bool: return city.get_household_by_id(fighter["household_id"]) != null)
	if known.size() < 2:
		return shown
	for id: String in EconomyBalance.WAR_TRADITIONS:
		if fits(city, known, EconomyBalance.WAR_TRADITIONS[id]):
			shown.append(id)
	return shown

static func fits(city: City, fighters: Array[Dictionary], way: Dictionary) -> bool:
	if not (way["ground"] as Array).is_empty() and not (way["ground"] as Array).has(TownBattle.get_ground(city)):
		return false
	if bool(way.get("paid", false)) and not (city.defense.pays and NationCoin.is_on(city)):
		return false
	var holders: int = fighters.filter(func(fighter: Dictionary) -> bool: return holds_any(city.get_household_by_id(fighter["household_id"]), way["values"])).size()
	if float(holders) < EconomyBalance.TRADITION_VALUE * float(fighters.size()):
		return false
	var fielded: Array[Dictionary] = fighters.filter(func(fighter: Dictionary) -> bool: return ((way["roles"] as Array).is_empty() or (way["roles"] as Array).has(fighter["role"])) and carries(fighter, str(way.get("kit", ""))))
	if float(fielded.size()) < EconomyBalance.TRADITION_ROLE * float(fighters.size()):
		return false
	if way["skill"] == "":
		return true
	var level: float = 0.0
	for fighter: Dictionary in fielded:
		level += MilitarySkill.get_level(city, city.get_household_by_id(fighter["household_id"]), way["skill"]) / float(fielded.size())
	return level >= EconomyBalance.TRADITION_SKILL

static func holds_any(household: Household, values: Array) -> bool:
	return values.any(func(value: String) -> bool: return HouseholdCharacter.get_strength(household, value) > 0)

static func carries(fighter: Dictionary, kit: String) -> bool:
	match kit:
		"":
			return true
		"shields":
			return bool(fighter["shield"])
	return fighter["kit"] != TownBattle.KIT_NAMES[0]

# --- Named and forgotten ------------------------------------------------------------------------------------

static func advance_day(city: City) -> void:
	if city.get_day_of_year() != 1:
		return
	var ids: Array[int] = get_fighting_ids(city)
	var keepers: Array[int] = city.defense.get_keepers()
	var watch: Array[int] = ids.filter(func(household_id: int) -> bool: return keepers.has(household_id))
	var militia: Array[int] = ids.filter(func(household_id: int) -> bool: return not keepers.has(household_id))
	review(city, find(city, TownBattle.assign(city, watch, militia)), true)

# Counts what was shown. A year in which a way isn't shown is counted against it; a single fight isn't.
static func review(city: City, shown: Array[String], year: bool) -> void:
	var points: Dictionary = city.defense.tradition.get("points", {})
	for id: String in EconomyBalance.WAR_TRADITIONS:
		var count: int = int(points.get(id, 0)) + (1 if shown.has(id) else (-1 if year else 0))
		if count > 0:
			points[id] = mini(count, EconomyBalance.TRADITION_MOST)
		else:
			points.erase(id)
	city.defense.tradition["points"] = points
	var held: String = get_id(city)
	var best: String = held if points.has(held) else ""
	for id: String in points:
		if int(points[id]) >= EconomyBalance.TRADITION_NAMED and int(points[id]) > int(points.get(best, 0)):
			best = id
	if best != held:
		name_way(city, best)

static func name_way(city: City, id: String) -> void:
	var before: String = get_title(city)
	city.defense.tradition["name"] = id
	city.defense.tradition["since"] = city.construction.day
	if id == "":
		city.settlement.record("tradition_lost_%d" % city.construction.day, "%s were remembered, and no longer seen" % (before.left(1).to_upper() + before.substr(1)))
		return
	city.settlement.record("tradition_%s_%d" % [id, city.construction.day], "Travellers began to speak of %s: %s" % [get_title(city), EconomyBalance.WAR_TRADITIONS[id]["says"]])
	for household_id: int in get_fighting_ids(city):
		var household: Household = city.get_household_by_id(household_id)
		household.contentment = mini(EconomyBalance.MAX_CONTENTMENT, household.contentment + EconomyBalance.TRADITION_PRIDE)

# Spare arms of its own kind a town with a tradition goes on keeping.
static func get_spares(city: City, good: String) -> int:
	if get_id(city) == "" or not (EconomyBalance.WAR_TRADITIONS[get_id(city)]["arms"] as Array).has(good):
		return 0
	return EconomyBalance.TRADITION_SPARES * (EconomyBalance.ARMS_ARROWS_A_FIGHT if good == TownArms.ARROWS else 1)

# --- For the player ----------------------------------------------------------------------------------------

static func get_lines(city: City) -> Array[String]:
	var lines: Array[String] = []
	var id: String = get_id(city)
	if id != "":
		lines.append("Known abroad as %s: %s." % [get_title(city), EconomyBalance.WAR_TRADITIONS[id]["says"]])
	var points: Dictionary = city.defense.tradition.get("points", {})
	for other: String in points:
		if other != id:
			lines.append("Beginning to fight like %s (%d of %d years or fights)." % [EconomyBalance.WAR_TRADITIONS[other]["name"], mini(int(points[other]), EconomyBalance.TRADITION_NAMED), EconomyBalance.TRADITION_NAMED])
	if lines.is_empty():
		lines.append("The town is not yet known for any way of fighting. One grows from what its families take up, hold dear and practise.")
	return lines.slice(0, 3)
