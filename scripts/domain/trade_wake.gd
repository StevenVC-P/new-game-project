class_name TradeWake
extends RefCounted

# What the player's trade does to the towns it goes to, and what comes back of it (docs/FAMILY_TO_WORLD.md, FW1).
#
# Before, a deal moved a far town's price for some months and the town never knew. Now what each of the player's towns
# sent to a place in a year is one of the things that place lives by:
# - Food sent there is eaten there, and food bought there is food it hasn't got (feed).
# - Tools sold there are tools its own smiths don't sell. When enough of one's living has gone, a smith gives up (undo).
#
# What becomes of that smith is up to the ways of the people there (get_fate). Where trades are handed down no one lets it
# into another, and it takes to the road; where they look after their own the neighbours keep it; elsewhere it finds other
# work. One that takes to the road comes to the gate it was undone by, knowing whose tools did it, with its people's
# beliefs (take_next, settle_in). Before it comes to that, the smiths ask the player to hold the tools back (get_cards).
#
# The far towns' years are worked out again from what the player's towns did (WorldWars.replay), so a deal enters as a
# fact, kept in the town's front: "dealt" {"year:town": {good: units sent there less units taken}}. Beside it, on the
# front too: "plea" (what is being asked), "asked" {"town:good": year}, "held" {"town:good": the year it holds in} and
# "coming" [{town, name, good, counts, people, until}]. In the replay, on a town: "makers" {good: {all, gone, pressed}};
# on the state: "undone", last year's, [{year, town, good, fate, families}].

const PART: String = "trade_wake"
const DEALT: String = "dealt"
const PLEA: String = "plea"
const ASKED: String = "asked"
const HELD: String = "held"
const COMING: String = "coming"

const FOOD: String = "food"
# The goods whose makers this follows, and the work that makes them. One for now (FW1).
const MAKERS: Dictionary = {"tools": "toolmaker"}
const MAKER_NAMES: Dictionary = {"tools": ["toolmaker", "toolmakers"]}

# What becomes of a maker who gives up.
const LEFT: String = "left"
const KEPT: String = "kept"
const TURNED: String = "turned"
# The ways that decide it, of those a people is known by (WorldPeoples).
const HANDED_DOWN: Array[String] = ["traditionalist", "hierarchical", "clannish", "insular", "old_ways", "fathers_line", "mothers_line"]
const LOOKS_AFTER: Array[String] = ["charitable", "sharing", "common_stores"]

static func is_on(city: City) -> bool:
	return WholeWorld.has_part(city, PART)

# --- What was dealt -----------------------------------------------------------------------------------------------

# Units sent to a town, or taken from it (NationTrade.change_stock).
static func note(city: City, town: Dictionary, good: String, units: int) -> void:
	var front: Dictionary = city.defense.front
	if units == 0 or not (good == FOOD or MAKERS.has(good)) or not front.has("year") or not is_on(city):
		return
	var sent: Dictionary = (front.get_or_add(DEALT, {}) as Dictionary).get_or_add("%d:%d" % [int(front["year"]), int(town["id"])], {})
	sent[good] = int(sent.get(good, 0)) + units

static func get_sent(dealt: Dictionary, year: int, id: int, good: String) -> int:
	return int((dealt.get("%d:%d" % [year, id], {}) as Dictionary).get(good, 0))

# Several of the player's towns may have dealt with one place in a year (TownFront.add_part).
static func add_dealt(facts: Dictionary, part: Dictionary) -> void:
	for key: String in part.get(DEALT, {}):
		var sum: Dictionary = (facts.get_or_add(DEALT, {}) as Dictionary).get_or_add(key, {})
		for good: String in part[DEALT][key]:
			sum[good] = int(sum.get(good, 0)) + int(part[DEALT][key][good])

# --- The far town's year (WorldTowns.live_year) -------------------------------------------------------------------

