class_name LivedBy
extends RefCounted

# What a town lives by, its families come to believe (docs/CULTURE_AND_VALUES_MODEL.md, What a town lives by).
#
# - Its laws, the lines of its charter, who owns its workshops, and in a city who has a say, whose market it is and where
#   the bread comes from: each already says which beliefs hold with it and which against ("felt"). Until 2026-12-28 living
#   under them taught no one anything, and what a leader believed left no mark on what the town's families did.
# - It works through how a family fares. One that eats and is content comes, over years, to hold with the beliefs behind the
#   ways it lives by. One that goes hungry under them turns against those same beliefs. So a way of ruling takes root where
#   the town's living bears it, and dies where it doesn't.
# - Couples who found homes, and the people who come, lean to what the town lives by (lean).
# - A belief that more than half the families come to hold is told of in the town's story, and so is its loss.
#
# Kept in City.product_lines["beliefs"]: {"common": {belief: day it became common}}.

const PART: String = "lived_by"
const KEY: String = "beliefs"

static func is_on(city: City) -> bool:
	return WholeWorld.has_part(city, PART) and ProductLines.is_on(city)

# Everything the town lives by: [{"name" (as in "Years under ..."), "felt", "weight" (below 0 for a word it broke)}]
static func get_institutions(city: City) -> Array:
	var found: Array = []
	for law: Dictionary in TownLaws.get_book(city):
		found.append({"name": "the law \"%s\"" % TownLaws.LAWS[law["id"]]["name"], "felt": TownLaws.LAWS[law["id"]]["felt"], "weight": 1.0})
	for aim: Dictionary in TownCharter.get_aims(city) if TownCharter.is_sworn(city) else []:
		# A word not yet judged teaches nothing.
		if str(aim.get("last", "")) in [TownCharter.KEPT, TownCharter.BROKEN]:
			found.append({"name": "the charter's word \"%s\"" % str(TownCharter.AIMS[aim["id"]]["words"]).trim_suffix("."), "felt": TownCharter.AIMS[aim["id"]]["felt"], "weight": 1.0 if str(aim["last"]) == TownCharter.KEPT else -EconomyBalance.LIVED_BROKEN})
	if TownTenure.is_on(city) and TownTenure.WAYS.has(TownTenure.get_way(city)):
		found.append({"name": {TownTenure.FAMILIES: "families owning their workshops", TownTenure.TOWN: "the town owning the workshops", TownTenure.NEIGHBOURS: "neighbours owning workshops together"}[TownTenure.get_way(city)], "felt": EconomyBalance.TENURE_FELT[TownTenure.get_way(city)], "weight": EconomyBalance.LIVED_TENURE})
		if bool(city.tenure["limit"]):
			found.append({"name": "no one holding a workshop they don't work", "felt": EconomyBalance.TENURE_LIMIT_FELT, "weight": EconomyBalance.LIVED_TENURE})
	# A city's three great choices teach once the city has made them, not while it goes on as towns do.
	if CitySay.is_open(city) and (bool(CitySay.get_state(city).get("answered", false)) or CitySay.get_way(city) != CitySay.LEADER):
		found.append({"name": "\"%s\"" % CitySay.WAYS[CitySay.get_way(city)]["name"], "felt": CitySay.WAYS[CitySay.get_way(city)]["felt"], "weight": 1.0})
	if CityBread.get_way(city) != CityBread.FIELDS:
		found.append({"name": "\"%s\"" % CityBread.WAYS[CityBread.get_way(city)]["name"], "felt": CityBread.WAYS[CityBread.get_way(city)]["felt"], "weight": 1.0})
	if TownStalls.get_way(city) != TownStalls.OWN:
		found.append({"name": "\"%s\"" % TownStalls.WAYS[TownStalls.get_way(city)]["name"], "felt": TownStalls.WAYS[TownStalls.get_way(city)]["felt"], "weight": 1.0})
	for plan: Dictionary in [WhoPlans.get_institution(city), WhoPlans.get_shape_institution(city)]:
		if not plan.is_empty():
			found.append(plan)
	var house: Dictionary = HouseInfluence.get_institution(city)
	if not house.is_empty():
		found.append(house)
	found.append_array(TownMonuments.get_institutions(city))
	return found

