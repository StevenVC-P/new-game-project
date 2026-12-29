class_name TownOrigins
extends RefCounted

# Where a town's homes come from (docs/CITY_QUARTERS.md, Who lives here): set up by someone raised here, come with the
# founders, or come from a town in the world by its name.
#
# - Counted by the home. One set up by a couple of whom either grew up here was raised here.
# - A named family keeps its own in Household.came_from; a cohort keeps {place: homes} in "origins", dealt out with its
#   families as they split, merge, wed, die out and arrive, so every home has exactly one and none is made up.
# - It decides nothing. The lots it takes come from dice of its own (get_dice), so a town plays as it would uncounted.
# - Homes from before the count began (older saves) are said to be untold, and grow fewer as children set up their own.

const HERE: String = "here"
const FOUNDERS: String = "founders"
const AWAY: String = "away"
const UNTOLD: String = "untold"
const NAMES: Dictionary = {HERE: "Raised here", FOUNDERS: "Came with the founders", AWAY: "From the country round about", UNTOLD: "From before anyone counted"}

static func get_origin(city: City, household: Household) -> String:
	if household.came_from != "":
		return household.came_from
	if household.generation > 0:
		return HERE
	if WorldTowns.get_origin(city, household) != "" or household.id >= EconomyBalance.FOUNDING_FAMILIES:
		return AWAY
	return FOUNDERS

# --- Cohorts ------------------------------------------------------------------------------------------------

# A cohort's places, whole: any home the count doesn't know is untold.
static func own(cohort: Dictionary, families: int) -> Dictionary:
	var origins: Dictionary = cohort.get_or_add("origins", {})
	var short: int = families - count(origins)
	if short > 0:
		origins[UNTOLD] = int(origins.get(UNTOLD, 0)) + short
	return origins

static func count(origins: Dictionary) -> int:
	return origins.values().reduce(func(sum: int, homes: int) -> int: return sum + homes, 0)

# Read without writing: the page never changes the town.
static func read(cohort: Dictionary, families: int) -> Dictionary:
	return own({"origins": (cohort.get("origins", {}) as Dictionary).duplicate()}, families)

static func get_dice(rng: RandomNumberGenerator) -> RandomNumberGenerator:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = hash([rng.state, "origins"])
	return dice

# Newcomers to the quarters, by the towns that send this one its people (WorldTowns.choose_source).
static func deal_arrivals(city: City, families: int, rng: RandomNumberGenerator) -> Dictionary:
	var parts: Dictionary = {}
	for source: Dictionary in city.defense.front.get("sources", []):
		parts[str(source["name"])] = float(parts.get(str(source["name"]), 0.0)) + float(source["part"])
	var dealt: Dictionary = QuarterLife.deal_out(get_dice(rng), families, parts)
	var left: int = families - count(dealt)
	if left > 0:
		dealt[AWAY] = left
	return dealt

# --- The whole town -----------------------------------------------------------------------------------------

static func name_place(origin: String) -> String:
	return str(NAMES.get(origin, "From " + origin))

# {"homes": {place: homes}, "raised": people born or raised here}. Children at home are growing up here, wherever their
# parents came from; in the quarters the heads of homes are counted by their homes.
static func read_town(city: City) -> Dictionary:
	var homes: Dictionary = {}
	var raised: float = 0.0
	for household: Household in city.households:
		var origin: String = get_origin(city, household)
		homes[origin] = int(homes.get(origin, 0)) + 1
		var heads: int = maxi(0, household.total_population - household.get_total_child_count())
		raised += household.total_population - heads
		if origin == HERE:
			raised += maxi(0, heads - (1 if household.spouse_from_outside else 0))
	for cohort: Dictionary in QuarterLife.get_cohorts(city):
		var families: int = TownQuarters.count_families(cohort)
		var origins: Dictionary = read(cohort, families)
		var children: int = TownQuarters.count_children(cohort)
		for origin: String in origins:
			homes[origin] = int(homes.get(origin, 0)) + int(origins[origin])
		raised += children + float(TownQuarters.count_people(cohort) - children) * float(origins.get(HERE, 0)) / float(maxi(1, families))
	return {"homes": homes, "raised": roundi(raised)}
