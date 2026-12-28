class_name TownDemographics
extends RefCounted

# A town's people as demographics (master roadmap Phase 1, Stage C; GAME_VISION.md, Families At
# Scale): households grouped by labour (industry, then occupation, by the primary holding they work)
# and by life stage. It reads the town and changes nothing. group() covers the named families of the
# old town; read() counts everyone, the quarters' cohorts too, and get_card() is what the player sees.

const NONE: String = "none"

# Occupation (a holding's tier 1 type) -> industry. A production holding not listed is a craft.
const INDUSTRY_OF: Dictionary = {
	"farm": "agriculture",
	"herder": "agriculture",
	"woodcutter": "forestry",
	"fisher": "fishing_and_hunting",
	"hunter": "fishing_and_hunting",
	"quarry": "extraction",
	"brickworks": "extraction",
	"mine": "extraction",
}
const INDUSTRY_CRAFTS: String = "crafts"

# The household's occupation: the tier 1 type of the holding it works, or NONE.
static func occupation_of(city: City, household: Household) -> String:
	var holding: Building = FamilyInitiative.get_holding(city, household)
	return BuildingTiers.get_base_type(holding.type) if holding != null else NONE

static func industry_of(occupation: String) -> String:
	if occupation == NONE:
		return NONE
	return str(INDUSTRY_OF.get(occupation, INDUSTRY_CRAFTS))

# The households of a town grouped by "industry", "occupation" or "life_stage": key -> households,
# in household order.
static func group(city: City, by: String) -> Dictionary:
	var groups: Dictionary = {}
	for household: Household in city.households:
		var key: String = key_of(city, household, by)
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append(household)
	return groups

static func key_of(city: City, household: Household, by: String) -> String:
	match by:
		"industry":
			return industry_of(occupation_of(city, household))
		"occupation":
			return occupation_of(city, household)
		"life_stage":
			return household.lifecycle_stage
	return NONE

# The labour table: industry -> occupation -> {"households", "people", "workers"}.
static func labour_table(city: City) -> Dictionary:
	var table: Dictionary = {}
	for household: Household in city.households:
		var occupation: String = occupation_of(city, household)
		var industry: String = industry_of(occupation)
		if not table.has(industry):
			table[industry] = {}
		var row: Dictionary = (table[industry] as Dictionary).get(occupation, {"households": 0, "people": 0, "workers": 0})
		row["households"] = int(row["households"]) + 1
		row["people"] = int(row["people"]) + household.total_population
		row["workers"] = int(row["workers"]) + household.working_adults
		table[industry][occupation] = row
	return table

# Life stages: stage -> {"households", "people"}.
static func life_stages(city: City) -> Dictionary:
	var stages: Dictionary = {}
	for household: Household in city.households:
		var row: Dictionary = stages.get(household.lifecycle_stage, {"households": 0, "people": 0})
		row["households"] = int(row["households"]) + 1
		row["people"] = int(row["people"]) + household.total_population
		stages[household.lifecycle_stage] = row
	return stages

# --- The whole town, old town and quarters together ------------------------------------------------------------

