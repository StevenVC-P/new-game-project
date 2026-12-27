class_name GreatWorks
extends RefCounted

# The few things a town raises to last (docs/LAWS.md, Great works; numbers in EconomyBalance, Great works). Families
# build everything of their own. These belong to everyone, so the player says what is raised, and in which quarter.
#
# - One at a time. It is paid for month by month out of the quarters' common chest: stone, timber, tools, and food for
#   those who work on it. A lean chest means it stands half built for years, and everyone walks past it.
# - It costs the same whoever builds it, so a town of a thousand begins what its grandchildren finish.
# - What it does is done for the side it stands on, or for the whole town. Where it stands decides which.
# - A family of builders has the raising of it, and it carries their name.
#
# On City.works, {} when off: {"list": [{"id", "quarter", "side", "begun", "done" (day, -1), "given": {good: amount},
# "master", "name", "lean" (months it got nothing)}], "plan": id or "", "asked": day the town last asked for one}.

const WORKS: Dictionary = {
	"conduit": {"name": "conduit", "side": true, "does": {"fever": 0.4}, "cost": {"stone_blocks": 5000, "wood": 1500, "tools": 200, "food": 30000}, "years": 5,
		"means": "Clean water from the hills runs in every street on that side. Fever comes there less than half as often.",
		"felt": {"water": 0.3, "hearth_proud": 0.2, "town_loving": 0.2, "charitable": 0.2, "pragmatic": 0.2, "simple_living": -0.2, "old_ways": -0.2}},
	"bridge": {"name": "bridge", "side": true, "river": true, "crosses": true, "does": {"haul": 0.55, "ground": 1.4}, "cost": {"stone_blocks": 4000, "wood": 3000, "tools": 200, "food": 25000}, "years": 4,
		"means": "The far bank opens to the plough, and carts come home in half the time on that side.",
		"felt": {"road": 0.4, "coin_minded": 0.2, "daring": 0.2, "cosmopolitan": 0.2, "industrious": 0.1, "insular": -0.3}},
	"walls": {"name": "walls", "side": false, "does": {}, "cost": {"stone_blocks": 14000, "wood": 3000, "tools": 500, "food": 60000}, "years": 10,
		"means": "They go round the old town and every quarter that stands today. Raiders and armies break on them. What is built later lies outside.",
		"felt": {"defenders": 0.5, "cautious": 0.3, "shield": 0.3, "martial": 0.2, "insular": 0.2, "peaceable": -0.1, "open_country": -0.3, "free_spirited": -0.2}},
	"shrine": {"name": "great shrine", "side": false, "does": {"ease": 1.3, "arrivals": 1.25}, "cost": {"stone_blocks": 10000, "wood": 4000, "tools": 400, "food": 50000}, "years": 12,
		"means": "People bear hard times better in its shadow, and pilgrims come, and some stay.",
		"felt": {"devout": 0.6, "ancestral": 0.3, "monument_makers": 0.5, "festive": 0.2, "proud": 0.2, "worldly": -0.5, "austere": -0.2, "thrifty": -0.2}},
	"granary": {"name": "great granary", "side": false, "does": {"spoils": 0.35}, "cost": {"stone_blocks": 3500, "wood": 3500, "tools": 200, "food": 20000}, "years": 3,
		"means": "Grain keeps three times as long in it, for every home that stores there.",
		"felt": {"common_stores": 0.5, "cautious": 0.3, "thrifty": 0.3, "sharing": 0.2, "soil": 0.2, "private_holdings": -0.3, "lavish": -0.1}},
	"college": {"name": "college", "side": false, "does": {"learning": 2.0, "wares": 1.12}, "cost": {"stone_blocks": 6000, "wood": 3000, "tools": 300, "food": 40000}, "years": 6,
		"means": "The young learn their work twice as fast, and what the crafts make is finer.",
		"felt": {"lettered": 0.6, "curious": 0.4, "teachers": 0.4, "word": 0.4, "reformist": 0.2, "hands_on": -0.4, "traditionalist": -0.2}},
	"quay": {"name": "quay", "side": true, "river": true, "does": {"haul": 0.7, "arrivals": 1.15}, "cost": {"stone_blocks": 3500, "wood": 5000, "tools": 200, "food": 25000}, "years": 4,
		"means": "Boats land what that side grows at the town's door, and bring strangers with it.",
		"felt": {"water": 0.4, "coin_minded": 0.3, "cosmopolitan": 0.3, "road": 0.2, "insular": -0.4, "old_ways": -0.1}},
}

static func is_on(city: City) -> bool:
	return not city.works.is_empty()

