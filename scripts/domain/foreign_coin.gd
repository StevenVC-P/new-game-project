class_name ForeignCoin
extends RefCounted

# Other nations' coins (owner, 2026-12-24; docs/COINS_AND_NATIONS.md, Foreign money). A nation's town
# knows its nearest neighbour nations, each with its own coin, its own policies and its nearest town.
# Their traders come with their own coin, carts can go there, and money can be changed for money.
#
# A foreign coin is a good like any other ("coin_3" for nation 3): each family's is its share, the rest is
# the community's. Its rate is never set: it is what families want of it against what they hold, and in
# every other town what that town wants against what it has. People want a coin more when it is
# full-weight and sparingly struck, when its nation does well, when they trade with that nation, and as
# savings when their own coin is the lighter one. A coin's name for its nation tells them apart.
#
# The nation's law ("foreign" in NationPolicy): "free" (anyone may pay with it), "changed" (it must be
# changed for the nation's coin before it is spent, and the crown keeps a part of every exchange) or
# "barred" (none may come in; what a town holds can only be sent abroad). Every nation has such a law.
#
# The player's own choice is the community's changing table: closed, or open at a margin.
#
# Kept in City.nation as plain values: "abroad" [{id, name, metal, one, many, good, character, event,
# policy, value, wanted, held, dealt}], "table" (its margin, 0 closed), "table_news", "money_news",
# "fee_carry". The neighbours' towns stand in "towns" beside the nation's own, with "coin" naming theirs.

const COIN: String = NationCoin.COIN
const PREFIX: String = "coin_"
const FREE: String = "free"
const CHANGED: String = "changed"
const BARRED: String = "barred"
const MARGINS: Array[float] = [0.0, 0.05, 0.1, 0.2]

static func is_foreign(good: String) -> bool:
	return good.begins_with(PREFIX)

static func is_coin(good: String) -> bool:
	return good == COIN or is_foreign(good)

static func get_nations(city: City) -> Array:
	return city.nation.get("abroad", [])

static func get_goods(city: City) -> Array[String]:
	var goods: Array[String] = []
	for nation: Dictionary in get_nations(city):
		goods.append(str(nation["good"]))
	return goods

static func get_nation(city: City, good: String) -> Dictionary:
	for nation: Dictionary in get_nations(city):
		if nation["good"] == good:
			return nation
	return {}

# --- The neighbours ------------------------------------------------------------------------------------

# A nation whose coin the town will know.
static func describe_nation(world: WorldMapData, kingdom: WorldMapData.Kingdom) -> Dictionary:
	var nation: Dictionary = NationCoin.describe(world.world_seed, kingdom)
	var coin_names: Array = NationCoin.NAMES[nation["metal"]]
	nation["one"] = "%s %s" % [kingdom.name, coin_names[0]]
	nation["many"] = "%s %s" % [kingdom.name, coin_names[1]]
	nation["good"] = PREFIX + str(kingdom.id)
	nation["character"] = NationPolicy.get_character(nation)
	nation["event"] = NationPolicy.PEACE
	nation["policy"] = NationPolicy.decide(nation["character"], NationPolicy.PEACE)
	nation["value"] = get_metal_worth(nation)
	nation["wanted"] = 0
	nation["held"] = 0
	nation["dealt"] = -1
	return nation

# The nearest town of each of the nearest other nations, for NationTrade's list of towns.
static func meet(city: City, world: WorldMapData, position: Vector2) -> Array[Dictionary]:
	var nearest: Dictionary = {}
	for settlement: WorldMapData.Settlement in world.settlements:
		if settlement.kingdom_id < 0 or settlement.kingdom_id == int(city.nation["id"]):
			continue
		var distance: float = world.wrapped_distance(position, settlement.position)
		if not nearest.has(settlement.kingdom_id) or distance < float(nearest[settlement.kingdom_id]["distance"]):
			nearest[settlement.kingdom_id] = {"distance": distance, "settlement": settlement}
	var kingdoms: Array = world.kingdoms.filter(func(kingdom: WorldMapData.Kingdom) -> bool: return nearest.has(kingdom.id))
	kingdoms.sort_custom(func(a: WorldMapData.Kingdom, b: WorldMapData.Kingdom) -> bool:
		var far_a: float = nearest[a.id]["distance"]
		var far_b: float = nearest[b.id]["distance"]
		return a.id < b.id if is_equal_approx(far_a, far_b) else far_a < far_b)
	var abroad: Array[Dictionary] = []
	var towns: Array[Dictionary] = []
	for kingdom: WorldMapData.Kingdom in kingdoms.slice(0, EconomyBalance.FOREIGN_NATIONS_KNOWN):
		var nation: Dictionary = describe_nation(world, kingdom)
		abroad.append(nation)
		city.market_prices[nation["good"]] = nation["value"]
		var town: Dictionary = NationTrade.describe_town(nearest[kingdom.id]["settlement"], float(nearest[kingdom.id]["distance"]))
		town["coin"] = nation["good"]
		towns.append(town)
	city.nation["abroad"] = abroad
	return towns

