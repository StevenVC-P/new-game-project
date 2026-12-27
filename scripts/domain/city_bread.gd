class_name CityBread
extends RefCounted

# Where a great city's bread comes from (docs/LAWS.md, The city's bread; numbers in EconomyBalance, The city's bread).
# Each ring of quarters farms farther out and brings home less, so a city can grow past what its own fields feed. Before
# that the player settles who answers for its bread:
#
# - its own fields: nobody. What the fields don't give, people go without, and leave.
# - merchants: grain from other lands, paid for out of the chest with what the crafts gave it. A city that makes much can
#   grow past its fields. What feeds it can't build great works, and in a bad year abroad it buys little.
# - the realm: every other town the player holds sends part of its food. They mind, and may go their own way over it.
# - the chest, by right: growers give more, and every home may draw. The poor come for it, and work a little less. An
#   empty chest is then a broken promise.
#
# It can be settled from the City stage and is asked at the Great City. On City.quarters["bread"]: {"way", "since" (day),
# "answered", "last" ({"came", "paid", "short"}: last month's food in, its price in food's worth, and food still lacking)}.

const FIELDS: String = "fields"
const MERCHANTS: String = "merchants"
const REALM: String = "realm"
const RIGHT: String = "right"
const PAID_WITH: Array[String] = ["wares", "clothing", "tools", "stone_blocks"]

const WAYS: Dictionary = {
	"fields": {"name": "It lives by its own fields", "does": {},
		"means": "No one answers for it. When the fields fall short people go hungry, and some leave.",
		"felt": {"self_reliant": 0.4, "private_holdings": 0.2, "insular": 0.2, "charitable": -0.3, "common_stores": -0.2}},
	"merchants": {"name": "Merchants bring it from other lands", "does": {},
		"means": "The chest pays with cloth, tools, wares and stone. What buys bread can't raise great works, and in a bad year it buys little.",
		"felt": {"coin_minded": 0.4, "road": 0.4, "cosmopolitan": 0.3, "insular": -0.4, "soil": -0.3, "self_reliant": -0.2}},
	"realm": {"name": "Your other towns send it", "does": {},
		"means": "Each sends part of its food every month, and holds it against you.",
		"felt": {"hierarchical": 0.3, "proud": 0.2, "martial": 0.2, "self_governing": -0.3, "peaceable": -0.1, "honor_bound": -0.1}},
	"right": {"name": "Every home has bread from the chest by right", "does": {"dues": 1.7, "arrivals": 1.3, "work": 0.97, "ease": 1.25},
		"means": "Growers give much more. The poor of other places come for it, and people work a little less. An empty chest is a broken promise.",
		"felt": {"charitable": 0.5, "common_stores": 0.5, "sharing": 0.4, "egalitarian": 0.3, "soil": -0.4, "acquisitive": -0.3, "private_holdings": -0.4, "industrious": -0.2}},
}

static func is_open(city: City) -> bool:
	return CitySay.is_open(city)

static func get_state(city: City) -> Dictionary:
	return city.quarters.get("bread", {})

static func get_way(city: City) -> String:
	return str(get_state(city).get("way", FIELDS))

static func get_factor(city: City, what: String) -> float:
	return float((WAYS[get_way(city)]["does"] as Dictionary).get(what, 1.0))

static func get_ways(city: City) -> Array[String]:
	var ways: Array[String] = [FIELDS, MERCHANTS, RIGHT]
	# Only the seat of a realm has other towns to ask.
	if int(city.realm.get("towns", 1)) > 1 and not Realm.is_held(city):
		ways.append(REALM)
	return ways

# --- The month ------------------------------------------------------------------------------------------------------------------

# How much food the quarters lack to be safe until the next month, beyond what the chest holds.
static func get_lacking(city: City) -> float:
	var lacking: float = -float((city.quarters["chest"] as Dictionary).get("food", 0.0))
	for cohort: Dictionary in QuarterLife.get_cohorts(city):
		lacking += maxf(0.0, QuarterLife.get_use(city, cohort, "food") * EconomyBalance.BREAD_MONTHS - TownQuarters.get_goods(cohort, "food"))
	return maxf(0.0, lacking)

# Food's worth a unit of grain from abroad costs. A bad year here is mostly a bad year there.
static func get_price_abroad(city: City) -> float:
	var crop: float = TownWeather.get_crop_factor(city, false) if TownWeather.is_on(city) else 1.0
	return EconomyBalance.BREAD_ABROAD / clampf(crop, 0.4, 1.2)

# Before the quarters deal (QuarterLife.advance_month).
static func advance_month(city: City) -> void:
	if not is_open(city) or get_state(city).is_empty():
		return
	var bread: Dictionary = get_state(city)
	var lacking: float = get_lacking(city)
	bread["last"] = {"came": 0.0, "paid": 0.0, "short": lacking}
	if get_way(city) == MERCHANTS and lacking > 0.0:
		buy(city, bread, lacking)
	elif get_way(city) == RIGHT and lacking > 0.0 and float((city.quarters["chest"] as Dictionary).get("food", 0.0)) <= 0.0:
		TownLaws.feel_as(city, {}, 0.0, "the chest was empty when they came for bread", -EconomyBalance.BREAD_BROKEN)

