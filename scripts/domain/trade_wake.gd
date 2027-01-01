class_name TradeWake
extends RefCounted

# What the player's trade does to the towns it goes to, and what comes back of it (docs/FAMILY_TO_WORLD.md, FW1).
#
# Before, a deal moved a far town's price for some months and the town never knew. Now what each of the player's towns
# sent to a place in a year is one of the things that place lives by:
# - Food sent there is eaten there, and food bought there is food it hasn't got (feed).
# - Timber, stone, cloth, tools sold there are goods its own makers don't sell. When enough of one's living has gone, a
#   woodcutter or a smith gives up (undo). What a place goes short of has no makers there to undo, so selling it hurts no one.
#
# What becomes of that family is up to the ways of the people there (get_fate). Where trades are handed down no one lets it
# into another, and it takes to the road; where they look after their own the neighbours keep it; elsewhere it finds other
# work. One that takes to the road comes to the gate it was undone by, knowing whose tools did it, with its people's
# beliefs (take_next, settle_in). Before it comes to that, the smiths ask the player to hold the tools back (get_cards).
#
# The far towns' years are worked out again from what the player's towns did (WorldWars.replay), so a deal enters as a
# fact, kept in the town's front: "wake_dealt" {"year:town": {"food": units, trade: worth in grain}}, what was sent less what was
# taken. A fact, so whether a place has makers of a good is settled as it is sold (note), not looked up later. Beside it, on the
# front too: "wake_plea" (what is being asked), "wake_asked" {"town:trade": year}, "wake_held" {"town:trade": the year it holds in} and
# "wake_coming" [{town, name, trade, counts, until}]. In the replay, on a town: "makers" {trade: {all, gone, pressed}};
# on the state: "undone", last year's, [{year, town, trade, fate, families}].

const PART: String = "trade_wake"
# Named for this, since the front is shared: TakenTown keeps the towns taken in war there as "held".
const DEALT: String = "wake_dealt"
const PLEA: String = "wake_plea"
const ASKED: String = "wake_asked"
const HELD: String = "wake_held"
const COMING: String = "wake_coming"
# The last year whose news was told.
const HEARD: String = "wake_heard"

const FOOD: String = "food"
# The trades a place may live by: who works at one, what they make in a word, and the workplaces whose goods are theirs, the
# first being the one a comer knows. Food is no trade here: what is sold of it is eaten.
const TRADES: Dictionary = {
	"wood": {"one": "woodcutter", "many": "woodcutters", "goods": "timber", "works": ["woodcutter", "collier"]},
	"smith": {"one": "smith", "many": "smiths", "goods": "ironwork", "works": ["toolmaker", "bloomery", "mine"]},
	"stone": {"one": "stonecutter", "many": "stonecutters", "goods": "stone", "works": ["stoneworks", "quarry"]},
	"joiner": {"one": "joiner", "many": "joiners", "goods": "woodwork", "works": ["joiner"]},
	"cloth": {"one": "weaver", "many": "weavers", "goods": "cloth and wool", "works": ["weaver", "herder"]},
	"hides": {"one": "tanner", "many": "tanners", "goods": "hides and leather", "works": ["tannery", "hunter"]},
	"clay": {"one": "potter", "many": "potters", "goods": "bricks and pots", "works": ["potter"]},
}
# What comes of a trade's work besides what its recipes and its own output say.
const ALSO: Dictionary = {"wood": ["wood", "logs", "bark", "charcoal"], "smith": ["tools", "iron", "ore"], "stone": ["stone_blocks"], "hides": ["hides", "furs", "tallow"], "cloth": ["wool"]}
static var _trade_of: Dictionary = sort_goods()

# {good: its trade}. The first trade to make a good has it.
static func sort_goods() -> Dictionary:
	var of: Dictionary = {}
	for trade: String in ALSO:
		for good: String in ALSO[trade]:
			of[good] = trade
	for trade: String in TRADES:
		for work: String in TRADES[trade]["works"]:
			for recipe: Dictionary in EconomyBalance.LINE_RECIPES.get(work, []):
				if not recipe.has("food") and not of.has(recipe["good"]):
					of[recipe["good"]] = trade
	return of