# Each neighbour looks at its own policies once a year, as the town's nation does. The town hears of it
# when it touches money.
static func advance_month(city: City) -> void:
	for nation: Dictionary in get_nations(city):
		advance_nation(city, nation)

static func advance_nation(city: City, nation: Dictionary) -> void:
	var month: int = int(city.resources.get("migration_month_index", 0))
	if month % 12 != NationPolicy.roll(nation, "month", 12):
		return
	var before: Dictionary = nation["policy"]
	nation["event"] = NationPolicy.get_event(nation, month / 12)
	nation["policy"] = NationPolicy.decide(nation["character"], nation["event"])
	var changes: Array[String] = []
	for part: String in ["weight", "mint", "foreign"]:
		if before[part] != nation["policy"][part]:
			changes.append(describe_change(part, nation["policy"][part]))
	if not changes.is_empty():
		city.nation["money_news"] = "%s: %s." % [nation["name"], ", ".join(changes)]
		NationPolicy.clear_unlawful(city)

static func describe_change(part: String, value: String) -> String:
	return {"light": "its coin is now light", "full": "its coin is full-weight again", "scarce": "it strikes little coin", "steady": "it strikes coin steadily", "plentiful": "it strikes much coin", FREE: "it takes any coin", CHANGED: "it takes a part of all coin changed", BARRED: "it bars other coins"}[value]

# A cart or a trader dealt with a neighbour: for a year families have more use for its coin.
static func note_dealt(city: City, town: Dictionary) -> void:
	var nation: Dictionary = get_nation(city, str(town.get("coin", "")))
	if not nation.is_empty():
		nation["dealt"] = city.construction.day

# --- The law --------------------------------------------------------------------------------------------

static func get_law(city: City) -> String:
	return str(NationPolicy.get_policy(city)["foreign"])

# The part of an exchange a law leaves after the crown's.
static func get_after_fee(law: String) -> float:
	return 1.0 - EconomyBalance.FOREIGN_CHANGE_FEE if law == CHANGED else 1.0

# Whether families may change these at the market: goods for foreign coin only where it is free.
static func may_swap(city: City, good: String, payment: String) -> bool:
	if not is_foreign(good) and not is_foreign(payment):
		return true
	match get_law(city):
		FREE:
			return true
		CHANGED:
			return is_coin(good) and is_coin(payment)
	return false

# The crown's part of the nation's coins paid for foreign ones, out of a family's purse or the chest.
static func take_fee(city: City, household: Household, coins: int) -> void:
	if get_law(city) != CHANGED:
		return
	var due: float = float(city.nation.get("fee_carry", 0.0)) + EconomyBalance.FOREIGN_CHANGE_FEE * float(coins)
	var whole: int = mini(int(floor(due + 0.0001)), NationCoin.get_purse(household) if household != null else TownLedger.get_community(city, COIN))
	city.nation["fee_carry"] = snappedf(due - float(whole), 0.001)
	if whole > 0:
		city.remove_resource(COIN, whole, "crown_fee")
		if household != null:
			TownLedger.set_share(household, COIN, NationCoin.get_purse(household) - whole)

# --- What a foreign coin is worth ---------------------------------------------------------------------

static func get_weight(nation: Dictionary) -> float:
	return NationPolicy.get_weight_of(nation["policy"])

static func get_metal_worth(nation: Dictionary) -> float:
	return NationCoin.get_worth_of(str(nation["metal"]), get_weight(nation))