# What it all teaches, the strongest first: [{"value", "lean" (below 0: it teaches against), "by" (the name of what teaches it most)}]
static func get_lessons(city: City) -> Array:
	var sums: Dictionary = {}
	for institution: Dictionary in get_institutions(city):
		for value: String in institution["felt"]:
			if not is_taught(value):
				continue
			var lean: float = float(institution["felt"][value]) * float(institution["weight"])
			var sum: Dictionary = sums.get_or_add(value, {"value": value, "lean": 0.0, "by": "", "most": 0.0})
			sum["lean"] = float(sum["lean"]) + lean
			if absf(lean) > float(sum["most"]):
				sum["most"] = absf(lean)
				sum["by"] = institution["name"]
	var lessons: Array = sums.values().filter(func(sum: Dictionary) -> bool: return absf(float(sum["lean"])) >= EconomyBalance.LIVED_LEAST)
	lessons.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absf(float(a["lean"])) > absf(float(b["lean"])) or (is_equal_approx(absf(float(a["lean"])), absf(float(b["lean"]))) and str(a["value"]) < str(b["value"])))
	return lessons.slice(0, EconomyBalance.LIVED_LESSONS)

# How to live with others and what is owed can be learned from a law; what a family is called to can't.
static func is_taught(value: String) -> bool:
	return not HouseholdCharacter.MIGRATED_VALUES.has(value) and not CultureValues.get_category_of(value) in ["", CultureValues.CATEGORY_CALLING]

# How a family has fared this month under it all: 1 well, below 0 badly, 0 neither.
static func get_fortune(household: Household) -> float:
	if household.short_days_this_month >= EconomyBalance.LIVED_HUNGRY_DAYS:
		return -EconomyBalance.LIVED_TURNS
	return 1.0 if household.short_days_this_month == 0 and household.contentment >= EconomyBalance.LIVED_CONTENT else 0.0

static func advance_month(city: City) -> void:
	if not is_on(city):
		return
	var lessons: Array = get_lessons(city)
	for household: Household in city.households:
		var fortune: float = get_fortune(household)
		if fortune == 0.0:
			continue
		for lesson: Dictionary in lessons:
			var amount: float = EconomyBalance.LIVED_EVIDENCE * float(lesson["lean"]) * fortune
			# Life under a law makes a belief held, never a family's defining one.
			if amount > 0.0 and HouseholdCharacter.get_strength(household, lesson["value"]) >= EconomyBalance.LIVED_TEACHES_MOST:
				continue
			HouseholdMemory.add_evidence(city, household, lesson["value"], amount, ("Good years under %s" if fortune > 0.0 else "Going hungry under %s") % lesson["by"])
	for quarter: Dictionary in TownQuarters.get_list(city):
		for livelihood: String in quarter["cohorts"]:
			teach_cohort(city, quarter, livelihood, lessons)
	tell(city)

# The same for families counted together in the quarters: of those who hold otherwise, some come over each month. Each keeps
# as many beliefs as it had, so one comes in place of its opposite, or of what most in the cohort hold of its kind.
static func teach_cohort(city: City, quarter: Dictionary, livelihood: String, lessons: Array) -> void:
	var cohort: Dictionary = quarter["cohorts"][livelihood]
	var families: int = TownQuarters.count_families(cohort)
	var ill: bool = int(cohort["hungry"]) > 0
	if families == 0 or not ill and float(cohort["hardship"]) > EconomyBalance.LIVED_QUARTER_WELL * float(families):
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([city.founding_seed, int(city.resources.get("migration_month_index", 0)), int(quarter["id"]), livelihood, "lived"])
	var held: Dictionary = cohort["values"]
	for lesson: Dictionary in lessons:
		var value: String = lesson["value"]
		var toward: bool = (float(lesson["lean"]) > 0.0) != ill
		var rate: float = EconomyBalance.LIVED_QUARTER_RATE * absf(float(lesson["lean"])) * (EconomyBalance.LIVED_TURNS if ill else 1.0)
		var other: String = find_other(held, value, not toward)
		if other == "" or toward and int(held.get(value, 0)) >= families:
			continue
		var from: String = other if toward else value
		var to: String = value if toward else other
		var count: int = mini(TownQuarters.draw(rng, int(held.get(from, 0)), rate), families - int(held.get(to, 0)))
		if count > 0:
			held[to] = int(held.get(to, 0)) + count
			held[from] = int(held[from]) - count
			if int(held[from]) <= 0:
				held.erase(from)

