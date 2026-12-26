class_name NeighboursCart
extends RefCounted

# Hungry neighbours put their coins together and send a cart for food (docs/HUNGRY_FAMILIES.md). Coin buys food only
# from someone who has it to sell: in a town where no one did, families starved with their purses full.
#
# - It goes when families are short, no one in town sells food, and there is no such cart on the road already.
# - Every short family with coin puts in what buys BUY_DAYS of its food, or all it has. Nothing else is sold: families'
#   own carts (FamilyCarts) sent wood and tools they needed, and one of their hands.
# - It buys at the town that gives the most, at that town's prices, and what comes home is shared by what each put in.
# - Coin spent is gone. A town that can't feed itself buys time by it, no more.
#
# On with the product lines, once chosen: kept in City.product_lines[KEY], so it is saved; the harness's meta is the
# same word. A cart on the road is kept in City.nation[KEY]: {"town", "food", "arrives", "parts": {family id: coins}}.

const KEY: String = "neighbours_cart"
const FOOD: String = "food"
const COIN: String = NationCoin.COIN

static func is_on(city: City) -> bool:
	return ProductLines.is_on(city) and (bool(city.product_lines.get(KEY, false)) or city.has_meta(KEY)) and NationTrade.is_on(city) and NationCoin.is_on(city) and not NationTrade.get_towns(city).is_empty()

static func turn_on(city: City) -> void:
	city.product_lines[KEY] = true

static func get_cart(city: City) -> Dictionary:
	return city.nation.get(KEY, {})

static func advance_day(city: City) -> void:
	if not is_on(city):
		return
	var cart: Dictionary = get_cart(city)
	if not cart.is_empty():
		if int(cart["arrives"]) <= city.construction.day:
			come_home(city, cart)
		return
	if is_wanted(city):
		send(city)

static func get_short(city: City) -> Array[Household]:
	return city.households.filter(func(household: Household) -> bool: return household.short_today and NationCoin.get_purse(household) > 0)

# No one sells food here: a family that could buy at home does (CoinMarket.buy_food).
static func is_wanted(city: City) -> bool:
	return not get_short(city).is_empty() and not city.households.any(func(household: Household) -> bool: return TownMarket.get_food_budget(city, household) >= 1.0)

# What each would put in, by a coin's worth at home prices.
static func get_parts(city: City) -> Dictionary:
	var parts: Dictionary = {}
	for household: Household in get_short(city):
		var wanted: float = EconomyBalance.NEIGHBOURS_CART_DAYS * HouseholdEconomy.get_daily_need(household)
		parts[household.id] = mini(NationCoin.get_purse(household), NationCoin.to_coins(city, wanted))
	return parts

static func find_town(city: City, coins: int) -> Dictionary:
	var best: Dictionary = {}
	for index: int in NationTrade.get_towns(city).size():
		var town: Dictionary = NationTrade.get_towns(city)[index]
		var food: int = NationTrade.get_most(city, town, COIN, coins, FOOD)
		var days: int = NationTrade.get_days(city, town)
		# The most food; the nearer of two alike.
		if food >= EconomyBalance.NEIGHBOURS_CART_LEAST and (best.is_empty() or food > int(best["food"]) or (food == int(best["food"]) and days < int(best["days"]))):
			best = {"town": index, "food": food, "days": days}
	return best

static func send(city: City) -> bool:
	var parts: Dictionary = get_parts(city)
	var coins: int = parts.values().reduce(func(sum: int, part: int) -> int: return sum + part, 0)
	var deal: Dictionary = find_town(city, coins)
	if deal.is_empty():
		return false
	var town: Dictionary = NationTrade.get_towns(city)[int(deal["town"])]
	for id: int in parts:
		var household: Household = city.get_household_by_id(id)
		TownLedger.set_share(household, COIN, NationCoin.get_purse(household) - int(parts[id]))
	city.remove_resource(COIN, coins, "traded")
	NationTrade.change_stock(city, town, COIN, coins)
	NationTrade.change_stock(city, town, FOOD, -int(deal["food"]))
	city.nation[KEY] = {"town": deal["town"], "food": deal["food"], "arrives": city.construction.day + 2 * int(deal["days"]), "parts": parts}
	city.nation["news"] = "%s put %s together, and sent a cart to %s for food." % [TownPetitions.plural(parts.size(), "hungry family", "hungry families"), NationCoin.name_amount(city, coins), town["name"]]
	return true

static func come_home(city: City, cart: Dictionary) -> void:
	city.nation.erase(KEY)
	var parts: Dictionary = cart["parts"]
	var coins: int = parts.values().reduce(func(sum: int, part: int) -> int: return sum + part, 0)
	var left: int = int(cart["food"])
	for id: int in parts:
		var household: Household = city.get_household_by_id(id)
		var food: int = mini(left, int(cart["food"]) * int(parts[id]) / maxi(1, coins))
		if household != null and food > 0:
			TownLedger.credit(city, household, FOOD, food, "traded")
			left -= food
	# The odd units, and the part of a family that is gone.
	if left > 0:
		city.add_resource(FOOD, left, "traded")
	city.nation["bought_by_neighbours"] = int(city.nation.get("bought_by_neighbours", 0)) + int(cart["food"])
	city.nation["news"] = "The neighbours' cart came home from %s with %d food." % [NationTrade.get_towns(city)[int(cart["town"])]["name"], int(cart["food"])]