static func is_lived_there(town: Dictionary) -> bool:
	return int(town["empty"]) < 0 and not town.has("lived")

# Before a town eats: what came to it, or went, by the player's carts.
static func feed(state: Dictionary, year: int) -> void:
	var dealt: Dictionary = state["facts"].get(DEALT, {})
	for id: int in state["towns"] if not dealt.is_empty() else {}:
		var town: Dictionary = state["towns"][id]
		var units: int = get_sent(dealt, year, id, FOOD)
		if units != 0 and is_lived_there(town):
			town["food"] = maxf(0.0, float(town["food"]) + float(units) * EconomyBalance.PEOPLE_FED_PER_FOOD / float(Calendar.DAYS_PER_YEAR) / maxf(1.0, float(town["people"])))

# Once its year is lived, before those who leave set out: its makers against what was sold there.
static func undo(world: WorldMapData, state: Dictionary, year: int) -> void:
	state["undone"] = []
	var dealt: Dictionary = state["facts"].get(DEALT, {})
	for id: int in state["towns"] if not dealt.is_empty() else {}:
		var town: Dictionary = state["towns"][id]
		if not is_lived_there(town):
			continue
		for good: String in MAKERS:
			var livings: float = float(get_sent(dealt, year, id, good)) / EconomyBalance.WAKE_MAKERS_YEAR
			var makers: Dictionary = (town.get("makers", {}) as Dictionary).get(good, {})
			if makers.is_empty():
				if livings <= 0.0:
					continue
				makers = {"all": count_makers(float(town["people"])), "gone": 0.0, "pressed": 0.0}
				(town.get_or_add("makers", {}) as Dictionary)[good] = makers
			makers["pressed"] = maxf(0.0, float(makers["pressed"]) * EconomyBalance.WAKE_FADES + livings)
			if livings <= 0.0:
				# Someone takes the cold forge in time.
				makers["gone"] = float(makers["gone"]) * EconomyBalance.WAKE_COMES_BACK
				if float(makers["gone"]) < 0.5:
					makers["gone"] = 0.0
				continue
			var families: int = 0
			while float(makers["pressed"]) >= get_bearable(makers) and roundi(makers["gone"]) < int(makers["all"]):
				# Those left share the custom of the one who goes.
				makers["pressed"] = maxf(0.0, float(makers["pressed"]) - 1.0)
				makers["gone"] = float(roundi(makers["gone"]) + 1)
				families += 1
			if families > 0:
				give_up(world, state, year, id, good, families)

static func give_up(world: WorldMapData, state: Dictionary, year: int, id: int, good: String, families: int) -> void:
	var town: Dictionary = state["towns"][id]
	var people: float = float(families) * EconomyBalance.TAKEN_FAMILY
	var fate: String = get_fate(world, town["folk"])
	town["craft"] = maxf(0.0, float(town["craft"]) - people * EconomyBalance.WAKE_LIVE_BY_ONE / maxf(1.0, float(town["people"])))
	if fate == LEFT:
		people = minf(people, float(town["people"]))
		town["people"] = float(town["people"]) - people
		town["leaving"] = float(town["leaving"]) + people
	WorldTowns.tell(state, year, id, WorldTowns.UNDONE, people)
	(state["town_log"][-1] as Dictionary).merge({"good": good, "fate": fate, "families": families})
	(state["undone"] as Array).append({"year": year, "town": id, "good": good, "fate": fate, "families": families})

# How many livings a place's makers can lose between them before one gives up: half of one where there are few, more where
# many share the loss. So a camp's carts are felt in a village, and a city hardly knows of them.
static func get_bearable(makers: Dictionary) -> float:
	return maxf(EconomyBalance.WAKE_GIVES_UP, EconomyBalance.WAKE_SHARED * float(int(makers["all"]) - roundi(makers["gone"])))

