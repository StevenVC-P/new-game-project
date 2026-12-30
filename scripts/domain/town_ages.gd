class_name TownAges
extends RefCounted

# How far one of the player's towns has come, and through which of its families (docs/AGES.md; the world's side is
# WorldAges). A town under a crown is drawn up toward what its crown knows, the more the nearer it lies to the capital. One of
# no crown begins at the bottom and climbs by what its own families do and what its trade shows it, which can take it past
# any crown in what it lives by.
#
# - Each way is practised by families: hands skilled in a craft, goods sold to other towns, fighters, and what is kept and
#   passed on (a Speaker, a sworn charter, stones that can be read, ways of a craft, a master teaching).
# - One family carries each way, the best at it. If its house also leads the town in that (HouseInfluence) it counts for more.
#   When it is gone the way is carried by the next, or by no one, and slips.
# - Each year the town's part is written down for its crown (WorldAges.TAUGHT), so the player's families can bring a whole
#   crown into an age. A town it trades with learns from it, crown or no crown.
#
# Kept in City.product_lines["ages"]: "knows" and "roots" {way: how far, and how far over generations}, "rungs" {way: 0-3}, "by" {way: {"id", "line", "name", "strength"}},
# "practice" {way: 0-1}, "crown" ({"id", "name", "knows", "age", "way", "near"}, the town's own or, for a free one, the nearest: "own" says
# which) "met" {way: {"town", "far"}}, the best it trades with,
# and "learn" {way: [towns of the world that have it from here]}.

const PART: String = "ages"
const KEY: String = "ages"
const SPHERES: Dictionary = {WorldAges.MAKING: HouseInfluence.TRADE, WorldAges.TRADING: HouseInfluence.TRADE, WorldAges.ARMS: HouseInfluence.ARMS, WorldAges.LEARNING: HouseInfluence.BELIEFS}
const EFFECTS: Dictionary = {
	WorldAges.MAKING: "Craft families make more in a day.",
	WorldAges.TRADING: "Traders come more often.",
	WorldAges.ARMS: "Fighters hold the line longer.",
	WorldAges.LEARNING: "Everyone learns a trade faster.",
}
const NOTES: Dictionary = {
	WorldAges.MAKING: "families skilled in a craft", WorldAges.TRADING: "goods sold to and bought from other towns",
	WorldAges.ARMS: "families who can fight", WorldAges.LEARNING: "a Speaker, a sworn charter, stones, ways and masters that pass things on",
}

static func is_on(city: City) -> bool:
	return WholeWorld.has_part(city, PART)

static func get_state(city: City) -> Dictionary:
	return city.product_lines.get(KEY, {})

static func get_knows(city: City, way: String) -> float:
	return float((get_state(city).get("knows", {}) as Dictionary).get(way, 0.0)) if city != null and is_on(city) else 0.0

# --- The month (HouseholdMigration) -----------------------------------------------------------------------------------

static func advance_month(city: City) -> void:
	if not is_on(city) or city.households.is_empty():
		return
	var state: Dictionary = city.product_lines.get_or_add(KEY, {"knows": {}, "roots": {}, "rungs": {}, "by": {}, "practice": {}, "crown": {}, "met": {}})
	var people: float = float(TownQuarters.get_town_people(city))
	var crown: Dictionary = state["crown"]
	for way: String in WorldAges.WAYS:
		var found: Dictionary = read(city, way)
		var passed: String = pass_on(city, state, way, found["by"])
		state["practice"][way] = found["practice"]
		var target: float = WorldAges.get_target(people, float(found["practice"]) * (1.0 + EconomyBalance.AGE_LEARNING_HELPS * float(state["knows"].get(WorldAges.LEARNING, 0.0))), float((found["by"] as Dictionary).get("strength", 0.0)), float((state["roots"] as Dictionary).get(way, 0.0)))
		target += EconomyBalance.AGE_OWN_HANDS * float(found["practice"]) * float((found["by"] as Dictionary).get("strength", 0.0))
		if bool(crown.get("own", false)):
			target = maxf(target, lerpf(target, float(crown["knows"].get(way, 0.0)), EconomyBalance.AGE_FROM_CROWN * float(crown["near"])))
		var met: Dictionary = (state["met"] as Dictionary).get(way, {})
		if not met.is_empty():
			target = maxf(target, lerpf(target, float(met["far"]), EconomyBalance.AGE_FROM_TRADE))
		state["knows"][way] = WorldAges.move(float(state["knows"].get(way, 0.0)), target, EconomyBalance.AGE_OWN_PACE / 12.0)
		state["roots"][way] = WorldAges.take_root(float(state["roots"].get(way, 0.0)), state["knows"][way], 1.0 / 12.0)
		climb(city, state, way, passed)

