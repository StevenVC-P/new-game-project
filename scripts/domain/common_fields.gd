class_name CommonFields
extends RefCounted

# How the town works its fields (docs/MIDDLE_YEARS.md; off unless the city has the meta "common_fields":
# measured 2026-12-25, the rule changed almost nothing, since worn soil is a small part of what towns lack). Why: soil cropped every year settles at five eighths of what new
# land gives (TownLand), so by its seventh year a farming family fed about a quarter fewer people, and
# there was nothing the player could do about it.
#
# - grain every year (as before): the most food now, and less each year;
# - beans in turn: part of each field goes to peas and beans. Less food at once; the soil tires half as
#   fast, and the field is ahead from about the fourth year;
# - beans and muck: besides, families cart muck to the fields for some days each spring. The best soil, for
#   days taken from every trade, the potter's as much as the farmer's.
#
# No one is made to. Each spring a family takes the new way up if it holds with the town's rule
# (get_heed), or if it can see that the fields of those who did are better than its own, and keeps to it. A family short of
# food can't give up any of this year's grain, however sure it is of next year's: the poor stay behind
# unless they are fed.
#
# Saved in City.common_fields: "rule", "since" (day), "follows" ({family id: true}, as of this spring),
# "quiet" (the day it may be raised again), "news" ({day, lines}).

const SWITCH: String = "common_fields"
const GRAIN: String = "grain"
const BEANS: String = "beans"
const MUCK: String = "muck"
const RULES: Array[String] = [GRAIN, BEANS, MUCK]
const RULE_NAMES: Dictionary = {GRAIN: "Grain every year", BEANS: "Beans in turn", MUCK: "Beans and muck"}

static func is_on(city: City) -> bool:
	return city.has_meta(SWITCH) and city.influence.enabled and city.land.has_map()

static func get_rule(city: City) -> String:
	return str(city.common_fields.get("rule", GRAIN))

static func is_set(city: City) -> bool:
	return not city.common_fields.is_empty() and get_rule(city) != GRAIN and is_on(city)

static func get_fields(city: City) -> Array[Building]:
	return city.buildings.filter(func(b: Building) -> bool: return TownLogistics.is_field(b) and b.assigned_household_id >= 0)

# --- Who takes it up --------------------------------------------------------------------------------

static func get_heed(household: Household) -> float:
	return EconomyBalance.FIELDS_HEED + TownCompact.get_giving_lean(household)

static func follows(city: City, household_id: int) -> bool:
	return (city.common_fields.get("follows", {}) as Dictionary).has(household_id)

# Each family's choice this spring: {"follows": bool, "why"}. `seen` is how good the fields of those who
# took it up are, 0 when there are none yet; `keeps` when it did so last spring.
static func choose(household: Household, own_soil: float, seen: float, keeps: bool = false) -> Dictionary:
	if own_soil >= 0.0 and is_too_poor(household):
		return {"follows": false, "why": "poor"}
	if keeps or get_heed(household) >= 0.0:
		return {"follows": true, "why": "keeps" if keeps else "heeds"}
	if own_soil >= 0.0 and seen >= own_soil + EconomyBalance.FIELDS_SEEN_BETTER:
		return {"follows": true, "why": "saw"}
	return {"follows": false, "why": "won't"}

static func is_too_poor(household: Household) -> bool:
	return household.short_days_this_month > 0 or household.severe_hunger_months > 0

static func get_soil_by_family(city: City) -> Dictionary:
	var soil: Dictionary = {}
	for field: Building in get_fields(city):
		var here: float = city.land.get_soil_left(field.tile, field.size)
		soil[field.assigned_household_id] = minf(here, float(soil.get(field.assigned_household_id, 1.0)))
	return soil

# The first day of spring, before the sowing.
static func sow(city: City) -> void:
	var before: Dictionary = city.common_fields.get("follows", {})
	var soil: Dictionary = get_soil_by_family(city)
	var seen: float = 0.0
	var fields_seen: int = 0
	for id: int in soil:
		if before.has(id):
			seen += float(soil[id])
			fields_seen += 1
	seen = seen / float(fields_seen) if fields_seen > 0 else 0.0
	var now: Dictionary = {}
	var saw: Array[String] = []
	var poor: Array[String] = []
	for household: Household in city.households:
		var choice: Dictionary = choose(household, float(soil.get(household.id, -1.0)), seen, before.has(household.id))
		if bool(choice["follows"]):
			now[household.id] = true
			if choice["why"] == "saw" and not before.has(household.id):
				saw.append(city.get_household_label(household.id))
		elif choice["why"] == "poor":
			poor.append(city.get_household_label(household.id))
	city.common_fields["follows"] = now
	var lines: Array[String] = []
	if not saw.is_empty():
		lines.append("%s looked over the fence long enough, and sowed beans this spring." % list_names(saw))
	if not poor.is_empty():
		lines.append("%s sowed only grain, being too short of food to wait for better soil." % list_names(poor))
	if not lines.is_empty():
		city.common_fields["news"] = {"day": city.construction.day, "lines": lines}

static func list_names(names: Array[String]) -> String:
	if names.size() == 1:
		return names[0]
	if names.size() > 3:
		return "%s, %s and %d other families" % [names[0], names[1], names.size() - 2]
	return "%s and %s" % [", ".join(names.slice(0, -1)), names[-1]]

# --- What it does -----------------------------------------------------------------------------------

# A field partly in beans gives a little less food this year (TownLand.get_output_factor).
static func get_yield(city: City, field: Building) -> float:
	return EconomyBalance.BEANS_YIELD if is_set(city) and follows(city, field.assigned_household_id) else 1.0