static func get_trade(good: String) -> String:
	return str(_trade_of.get(good, ""))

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
	var trade: String = FOOD if good == FOOD else get_trade(good)
	if units == 0 or trade == "" or not front.has("year") or not is_on(city) or (trade != FOOD and NationTrade.get_lean(town, good) == NationTrade.SCARCE):
		return
	var sent: Dictionary = (front.get_or_add(DEALT, {}) as Dictionary).get_or_add("%d:%d" % [int(front["year"]), int(town["id"])], {})
	sent[trade] = int(sent.get(trade, 0)) + (units if trade == FOOD else roundi(float(units) * TownMarket.get_base_price(good)))

static func get_sent(dealt: Dictionary, year: int, id: int, trade: String) -> int:
	return int((dealt.get("%d:%d" % [year, id], {}) as Dictionary).get(trade, 0))

# Several of the player's towns may have dealt with one place in a year (TownFront.add_part).
static func add_dealt(facts: Dictionary, part: Dictionary) -> void:
	for key: String in part.get(DEALT, {}):
		var sum: Dictionary = (facts.get_or_add(DEALT, {}) as Dictionary).get_or_add(key, {})
		for trade: String in part[DEALT][key]:
			sum[trade] = int(sum.get(trade, 0)) + int(part[DEALT][key][trade])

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
		for trade: String in TRADES:
			var livings: float = float(get_sent(dealt, year, id, trade)) / get_living()
			var makers: Dictionary = (town.get("makers", {}) as Dictionary).get(trade, {})
			if makers.is_empty():
				if livings <= 0.0:
					continue
				makers = {"all": count_makers(float(town["people"])), "gone": 0.0, "pressed": 0.0}
				(town.get_or_add("makers", {}) as Dictionary)[trade] = makers
			# A town that grows gets more of them.
			makers["all"] = maxi(int(makers["all"]), count_makers(float(town["people"])))
			makers["pressed"] = maxf(0.0, float(makers["pressed"]) * EconomyBalance.WAKE_FADES + livings)
			if livings <= 0.0:
				# Someone takes the empty workshop in time.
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
				give_up(world, state, year, id, trade, families)

static func give_up(world: WorldMapData, state: Dictionary, year: int, id: int, trade: String, families: int) -> void:
	var town: Dictionary = state["towns"][id]
	var people: float = float(families) * EconomyBalance.TAKEN_FAMILY
	var fate: String = get_fate(world, town["folk"])
	town["craft"] = maxf(0.0, float(town["craft"]) - people * EconomyBalance.WAKE_LIVE_BY_ONE / maxf(1.0, float(town["people"])))
	if fate == LEFT:
		people = minf(people, float(town["people"]))
		town["people"] = float(town["people"]) - people
		town["leaving"] = float(town["leaving"]) + people
	WorldTowns.tell(state, year, id, WorldTowns.UNDONE, people)
	(state["town_log"][-1] as Dictionary).merge({"trade": trade, "fate": fate, "families": families})
	(state["undone"] as Array).append({"year": year, "town": id, "trade": trade, "fate": fate, "families": families})

# One maker's part of what a usual town gets through of a good in a year, in grain. Measured by the far town's own market and
# not by what a family eats: all such a town holds of a good is worth less than one family's bread for a year.
static func get_living() -> float:
	return EconomyBalance.TRADE_TOWN_WORTH * EconomyBalance.TRADE_STOCK_DRIFT * 12.0 * EconomyBalance.WAKE_PEOPLE_A_MAKER / EconomyBalance.TRADE_USUAL_PEOPLE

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