# Who carries a way now. Returns the name of the one who did before, if it is someone new.
static func pass_on(_city: City, state: Dictionary, way: String, by: Dictionary) -> String:
	var before: Dictionary = (state["by"] as Dictionary).get(way, {})
	state["by"][way] = by
	return str(before["name"]) if not before.is_empty() and int(before["line"]) != int(by.get("line", -1)) else ""

static func climb(city: City, state: Dictionary, way: String, before: String) -> void:
	var was: int = int((state["rungs"] as Dictionary).get(way, 0))
	var rung: int = WorldAges.get_rung(float(state["knows"][way]), was)
	if rung == was:
		return
	state["rungs"][way] = rung
	var name: String = WorldAges.name_age(way, maxi(rung, was)).trim_prefix("the ")
	var by: String = str((state["by"][way] as Dictionary).get("name", ""))
	var key: String = "%s%s_%d_%d" % ["age_" if rung > was else "age_over_", way, maxi(rung, was), city.construction.day]
	if rung > was:
		city.settlement.record(key, "The town came into the %s%s" % [name, ", with %s before the rest" % by if by != "" else ""])
	else:
		city.settlement.record(key, "The %s was over here%s" % [name, ". It had gone with %s" % before if before != "" else ""])

# --- What its families do ----------------------------------------------------------------------------------------------

# {"practice": 0-1, "by": {the family who carries it}} for one way.
static func read(city: City, way: String) -> Dictionary:
	var families: float = float(city.households.size())
	match way:
		WorldAges.MAKING:
			return weigh(city, way, get_craft, families * EconomyBalance.AGE_CRAFT_PART)
		WorldAges.ARMS:
			return weigh(city, way, HouseInfluence.get_fighting, families * EconomyBalance.AGE_ARMS_PART)
		WorldAges.TRADING:
			var found: Dictionary = weigh(city, way, HouseInfluence.get_worth, 1.0)
			found["practice"] = clampf(get_dealt(city) / (families * EconomyBalance.AGE_TRADE_FULL), 0.0, 1.0)
			if float(found["practice"]) <= 0.0:
				found["by"] = {}
			return found
	var speaker: Household = TownRegard.get_speaker(city)
	var kept: float = (0.25 if speaker != null else 0.0) + (0.25 if TownCharter.is_on(city) and TownCharter.is_sworn(city) else 0.0)
	kept += 0.1 * minf(3.0, float(TownMonuments.get_standing(city).size())) + 0.1 * minf(2.0, float(CraftWays.get_ways(city).size())) + (0.2 if TownMasters.get_master(city) != null else 0.0)
	return {"practice": minf(1.0, kept), "by": name_carrier(city, way, speaker, 0.5) if speaker != null else {}}

# Every family by one measure: how much of it the town does, and who does the most.
static func weigh(city: City, way: String, measure: Callable, full: float) -> Dictionary:
	var best: Household = null
	var most: float = 0.0
	var sum: float = 0.0
	for household: Household in city.households:
		var level: float = measure.call(household)
		sum += level
		if level > most:
			most = level
			best = household
	return {"practice": clampf(sum / maxf(1.0, full), 0.0, 1.0), "by": name_carrier(city, way, best, 0.5 * clampf(most, 0.0, 1.0)) if best != null and most >= EconomyBalance.AGE_CARRIES_FROM else {}}

static func get_craft(household: Household) -> float:
	return TownMasters.CRAFTS.reduce(func(best: float, craft: String) -> float: return maxf(best, float(household.proficiency.get(craft, 0.0))), 0.0)

static func name_carrier(city: City, way: String, household: Household, strength: float) -> Dictionary:
	var line: int = city.get_lineage_origin_id(household)
	var lead: Dictionary = HouseInfluence.get_lead(city, SPHERES[way])
	var leads: bool = int(lead.get("line", -1)) == line
	return {"id": household.id, "line": line, "name": GreatFamilies.name_line(city, line), "strength": minf(1.0, strength + (0.5 * float(lead["strength"]) if leads else 0.0)), "leads": leads}

# What went to other towns and came from them in the last full year, or this one if it is already more, in food's worth.
static func get_dealt(city: City) -> float:
	var front: Dictionary = city.defense.front
	var sums: Dictionary = {}
	for key: String in front.get(TradeWake.DEALT, {}):
		var year: int = int(key.get_slice(":", 0))
		if year >= int(front.get("year", 0)) - 1:
			for trade: String in front[TradeWake.DEALT][key]:
				sums[year] = float(sums.get(year, 0.0)) + absf(float(front[TradeWake.DEALT][key][trade]))
	return sums.values().reduce(func(most: float, sum: float) -> float: return maxf(most, sum), 0.0)

# --- Between the town and the world (TownFront) --------------------------------------------------------------------------