static func turn_on(city: City) -> void:
	if not is_on(city):
		city.works = {"list": [], "plan": "", "asked": -1}

static func get_list(city: City) -> Array:
	return city.works.get("list", [])

static func is_done(work: Dictionary) -> bool:
	return int(work["done"]) >= 0

static func get_underway(city: City) -> Dictionary:
	for work: Dictionary in get_list(city):
		if not is_done(work):
			return work
	return {}

# What the finished works do to one thing: those for the whole town, and those that stand on `side`.
static func get_factor(city: City, what: String, side: String = "") -> float:
	var factor: float = 1.0
	for work: Dictionary in get_list(city):
		var kind: Dictionary = WORKS[work["id"]]
		if is_done(work) and (kind["does"] as Dictionary).has(what) and (not bool(kind["side"]) or side == work["side"] or side == "" and what == "arrivals"):
			factor *= float(kind["does"][what])
	return factor

# Fighters' worth of guard in the walls.
static func get_guard(city: City) -> int:
	return EconomyBalance.WORK_WALLS_GUARD if get_list(city).any(func(work: Dictionary) -> bool: return work["id"] == "walls" and is_done(work)) else 0

# --- What may be raised, and where -------------------------------------------------------------------------------------

static func is_open(city: City) -> bool:
	return is_on(city) and TownQuarters.is_open(city) and city.settlement.stage >= SettlementStage.TOWN

# A sea or a lake can be landed on, but not bridged. A town without its land made (a simulation of quarters alone) may.
static func can_be_crossed(city: City) -> bool:
	return city.local_map.is_empty() or city.local_map.any(func(row: Array) -> bool: return row.any(func(tile: Dictionary) -> bool: return str(tile.get("water_kind", "")) == "river"))

# The quarters a work could stand in. One that serves a side is raised once on each.
static func get_places(city: City, id: String) -> Array[Dictionary]:
	var places: Array[Dictionary] = []
	var kind: Dictionary = WORKS[id]
	if bool(kind.get("crosses", false)) and not can_be_crossed(city):
		return places
	for quarter: Dictionary in TownQuarters.get_list(city):
		var side: String = quarter["side"]
		if bool(kind.get("river", false)) and not bool(TownQuarters.get_ground(city, side)["river"]):
			continue
		if get_list(city).any(func(work: Dictionary) -> bool: return work["id"] == id and (not bool(kind["side"]) or work["side"] == side) or int(work["quarter"]) == int(quarter["id"])):
			continue
		places.append(quarter)
	return places

static func get_choices(city: City) -> Array[String]:
	var found: Array[String] = []
	if is_open(city) and get_underway(city).is_empty():
		for id: String in WORKS:
			if not get_places(city, id).is_empty():
				found.append(id)
	return found

static func get_support(city: City, id: String) -> float:
	return TownLaws.get_feeling(city, WORKS[id]["felt"])

static func begin(city: City, id: String, quarter_id: int) -> bool:
	if not get_choices(city).has(id):
		return false
	for quarter: Dictionary in get_places(city, id):
		if int(quarter["id"]) != quarter_id:
			continue
		var master: Household = choose_master(city)
		var title: String = "the %s" % WORKS[id]["name"] if master == null else "the %s %s" % [FamilyNames.get_lineage(city, master), WORKS[id]["name"]]
		get_list(city).append({"id": id, "quarter": quarter_id, "side": quarter["side"], "begun": city.construction.day, "done": -1, "given": {}, "master": -1 if master == null else master.id, "name": title, "lean": 0})
		if id == "walls":
			get_list(city)[-1]["round"] = TownQuarters.get_list(city).map(func(one: Dictionary) -> int: return int(one["id"]))
		city.works["plan"] = ""
		city.works["asked"] = city.construction.day
		city.settlement.record("work_%s_%d" % [id, city.construction.day], "The first stone of %s was laid in %s" % [title, quarter["name"]])
		TownLaws.feel_as(city, WORKS[id]["felt"], EconomyBalance.WORK_FELT, "a great work begun")
		return true
	return false

# The best builders among the families of the old town.
static func choose_master(city: City) -> Household:
	var best: Household = null
	var most: float = -INF
	for household: Household in city.households:
		var skill: float = float(household.standing) * 0.1
		for craft: String in EconomyBalance.WORK_BUILDERS:
			skill = maxf(skill, float(household.proficiency.get(craft, 0.0)) * 2.0 + float(household.standing) * 0.1)
		if skill > most:
			best = household
			most = skill
	return best

# --- Raising it -----------------------------------------------------------------------------------------------------------