static func hear(city: City, world: WorldMapData, state: Dictionary, year: int, on: Array[Dictionary] = []) -> void:
	if not is_on(city):
		return
	var front: Dictionary = city.defense.front
	for town: Dictionary in NationTrade.get_towns(city):
		var there: Dictionary = (state["towns"] as Dictionary).get(int(town["id"]), {})
		if there.is_empty() or not is_lived_there(there):
			# No one is left there to sell less, or to ask.
			town.erase("makers")
			town.erase("ways")
		else:
			town["makers"] = (there.get("makers", {}) as Dictionary).duplicate(true)
			town["ways"] = get_fate(world, there["folk"])
			PeopleWants.hear(city, world, town, there["folk"])
	# The year is opened again when a town is founded or falls (TownFront.get_month_parts), and what is told is told once.
	if int(front.get(HEARD, -1)) == year:
		return
	front[HEARD] = year
	front.erase(PLEA)
	front[COMING] = (front.get(COMING, []) as Array).filter(func(one: Dictionary) -> bool: return int(one["until"]) > year)
	front[HELD] = keep_from(front.get(HELD, {}), year)
	front[ASKED] = keep_from(front.get(ASKED, {}), year - EconomyBalance.WAKE_ASKS_AGAIN_YEARS)
	for undone: Dictionary in state.get("undone", []):
		if int(undone["year"]) != year - 1 or not is_most(city, on, undone):
			continue
		var there: Dictionary = state["towns"][int(undone["town"])]
		city.settlement.record("undone_%d_%d_%s" % [year, int(undone["town"]), undone["trade"]], describe_undone(there["name"], undone["trade"], undone["fate"], int(undone["families"])))
		if undone["fate"] == LEFT:
			for _family: int in mini(int(undone["families"]), EconomyBalance.WAKE_COME_AT_MOST):
				(front[COMING] as Array).append({"town": int(undone["town"]), "name": there["name"], "trade": undone["trade"], "counts": WorldPeoples.mix(world, there["folk"]), "until": year + EconomyBalance.WAKE_COMES_WITHIN_YEARS})
	ask(city, state, year)

# Whether a town sold the most of it there, of the player's towns: the first of them where two sold alike.
static func is_most(city: City, on: Array[Dictionary], undone: Dictionary) -> bool:
	var count: Callable = func(one: City) -> int: return get_sent(one.defense.front.get(DEALT, {}), int(undone["year"]), int(undone["town"]), undone["trade"])
	var sold: int = count.call(city)
	for place: Dictionary in on:
		if place["city"] == city:
			break
		if int(count.call(place["city"])) >= sold:
			return false
	return sold > 0 and not on.any(func(place: Dictionary) -> bool: return int(count.call(place["city"])) > sold)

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
		for trade: String in town.get("makers", {}):
			var makers: Dictionary = town["makers"][trade]
			var sold: int = get_sent(front.get(DEALT, {}), year - 1, int(town["id"]), trade)
			var borne: float = float(makers["pressed"]) / get_bearable(makers)
			if sold > 0 and borne >= most and roundi(makers["gone"]) < int(makers["all"]) and not (front[ASKED] as Dictionary).has("%d:%s" % [int(town["id"]), trade]):
				most = borne
				front[PLEA] = {"town": int(town["id"]), "name": town["name"], "trade": trade, "sold": sold, "makers": int(makers["all"]) - roundi(makers["gone"]), "ways": town["ways"]}
	if front.has(PLEA):
		front[ASKED]["%d:%s" % [int(front[PLEA]["town"]), front[PLEA]["trade"]]] = year

# --- The one who comes -------------------------------------------------------------------------------------------------

static func is_anyone_coming(city: City) -> bool:
	return not (city.defense.front.get(COMING, []) as Array).is_empty()

# The next of them, who is the month's newcomer (HouseholdMigration.resolve_arrival); {} when there is none.
static func take_next(city: City) -> Dictionary:
	return (city.defense.front[COMING] as Array).pop_front() if is_anyone_coming(city) else {}

# As WorldTowns.choose_source tells of anyone else.
static func get_source(comer: Dictionary) -> Dictionary:
	if comer.has("land"):
		return {"town": comer["town"], "name": comer["name"], "counts": comer["counts"], "why": "after %s took the last of its %s" % [comer["by"], comer["land"]]}
	return {"town": comer["town"], "name": comer["name"], "counts": comer["counts"], "why": "after this town's %s ended its trade" % TRADES[comer["trade"]]["goods"]}

# It knows its trade, and whose work ended it.
static func settle_in(city: City, household: Household, comer: Dictionary) -> void:
	var work: String = TRADES[comer["trade"]]["works"][0] if str(comer.get("land", "")) != FarLand.FISH else Building.BUILDING_FISHER
	household.proficiency_seeded = true
	household.proficiency[work] = EconomyBalance.WAKE_COMER_SKILL
	if comer.has("land"):
		LandCompanies.settle_in(city, household, comer)
		return
	var maker: Household = get_maker(city, comer["trade"], household)
	if maker == null:
		return
	HouseholdMemory.touch_tie(city, household, maker, -1, "Their %s ended our trade in %s" % [TRADES[comer["trade"]]["goods"], comer["name"]])
	city.settlement.record("undone_came_%d" % household.id, "A %s from %s came to the gate, whose trade the %s of %s had ended" % [TRADES[comer["trade"]]["one"], comer["name"], TRADES[comer["trade"]]["goods"], FamilyNames.get_full(city, maker)])