# How fast a field tires against one cropped with grain every year (TownLand.advance_soil_month).
static func get_tiring(city: City, field: Building) -> float:
	return EconomyBalance.BEANS_TIRING if is_set(city) and follows(city, field.assigned_household_id) else 1.0

# How fast a field's soil comes back against bare land's: as far as there are hands enough to cart for all
# the fields that take it.
static func get_recovery(city: City, field: Building) -> float:
	if get_rule(city) != MUCK or not is_set(city) or not follows(city, field.assigned_household_id):
		return 1.0
	return 1.0 + (EconomyBalance.MUCK_RECOVERY_FACTOR - 1.0) * get_carted_part(city)

static func get_carted_part(city: City) -> float:
	var carters: int = (city.common_fields.get("follows", {}) as Dictionary).size()
	var fields: int = get_fields(city).filter(func(b: Building) -> bool: return follows(city, b.assigned_household_id)).size()
	return clampf(float(carters) * EconomyBalance.MUCK_FIELDS_PER_FAMILY / float(maxi(1, fields)), 0.0, 1.0)

# Whether a family is out carting today and does no other work (City.skips_work_today): after the days
# the woods may ask for.
static func is_carting(city: City, household: Household) -> bool:
	if get_rule(city) != MUCK or household == null or not follows(city, household.id):
		return false
	var day: int = city.get_day_of_year() - EconomyBalance.PLANTING_DAYS
	return day >= 1 and day <= EconomyBalance.MUCK_DAYS and is_on(city)

# TownLand.advance_day.
static func advance_day(city: City) -> void:
	if city.get_day_of_year() == 1 and is_set(city):
		sow(city)

# --- What the player does ---------------------------------------------------------------------------

static func act(city: City, option: Dictionary) -> void:
	if not is_on(city):
		return
	match str(option.get("do", "")):
		"rule":
			set_rule(city, str(option["rule"]))
		"later":
			city.common_fields["quiet"] = city.construction.day + EconomyBalance.WOODS_QUIET_DAYS

# It starts with the next spring's sowing: what stands in the fields stands.
static func set_rule(city: City, rule: String) -> void:
	if not RULES.has(rule) or rule == get_rule(city):
		return
	var from_grain: bool = get_rule(city) == GRAIN
	city.common_fields["rule"] = rule
	city.common_fields["since"] = city.construction.day
	if rule == GRAIN:
		city.common_fields.erase("follows")
	elif from_grain:
		city.settlement.record("common_fields", "The town took up a new way of working its fields")

# --- What the player reads --------------------------------------------------------------------------

static func get_mean_soil(city: City) -> float:
	var fields: Array[Building] = get_fields(city)
	if fields.is_empty():
		return 1.0
	var total: float = 0.0
	for field: Building in fields:
		total += city.land.get_soil_left(field.tile, field.size)
	return total / float(fields.size())

static func describe_soil(city: City) -> String:
	if get_fields(city).is_empty():
		return "No one works a field now."
	return "The fields give %d%% of what new land would." % roundi(100.0 * get_mean_soil(city))

static func get_rule_lines(city: City) -> Array:
	var willing: int = city.households.filter(func(h: Household) -> bool: return get_heed(h) >= 0.0 and not is_too_poor(h)).size()
	return [
		"Beans in turn: %d%% less food the first years, and more from about the fourth." % roundi(100.0 * (1.0 - EconomyBalance.BEANS_YIELD)),
		"Muck besides: the best soil of all, for %d days of every willing family's spring, whatever its trade." % EconomyBalance.MUCK_DAYS,
		"%d of %d families would take it up next spring. Others wait to see it work, and the hungry can't wait for it." % [willing, city.households.size()]]

static func get_rule_buttons(city: City) -> Array:
	return RULES.map(func(rule: String) -> Dictionary: return {"text": RULE_NAMES[rule], "toggle": true, "active": get_rule(city) == rule, "action": {"action": "common_fields", "do": "rule", "rule": rule}})

# The Planning page's card.
static func get_blocks(city: City) -> Array:
	if not is_on(city):
		return []
	var lines: Array = [describe_soil(city)] + get_rule_lines(city)
	if is_set(city):
		var fields: Array[Building] = get_fields(city)
		lines.insert(1, "%d of %d fields are worked the new way." % [fields.filter(func(b: Building) -> bool: return follows(city, b.assigned_household_id)).size(), fields.size()])
	return [{"kind": "card", "title": "The town's fields", "tag": RULE_NAMES[get_rule(city)].to_lower(), "lines": lines, "buttons": get_rule_buttons(city), "columns": 1}]

# Cards for Needs attention: {"title", "lines", "buttons", "alert"}.
static func get_cards(city: City) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	if not is_on(city):
		return cards
	var news: Dictionary = city.common_fields.get("news", {})
	if not news.is_empty() and city.construction.day - int(news["day"]) < EconomyBalance.CALL_NEWS_DAYS:
		cards.append({"title": "In the fields", "lines": (news["lines"] as Array).duplicate(), "buttons": [], "alert": false})
	if get_rule(city) != GRAIN or city.construction.day < int(city.common_fields.get("quiet", 0)):
		return cards
	if not get_fields(city).is_empty() and get_mean_soil(city) < EconomyBalance.FIELDS_WARN_SOIL:
		cards.append({"title": "The fields are wearing out", "lines": [describe_soil(city), "Grain every year takes more than the land puts back."] + get_rule_lines(city), "buttons": [
			{"text": RULE_NAMES[BEANS], "action": {"action": "common_fields", "do": "rule", "rule": BEANS}},
			{"text": RULE_NAMES[MUCK], "action": {"action": "common_fields", "do": "rule", "rule": MUCK}},
			{"text": "Grain, for now", "action": {"action": "common_fields", "do": "later"}}], "alert": false})
	return cards