# How many families of a place live by making one of these goods.
static func count_makers(people: float) -> int:
	return maxi(1, roundi(people / EconomyBalance.WAKE_PEOPLE_A_MAKER))

# What the ways of the people there make of someone whose trade has gone.
static func get_fate(world: WorldMapData, folk: Dictionary) -> String:
	var counts: Dictionary = WorldPeoples.mix(world, folk)
	var weigh: Callable = func(ways: Array[String]) -> int: return ways.reduce(func(sum: int, way: String) -> int: return sum + int(counts.get(way, 0)), 0)
	var closed: int = weigh.call(HANDED_DOWN)
	var cares: int = weigh.call(LOOKS_AFTER)
	if cares > closed:
		return KEPT
	return LEFT if closed > 0 else TURNED

# --- Back to the player's town (WorldTowns.reach, as each year opens) ------------------------------------------------

static func hear(city: City, world: WorldMapData, state: Dictionary, year: int) -> void:
	if not is_on(city):
		return
	var front: Dictionary = city.defense.front
	front.erase(PLEA)
	front[COMING] = (front.get(COMING, []) as Array).filter(func(one: Dictionary) -> bool: return int(one["until"]) > year)
	front[HELD] = keep_from(front.get(HELD, {}), year)
	front[ASKED] = keep_from(front.get(ASKED, {}), year - EconomyBalance.WAKE_ASKS_AGAIN_YEARS)
	for town: Dictionary in NationTrade.get_towns(city):
		var there: Dictionary = (state["towns"] as Dictionary).get(int(town["id"]), {})
		if not there.is_empty():
			town["makers"] = (there.get("makers", {}) as Dictionary).duplicate(true)
			town["ways"] = get_fate(world, there["folk"])
	for undone: Dictionary in state.get("undone", []):
		var sold: int = get_sent(front.get(DEALT, {}), int(undone["year"]), int(undone["town"]), undone["good"])
		# Of the player's towns, the one that sold the most of it there.
		if int(undone["year"]) != year - 1 or sold * 2 <= get_sent(state["facts"].get(DEALT, {}), int(undone["year"]), int(undone["town"]), undone["good"]):
			continue
		var there: Dictionary = state["towns"][int(undone["town"])]
		city.settlement.record("undone_%d_%d_%s" % [year, int(undone["town"]), undone["good"]], describe_undone(there["name"], undone["good"], undone["fate"], int(undone["families"])))
		if undone["fate"] == LEFT:
			for _family: int in mini(int(undone["families"]), EconomyBalance.WAKE_COME_AT_MOST):
				(front[COMING] as Array).append({"town": int(undone["town"]), "name": there["name"], "good": undone["good"], "counts": WorldPeoples.mix(world, there["folk"]), "until": year + EconomyBalance.WAKE_COMES_WITHIN_YEARS})
	ask(city, state, year)

static func keep_from(years: Dictionary, first: int) -> Dictionary:
	var kept: Dictionary = {}
	for key: String in years:
		if int(years[key]) >= first:
			kept[key] = years[key]
	return kept

# The makers nearest to giving up send word, once in some years.
static func ask(city: City, state: Dictionary, year: int) -> void:
	var front: Dictionary = city.defense.front
	var most: float = EconomyBalance.WAKE_ASKS_AT
	# The part of what they can bear that has gone.
	for town: Dictionary in NationTrade.get_towns(city):
		for good: String in town.get("makers", {}):
			var makers: Dictionary = town["makers"][good]
			var sold: int = get_sent(front.get(DEALT, {}), year - 1, int(town["id"]), good)
			var borne: float = float(makers["pressed"]) / get_bearable(makers)
			if sold > 0 and borne >= most and roundi(makers["gone"]) < int(makers["all"]) and not (front[ASKED] as Dictionary).has("%d:%s" % [int(town["id"]), good]):
				most = borne
				front[PLEA] = {"town": int(town["id"]), "name": town["name"], "good": good, "sold": sold, "makers": int(makers["all"]) - roundi(makers["gone"]), "ways": town["ways"]}
	if front.has(PLEA):
		front[ASKED]["%d:%s" % [int(front[PLEA]["town"]), front[PLEA]["good"]]] = year