# Everyone in one count, from the first day (owner's suggestion, 2026-12-26): the named families and the quarters'
# cohorts read into the same shape, so what a player learns to read with eight families still reads the same in a city.
# {"families", "people", "work" {livelihood: families}, "idle" (families with no workplace), "ages" [couples and lone
# adults, small children, older children, grown children], "standing" [families on each rung], "values" {value: families}}
static func read(city: City) -> Dictionary:
	var count: Dictionary = {"families": city.households.size(), "people": TownQuarters.get_town_people(city), "work": {}, "idle": 0, "ages": [0, 0, 0, 0], "standing": [0.0, 0.0, 0.0], "values": {}}
	for household: Household in city.households:
		if FamilyInitiative.get_holding(city, household) == null:
			count["idle"] += 1
		else:
			add(count["work"], TownQuarters.get_livelihood(city, household), 1)
		count["ages"][1] += household.young_children
		count["ages"][2] += household.older_children
		count["ages"][3] += household.adult_children
		count["standing"][clampi(household.ladder_rung, 0, 2)] += 1.0
		for category: String in household.values:
			for value: String in household.values[category]:
				# One it was born to and no longer holds stays in its profile until another takes its place.
				if HouseholdCharacter.MIGRATED_VALUES.has(value) or HouseholdCharacter.get_strength(household, value) > 0:
					add(count["values"], value, 1)
	for quarter: Dictionary in TownQuarters.get_list(city):
		for livelihood: String in quarter["cohorts"]:
			var cohort: Dictionary = quarter["cohorts"][livelihood]
			var families: int = TownQuarters.count_families(cohort)
			if families == 0:
				continue
			count["families"] += families
			add(count["work"], livelihood, families)
			for stage: Array in cohort["stages"]:
				count["ages"][1] += int(stage[TownQuarters.YOUNG])
				count["ages"][2] += int(stage[TownQuarters.OLDER])
				count["ages"][3] += int(stage[TownQuarters.GROWN])
			# A cohort knows only how its families stand together: shared out between the two rungs that lies between.
			var stands: float = clampf(float(cohort["rung"]) / float(families), 0.0, 2.0)
			var below: int = mini(1, floori(stands))
			count["standing"][below] += float(families) * (1.0 - (stands - below))
			count["standing"][below + 1] += float(families) * (stands - below)
			for value: String in cohort["values"]:
				add(count["values"], value, int(cohort["values"][value]))
	count["ages"][0] = int(count["people"]) - int(count["ages"][1]) - int(count["ages"][2]) - int(count["ages"][3])
	return count

static func add(table: Dictionary, key: String, amount: int) -> void:
	table[key] = int(table.get(key, 0)) + amount

# So many families as a player best reads them: counted while they can be, and as a share once they can't.
static func tell(amount: float, families: int) -> String:
	return str(roundi(amount)) if families < 100 else ("under 1%" if amount * 100.0 < float(families) else "%d%%" % roundi(100.0 * amount / float(families)))

static func get_card(city: City) -> Dictionary:
	var count: Dictionary = read(city)
	var families: int = int(count["families"])
	if families == 0:
		return {}
	var work: Array = rank(count["work"]).map(func(row: Array) -> String: return "%s %s" % [TownQuarters.NAMES.get(row[0], row[0]), tell(row[1], families)])
	if int(count["idle"]) > 0:
		work.append("no workplace of their own %s" % tell(int(count["idle"]), families))
	var lines: Array = ["Work: %s." % ", ".join(work)]
	lines.append("Ages: %d heads of a home, %d small children, %d older, %d grown and still at home." % [count["ages"][0], count["ages"][1], count["ages"][2], count["ages"][3]])
	if HomeLadder.is_on(city):
		var stands: Array = []
		for rung: int in 3:
			if float(count["standing"][rung]) >= 0.5:
				stands.append("%s %s" % [HomeLadder.NAMES[rung].to_lower(), tell(count["standing"][rung], families)])
		lines.append("Homes: %s." % ", ".join(stands))
	var held: Array = rank(count["values"]).slice(0, 4).map(func(row: Array) -> String: return "%s %s" % [CultureValues.get_display_name(row[0]).to_lower(), tell(row[1], families)])
	if not held.is_empty():
		lines.append("Held to most: %s." % ", ".join(held))
	var great: Array = get_leading(city)
	if not great.is_empty():
		lines.append("Families of note: %s." % ", ".join(great))
	return {"kind": "card", "title": "Who lives here", "tag": "%d families · %d people" % [families, int(count["people"])], "lines": lines}

# The most of anything first, ties by name.
static func rank(table: Dictionary) -> Array:
	var rows: Array = table.keys().map(func(key: String) -> Array: return [key, int(table[key])])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1] or a[1] == b[1] and str(a[0]) < str(b[0]))
	return rows

# Who a town reckons with by name: the lines with most homes, wherever they live.
static func get_leading(city: City) -> Array:
	var homes: Dictionary = {}
	for line: int in GreatFamilies.get_known(city):
		homes[str(line)] = city.get_lineage_household_count(line) + QuarterHouses.count_kin(city, line)
	return rank(homes).slice(0, 4).map(func(row: Array) -> String: return "%s (%d %s)" % [GreatFamilies.name_line(city, int(row[0])), row[1], "home" if row[1] == 1 else "homes"])
