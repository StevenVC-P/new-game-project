class_name GoodName
extends RefCounted

# What is said of a town where families are thinking of leaving home, and how many set out for it because of that.
# Before this, every town of one family or thirty drew on the same few families a year, so a town well led for eight
# years was no larger than one hardly led at all (docs/M1_BALANCE.md, section 13).
#
# A name is earned slowly and lost at once: each month it moves a little way up toward what the town deserves, or a
# third of the way down, and hunger's dead, families leaving and those turned away at the gate are told of the same
# month. What it deserves comes from what the town already is: whether its families trust who leads them, how they live,
# whether it keeps its word, what its people hold dear, what it makes that few can. Nothing here is a lever of its own.
#
# On City.record["name"]: {"said": 0 to 100, "setting_out": part of a family not yet set out, "dead", "left",
# "turned" (each as last counted), "why" [[words, points]]}; no key while it is off.

const KEY: String = "name"

static func is_on(city: City) -> bool:
	return city.record.has(KEY)

static func turn_on(city: City) -> void:
	if TownRecord.is_on(city) and not is_on(city):
		city.record[KEY] = {"said": EconomyBalance.NAME_AT_FIRST, "setting_out": 0.0, "dead": count_dead(city), "left": int(city.resources.get("departed_households", 0)), "turned": int(city.resources.get("turned_away_households", 0)), "why": []}

static func get_said(city: City) -> float:
	return float((city.record.get(KEY, {}) as Dictionary).get("said", EconomyBalance.NAME_AT_FIRST))

static func count_dead(city: City) -> int:
	return city.hardship_deaths.values().reduce(func(sum: int, count: int) -> int: return sum + count, 0)

# What the town deserves to have said of it, by reason: [[words, points]].
static func weigh(city: City) -> Array:
	var homes: float = maxf(1.0, city.households.size())
	var trust: float = 0.0
	var living: float = 0.0
	var profiles: Array = []
	for household: Household in city.households:
		trust += float(household.trust) + household.trust_progress
		living += float(household.ladder_rung)
		profiles.append(household.values)
	var short: float = float(HouseholdMigration.count_short_families(city)) / homes
	var reasons: Array = [
		["what its families say of who leads them", clampf(trust / homes, -EconomyBalance.NAME_TRUST_MOST, EconomyBalance.NAME_TRUST_MOST) * EconomyBalance.NAME_TRUST],
		["how its homes live", living / homes * EconomyBalance.NAME_HOMES],
		["families short of food", -short * EconomyBalance.NAME_SHORT],
		["the kind of people they are", float(CultureEffects.get_community_attraction(profiles))],
		["work few others can do", float(CraftWays.get_draw(city))],
		["its word, kept for years", float(TownCharter.get_draw(city))],
		["food put by for the winter", EconomyBalance.NAME_STORES * clampf(city.get_food_days_stored() / EconomyBalance.NAME_STORES_DAYS, 0.0, 1.0)],
	]
	if TownLife.is_on(city):
		reasons.append(["what life there is like", TownLife.get_name_points(city)])
	if LostWar.is_quartered(city):
		reasons.append(["foreign soldiers in its houses", -EconomyBalance.NAME_SOLDIERS])
	return reasons.filter(func(reason: Array) -> bool: return absf(float(reason[1])) >= 0.5)

# With the month, before anyone arrives.
static func advance_month(city: City) -> void:
	if not is_on(city) or city.households.is_empty():
		return
	var name: Dictionary = city.record[KEY]
	var reasons: Array = weigh(city)
	var deserved: float = clampf(reasons.reduce(func(sum: float, reason: Array) -> float: return sum + float(reason[1]), EconomyBalance.NAME_BASE), 0.0, 100.0)
	var said: float = float(name["said"])
	said += (deserved - said) * (EconomyBalance.NAME_RISES if deserved > said else EconomyBalance.NAME_FALLS)
	# News that travels by itself.
	var people: float = maxf(1.0, city.get_total_population())
	for news: Array in [["dead", count_dead(city), EconomyBalance.NAME_A_DEATH / people, "people died of want there"], ["left", int(city.resources.get("departed_households", 0)), EconomyBalance.NAME_A_LEAVING / maxf(1.0, city.households.size()), "families who gave it up"], ["turned", int(city.resources.get("turned_away_households", 0)), EconomyBalance.NAME_A_REFUSAL, "families turned away"]]:
		var lost: float = maxi(0, int(news[1]) - int(name[news[0]])) * float(news[2])
		name[news[0]] = int(news[1])
		said -= lost
		if lost >= 0.5:
			reasons.append([news[3], -lost])
	name["said"] = clampf(said, 0.0, 100.0)
	name["why"] = reasons.map(func(reason: Array) -> Array: return [reason[0], snappedf(float(reason[1]), 0.1)])
	name["setting_out"] = float(name["setting_out"]) + get_a_year(city) / 12.0
	var ready: int = floori(float(name["setting_out"]))
	name["setting_out"] = float(name["setting_out"]) - ready
	city.resources["regional_migrant_families"] = mini(HouseholdMigration.POOL_MAX_FAMILIES, int(city.resources["regional_migrant_families"]) + ready)

# Families setting out for the town in a year. Hard times near by put more on the roads (WorldTowns), and laws and
# works that draw or keep people off do so here too.
static func get_a_year(city: City) -> float:
	var a_year: float = maxf(0.0, get_said(city) - EconomyBalance.NAME_NOBODY_COMES) * EconomyBalance.NAME_FAMILIES_A_YEAR
	return (a_year + FounderBuilds.get_draw(city)) * get_share(city) * TownLaws.get_factor(city, "arrivals") * (EconomyBalance.NAME_FULL_ROADS if WorldTowns.are_roads_full(city) else 1.0)