# --- The one who comes -------------------------------------------------------------------------------------------------

static func is_anyone_coming(city: City) -> bool:
	return not (city.defense.front.get(COMING, []) as Array).is_empty()

# The next of them, who is the month's newcomer (HouseholdMigration.resolve_arrival); {} when there is none.
static func take_next(city: City) -> Dictionary:
	return (city.defense.front[COMING] as Array).pop_front() if is_anyone_coming(city) else {}

# As WorldTowns.choose_source tells of anyone else.
static func get_source(comer: Dictionary) -> Dictionary:
	return {"town": comer["town"], "name": comer["name"], "counts": comer["counts"], "why": "after this town's %s put its forge out" % comer["good"]}

# It knows its trade, and whose work ended it.
static func settle_in(city: City, household: Household, comer: Dictionary) -> void:
	var work: String = MAKERS[comer["good"]]
	household.proficiency_seeded = true
	household.proficiency[work] = EconomyBalance.WAKE_COMER_SKILL
	var maker: Household = get_maker(city, comer["good"], household)
	if maker == null:
		return
	HouseholdMemory.touch_tie(city, household, maker, -1, "Their %s ended our trade in %s" % [comer["good"], comer["name"]])
	city.settlement.record("undone_came_%d" % household.id, "A %s from %s came to the gate, whose trade the %s had ended" % [MAKER_NAMES[comer["good"]][0], comer["name"], FamilyNames.get_full(city, maker) + "'s " + comer["good"]])

# The family that makes most of a good here: the best at it, of those at the work.
static func get_maker(city: City, good: String, but: Household = null) -> Household:
	var best: Household = null
	for building: Building in city.buildings:
		if BuildingTiers.get_base_type(building.type) != MAKERS[good] or building.assigned_household_id < 0:
			continue
		var one: Household = city.get_household_by_id(building.assigned_household_id)
		if one != null and one != but and (best == null or HouseholdEconomy.get_level(one, MAKERS[good]) > HouseholdEconomy.get_level(best, MAKERS[good])):
			best = one
	return best

# --- For the player ----------------------------------------------------------------------------------------------------

# What the player promised a place, for NationTrade.get_ban: "" where nothing stands in the way.
static func get_promise(city: City, town: Dictionary, good: String) -> String:
	if int((city.defense.front.get(HELD, {}) as Dictionary).get("%d:%s" % [int(town["id"]), good], -1)) < int(city.defense.front.get("year", 0)):
		return ""
	return "You promised the %s of %s to send none there this year." % [MAKER_NAMES[good][1], town["name"]]

static func name_makers(good: String, count: int) -> String:
	return "%d %s" % [count, MAKER_NAMES[good][0 if count == 1 else 1]]

static func describe_undone(place: String, good: String, fate: String, families: int) -> String:
	var one: bool = families == 1
	var who: String = "A %s in %s has" % [MAKER_NAMES[good][0], place] if one else "%s in %s have" % [name_makers(good, families), place]
	var then: String = ""
	match fate:
		LEFT: then = "Trades are handed down there and no one is let into another, so %s on the road" % ("the family is" if one else "the families are")
		KEPT: then = "People there look after their own, and the neighbours feed %s" % ("the family" if one else "them")
		_: then = "%s found other work there" % ("The family has" if one else "They have")
	return "%s given up the trade, undersold by your %s. %s" % [who, good, then]

static func describe_ways(fate: String) -> String:
	return {LEFT: "Trades are handed down there: whoever loses one can't take up another, and leaves.", KEPT: "People there look after their own: whoever loses a trade is fed by the neighbours.", TURNED: "Anyone there may take up any trade: whoever loses one finds other work."}[fate]

