class_name TownRecord
extends RefCounted

# What the town has been, season by season: the figures behind the Overview's charts. A town two hundred years old keeps
# no more than a young one: when the record is full every other entry goes and the entries come half as often.
#
# City.record: {"every": days between entries, "days": [...], and one array for each of MEASURES}; empty while it is off.

const FULL: int = 240
const PEOPLE: String = "people"
const FOOD: String = "food_days"
const WOOD: String = "wood"
const TOOLS: String = "tools"
const TRUST: String = "trust"
const CREED: String = "creed"
const MEASURES: Array[String] = [PEOPLE, FOOD, WOOD, TOOLS, TRUST, CREED]
# Food counted past this many days says only that there is plenty.
const MOST_FOOD_DAYS: int = 720

static func is_on(city: City) -> bool:
	return not city.record.is_empty()

static func turn_on(city: City) -> void:
	if is_on(city):
		return
	city.record = {"every": Calendar.DAYS_PER_YEAR / 4, "days": []}
	for measure: String in MEASURES:
		city.record[measure] = []

static func advance_day(city: City) -> void:
	if not is_on(city) or city.households.is_empty():
		return
	var days: Array = city.record["days"]
	if days.is_empty() or city.construction.day - int(days[-1]) >= int(city.record["every"]):
		enter(city)

static func enter(city: City) -> void:
	(city.record["days"] as Array).append(city.construction.day)
	for measure: String in MEASURES:
		(city.record[measure] as Array).append(read(city, measure))
	if (city.record["days"] as Array).size() > FULL:
		thin(city)

static func thin(city: City) -> void:
	city.record["every"] = int(city.record["every"]) * 2
	for key: String in ["days"] + MEASURES:
		var kept: Array = []
		var all: Array = city.record[key]
		# The newest entry stays, so the line always ends at today.
		for index: int in range(posmod(all.size() - 1, 2), all.size(), 2):
			kept.append(all[index])
		city.record[key] = kept

static func read(city: City, measure: String) -> float:
	match measure:
		PEOPLE:
			return float(TownQuarters.get_town_people(city))
		FOOD:
			return float(mini(MOST_FOOD_DAYS, int(city.get_food_days_stored())))
		WOOD, TOOLS:
			return float(int(city.resources.get(measure, 0)))
		TRUST:
			var trust: float = 0.0
			for household: Household in city.households:
				trust += float(household.trust) + household.trust_progress
			return snappedf(trust / city.households.size(), 0.01)
	# How many in a hundred families still hold what the founders held first.
	var creed: String = str(city.charter.get("creed", ""))
	if creed == "":
		return 0.0
	return roundf(100.0 * city.households.filter(func(h: Household) -> bool: return HouseholdCharacter.get_strength(h, creed) > 0).size() / city.households.size())

# --- What the player reads --------------------------------------------------------------------------

static func get_blocks(city: City) -> Array:
	if not is_on(city) or (city.record["days"] as Array).size() < 2:
		return []
	var days: Array = city.record["days"]
	var titles: Dictionary = {PEOPLE: "People", FOOD: "Days of food in store", WOOD: "Wood", TOOLS: "Tools", TRUST: "Trust in the leaders"}
	if str(city.charter.get("creed", "")) != "":
		titles[CREED] = "Families in 100 who hold to %s" % CultureValues.get_display_name(str(city.charter["creed"]))
	var blocks: Array = []
	for measure: String in MEASURES:
		if titles.has(measure):
			blocks.append({"kind": "chart", "title": titles[measure], "values": city.record[measure], "days": days, "decimals": 1 if measure == TRUST else 0})
	return blocks
