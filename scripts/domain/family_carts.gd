class_name FamilyCarts
extends RefCounted

# Families take their own goods to the nation's towns for food (docs/MIDDLE_YEARS.md; off unless the
# city has the meta "family_carts": on 48 matched towns it helped 11, hurt 16 and changed 21 not at all). Why: of seven towns that died out in the 2026-12-25 runs, most starved
# holding wood, tools or crafts, one of them 1,370 wood and 250 tools. The goods were families' own, the
# community's carts can't send those, and a family could sell only to a trader who happened to call.
#
# A family whose own food won't last, or any with goods to spare while the whole town runs short, loads a
# cart with whatever fetches the most food at the best of the towns. One of its grown hands is gone until the
# cart is home, so its work suffers; the crown takes its duty; the town it deals with pays less for each
# load after the first (NationTrade.get_most). A family with nothing to spare has nothing to send: it still
# needs its neighbours, or the player.
#
# Saved in City.nation["family_carts"]: [{family, town, give, give_amount, get_amount, arrives}].

const SWITCH: String = "family_carts"
const FOOD: String = "food"

static func is_on(city: City) -> bool:
	return city.has_meta(SWITCH) and NationTrade.is_on(city) and TownMarket.is_on(city) and not NationTrade.get_towns(city).is_empty()

static func get_carts(city: City) -> Array:
	return city.nation.get("family_carts", [])

static func is_away(city: City, household: Household) -> bool:
	return household != null and get_carts(city).any(func(cart: Dictionary) -> bool: return int(cart["family"]) == household.id)

# The part of a family's work it still does with one of its own on the road.
static func get_hands_left(city: City, household: Household) -> float:
	if household == null or get_carts(city).is_empty() or not is_away(city, household):
		return 1.0
	var hands: int = household.get_fit_adults()
	return float(maxi(0, hands - 1)) / float(maxi(1, hands))

static func advance_day(city: City) -> void:
	if not is_on(city):
		return
	come_home(city)
	# Each family thinks of it once a week, on a day of its own.
	for household: Household in city.households.duplicate():
		if posmod(household.id, EconomyBalance.FAMILY_CART_THINKS_DAYS) == city.construction.day % EconomyBalance.FAMILY_CART_THINKS_DAYS and wants_to_go(city, household):
			send(city, household, find_load(city, household))

static func wants_to_go(city: City, household: Household) -> bool:
	if household.get_fit_adults() <= 0 or is_away(city, household) or city.defense.is_called_up(household.id):
		return false
	return get_food_days(city, household) < EconomyBalance.FAMILY_CART_OWN_DAYS or get_town_days(city) < EconomyBalance.FAMILY_CART_TOWN_DAYS

# How long the family's own food and its part of the common store last.
static func get_food_days(city: City, household: Household) -> float:
	var need: float = maxf(0.1, HouseholdEconomy.get_daily_need(household))
	return CoinMarket.get_food(household) / need + float(TownLedger.get_community(city, FOOD)) / float(maxi(1, city.get_food_consumption_for_population(city.get_total_population())))

static func get_town_days(city: City) -> float:
	return float(city.resources.get(FOOD, 0)) / float(maxi(1, city.get_food_consumption_for_population(city.get_total_population())))

# What it would send, where, and what food it brings: the load that fetches the most. Nothing when none
# is worth the road.
static func find_load(city: City, household: Household) -> Dictionary:
	var best: Dictionary = {}
	var offers: Dictionary = CoinMarket.get_offers(city, household)
	var goods: Array = offers.keys()
	goods.sort()
	for good: String in goods:
		if good == FOOD:
			continue
		var amount: int = mini(int(offers[good]), TownLedger.get_share(household, good))
		amount = mini(amount, int(ceil(EconomyBalance.FAMILY_CART_WORTH / maxf(0.01, NationTrade.get_worth(city, good)))))
		if amount <= 0:
			continue
		for index in range(NationTrade.get_towns(city).size()):
			var brings: int = NationTrade.get_most(city, NationTrade.get_towns(city)[index], good, amount, FOOD)
			if brings >= EconomyBalance.FAMILY_CART_LEAST and (best.is_empty() or brings > int(best["get_amount"])):
				best = {"family": household.id, "town": index, "give": good, "give_amount": amount, "get_amount": brings}
	return best

static func send(city: City, household: Household, cart: Dictionary) -> void:
	if cart.is_empty():
		return
	var town: Dictionary = NationTrade.get_towns(city)[int(cart["town"])]
	var good: String = cart["give"]
	city.remove_resource(good, int(cart["give_amount"]), "traded")
	TownLedger.set_share(household, good, TownLedger.get_share(household, good) - int(cart["give_amount"]))
	NationTrade.change_stock(city, town, good, int(cart["give_amount"]))
	NationTrade.change_stock(city, town, FOOD, -int(cart["get_amount"]))
	household.market_sales += int(cart["give_amount"])
	cart["arrives"] = city.construction.day + 2 * NationTrade.get_days(city, town)
	if not city.nation.has("family_carts"):
		city.nation["family_carts"] = []
	city.nation["family_carts"].append(cart)
	city.nation["news"] = "%s took %s to %s, to come home with food." % [city.get_household_label(household.id), NationTrade.name_amount(city, good, int(cart["give_amount"])), town["name"]]

static func come_home(city: City) -> void:
	for cart: Dictionary in get_carts(city).duplicate():
		if int(cart["arrives"]) > city.construction.day:
			continue
		city.nation["family_carts"].erase(cart)
		var household: Household = city.get_household_by_id(int(cart["family"]))
		var town: String = str(NationTrade.get_towns(city)[int(cart["town"])]["name"])
		if household == null:
			# The family is gone, and the town has the use of it.
			city.add_resource(FOOD, int(cart["get_amount"]), "traded")
			city.nation["news"] = "A cart of %d food came home from %s to an empty house. The gathering took it in." % [int(cart["get_amount"]), town]
			continue
		TownLedger.credit(city, household, FOOD, int(cart["get_amount"]), "traded")
		city.nation["news"] = "%s came home from %s with %d food." % [city.get_household_label(household.id), town, int(cart["get_amount"])]