# Once a month, out of what is in the chest. Food comes last: the hungry are fed from the same chest.
static func advance_month(city: City) -> void:
	if not is_on(city):
		return
	var work: Dictionary = get_underway(city)
	if work.is_empty():
		return
	var chest: Dictionary = city.quarters["chest"]
	var cost: Dictionary = WORKS[work["id"]]["cost"]
	var months: float = float(WORKS[work["id"]]["years"]) * 12.0
	var least: float = 1.0
	for good: String in cost:
		var given: float = float((work["given"] as Dictionary).get(good, 0.0))
		var kept: float = get_reserve(city) if good == "food" else 0.0
		var share: float = clampf(minf(float(cost[good]) / months, float(cost[good]) - given), 0.0, maxf(0.0, float(chest.get(good, 0.0)) - kept))
		chest[good] = float(chest.get(good, 0.0)) - share
		work["given"][good] = given + share
		least = minf(least, (given + share) / float(cost[good]))
		if share <= 0.0 and given < float(cost[good]):
			work["lean"] = int(work["lean"]) + 1
	if least >= 0.9999:
		finish(city, work)

# A month's bread for one family in ten.
static func get_reserve(city: City) -> float:
	return float(TownQuarters.get_people(city)) * float(Calendar.DAYS_PER_MONTH) / float(City.FOOD_PER_POPULATION_DIVISOR) * 0.1

static func get_progress(work: Dictionary) -> float:
	var cost: Dictionary = WORKS[work["id"]]["cost"]
	var sum: float = 0.0
	for good: String in cost:
		sum += clampf(float((work["given"] as Dictionary).get(good, 0.0)) / float(cost[good]), 0.0, 1.0)
	return 1.0 if is_done(work) else sum / cost.size()

static func finish(city: City, work: Dictionary) -> void:
	work["done"] = city.construction.day
	var years: int = maxi(1, (city.construction.day - int(work["begun"])) / Calendar.DAYS_PER_YEAR)
	city.settlement.record("work_done_%s_%d" % [work["id"], city.construction.day], "%s was finished, %d years in the building" % [str(work["name"]).left(1).to_upper() + str(work["name"]).substr(1), years])
	TownLaws.feel_as(city, WORKS[work["id"]]["felt"], EconomyBalance.WORK_FELT * 1.5, "a great work finished", 0.1)

static func act(city: City, option: Dictionary) -> void:
	if not is_on(city):
		return
	match str(option.get("do", "")):
		"plan": city.works["plan"] = str(option.get("work", "")) if get_choices(city).has(str(option.get("work", ""))) else ""
		"begin": begin(city, str(option.get("work", "")), int(option.get("quarter", 0)))
		"later":
			city.works["plan"] = ""
			city.works["asked"] = city.construction.day

# What a leader who asks everyone would raise, and where the most people would have the good of it. [] for nothing.
static func get_best(city: City, beliefs: Dictionary = {}) -> Array:
	var best: String = ""
	var most: float = 0.0
	for id: String in get_choices(city):
		var support: float = get_support(city, id) + EconomyBalance.WORK_USE * get_use(city, id) + TownRule.will(beliefs, WORKS[id]["felt"])
		if support > most:
			best = id
			most = support
	if best == "":
		return []
	var places: Array[Dictionary] = get_places(city, best)
	places.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return count_served(city, best, a) > count_served(city, best, b) if count_served(city, best, a) != count_served(city, best, b) else int(a["id"]) < int(b["id"]))
	return [best, int(places[0]["id"])]

# How far the town's troubles ask for it, 0 to 1.
static func get_use(city: City, id: String) -> float:
	match id:
		"conduit": return clampf(float(QuarterTroubles.get_ill(city).size()) / TownQuarters.get_list(city).size() * 3.0, 0.0, 1.0)
		"granary": return clampf(float((city.quarters.get("last", {}) as Dictionary).get("spoiled", 0.0)) / maxf(1.0, float(((city.quarters.get("last", {}) as Dictionary).get("used", {}) as Dictionary).get("food", 0.0))) * 5.0, 0.0, 1.0)
		"bridge", "quay": return 0.5
	return 0.25

static func count_served(city: City, id: String, quarter: Dictionary) -> int:
	var served: int = 0
	for other: Dictionary in TownQuarters.get_list(city):
		if not bool(WORKS[id]["side"]) and other == quarter or bool(WORKS[id]["side"]) and other["side"] == quarter["side"]:
			served += int(TownQuarters.count_quarter(other)["people"])
	return served

# --- What the player reads ------------------------------------------------------------------------------------------------------

static func describe_cost(city: City, id: String) -> String:
	var parts: PackedStringArray = []
	for good: String in ["stone_blocks", "wood", "tools", "food"]:
		parts.append("%s %s" % [str(WORKS[id]["cost"][good]), good.replace("_", " ")])
	return "%s, over %d years at the least" % [", ".join(parts), int(WORKS[id]["years"])]