# How well a nation's coin is thought of beyond its borders: 1 for a full coin steadily struck in peace.
static func get_standing(policy: Dictionary, event: String) -> float:
	return pow(NationPolicy.get_weight_of(policy), 2.0) * float(EconomyBalance.FOREIGN_TRUST_BY_MINT[policy["mint"]]) * float(EconomyBalance.FOREIGN_DEMAND_BY_EVENT[event])

# The coins of a neighbour a family wants by it: a small part of its usual purse, more after trade with
# that nation, and more as savings when its own nation's coin is the lighter (most for hard-money families).
static func get_wanted(city: City, household: Household, good: String) -> int:
	var nation: Dictionary = get_nation(city, good)
	if nation.is_empty() or get_law(city) == BARRED:
		return 0
	var worth: float = NationCoin.get_purse_worth(household) * (EconomyBalance.FREE_COIN_OTHERS if FreeCoin.is_on(city) else EconomyBalance.FOREIGN_PURSE_SHARE) * get_standing(nation["policy"], nation["event"])
	if int(nation["dealt"]) >= 0 and city.construction.day - int(nation["dealt"]) < EconomyBalance.FOREIGN_TRADE_DAYS:
		worth *= EconomyBalance.FOREIGN_TRADE_PULL
	var heavier: float = get_weight(nation) / NationPolicy.get_weight(city)
	if heavier > 1.0:
		worth *= pow(heavier, 2.0 + float(HouseholdCharacter.get_strength(household, "hard_money")))
	return int(round(worth / get_metal_worth(nation)))

# A family's spare foreign coin: all beyond what it wants by it, and all of it when it is hungry.
static func get_spare(city: City, household: Household, good: String) -> int:
	if get_law(city) == BARRED:
		return 0
	return maxi(0, TownLedger.get_share(household, good) - (0 if CoinMarket.is_hungry(household) else get_wanted(city, household, good)))

# What foreign coin is worth to a family against its rate: less the more it has, as with any purse.
static func get_feeling(city: City, household: Household, good: String) -> float:
	var wanted: int = get_wanted(city, household, good)
	return CoinMarket.feel(1.0, TownLedger.get_share(household, good), wanted) if wanted > 0 else 0.0

# Reads what families want and hold of each foreign coin and sets its worth in food. Coins a cart could
# fetch from abroad count for a little, so a handful in town doesn't make a coin priceless.
static func read(city: City, food_price: float) -> void:
	for nation: Dictionary in get_nations(city):
		var good: String = nation["good"]
		var wanted: int = 0
		var held: int = 0
		for household: Household in city.households:
			wanted += get_wanted(city, household, good)
			held += TownLedger.get_share(household, good)
		nation["wanted"] = wanted
		nation["held"] = held
		if wanted > 0:
			var price: float = CoinMarket.get_price(get_metal_worth(nation), float(wanted), float(held) + EconomyBalance.FOREIGN_WITHIN_REACH * float(wanted), 0.0)
			nation["value"] = maxf(0.001, snappedf(price / food_price, 0.001))
		city.market_prices[good] = nation["value"]

# How many of the nation's coins one foreign coin fetches here.
static func get_rate(city: City, good: String) -> float:
	return float(get_nation(city, good)["value"]) / maxf(0.0001, NationCoin.get_value(city))

# And in another town, before anyone's gain or fee.
static func get_rate_in(city: City, town: Dictionary, good: String) -> float:
	return NationTrade.get_price(city, town, good) / NationTrade.get_price(city, town, COIN)

# --- Coins in other towns (NationTrade's stocks) ------------------------------------------------------

# Whose coin it is, seen from a town: {"policy", "event", "own"} (own: the town's nation strikes it).
static func get_issuer(city: City, town: Dictionary, coin: String) -> Dictionary:
	var own: bool = coin == str(town.get("coin", COIN))
	if coin == COIN and not FreeCoin.get_issuer(city).is_empty():
		return {"policy": FreeCoin.get_issuer(city)["policy"], "event": FreeCoin.get_issuer(city)["event"], "own": own}
	if coin == COIN:
		return {"policy": NationPolicy.get_policy(city), "event": city.nation.get("event", NationPolicy.PEACE), "own": own}
	var nation: Dictionary = get_nation(city, coin)
	return {"policy": nation["policy"], "event": nation["event"], "own": own}