static func buy(city: City, bread: Dictionary, lacking: float) -> void:
	var chest: Dictionary = city.quarters["chest"]
	var price: float = get_price_abroad(city)
	var held: float = 0.0
	for good: String in PAID_WITH:
		held += float(chest.get(good, 0.0)) * QuarterLife.worth_of(good)
	var paid: float = minf(lacking * price, held * EconomyBalance.BREAD_SPENDS)
	if paid <= 0.0:
		return
	for good: String in PAID_WITH:
		chest[good] = float(chest.get(good, 0.0)) * (1.0 - paid / held)
	chest["food"] = float(chest.get("food", 0.0)) + paid / price
	bread["last"] = {"came": paid / price, "paid": paid, "short": lacking - paid / price}

# What a town of the realm sends its seat for bread (Realm.live_month), from what it can spare. Returns what was felt.
static func send(town: City, seat: City, days: int) -> float:
	if get_way(seat) != REALM or not is_open(seat):
		return 0.0
	var asked: float = Realm.get_month_food(town) * EconomyBalance.BREAD_FROM_TOWNS
	var amount: int = mini(floori(asked), mini(TownLedger.get_community(town, "food"), SisterTowns.get_spare(town, "food")))
	if amount <= 0:
		return 0.0
	town.remove_resource("food", amount, "dues")
	(seat.trade.sisters.get_or_add("carts", []) as Array).append({"from": town.name, "goods": {"food": amount}, "arrives": seat.construction.day + days})
	return float(amount) / maxf(1.0, asked)

# --- Deciding ---------------------------------------------------------------------------------------------------------------------

static func may_change(city: City) -> bool:
	return is_open(city) and (get_state(city).is_empty() or city.construction.day - int(get_state(city)["since"]) >= EconomyBalance.BREAD_KEEPS_DAYS)

static func choose(city: City, way: String) -> void:
	if not may_change(city) or not get_ways(city).has(way):
		return
	var was: String = get_way(city)
	city.quarters["bread"] = {"way": way, "since": city.construction.day, "last": {}}
	if way == was:
		return
	TownLaws.feel_as(city, WAYS[way]["felt"], EconomyBalance.SAY_FELT, "where the city's bread comes from", -EconomyBalance.BREAD_BROKEN if was == RIGHT else 0.0)
	city.settlement.record("bread_%d" % city.construction.day, "It was settled where the city's bread comes from: %s" % str(WAYS[way]["name"]).to_lower())

static func act(city: City, option: Dictionary) -> void:
	choose(city, str(option.get("way", "")))

static func is_asked(city: City) -> bool:
	return is_open(city) and city.settlement.stage >= SettlementStage.GREAT_CITY and get_state(city).is_empty()

static func get_best(city: City, beliefs: Dictionary = {}) -> String:
	var best: String = FIELDS
	var most: float = -INF
	# The shorter its people go, the less anyone cares to leave it to the fields.
	var need: float = clampf(get_lacking(city) / maxf(1.0, float(TownQuarters.get_people(city)) * Calendar.DAYS_PER_MONTH / City.FOOD_PER_POPULATION_DIVISOR), 0.0, 1.0)
	for way: String in get_ways(city):
		var liked: float = TownLaws.get_feeling(city, WAYS[way]["felt"]) + TownRule.will(beliefs, WAYS[way]["felt"]) + (0.0 if way == FIELDS else 0.3 * need)
		if liked > most:
			best = way
			most = liked
	return best

static func rule(city: City, beliefs: Dictionary) -> String:
	if not is_asked(city):
		return ""
	var way: String = get_best(city, beliefs)
	choose(city, way)
	return "bread_" + way

# --- What the player reads ------------------------------------------------------------------------------------------------------

# Asked outright, leaving it to the fields is an answer too; on the page it is how things stand.
static func get_buttons(city: City, asked: bool = false) -> Array:
	var buttons: Array = []
	for way: String in get_ways(city):
		if way != get_way(city) or asked:
			buttons.append({"text": WAYS[way]["name"], "detail": WAYS[way]["means"], "action": {"action": "quarters", "do": "bread", "way": way}})
	return buttons

static func get_notices(city: City) -> Array[Dictionary]:
	if not is_asked(city):
		return []
	return [{"priority": 84, "title": "Where will the city's bread come from?", "lines": ["The farthest fields are a day's carting away now, and each new street farms farther out.", "It can be settled again in %d years." % (EconomyBalance.BREAD_KEEPS_DAYS / Calendar.DAYS_PER_YEAR)], "buttons": get_buttons(city, true)}]

static func get_blocks(city: City) -> Array:
	if not is_open(city):
		return []
	var lines: Array = [WAYS[get_way(city)]["means"]]
	var last: Dictionary = get_state(city).get("last", {})
	if float(last.get("came", 0.0)) >= 1.0:
		lines.append("Last month %s food came from abroad, at %.1f times what it is worth here." % [TakenTown.format_people(int(last["came"])), float(last["paid"]) / float(last["came"])])
	if float(last.get("short", 0.0)) >= 1.0:
		lines.append("The quarters are %s food short of a safe store." % TakenTown.format_people(int(last["short"])))
	return [{"kind": "heading", "text": "The city's bread"}, {"kind": "card", "title": WAYS[get_way(city)]["name"], "lines": lines, "buttons": get_buttons(city) if may_change(city) else []}]