static func describe_support(city: City, id: String) -> String:
	var support: float = get_support(city, id)
	return "Most would be glad of it." if support >= 0.12 else "More would have it than not." if support >= 0.03 else "Few care either way." if support > -0.03 else "More would rather not."

static func get_choice_buttons(city: City, most: int) -> Array:
	var choices: Array[String] = get_choices(city)
	choices.sort_custom(func(a: String, b: String) -> bool: return get_support(city, a) > get_support(city, b))
	var buttons: Array = []
	for id: String in choices.slice(0, most):
		buttons.append({"text": "Raise a %s" % WORKS[id]["name"] if id != "walls" else "Raise walls", "detail": "%s %s Costs %s." % [WORKS[id]["means"], describe_support(city, id), describe_cost(city, id)], "action": {"action": "works", "do": "plan", "work": id}})
	return buttons

static func get_place_card(city: City) -> Dictionary:
	var id: String = city.works["plan"]
	var buttons: Array = []
	for quarter: Dictionary in get_places(city, id).slice(-8):
		var served: String = "%d people live on that side" % count_served(city, id, quarter) if bool(WORKS[id]["side"]) else "%d people live there" % count_served(city, id, quarter)
		buttons.append({"text": "In %s, %s of the town" % [quarter["name"], TownQuarters.SIDE_NAMES[quarter["side"]]], "detail": served, "action": {"action": "works", "do": "begin", "work": id, "quarter": int(quarter["id"])}})
	buttons.append({"text": "Not after all", "action": {"action": "works", "do": "later"}})
	return {"kind": "card", "title": "Where should the %s stand?" % WORKS[id]["name"], "lines": [WORKS[id]["means"], "Once the first stone is laid it can't be moved."], "buttons": buttons}

# On the Overview: once in a while, when the chest could begin one and nothing is being raised.
static func get_notices(city: City) -> Array[Dictionary]:
	if not is_on(city):
		return []
	if str(city.works["plan"]) != "" and not get_choices(city).is_empty():
		return [get_place_card(city).merged({"priority": 70})]
	if get_choices(city).is_empty() or int(city.works["asked"]) >= 0 and city.construction.day - int(city.works["asked"]) < EconomyBalance.WORK_GAP_DAYS:
		return []
	if float((city.quarters["chest"] as Dictionary).get("stone_blocks", 0.0)) < EconomyBalance.WORK_STONE_FIRST:
		return []
	var buttons: Array = get_choice_buttons(city, 3)
	buttons.append({"text": "Not in our time", "detail": "All of them are on the Community page.", "action": {"action": "works", "do": "later"}})
	return [{"kind": "card", "priority": 58, "title": "Stone enough for something that lasts", "lines": ["The common chest holds more than people need. They ask what the town will be known for."], "buttons": buttons}]

static func get_blocks(city: City) -> Array:
	if not is_open(city) and get_list(city).is_empty():
		return []
	var blocks: Array = [{"kind": "heading", "text": "Great works"}]
	for work: Dictionary in get_list(city):
		var title: String = str(work["name"]).left(1).to_upper() + str(work["name"]).substr(1)
		if is_done(work):
			blocks.append({"kind": "card", "title": title, "tag": "%d years old" % ((city.construction.day - int(work["done"])) / Calendar.DAYS_PER_YEAR), "lines": [WORKS[work["id"]]["means"]]})
			continue
		var lines: Array = []
		for good: String in WORKS[work["id"]]["cost"]:
			if float((work["given"] as Dictionary).get(good, 0.0)) < float(WORKS[work["id"]]["cost"][good]) and float((city.quarters["chest"] as Dictionary).get(good, 0.0)) <= (get_reserve(city) if good == "food" else 0.0):
				lines.append("The chest is out of %s, and the masons wait." % good.replace("_", " "))
		if lines.is_empty():
			lines.append("The work goes on, paid for from the common chest.")
		blocks.append({"kind": "card", "title": title, "tag": "%d%% built" % floori(get_progress(work) * 100.0), "lines": lines})
	if str(city.works["plan"]) != "" and not get_choices(city).is_empty():
		blocks.append(get_place_card(city))
	elif get_underway(city).is_empty():
		var buttons: Array = get_choice_buttons(city, WORKS.size())
		if not buttons.is_empty():
			blocks.append({"kind": "card", "title": "Something that lasts", "lines": ["One at a time, out of the quarters' common chest. It carries the name of the family that raises it."], "buttons": buttons})
	return blocks
