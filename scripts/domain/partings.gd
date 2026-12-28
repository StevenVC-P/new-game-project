class_name Partings
extends RefCounted

# Who is close to leaving and why, who has left, and who has died: said by name on the day it happens, with what the
# town can still do for those who are only thinking of it. A town of a few families feels every one of them; past
# TOWN_KNOWS_EACH only the founders' lines are still told of, and the rest are counted on the pages.
#
# A loss is an entry in the town's chronicle (SettlementStage.chronicle) with "title" and "lines" beside its text, so it
# is kept with the town's story and nothing more is saved. Bare towns, as the older tests make them, keep the old ones.

const TOWN_KNOWS_EACH: int = 30
# How long a loss stays on the Overview.
const TOLD_DAYS: int = 20
# Named on the card at once; the rest are counted.
const NAMED: int = 2
# Days of its own firewood a family is given.
const WOOD_DAYS: float = 30.0

static func is_on(city: City) -> bool:
	return WholeWorld.has_part(city, "partings")

static func is_known(city: City, household: Household) -> bool:
	return city.households.size() <= TOWN_KNOWS_EACH or household.generation == 0

# --- What weighs on a family ----------------------------------------------------------------------

# In its own terms, the heaviest first, as HouseholdMigration.get_monthly_hardship_points counts them. [] when nothing does.
static func get_troubles(city: City, household: Household) -> Array[String]:
	var troubles: Array[String] = []
	var short: int = HouseholdMigration.get_short_days(city, household)
	if short > 0:
		troubles.append("went hungry on %s this month" % count_days(short))
	if household.housing_status == Household.RESIDENCE_UNSHELTERED:
		troubles.append("has no roof at all")
	elif household.rough_housing_months > EconomyBalance.ROUGH_HOUSING_GRACE_MONTHS:
		troubles.append("has lived %d months in a %s" % [household.rough_housing_months, "tent" if household.housing_status == Household.RESIDENCE_TEMPORARY else "hut"])
	elif household.housing_status == Household.RESIDENCE_HOUSED and household.total_population > HouseholdMigration.CROWDED_ABOVE_POPULATION:
		troubles.append("lives %d to a house" % household.total_population)
	if household.cold_days_this_month > 0:
		troubles.append("had a cold hearth on %s" % count_days(household.cold_days_this_month))
	if household.long_weeks_this_month >= EconomyBalance.OVERWORK_WEEKS:
		troubles.append("has been working long days")
	return troubles

static func count_days(days: int) -> String:
	return "%d day%s" % [days, "" if days == 1 else "s"]

static func join(parts: Array[String]) -> String:
	return parts[0] if parts.size() == 1 else ", ".join(parts.slice(0, -1)) + " and " + parts[-1]

static func describe_trouble(city: City, household: Household) -> String:
	var troubles: Array[String] = get_troubles(city, household)
	return "has not got over the hard months behind it" if troubles.is_empty() else join(troubles)

# --- Losses, as they happen -----------------------------------------------------------------------

# Called as a family goes, while its month can still be read.
static func note_departure(city: City, household: Household) -> void:
	if not is_on(city) or not is_known(city, household):
		return
	var name: String = city.get_household_label(household.id)
	var left_behind: Array[String] = []
	var home: int = household.residence_building_id
	if household.housing_status == Household.RESIDENCE_HOUSED and home >= 0:
		left_behind.append("its house stands empty")
	for building: Building in city.buildings:
		if building.assigned_household_id == household.id:
			left_behind.append("its %s has no one" % LineSpecialties.get_building_name(city, building).to_lower())
	var people: int = household.total_population
	var lines: Array = ["It %s, and would bear no more." % describe_trouble(city, household), "%s gone%s." % ["One person is" if people == 1 else "%d people are" % people, "" if left_behind.is_empty() else "; " + join(left_behind)]]
	if household.grants_received > 0:
		lines.append("The town had fed it %s." % ("once" if household.grants_received == 1 else "%d times" % household.grants_received))
	tell(city, "left_%d" % household.id, "%s has left the town" % name, "%s left: it %s" % [name, describe_trouble(city, household)], lines)

static func note_death(city: City, household: Household, whom: String, cause: String) -> void:
	if not is_on(city) or not is_known(city, household):
		return
	var name: String = city.get_household_label(household.id)
	var words: String = {"hunger": "hunger", "cold": "the cold"}.get(cause, cause)
	var lines: Array = ["%s in %s's home has died of %s." % [whom, name, words]]
	if household.total_population > 0:
		lines.append("%d of the family %s left. It %s." % [household.total_population, "is" if household.total_population == 1 else "are", describe_trouble(city, household)])
	tell(city, "death_%d_%d" % [household.id, city.construction.day], "A death in %s's home" % name, "%s of %s died of %s" % [whom, name, cause], lines)