# The family that makes most of a trade's goods here: the best at it, of those at the work.
static func get_maker(city: City, trade: String, but: Household = null) -> Household:
	var best: Household = null
	var most: float = -1.0
	for building: Building in city.buildings:
		var work: String = BuildingTiers.get_base_type(building.type)
		if not (TRADES[trade]["works"] as Array).has(work) or building.assigned_household_id < 0:
			continue
		var one: Household = city.get_household_by_id(building.assigned_household_id)
		if one != null and one != but and HouseholdEconomy.get_level(one, work) > most:
			best = one
			most = HouseholdEconomy.get_level(one, work)
	return best

# --- For the player ----------------------------------------------------------------------------------------------------

# What the player promised a place, for NationTrade.get_ban: "" where nothing stands in the way.
static func get_promise(city: City, town: Dictionary, good: String) -> String:
	var trade: String = get_trade(good)
	if trade == "" or int((city.defense.front.get(HELD, {}) as Dictionary).get("%d:%s" % [int(town["id"]), trade], -1)) < int(city.defense.front.get("year", 0)):
		return ""
	return "You promised the %s of %s to send no %s there this year." % [TRADES[trade]["many"], town["name"], TRADES[trade]["goods"]]

static func name_makers(trade: String, count: int) -> String:
	return "%d %s" % [count, TRADES[trade]["one" if count == 1 else "many"]]

static func describe_undone(place: String, trade: String, fate: String, families: int) -> String:
	var one: bool = families == 1
	var who: String = "A %s in %s has" % [TRADES[trade]["one"], place] if one else "%s in %s have" % [name_makers(trade, families), place]
	var then: String = ""
	match fate:
		LEFT: then = "Trades are handed down there and no one is let into another, so %s on the road" % ("the family is" if one else "the families are")
		KEPT: then = "People there look after their own, and the neighbours feed %s" % ("the family" if one else "them")
		_: then = "%s found other work there" % ("The family has" if one else "They have")
	return "%s given up the trade, undersold by your %s. %s" % [who, TRADES[trade]["goods"], then]

static func describe_ways(fate: String) -> String:
	return {LEFT: "Trades are handed down there: whoever loses one can't take up another, and leaves.", KEPT: "People there look after their own: whoever loses a trade is fed by the neighbours.", TURNED: "Anyone there may take up any trade: whoever loses one finds other work."}[fate]