# On a town's card on the Trade page.
static func get_lines(city: City, town: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	if not is_on(city) or not town.has("ways"):
		return lines
	for good: String in MAKERS:
		var makers: Dictionary = (town["makers"] as Dictionary).get(good, {})
		var all: int = int(makers.get("all", count_makers(float(town["people"]))))
		var gone: int = roundi(makers.get("gone", 0.0))
		lines.append("%s there%s." % [name_makers(good, all - gone).capitalize() if all == gone else "About " + name_makers(good, all - gone), "" if gone == 0 else "; %d gave up since your %s came" % [gone, good]])
		var sent: int = get_sent(city.defense.front.get(DEALT, {}), int(city.defense.front.get("year", 0)), int(town["id"]), good)
		if sent > 0:
			lines.append("You have sold %d %s there this year: %s." % [sent, good, describe_livings(sent)])
	lines.append(describe_ways(town["ways"]))
	return lines

# A year's sales as part of one maker's living.
static func describe_livings(units: int) -> String:
	var livings: float = float(units) / EconomyBalance.WAKE_MAKERS_YEAR
	if livings < 0.95:
		return "%d%% of what one maker there lives by" % maxi(1, roundi(livings * 100.0))
	return "what %.1f makers there live by" % livings

# For the first page: the makers ask.
static func get_cards(city: City) -> Array[Dictionary]:
	var plea: Dictionary = city.defense.front.get(PLEA, {})
	if plea.is_empty():
		return []
	var good: String = plea["good"]
	var lines: Array = ["\"Your carts sold %d %s here last year, for less than we can make them.\" That is %s." % [int(plea["sold"]), good, describe_livings(int(plea["sold"]))],
		"%s left there. %s" % ["One is" if int(plea["makers"]) == 1 else "%d are" % int(plea["makers"]), describe_ways(plea["ways"])]]
	var maker: Household = get_maker(city, good)
	if maker != null:
		lines.append("%s's family makes the most of yours, and would lose the custom." % FamilyNames.get_full(city, maker))
	return [{"priority": 57, "title": "The %s of %s ask you to hold back" % [MAKER_NAMES[good][1], plea["name"]], "lines": lines, "buttons": [
		{"text": "Send no %s there for a year" % good, "action": {"action": PART, "hold": true}}, {"text": "Let the carts go", "action": {"action": PART, "hold": false}}]}]

# {"action": "trade_wake", "hold"}: the answer.
static func act(city: City, option: Dictionary) -> void:
	var front: Dictionary = city.defense.front
	var plea: Dictionary = front.get(PLEA, {})
	if plea.is_empty():
		return
	front.erase(PLEA)
	var maker: Household = get_maker(city, plea["good"])
	if bool(option["hold"]):
		(front.get_or_add(HELD, {}) as Dictionary)["%d:%s" % [int(plea["town"]), plea["good"]]] = int(front["year"])
		city.settlement.record("undone_held_%d_%d" % [int(front["year"]), int(plea["town"])], "The town sent no %s to %s for a year, because its %s asked" % [plea["good"], plea["name"], MAKER_NAMES[plea["good"]][1]])
	if maker != null:
		city.social.adjust_trust(maker, EconomyBalance.WAKE_HOLD_TRUST if bool(option["hold"]) else EconomyBalance.WAKE_SELL_TRUST, "far makers")

# For the world map: the places where the player's trade has put forges out, by settlement.
static func get_marked(world: WorldMapData) -> Array[int]:
	var marked: Array[int] = []
	var towns: Dictionary = (world.get_meta(WorldTowns.SHOWN, {}) as Dictionary).get("towns", {})
	for id: int in towns:
		for good: String in towns[id].get("makers", {}):
			if roundi(towns[id]["makers"][good]["gone"]) >= 1 and not marked.has(id):
				marked.append(id)
	return marked