static func tell(city: City, key: String, title: String, text: String, lines: Array) -> void:
	if city.settlement.recorded.has(key):
		return
	city.settlement.record(key, text)
	var entry: Dictionary = city.settlement.chronicle.back()
	entry["title"] = title
	entry["lines"] = lines
	# The clock stops for it as for a petition (main.pause_for_new_decision).
	city.decisions_opened += 1

# --- What the player reads and can do -------------------------------------------------------------

# Cards for Needs attention: {"title", "lines", "buttons", "priority", "alert"}.
static func get_cards(city: City) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	if not is_on(city):
		return cards
	var chronicle: Array = city.settlement.chronicle
	for index: int in range(chronicle.size() - 1, -1, -1):
		var entry: Dictionary = chronicle[index]
		var ago: int = city.construction.day - int(entry["day"])
		if ago > TOLD_DAYS:
			break
		if entry.has("title"):
			cards.append({"title": entry["title"], "lines": (entry["lines"] as Array).duplicate(), "buttons": [], "priority": 91, "alert": true})
	var leaving: Array[Household] = HouseholdMigration.get_households_considering_departure(city)
	if leaving.is_empty():
		return cards
	leaving.sort_custom(func(a: Household, b: Household) -> bool: return get_margin(a) < get_margin(b) or (get_margin(a) == get_margin(b) and a.id < b.id))
	var lines: Array = []
	var buttons: Array = []
	for household: Household in leaving.slice(0, NAMED):
		var name: String = city.get_household_label(household.id)
		lines.append("%s %s." % [name, describe_trouble(city, household)])
		for help: Dictionary in get_help(city, household):
			lines.append("%s: %s" % [help["text"], help["detail"]])
			buttons.append({"text": help["text"], "action": help["action"]})
		buttons.append({"text": "See %s" % name, "action": {"action": "focus_household", "household": household.id}})
	if leaving.size() > NAMED:
		buttons.append({"text": "See families", "action": {"action": "show_tab", "tab": "families"}})
	if leaving.any(func(household: Household) -> bool: return city.is_household_in_rough_housing(household)):
		lines.append(FamilyDevelopment.describe_huts(city))
	lines.append("A family whose hardship goes on leaves at a month's end. A month without any eases it.")
	var first: String = city.get_household_label(leaving[0].id)
	cards.append({"title": "%s is thinking of leaving" % first if leaving.size() == 1 else "%d families are thinking of leaving" % leaving.size(), "lines": lines, "buttons": buttons, "priority": 90, "alert": true})
	return cards

# How much more hardship it will bear.
static func get_margin(household: Household) -> int:
	return HouseholdMigration.get_departure_threshold(household) - household.hardship_points

# What the community can give it now against what weighs on it: [{"text", "detail", "action"}].
static func get_help(city: City, household: Household) -> Array[Dictionary]:
	var help: Array[Dictionary] = []
	var name: String = city.get_household_label(household.id)
	if not TownCompact.is_set(city):
		return help
	if HouseholdMigration.get_short_days(city, household) > 0 and TownLedger.get_share(household, "food") <= 0 and not TownPetitions.is_petitioning(city, household, TownPetitions.RELIEF):
		var amount: int = TownPetitions.get_relief_amount(city, household)
		var held: int = TownLedger.get_community(city, "food")
		if held >= amount:
			help.append({"text": "Give %s %d food" % [name, amount], "detail": "%d days' eating for its %d people. The community holds %d." % [roundi(EconomyBalance.RELIEF_PETITION_DAYS), household.total_population, held], "action": {"action": "parting", "do": "food", "household": household.id}})
	if household.cold_days_this_month > 0:
		var wood: int = get_wood_gift(city, household)
		var stacked: int = TownLedger.get_community(city, "wood")
		if wood > 0 and stacked >= wood:
			help.append({"text": "Give %s %d wood" % [name, wood], "detail": "%d days' firewood. The community holds %d." % [roundi(WOOD_DAYS), stacked], "action": {"action": "parting", "do": "wood", "household": household.id}})
	return help

static func get_wood_gift(city: City, household: Household) -> int:
	return ceili(TownFuel.get_household_need(city, household, city.get_season_index()) * WOOD_DAYS)

static func act(city: City, option: Dictionary) -> void:
	var household: Household = city.get_household_by_id(int(option["household"]))
	if household == null:
		return
	match str(option.get("do", "")):
		"food":
			TownPetitions.give(city, household, "food", TownPetitions.get_relief_amount(city, household))
		"wood":
			TownPetitions.give(city, household, "wood", get_wood_gift(city, household))