# The people on the roads here are the same people, whichever of the player's towns they hear of. A realm of many towns is
# known farther off, but not many times as far, so ten small towns don't draw what one great name would ten times over.
static func get_share(city: City) -> float:
	var towns: float = maxf(1.0, int(city.realm.get("towns", 1)))
	return pow(towns, EconomyBalance.NAME_REALM_REACH) / towns

# A town founded from another: it is half known by the town its people left, and nobody has set out for it yet.
static func begin_from(town: City, parent: City) -> void:
	if is_on(town) and is_on(parent):
		town.record[KEY]["said"] = lerpf(EconomyBalance.NAME_AT_FIRST, get_said(parent), 0.5)
		town.resources["regional_migrant_families"] = 0

# For what draws people to a town's quarters: 1 for a middling name.
static func get_factor(city: City) -> float:
	return 1.0 if not is_on(city) else clampf((get_said(city) - EconomyBalance.NAME_NOBODY_COMES) / (EconomyBalance.NAME_MIDDLING - EconomyBalance.NAME_NOBODY_COMES), EconomyBalance.NAME_FACTOR_LEAST, EconomyBalance.NAME_FACTOR_MOST)

# --- For the player ------------------------------------------------------------------------------------------------

static func describe(said: float) -> String:
	if said < EconomyBalance.NAME_NOBODY_COMES:
		return "People are warned off it"
	if said < 45.0:
		return "Little good is said of it"
	if said < 60.0:
		return "Well enough spoken of"
	return "Well spoken of" if said < 78.0 else "People tell their children of it"

static func get_blocks(city: City) -> Array:
	if not is_on(city) or city.households.is_empty():
		return []
	var said: float = get_said(city)
	var reasons: Array = (city.record[KEY]["why"] as Array).duplicate()
	reasons.sort_custom(func(a: Array, b: Array) -> bool: return float(a[1]) > float(b[1]))
	var a_year: int = roundi(get_a_year(city))
	var words: Array[String] = ["%s set out for it in a year." % ("No family would" if a_year == 0 else "About one family would" if a_year == 1 else "About %d families would" % a_year)]
	if int(city.realm.get("towns", 1)) > 1:
		words.append("Your %d towns share those who are looking for a place." % int(city.realm["towns"]))
	if TownQuarters.is_open(city) and WorldTowns.get_able(city) > 0.0:
		words.append("Families leaving the towns within reach come to its quarters too, about %d a year at the very most. Past that a city grows by its own children." % maxi(1, roundi(WorldTowns.get_able(city))))
	if WordHome.describe(city) != "":
		words.append(WordHome.describe(city))
	if not reasons.is_empty() and float(reasons[0][1]) > 0.0:
		words.append("Most for it: %s." % reasons[0][0])
	if not reasons.is_empty() and float(reasons[-1][1]) < 0.0:
		words.append("Most against it: %s." % reasons[-1][0])
	return [{"kind": "status", "label": "Its name", "value": describe(said), "detail": " ".join(words), "tone": "alert" if said < EconomyBalance.NAME_NOBODY_COMES else "caution" if said < 45.0 else "good"}]

# What to know when nobody would set out for the town.
static func get_warnings(city: City) -> Array:
	if not is_on(city) or city.households.is_empty() or get_said(city) >= EconomyBalance.NAME_NOBODY_COMES:
		return []
	var against: Array = (city.record[KEY]["why"] as Array).filter(func(reason: Array) -> bool: return float(reason[1]) < 0.0)
	against.sort_custom(func(a: Array, b: Array) -> bool: return float(a[1]) < float(b[1]))
	var told: Array = against.slice(0, 2).map(func(reason: Array) -> String: return str(reason[0]))
	return [{"priority": 58, "title": "People are warned off this town", "lines": ["No family would set out for it now." + (" They tell of %s." % " and ".join(told) if not told.is_empty() else ""), "A name is lost in a month and mended over years."], "buttons": []}]

# What a newcomer had heard before setting out, in its own words, "" where no name is kept. A bad name brings a few all
# the same: they had nowhere better.
const HEARD: Dictionary = {
	"what its families say of who leads them": "They were told the leaders here can be trusted.",
	"how its homes live": "They were told people live well here.",
	"the kind of people they are": "They were told the people here are their sort.",
	"work few others can do": "They were told of work done here that few others can do.",
	"its word, kept for years": "They were told this town keeps its word.",
	"what life there is like": "They were told a family can live here as it likes.",
	"food put by for the winter": "They were told nobody goes hungry here in winter.",
}

static func get_heard(city: City, household_id: int) -> String:
	if not is_on(city):
		return ""
	if (city.record[KEY]["why"] as Array).is_empty():
		return " Nobody at home had heard of this town."
	var good: Array = (city.record[KEY]["why"] as Array).filter(func(reason: Array) -> bool: return float(reason[1]) >= 2.0 and HEARD.has(reason[0]))
	if get_said(city) < 45.0 or good.is_empty():
		return " They had heard little good of this town, and had nowhere better."
	good.sort_custom(func(a: Array, b: Array) -> bool: return float(a[1]) > float(b[1]))
	# Not everyone hears the same thing.
	return " " + HEARD[good[household_id % mini(3, good.size())][0]]