# The part of a town's usual want of coin that goes to this one.
static func get_town_want(city: City, town: Dictionary, coin: String) -> float:
	var issuer: Dictionary = get_issuer(city, town, coin)
	# Coin of the player's own is wanted anywhere only as far as it is trusted (NationMint).
	var trust: float = NationMint.get_trust(city) if coin == COIN else 1.0
	return trust * (1.0 if issuer["own"] else EconomyBalance.FOREIGN_TOWN_SHARE * get_standing(issuer["policy"], issuer["event"]))

# What a town settles at against a usual want: more of a coin much struck, and of foreign coins more or
# less by whom it trades with. So one coin is dear in one town and cheap in another.
static func get_town_fill(city: City, town: Dictionary, coin: String) -> float:
	var issuer: Dictionary = get_issuer(city, town, coin)
	var fill: float = float(EconomyBalance.NATION_MINT_STOCK[issuer["policy"]["mint"]])
	if issuer["own"]:
		return fill
	var id: int = int(city.nation["id"] if coin == COIN else get_nation(city, coin)["id"])
	var roll: int = posmod(hash([int(town["id"]), str(town["name"]), "money", id]), 3)
	return fill * float(EconomyBalance.FOREIGN_TOWN_FILL[roll])

# --- Families come and go -----------------------------------------------------------------------------

static func take_away(city: City, household: Household) -> void:
	for good: String in get_goods(city):
		var purse: int = TownLedger.get_share(household, good)
		if purse > 0:
			city.remove_resource(good, purse, "taken_away")
			TownLedger.set_share(household, good, 0)

# --- The community's changing table --------------------------------------------------------------------

static func get_margin(city: City) -> float:
	return float(city.nation.get("table", 0.0))

static func set_margin(city: City, margin: float) -> void:
	if MARGINS.has(margin):
		city.nation["table"] = margin

# After the market day's deals the community changes money: it buys families' spare foreign coin for a
# little under the rate and sells its own for a little over, with half its chest and half of each coin it
# holds. A family comes only if the exchange still suits it, so a wide margin finds few takers.
static func hold_table(day: CoinMarket.Day, ordered: Array[Household]) -> void:
	var city: City = day.city
	var margin: float = get_margin(city)
	city.nation["table_news"] = ""
	if margin <= 0.0 or get_law(city) == BARRED:
		return
	var news: Array[String] = []
	for nation: Dictionary in get_nations(city):
		var good: String = nation["good"]
		var rate: float = float(day.prices[good]) / float(day.prices[COIN])
		var low: float = rate * (1.0 - margin)
		var high: float = rate * (1.0 + margin)
		var chest: int = TownLedger.get_community(city, COIN) / 2
		var stock: int = TownLedger.get_community(city, good) / 2
		var bought: int = 0
		var sold: int = 0
		for household: Household in ordered:
			var ours: float = CoinMarket.get_coin_feeling(day, household)
			var theirs: float = rate * get_feeling(city, household, good)
			var spare: int = int(day.offers[household.id].get(good, 0))
			var want: int = int(day.wants[household.id].get(good, 0))
			if spare > 0 and low * get_after_fee(get_law(city)) * ours >= theirs:
				var coins: int = int(floor(minf(float(spare) * low, float(chest))))
				if coins > 0:
					var units: int = mini(spare, int(ceil(float(coins) / low - 0.0001)))
					change(city, household, good, -units, coins)
					take_fee(city, household, coins)
					chest -= coins
					bought += units
			elif want > 0 and theirs >= high * ours:
				var purse: int = NationCoin.get_purse(household) - int(day.wanted_coins[household.id]) / 2
				var units: int = mini(mini(want, stock), int(floor(float(purse) / high)))
				if units > 0:
					var coins: int = int(ceil(float(units) * high - 0.0001))
					change(city, household, good, units, -coins)
					take_fee(city, null, coins)
					stock -= units
					sold += units
		if bought > 0:
			news.append("bought %s" % NationTrade.name_amount(city, good, bought))
		if sold > 0:
			news.append("sold %s" % NationTrade.name_amount(city, good, sold))
	city.nation["table_news"] = "Last market day it %s." % ", ".join(news) if not news.is_empty() else "Nobody came to it last market day."

# Between a family and the community: only shares move, both coins stay in town.
static func change(city: City, household: Household, good: String, units: int, coins: int) -> void:
	TownLedger.set_share(household, good, TownLedger.get_share(household, good) + units)
	TownLedger.set_share(household, COIN, NationCoin.get_purse(household) + coins)
