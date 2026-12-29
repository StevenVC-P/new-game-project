class_name CommunityLevers
extends RefCounted

# How the player brings families' goods into the community's hands in a nation's town, to trade or build
# with (owner, 2026-12-23; docs/COINS_AND_NATIONS.md). The standing way is each trade's share of what
# families make (TownCompact). Beside it:
# - a market toll: part of the coin families take at market and from traders;
# - buying: the community pays coin for what families can spare, and nobody minds;
# - a levy: once a season the community takes a quarter of what families can spare of one good, and pays
#   nothing. It costs trust, least with families who believe in giving and most with those who don't.
# Never what a family keeps for itself (TownMarket.get_keep). Kept in City.nation: "toll", "toll_carry",
# "toll_month", "lever_good", "levy_day", "lever_news".

const TOLLS: Array[float] = [0.0, 0.05, 0.1, 0.2]

# --- The toll ---------------------------------------------------------------------------------------

static func get_toll(city: City) -> float:
	return float(city.nation.get("toll", 0.0))

static func set_toll(city: City, rate: float) -> void:
	if TOLLS.has(rate):
		city.nation["toll"] = rate

# What coin is worth to a seller who will pay the toll on it: it asks the buyer for half the toll and
# bears the rest. (Asking for all of it, a toll of a fifth stopped every sale for coin.)
static func get_after_toll(city: City) -> float:
	return 1.0 - 0.5 * get_toll(city)

# The community's part of coin a family has just been paid; fractions carry over.
static func take_toll(city: City, household: Household, coins: int) -> void:
	var rate: float = get_toll(city)
	if rate <= 0.0:
		return
	var due: float = float(city.nation.get("toll_carry", 0.0)) + rate * float(coins)
	var whole: int = mini(int(floor(due + 0.0001)), NationCoin.get_purse(household))
	city.nation["toll_carry"] = snappedf(due - float(whole), 0.001)
	TownLedger.set_share(household, NationCoin.COIN, NationCoin.get_purse(household) - whole)
	city.nation["toll_taken"] = int(city.nation.get("toll_taken", 0)) + whole

# --- Buying and levying -------------------------------------------------------------------------------

# What each family can spare of a good: {household id: units}.
static func get_spare(city: City, good: String) -> Dictionary:
	var spare: Dictionary = {}
	for household: Household in city.households:
		var units: int = int(CoinMarket.get_offers(city, household).get(good, 0))
		if units > 0:
			spare[household.id] = units
	return spare

static func count(spare: Dictionary) -> int:
	return spare.values().reduce(func(total: int, units: int) -> int: return total + units, 0)

# The goods families can spare any of, most worth first.
static func get_goods(city: City) -> Array[String]:
	var totals: Dictionary = {}
	for household: Household in city.households:
		var offers: Dictionary = CoinMarket.get_offers(city, household)
		for good: String in offers:
			# Foreign coin is changed at its own table (ForeignCoin).
			if int(offers[good]) > 0 and not ForeignCoin.is_foreign(good):
				totals[good] = int(totals.get(good, 0)) + int(offers[good])
	var goods: Array[String] = []
	goods.assign(totals.keys())
	goods.sort_custom(func(a: String, b: String) -> bool:
		var worth_a: float = float(totals[a]) * NationTrade.get_local_price(city, a)
		var worth_b: float = float(totals[b]) * NationTrade.get_local_price(city, b)
		return a < b if is_equal_approx(worth_a, worth_b) else worth_a > worth_b)
	return goods

static func get_good(city: City) -> String:
	var goods: Array[String] = get_goods(city)
	var chosen: String = str(city.nation.get("lever_good", ""))
	return chosen if goods.has(chosen) else (goods[0] if not goods.is_empty() else "")

static func choose_good(city: City, steps: int) -> void:
	var goods: Array[String] = get_goods(city)
	if not goods.is_empty():
		city.nation["lever_good"] = goods[posmod(goods.find(get_good(city)) + steps, goods.size())]