# On a town's card on the Trade page: what the player's goods are doing there.
static func get_lines(city: City, town: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	if not is_on(city) or not town.has("ways"):
		return lines
	for trade: String in TRADES:
		var makers: Dictionary = (town["makers"] as Dictionary).get(trade, {})
		var worth: int = get_sent(city.defense.front.get(DEALT, {}), int(city.defense.front.get("year", 0)), int(town["id"]), trade)
		var gone: int = roundi(makers.get("gone", 0.0))
		if worth <= 0 and gone == 0:
			continue
		var left: int = int(makers.get("all", count_makers(float(town["people"])))) - gone
		lines.append("%s there%s." % [name_makers(trade, left) if left > 0 else "No %s" % TRADES[trade]["many"], "" if gone == 0 else ", %d fewer since your %s came" % [gone, TRADES[trade]["goods"]]])
		if worth > 0:
			lines.append("Your %s took %s from them this year." % [TRADES[trade]["goods"], describe_livings(worth)])
	lines.append(describe_ways(town["ways"]) if not lines.is_empty() else "Your goods have undersold no one there.")
	return lines

# On a deal before it is struck: whom it would undersell. "" where there is nothing to say.
static func foretell(city: City, town: Dictionary, good: String, units: int) -> String:
	var trade: String = get_trade(good)
	if trade == "" or units <= 0 or not is_on(city):
		return ""
	if NationTrade.get_lean(town, good) == NationTrade.SCARCE:
		return "No one there makes it, so it undersells no one."
	var makers: Dictionary = (town.get("makers", {}) as Dictionary).get(trade, {"all": count_makers(float(town["people"])), "gone": 0.0, "pressed": 0.0})
	var left: int = int(makers["all"]) - roundi(makers["gone"])
	if left <= 0:
		return "There are no %s left there to undersell." % TRADES[trade]["many"]
	var worth: int = roundi(float(units) * TownMarket.get_base_price(good))
	var year: int = maxi(0, get_sent(city.defense.front.get(DEALT, {}), int(city.defense.front.get("year", 0)), int(town["id"]), trade)) + worth
	var ends: bool = float(makers["pressed"]) * EconomyBalance.WAKE_FADES + float(year) / get_living() >= get_bearable(makers)
	return "Takes %s from %s there%s." % [describe_livings(worth), name_makers(trade, left), ". With what they have lost already, someone will give up the trade" if ends and year > worth else ". Someone will give up the trade" if ends else ""]

# A year's sales as a part of one maker's year.
static func describe_livings(worth: int) -> String:
	var months: int = maxi(1, roundi(float(worth) / get_living() * 12.0))
	return "a month's custom" if months == 1 else "%d months' custom" % months

# For the first page: the makers ask.
static func get_cards(city: City) -> Array[Dictionary]:
	var plea: Dictionary = city.defense.front.get(PLEA, {})
	if plea.is_empty():
		return []
	var trade: String = plea["trade"]
	var goods: String = TRADES[trade]["goods"]
	var left: int = int(plea["makers"])
	var lines: Array = ["\"With your %s on sale here we can't earn our bread.\" Last year it cost them %s%s." % [goods, describe_livings(int(plea["sold"])), "" if left == 1 else ", among %d families" % left], describe_ways(plea["ways"])]
	var maker: Household = get_maker(city, trade)
	var hold: String = "No one of yours lives by it."
	var sell: String = "If they are ruined, one of them may come to your gate."
	if maker != null:
		# The same numbers act() uses.
		hold = "%s loses %s and trusts you %s less." % [FamilyNames.get_full(city, maker), describe_livings(int(plea["sold"])), "a whole step" if EconomyBalance.WAKE_HOLD_TRUST <= -1.0 else "a little"]
		sell = "%s trusts you a little more. If they are ruined, one of them may come to your gate." % FamilyNames.get_full(city, maker)
	return [{"priority": 91, "title": "The %s of %s %s you to hold back" % [TRADES[trade]["one" if left == 1 else "many"], plea["name"], "asks" if left == 1 else "ask"], "lines": lines, "buttons": [
		{"text": "Send no %s there this year" % goods, "detail": hold, "action": {"action": PART, "hold": true}}, {"text": "Let the carts go", "detail": sell, "action": {"action": PART, "hold": false}}]}]

# {"action": "trade_wake", "hold"}: the answer.
static func act(city: City, option: Dictionary) -> void:
	var front: Dictionary = city.defense.front
	var plea: Dictionary = front.get(PLEA, {})
	if plea.is_empty():
		return
	front.erase(PLEA)
	var maker: Household = get_maker(city, plea["trade"])
	if bool(option["hold"]):
		(front.get_or_add(HELD, {}) as Dictionary)["%d:%s" % [int(plea["town"]), plea["trade"]]] = int(front["year"])
		city.settlement.record("undone_held_%d_%d" % [int(front["year"]), int(plea["town"])], "The town sent no %s to %s for a year, because its %s asked" % [TRADES[plea["trade"]]["goods"], plea["name"], TRADES[plea["trade"]]["many"]])
	if maker != null:
		city.social.adjust_trust(maker, EconomyBalance.WAKE_HOLD_TRUST if bool(option["hold"]) else EconomyBalance.WAKE_SELL_TRUST, "far makers")

# For the world map: the places where the player's trade has ended someone's, by settlement.
static func get_marked(world: WorldMapData) -> Array[int]:
	var marked: Array[int] = []
	var towns: Dictionary = (world.get_meta(WorldTowns.SHOWN, {}) as Dictionary).get("towns", {})
	for id: int in towns:
		if (towns[id].get("makers", {}) as Dictionary).values().any(func(makers: Dictionary) -> bool: return roundi(makers["gone"]) >= 1):
			marked.append(id)
	return marked