# What stands against a value: its opposite if anyone holds it (or if it may be come to), else the commonest of its kind.
static func find_other(held: Dictionary, value: String, may_be_new: bool) -> String:
	var opposite: String = HouseholdCharacter.get_opposite(value)
	if opposite != "" and (may_be_new or held.has(opposite)):
		return opposite
	var best: String = ""
	for other: String in CultureValues.CATEGORY_VALUES[CultureValues.get_category_of(value)]:
		if other != value and int(held.get(other, 0)) > int(held.get(best, 0)):
			best = other
	return best

# What more than half the families hold, told once when it comes and once when it goes.
static func tell(city: City) -> void:
	var families: int = TownQuarters.get_town_families(city)
	if families < EconomyBalance.LIVED_TOLD_FROM:
		return
	var common: Dictionary = ProductLines.get_table(city, KEY).get_or_add("common", {})
	var lessons: Dictionary = {}
	for lesson: Dictionary in get_lessons(city):
		if float(lesson["lean"]) > 0.0:
			lessons[lesson["value"]] = lesson
	for value: String in lessons:
		if not common.has(value) and count_held(city, value) * 2 > families:
			common[value] = city.construction.day
			# What most already held when the town began to live so is no news.
			if city.construction.day >= EconomyBalance.LIVED_TOLD_AFTER_DAYS:
				city.settlement.record("belief_%s_%d" % [value, city.construction.day], "Most families had come to hold with \"%s\", living by %s" % [CultureValues.get_display_name(value).to_lower(), lessons[value]["by"]])
	for value: String in common.keys():
		if count_held(city, value) * 3 < families:
			common.erase(value)
			city.settlement.record("belief_lost_%s_%d" % [value, city.construction.day], "Fewer than one family in three still held with \"%s\"" % CultureValues.get_display_name(value).to_lower())

# In the whole town, its quarters with it.
static func count_held(city: City, value: String) -> int:
	var count: int = city.households.filter(func(household: Household) -> bool: return HouseholdCharacter.get_strength(household, value) > 0).size()
	for quarter: Dictionary in TownQuarters.get_list(city):
		for livelihood: String in quarter["cohorts"]:
			count += int((quarter["cohorts"][livelihood]["values"] as Dictionary).get(value, 0))
	return count

# What couples who found a home and people who come here lean to (CultureValues.inherit_profile's counts), after TownHalls.lean.
static func lean(city: City, counts: Dictionary) -> Dictionary:
	if not is_on(city):
		return counts
	var leaning: Dictionary = counts.duplicate()
	for lesson: Dictionary in get_lessons(city):
		var by: int = roundi(EconomyBalance.LIVED_LEANS * float(lesson["lean"]))
		if by != 0:
			leaning[lesson["value"]] = maxi(0, int(leaning.get(lesson["value"], 0)) + by)
	return leaning

# --- For the player -----------------------------------------------------------------------------------------

static func get_blocks(city: City) -> Array:
	if not is_on(city):
		return []
	var lessons: Array = get_lessons(city)
	if lessons.is_empty():
		return []
	# By what teaches it, so a law is named once: "The law "..." teaches sharing (5 of 14), and against acquisitive (2)."
	var taught: Dictionary = {}
	for lesson: Dictionary in lessons:
		var words: String = "%s (%d)" % [CultureValues.get_display_name(lesson["value"]).to_lower(), count_held(city, lesson["value"])]
		(taught.get_or_add(lesson["by"], [[], []])[0 if float(lesson["lean"]) > 0.0 else 1] as Array).append(words)
	var lines: Array = []
	for by: String in taught:
		var parts: Array = []
		if not (taught[by][0] as Array).is_empty():
			parts.append("for " + ", ".join(taught[by][0]))
		if not (taught[by][1] as Array).is_empty():
			parts.append("against " + ", ".join(taught[by][1]))
		lines.append("%s: %s." % [TownHalls.capitalize(by), "; ".join(parts)])
	var well: int = city.households.filter(func(h: Household) -> bool: return get_fortune(h) > 0.0).size()
	var ill: int = city.households.filter(func(h: Household) -> bool: return get_fortune(h) < 0.0).size()
	return [{"kind": "card", "title": "What the town's ways teach", "tag": "%d learning%s" % [well, ", %d turning away" % ill if ill > 0 else ""], "lines": lines, "buttons": [], "columns": 1,
		"muted": ["How many of the town's %d families hold with each. A family that eats well and is content comes to believe in what it lives by; one that goes hungry turns against it." % TownQuarters.get_town_families(city)]}]