# As a year opens: from when ages count, and what the town brings its crown in this one. Written once a year, for the
# world's history must come out the same each time it is told: ages first count from a year none of whose wars are told yet,
# and a town is known by its place too, for the player may give two the same name.
static func note(city: City, year: int, month: int) -> void:
	if not is_on(city):
		return
	var front: Dictionary = city.defense.front
	if not front.has(WorldAges.SINCE):
		front[WorldAges.SINCE] = year if month == 1 else year + 1
	var crown: int = int(city.nation.get("id", -1))
	var state: Dictionary = get_state(city)
	var taught: Dictionary = front.get_or_add(WorldAges.TAUGHT, {})
	if state.is_empty() or taught.keys().any(func(key: String) -> bool: return int(key.get_slice(":", 0)) == year):
		return
	var part: Dictionary = {"people": TownQuarters.get_town_people(city), "knows": {}, "houses": {}, "met": get_met(city)}
	for way: String in WorldAges.WAYS:
		part["knows"][way] = snappedf(float(state["knows"].get(way, 0.0)), 0.001)
		var by: Dictionary = (state["by"] as Dictionary).get(way, {})
		if not by.is_empty():
			part["houses"][way] = FamilyNames.pick(FamilyNames.LINEAGES, city, int(by["line"]), "lineage")
	taught["%d:%d:%s:%d,%d" % [year, crown, get_told_name(city), city.global_site.x, city.global_site.y]] = part

# Its name as the facts carry it, whose parts a colon keeps apart.
static func get_told_name(city: City) -> String:
	return city.name.replace(":", " ")

# The world's towns it bought from or sold to, this year or last.
static func get_met(city: City) -> Array:
	var met: Array = []
	for key: String in city.defense.front.get(TradeWake.DEALT, {}):
		var id: int = int(key.get_slice(":", 1))
		if int(key.get_slice(":", 0)) >= int(city.defense.front.get("year", 0)) - 1 and not met.has(id):
			met.append(id)
	met.sort()
	return met

static func add_taught(facts: Dictionary, part: Dictionary) -> void:
	if part.has(WorldAges.SINCE):
		facts[WorldAges.SINCE] = mini(int(facts.get(WorldAges.SINCE, part[WorldAges.SINCE])), int(part[WorldAges.SINCE]))
	(facts.get_or_add(WorldAges.TAUGHT, {}) as Dictionary).merge(part.get(WorldAges.TAUGHT, {}))

# What a year brings: how far its crown has come, or for a free town the crown nearest to it, and the most it can learn from
# those it trades with.
static func hear(city: City, world: WorldMapData, state: Dictionary, position: Vector2) -> void:
	if not is_on(city) or not state.has("ages") or get_state(city).is_empty():
		return
	var own: Dictionary = get_state(city)
	var id: int = int(city.nation.get("id", -1))
	var near: float = 0.0
	for kingdom: WorldMapData.Kingdom in world.kingdoms:
		var capital: WorldMapData.Settlement = world.get_settlement(kingdom.capital_settlement_id)
		var close: float = lerpf(1.0, EconomyBalance.AGE_FAR, clampf(world.wrapped_distance(position, capital.position) / EconomyBalance.AGE_FAR_AWAY, 0.0, 1.0)) if capital != null else 1.0
		if kingdom.id == id or (int(city.nation.get("id", -1)) < 0 and close > near and WorldAges.get_age(state, kingdom.id).size() > 0):
			id = kingdom.id
			near = close
	var age: Dictionary = WorldAges.get_age(state, id)
	var is_own: bool = int(city.nation.get("id", -1)) == id and id >= 0
	own["crown"] = {} if age.is_empty() else {"id": id, "own": is_own, "name": world.get_kingdom(id).name, "knows": (age["knows"] as Dictionary).duplicate(), "age": WorldAges.name_of(age), "by": WorldAges.name_makers((age["by"] as Dictionary).get(age["way"], {})), "near": near}
	own["met"] = {}
	own["learn"] = {}
	for there: Dictionary in state["towns"].values():
		for way: String in there.get("shown", {}):
			if there["shown"][way]["town"] == get_told_name(city) and int(there["shown"][way]["until"]) > int(city.defense.front["year"]):
				(own["learn"].get_or_add(way, []) as Array).append(there["name"])
	var met_ids: Array = get_met(city)
	for town: Dictionary in NationTrade.get_towns(city):
		var there: Dictionary = (state["towns"] as Dictionary).get(int(town["id"]), {})
		if not met_ids.has(int(town["id"])) or not there.has("knows"):
			continue
		for way: String in WorldAges.WAYS:
			if float(there["knows"][way]) > float((own["met"].get(way, {}) as Dictionary).get("far", 0.0)):
				own["met"][way] = {"town": there["name"], "far": float(there["knows"][way])}

# --- What it does --------------------------------------------------------------------------------------------------------