# What the community would buy now, {"units", "coins"}: up to a quarter of what families can spare, as
# far as its coin goes, at the market's price.
static func get_purchase(city: City, good: String) -> Dictionary:
	var price: float = NationTrade.get_local_price(city, good) / maxf(0.0001, NationCoin.get_value(city))
	var chest: int = TownLedger.get_community(city, NationCoin.COIN)
	var units: int = mini(int(ceil(float(count(get_spare(city, good))) * EconomyBalance.LEVY_SHARE)), int(floor(float(chest) / price)))
	return {"units": units, "coins": mini(chest, int(ceil(float(units) * price - 0.0001)))}

# Families sell in proportion to what they can spare, and share the coin by what each sold.
static func buy(city: City, good: String) -> int:
	var deal: Dictionary = get_purchase(city, good)
	if good == "" or int(deal["units"]) <= 0 or int(deal["coins"]) <= 0:
		return 0
	var ids: Array[int] = get_ids(city)
	var spare: Dictionary = get_spare(city, good)
	var sold: Dictionary = TownMarket.allocate_ids(spare, count(spare), int(deal["units"]), ids)
	var weights: Dictionary = {}
	for id: int in sold:
		if int(sold[id]) > 0:
			weights[id] = float(sold[id])
	var paid: Dictionary = TownMarket.split_ids(int(deal["coins"]), weights, ids)
	for id: int in weights:
		var household: Household = city.get_household_by_id(id)
		TownLedger.set_share(household, good, TownLedger.get_share(household, good) - int(sold[id]))
		TownLedger.set_share(household, NationCoin.COIN, NationCoin.get_purse(household) + int(paid.get(id, 0)))
		household.market_sales += int(sold[id])
	city.nation["lever_news"] = "Bought %s from %d families for %s." % [NationTrade.name_amount(city, good, int(deal["units"])), weights.size(), NationCoin.name_amount(city, int(deal["coins"]))]
	return int(deal["units"])

static func get_ids(city: City) -> Array[int]:
	var ids: Array[int] = []
	for household: Household in city.households:
		ids.append(household.id)
	ids.sort()
	return ids

static func get_levy_wait(city: City) -> int:
	return maxi(0, int(city.nation.get("levy_day", -EconomyBalance.LEVY_WAIT_DAYS)) + EconomyBalance.LEVY_WAIT_DAYS - city.construction.day)

static func get_levy_units(city: City, good: String) -> int:
	return get_spare(city, good).values().reduce(func(total: int, units: int) -> int: return total + int(floor(float(units) * EconomyBalance.LEVY_SHARE)), 0)

static func levy(city: City, good: String) -> int:
	if good == "" or get_levy_wait(city) > 0 or get_levy_units(city, good) <= 0:
		return 0
	var taken: int = 0
	var families: int = 0
	var spare: Dictionary = get_spare(city, good)
	for id: int in get_ids(city):
		var units: int = int(floor(float(int(spare.get(id, 0))) * EconomyBalance.LEVY_SHARE))
		if units <= 0:
			continue
		var household: Household = city.get_household_by_id(id)
		TownLedger.set_share(household, good, TownLedger.get_share(household, good) - units)
		city.social.adjust_trust(household, -get_levy_grudge(household), "the community levied its goods")
		taken += units
		families += 1
	city.nation["levy_day"] = city.construction.day
	city.nation["lever_news"] = "Levied %s from %d families; they trust the community less." % [NationTrade.name_amount(city, good, taken), families]
	return taken

# The trust a levy costs with a family: less with one that leans toward giving.
static func get_levy_grudge(household: Household) -> float:
	var lean: float = 0.0
	for value_id: String in TownCompact.GIVING_VALUES:
		lean += float(HouseholdCharacter.get_strength(household, value_id))
	for value_id: String in TownCompact.KEEPING_VALUES:
		lean -= float(HouseholdCharacter.get_strength(household, value_id))
	return clampf(EconomyBalance.LEVY_GRUDGE * (1.0 - 0.25 * lean), 0.1, 1.5)

# The player's choices on the Trade page (main.apply_city_action).
static func act(city: City, option: Dictionary) -> void:
	if not NationCoin.is_on(city):
		return
	match str(option["do"]):
		"toll":
			set_toll(city, float(option["rate"]))
		"table":
			ForeignCoin.set_margin(city, float(option["margin"]))
		"money":
			FreeCoin.act(city, option)
		"good":
			choose_good(city, int(option["steps"]))
		"buy":
			buy(city, get_good(city))
		"levy":
			levy(city, get_good(city))
