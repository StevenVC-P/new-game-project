class_name WordHome
extends RefCounted

# Who comes because of someone already here (docs/PLAYSTYLES.md, "Those who follow"). People who settled somewhere and did
# well wrote home, and it was their own sort who came after them. Before this every newcomer drew its beliefs from the
# region, so within ten years nothing was left of who had founded a town or whom its leader had pleased.
#
# - A family writes home if it trusts who leads the town and isn't in want; the better it lives, the more follow it.
# - Whoever follows holds most of what that family holds, and knows it from the first day.
# - So the leader shapes a town twice: by its laws, and by which families do well under them. The rest still bring the
#   region's ways, and a town where few are glad to be draws only them.
#
# A part of the whole world with no state of its own: who called a family is told in its origin (WorldTowns.get_origin).

const PART: String = "word_home"

static func is_on(city: City) -> bool:
	return WholeWorld.has_part(city, PART)

# How gladly a family would tell others to come: 0 for one that wouldn't.
static func get_gladness(household: Household) -> int:
	if household.trust < 0 or household.contentment < 0 or household.hardship_points > 0:
		return 0
	return 1 + household.trust + household.contentment + household.ladder_rung

# The family that one of the month's newcomers comes after, or null. `which` tells the month's families apart.
static func choose_caller(city: City, month: int, which: int) -> Household:
	if not is_on(city) or city.households.is_empty():
		return null
	var glad: Array = city.households.filter(func(household: Household) -> bool: return get_gladness(household) > 0)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([city.founding_seed, city.tile, month, which, "word home"])
	if rng.randf() >= EconomyBalance.WORD_FOLLOWED * float(glad.size()) / float(city.households.size()):
		return null
	var roll: int = rng.randi_range(0, glad.reduce(func(sum: int, household: Household) -> int: return sum + get_gladness(household), 0) - 1)
	for household: Household in glad:
		roll -= get_gladness(household)
		if roll < 0:
			return household
	return null

# They know each other, and the newcomer says who told it to come.
static func greet(city: City, newcomer: Household, caller: Household) -> void:
	if caller == null:
		return
	HouseholdMemory.touch_tie(city, newcomer, caller, 1, "They told us to come")
	HouseholdMemory.touch_tie(city, caller, newcomer, 1, "They came on our word")
	# Where a town's people come from is kept with its place in the world, once it has one (TownFront).
	if city.defense.front.is_empty():
		return
	var origins: Dictionary = city.defense.front.get("origins", {})
	var from: String = WorldTowns.get_origin(city, newcomer)
	origins[newcomer.id] = "%son the word of %s" % [from + ", " if from != "" else "", FamilyNames.get_full(city, caller)]
	city.defense.front["origins"] = origins

# {value: the chance that a family coming to a quarter holds it}: the region's, and what the old town and that quarter hold
# as far as people there are glad to be. So quarters grow apart, as the streets of one people in a city do.
static func get_chances(city: City, quarter: Dictionary, region: Dictionary) -> Dictionary:
	var chances: Dictionary = {}
	for value: String in region:
		chances[value] = float(region[value]) / float(HouseholdMigration.REGIONAL_CULTURE_SAMPLE)
	if not is_on(city):
		return chances
	var families: int = city.households.size()
	var glad: int = 0
	var profiles: Array = []
	for household: Household in city.households:
		glad += 1 if get_gladness(household) > 0 else 0
		profiles.append(household.values)
	for cohort: Dictionary in (quarter["cohorts"] as Dictionary).values():
		var count: int = TownQuarters.count_families(cohort)
		families += count
		glad += count if float(cohort["trust"]) >= 0.0 and float(cohort["hardship"]) < float(count) else 0
	if families == 0:
		return chances
	var held: Dictionary = CultureValues.count_values(profiles)
	var there: Dictionary = TownQuarters.count_values(quarter)
	for value: String in there:
		held[value] = int(held.get(value, 0)) + int(there[value])
	var part: float = EconomyBalance.WORD_FOLLOWED * float(glad) / float(families) * float(CultureValues.INHERIT_KEEP_CHANCE) / 100.0
	for value: String in chances:
		chances[value] = float(chances[value]) * (1.0 - part)
	for value: String in held:
		chances[value] = float(chances.get(value, 0.0)) + part * float(held[value]) / float(families)
	return chances

# For the page that says what is told of the town.
static func describe(city: City) -> String:
	if not is_on(city) or city.households.is_empty():
		return ""
	var glad: int = city.households.filter(func(household: Household) -> bool: return get_gladness(household) > 0).size()
	return "%s here would tell others to come, and those who follow them think much as they do." % ("No family" if glad == 0 else "1 family" if glad == 1 else "%d families" % glad)