static func get_output_factor(city: City, building_type: String) -> float:
	return 1.0 + EconomyBalance.AGE_OUTPUT * get_knows(city, WorldAges.MAKING) if TownMasters.CRAFTS.has(building_type) else 1.0

static func get_learning(city: City) -> float:
	return 1.0 + EconomyBalance.AGE_TEACHES * get_knows(city, WorldAges.LEARNING)

static func get_trader_wait(city: City) -> float:
	return 1.0 - EconomyBalance.AGE_TRADERS * get_knows(city, WorldAges.TRADING)

static func get_steadiness(city: City) -> float:
	return EconomyBalance.AGE_STEADIES * get_knows(city, WorldAges.ARMS)

# --- What the player reads ---------------------------------------------------------------------------------------------------

static func get_blocks(city: City) -> Array:
	var state: Dictionary = get_state(city)
	if not is_on(city) or state.is_empty():
		return []
	return [{"kind": "heading", "text": "How far the town has come", "note": name_furthest(state)}, get_card(city)]

# The age of the way the town is furthest in, "" before its first.
static func name_furthest(state: Dictionary) -> String:
	var best: String = ""
	for way: String in state["rungs"]:
		if int(state["rungs"][way]) > 0 and (best == "" or float(state["knows"][way]) > float(state["knows"][best])):
			best = way
	return WorldAges.name_age(best, int(state["rungs"][best])).trim_prefix("the ") if best != "" else ""

static func get_card(city: City) -> Dictionary:
	var state: Dictionary = get_state(city)
	var crown: Dictionary = state["crown"]
	var lines: Array = []
	if crown.is_empty():
		lines.append("No crown is near enough to be measured against.")
	elif bool(crown["own"]) and crown["age"] == WorldAges.FIRST:
		lines.append("%s has come to no age yet. The town knows what it does and learns from it." % crown["name"])
	elif bool(crown["own"]):
		lines.append("%s is in %s%s. The town learns from it%s." % [crown["name"], crown["age"], ", through " + str(crown["by"]) if str(crown["by"]) != "" else "", "" if float(crown["near"]) >= 0.7 else ", slowly, so far from the capital"])
	else:
		lines.append("Of no crown, the town climbs by what its own families do. %s, the nearest, %s." % [crown["name"], ("is in %s. Under it the town would learn faster, and owe it dues and soldiers" % crown["age"]) if has_more(city, crown) else "has nothing to teach it"])
	var shares: Array = []
	for way: String in WorldAges.WAYS:
		var far: float = float(state["knows"].get(way, 0.0))
		var rung: int = int(state["rungs"].get(way, 0))
		shares.append({"label": WorldAges.WAY_NAMES[way], "part": clampf(far / float(EconomyBalance.AGE_RUNGS[mini(rung, 2)]), 0.0, 1.0), "value": ("%s" if rung > 0 else "toward %s") % WorldAges.name_age(way, maxi(1, rung)).trim_prefix("the age of "), "trend": 0})
		lines.append(describe_way(city, way))
	return {"kind": "card", "title": "Ages", "lines": lines, "shares": shares, "muted": ["Each line fills toward its next age.", "A way comes on with the families who live by it and the size of the town, and slips when they are gone."]}

# Whether a crown is well ahead of the town in anything.
static func has_more(city: City, crown: Dictionary) -> bool:
	return WorldAges.WAYS.any(func(way: String) -> bool: return float(crown["knows"].get(way, 0.0)) > get_knows(city, way) + EconomyBalance.AGE_APART)

# "Making: the Hales carry it. Craft families make more in a day. Next, the age of guilds: more families skilled in a craft."
static func describe_way(city: City, way: String) -> String:
	var state: Dictionary = get_state(city)
	var by: Dictionary = (state["by"] as Dictionary).get(way, {})
	var said: String = "%s: %s." % [WorldAges.WAY_NAMES[way], "%s %s it" % [by["name"], "carry" if not str(by["name"]).begins_with("the ") or not str(by["name"]).ends_with("family") else "carries"] if not by.is_empty() else "no family carries it"]
	var met: Dictionary = (state["met"] as Dictionary).get(way, {})
	if not met.is_empty() and float(met["far"]) > float(state["knows"][way]) + EconomyBalance.AGE_APART:
		said += " Trade with %s shows the town more." % met["town"]
	var learn: Array = (state.get("learn", {}) as Dictionary).get(way, [])
	if not learn.is_empty():
		said += " %s it from here." % (learn[0] + " learns" if learn.size() == 1 else "%s and %s learn" % [learn[0], learn[1] if learn.size() == 2 else "%d other towns" % (learn.size() - 1)])
	if int(state["rungs"].get(way, 0)) > 0:
		said += " " + str(EFFECTS[way])
	if float(state["practice"].get(way, 0.0)) < 0.5:
		said += " It wants %s." % NOTES[way]
	return said
