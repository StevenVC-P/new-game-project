class_name CoinMarket
extends RefCounted

# The market day in a town with a coin (owner, 2026-12-23; docs/COINS_AND_NATIONS.md). TownMarket.hold
# hands over to this in a nation's town; a town with no coin keeps the older market day.
#
# Families deal one with another. A buyer walks the stalls that hold what it wants and weighs every way
# to pay: coin, spare food, or a spare good that seller wants. It takes whichever costs it least, and
# buys nothing that costs well over its worth. A seller asks more or less by its own values, and takes
# a payment at what that payment is worth to it: a coin-minded family likes coin, one of the old ways
# would rather have goods. So coin and barter run side by side, and neither is forced.
#
# Prices, a coin's among them, are worth x sqrt(wanted / there is), with no cap and no floor. They are
# reckoned in one yardstick (a food's worth in ordinary times). Coin and food are weighed by the stock
# against what families want to have by them; other goods by what is offered against what is wanted.
# Deals only move shares in the one store: nothing is made, lost or owed.

const COIN: String = NationCoin.COIN
const FOOD: String = "food"
const BY_COIN: String = "coin"
const BY_FOOD: String = "food"
const BY_GOODS: String = "goods"

# --- What families want and offer -------------------------------------------------------------------

# A month of what a family's own workplace could use, beyond what it may draw of the community's:
# {good: units}. Kept if it has it, wanted if not.
static func get_input_needs(city: City, household: Household) -> Dictionary:
	var needs: Dictionary = {}
	if not NationCoin.is_on(city) or not ProductLines.is_on(city):
		return needs
	var holding: Building = FamilyInitiative.get_holding(city, household)
	if holding == null or not holding.can_produce():
		return needs
	for recipe: Dictionary in ProductLines.get_recipes(BuildingTiers.get_base_type(holding.type)):
		if not ProductLines.can_make(city, holding, recipe) or not ProductLines.is_in_reach(city, holding, recipe) or ProductLines.get_fill(city, recipe) >= 1.0:
			continue
		var runs: float = float(EconomyBalance.LINE_RATE.get(recipe["good"], 1.0)) * float(EconomyBalance.COIN_INPUT_DAYS)
		for input: String in recipe["inputs"]:
			if input != FOOD:
				needs[input] = maxi(int(needs.get(input, 0)), int(ceil(runs * float(recipe["inputs"][input]))))
	for input: String in needs.keys():
		needs[input] = maxi(0, int(needs[input]) - maxi(0, TownLedger.get_community(city, input) - TownFuel.get_reserve(city, input)))
	return needs

# Everything a family would buy: what TownMarket reckons, food up to a month in hand, its workplace's
# inputs and gear, and one of each thing for the home that is on sale and it has none of.
static func get_wants(city: City, household: Household, on_sale: Dictionary) -> Dictionary:
	var wants: Dictionary = TownMarket.get_wants(city, household)
	var inputs: Dictionary = get_input_needs(city, household)
	for good: String in inputs:
		if on_sale.has(good):
			wants[good] = maxi(int(wants.get(good, 0)), int(inputs[good]) - TownLedger.get_share(household, good))
	for good: String in ForeignCoin.get_goods(city):
		var short: int = ForeignCoin.get_wanted(city, household, good) - TownLedger.get_share(household, good)
		if short > 0:
			wants[good] = short
	var food: int = int(ceil(HouseholdEconomy.get_daily_need(household) * float(EconomyBalance.COIN_WANTS_FOOD_DAYS) - get_food(household)))
	wants[FOOD] = maxi(0, food)
	if ProductLines.is_on(city):
		var holding: Building = FamilyInitiative.get_holding(city, household)
		for good: String in on_sale:
			if TownLedger.get_share(household, good) > 0:
				continue
			if is_for_home(good) or (holding != null and EconomyBalance.LINE_GEAR.has(good) and ProductLines.helps(EconomyBalance.LINE_GEAR[good], BuildingTiers.get_base_type(holding.type))):
				wants[good] = maxi(int(wants.get(good, 0)), 1)
	return wants

static func is_for_home(good: String) -> bool:
	return EconomyBalance.LINE_HOME_GOODS.has(good) or EconomyBalance.LINE_CLOTHING.has(good)

static func get_offers(city: City, household: Household) -> Dictionary:
	var offers: Dictionary = TownMarket.get_offers(city, household)
	var inputs: Dictionary = get_input_needs(city, household)
	for good: String in offers.keys():
		# Its own one of a thing for the home, or of gear it could use, is not for sale.
		var kept: int = int(inputs.get(good, 0)) + (1 if is_for_home(good) else 0)
		offers[good] = int(offers[good]) - kept
	for good: String in ForeignCoin.get_goods(city):
		var spare: int = ForeignCoin.get_spare(city, household, good)
		if spare > 0:
			offers[good] = spare
	offers[FOOD] = int(floor(TownMarket.get_food_budget(city, household)))
	return offers

# The food a family has to hand: its own in the store and its larder.
static func get_food(household: Household) -> float:
	return float(TownLedger.get_share(household, FOOD)) + household.larder

static func is_hungry(household: Household) -> bool:
	return get_food(household) < HouseholdEconomy.get_daily_need(household) * float(EconomyBalance.COIN_HUNGRY_DAYS)

# What a family asks against a good's price.
static func get_ask(household: Household) -> float:
	return 1.0 + EconomyBalance.COIN_HAGGLE_PER_POINT * float(HouseholdCharacter.get_strength(household, "hagglers") - HouseholdCharacter.get_strength(household, "fair_dealers"))

# --- Prices ----------------------------------------------------------------------------------------

static func get_price(worth: float, wanted: float, held: float, last: float) -> float:
	return maxf(EconomyBalance.WOOD_PRICE_EPSILON, worth * sqrt(wanted / held)) if wanted > 0.0 and held > 0.0 else last

# The coins a family wants by it: its usual purse and part of what it means to spend.
static func get_wanted_coins(city: City, household: Household, spending: float = 0.0) -> int:
	return NationCoin.to_coins(city, (NationCoin.get_purse_worth(household) + spending * EconomyBalance.COIN_SPENDING_SHARE) * NationMint.get_faith(city, household))

# Food's price in the yardstick: two months of the town's eating against the food there is.
static func get_food_price(city: City) -> float:
	var need: float = 0.0
	var held: float = float(maxi(0, int(city.resources.get(FOOD, 0))))
	for household: Household in city.households:
		need += HouseholdEconomy.get_daily_need(household) * float(EconomyBalance.MARKET_WANTS_FOOD_DAYS)
		held += household.larder
	return get_price(1.0, need, maxf(1.0, held), 1.0)

# Reads what coin is wanted and held (families' purses: the community's chest is out of use until it is
# spent) and sets a coin's worth. Returns its price in the yardstick.
static func read_coin(city: City, spending: Dictionary) -> float:
	var wanted: int = 0
	var held: int = 0
	for household: Household in city.households:
		wanted += get_wanted_coins(city, household, float(spending.get(household.id, 0.0)))
		held += NationCoin.get_purse(household)
	# Where no one strikes for the town, coins a trader could bring count for a little, as foreign ones do.
	var in_reach: float = EconomyBalance.FOREIGN_WITHIN_REACH * float(wanted) if FreeCoin.is_on(city) else 0.0
	var food_price: float = get_food_price(city)
	var price: float = get_price(NationCoin.get_metal_worth(city), float(wanted), float(held) + in_reach, NationCoin.get_value(city) * food_price)
	city.nation["wanted"] = wanted
	city.nation["held"] = held
	city.nation["value"] = snappedf(price / food_price, 0.001)
	return price

# --- The market day --------------------------------------------------------------------------------

static func hold(city: City, ordered: Array[Household]) -> void:
	DayRunner.run_all(get_parts(city, ordered))

# The market day in parts (DayRunner): what each brings, what each wants, the prices, then the rounds of buying.
static func get_parts(city: City, ordered: Array[Household]) -> Array:
	var day: Day = Day.new()
	day.city = city
	var parts: Array = DayRunner.each(ordered, func(household: Household) -> void: bring(day, household))
	parts.append_array(DayRunner.each(ordered, func(household: Household) -> void: want(day, household)))
	parts.append(func() -> void: open_stalls(day, ordered))
	for round_left in range(EconomyBalance.COIN_MARKET_ROUNDS, 0, -1):
		parts.append(func() -> void: go_round(day, ordered, round_left))
	parts.append(func() -> void:
		ForeignCoin.hold_table(day, ordered)
		record(day))
	return parts

static func bring(day: Day, household: Household) -> void:
	day.offers[household.id] = TownMarket.scale(get_offers(day.city, household), TownMarket.get_market_share(household))
	for good: String in day.offers[household.id]:
		day.supply[good] = int(day.supply.get(good, 0)) + int(day.offers[household.id][good])

static func want(day: Day, household: Household) -> void:
	day.wants[household.id] = TownMarket.scale(get_wants(day.city, household, day.supply), TownMarket.get_market_share(household))
	var worth: float = 0.0
	for good: String in day.wants[household.id]:
		day.demand[good] = int(day.demand.get(good, 0)) + int(day.wants[household.id][good])
		# Only what is on sale: nobody saves for what no one offers.
		if day.supply.has(good) and not ForeignCoin.is_foreign(good):
			worth += float(day.wants[household.id][good]) * TownMarket.get_base_price(good)
	day.spending[household.id] = worth

static func open_stalls(day: Day, ordered: Array[Household]) -> void:
	var city: City = day.city
	city.market_last = {}
	day.prices[COIN] = read_coin(city, day.spending)
	day.prices[FOOD] = get_food_price(city)
	ForeignCoin.read(city, float(day.prices[FOOD]))
	for good: String in ForeignCoin.get_goods(city):
		day.prices[good] = TownMarket.get_price(city, good) * float(day.prices[FOOD])
	set_prices(day)
	for index in range(ordered.size()):
		var household: Household = ordered[index]
		day.taste[household.id] = NationCoin.get_taste(household) * NationMint.get_faith(city, household)
		day.asks[household.id] = get_ask(household)
		day.wanted_coins[household.id] = get_wanted_coins(city, household)
		day.hungry[household.id] = is_hungry(household)
		for good: String in day.offers[household.id]:
			if not day.sellers.has(good):
				day.sellers[good] = [] as Array[Household]
			(day.sellers[good] as Array[Household]).append(household)

# Rounds, so the first at market doesn't clear the stalls; who goes first moves on each month.
static func go_round(day: Day, ordered: Array[Household], round_left: int) -> void:
	var first: int = int(day.city.resources.get("migration_month_index", 0))
	for step in range(ordered.size()):
		var buyer: Household = ordered[(first + step) % ordered.size()]
		for good: String in get_buying_order(day, buyer):
			var wanted: int = int(day.wants[buyer.id].get(good, 0))
			if wanted > 0 and day.sellers.has(good):
				buy(day, buyer, good, int(ceil(float(wanted) / float(round_left))), first + step)

# Prices in the yardstick for all goods brought or wanted; and in food, for the rest of the game.
static func set_prices(day: Day) -> void:
	var city: City = day.city
	var goods: Dictionary = day.supply.duplicate()
	goods.merge(day.demand)
	if FamilyMarket.is_on(city):
		FamilyMarket.clear_reading(city)
	var priced: Array[String] = []
	for good: String in goods:
		if good == FOOD or ForeignCoin.is_foreign(good):
			continue
		var wanted: int = int(day.demand.get(good, 0))
		var offered: int = int(day.supply.get(good, 0))
		day.prices[good] = get_price(TownMarket.get_base_price(good), float(wanted), float(offered), TownMarket.get_price(city, good) * float(day.prices[FOOD]))
		if wanted > 0 and offered > 0:
			priced.append(good)
			city.market_prices[good] = maxf(0.01, snappedf(float(day.prices[good]) / float(day.prices[FOOD]), 0.01))
		if FamilyMarket.is_on(city):
			FamilyMarket.note_good(city, good, {"offered": offered, "wanted": wanted, "sellers": count(day.offers, good), "buyers": count(day.wants, good)})
	FamilyMarket.fade_prices(city, priced)

static func count(by_family: Dictionary, good: String) -> int:
	return by_family.values().filter(func(goods: Dictionary) -> bool: return int(goods.get(good, 0)) > 0).size()

# Food first for a hungry family, then what keeps it warm and working, and things for the home last.
static func get_buying_order(day: Day, buyer: Household) -> Array:
	var goods: Array = (day.wants[buyer.id] as Dictionary).keys()
	var rank: Callable = func(good: String) -> int:
		if good == FOOD:
			return 0 if day.hungry[buyer.id] else 3
		if ForeignCoin.is_foreign(good):
			return 5
		return 1 if good == "wood" else (4 if is_for_home(good) else 2)
	goods.sort_custom(func(a: String, b: String) -> bool: return a < b if rank.call(a) == rank.call(b) else rank.call(a) < rank.call(b))
	return goods

# The best deal the buyer can find for up to `units` of a good, struck if it is worth having.
static func buy(day: Day, buyer: Household, good: String, units: int, walk: int) -> void:
	var stalls: Array[Household] = day.sellers[good]
	var best: Dictionary = {}
	for step in range(mini(stalls.size(), EconomyBalance.COIN_STALLS_VISITED)):
		var seller: Household = stalls[(walk + step) % stalls.size()]
		if seller == buyer or int(day.offers[seller.id].get(good, 0)) <= 0:
			continue
		for payment: String in get_payments(day, buyer, seller, good):
			var deal: Dictionary = weigh(day, buyer, seller, good, mini(units, int(day.offers[seller.id][good])), payment)
			if not deal.is_empty() and (best.is_empty() or float(deal["rate"]) < float(best["rate"]) - 0.0001):
				best = deal
	if best.is_empty():
		return
	var limit: float = EconomyBalance.COIN_HUNGRY_LIMIT if good == FOOD and day.hungry[buyer.id] else EconomyBalance.COIN_WORTH_LIMIT
	if float(best["rate"]) <= limit:
		strike(day, buyer, best)

# What the buyer has that the seller would take: coin, food, and any spare good the seller wants.
static func get_payments(day: Day, buyer: Household, seller: Household, good: String) -> Array[String]:
	var payments: Array[String] = [COIN]
	for spare: String in day.offers[buyer.id]:
		if spare != good and ForeignCoin.may_swap(day.city, good, spare) and int(day.offers[buyer.id][spare]) > 0 and (spare == FOOD or int(day.wants[seller.id].get(spare, 0)) > 0):
			payments.append(spare)
	return payments

# A deal in whole units: how many, what is paid, and its rate, the cost to the buyer over the goods'
# worth. Empty when the buyer can't pay for even one.
static func weigh(day: Day, buyer: Household, seller: Household, good: String, units: int, payment: String) -> Dictionary:
	var ask: float = float(day.prices[good]) * float(day.asks[seller.id])
	if ForeignCoin.is_foreign(good):
		ask /= ForeignCoin.get_after_fee(ForeignCoin.get_law(day.city))
	var taken_at: float = float(day.prices[payment]) * get_welcome(day, seller, payment)
	var most: int = get_most(day, buyer, seller, good, payment)
	var paid: int = maxi(1, int(ceil(float(units) * ask / taken_at - 0.0001)))
	if paid > most:
		units = int(floor(float(most) * taken_at / ask + 0.0001))
		paid = most
	if units <= 0 or paid <= 0:
		return {}
	var cost: float = float(paid) * float(day.prices[payment]) * get_reluctance(day, buyer, payment)
	return {"seller": seller, "good": good, "units": units, "payment": payment, "paid": paid, "rate": cost / (float(units) * float(day.prices[good]))}

static func get_most(day: Day, buyer: Household, seller: Household, good: String, payment: String) -> int:
	if payment == COIN:
		var purse: int = NationCoin.get_purse(buyer)
		# Things for the home and foreign coin come out of what a family has beyond half its usual purse.
		return maxi(0, purse - int(day.wanted_coins[buyer.id]) / 2) if is_for_home(good) or ForeignCoin.is_foreign(good) else purse
	var spare: int = int(day.offers[buyer.id].get(payment, 0))
	return spare if payment == FOOD else mini(spare, int(day.wants[seller.id].get(payment, 0)))

# What a payment is worth to the seller against its price.
static func get_welcome(day: Day, seller: Household, payment: String) -> float:
	if payment == COIN:
		return get_coin_feeling(day, seller) * CommunityLevers.get_after_toll(day.city)
	if payment == FOOD:
		return 1.0 if int(day.wants[seller.id].get(FOOD, 0)) > 0 else EconomyBalance.COIN_UNWANTED_FOOD
	return 1.0

# What parting with a payment costs the buyer against its price: goods it has no use for go easily.
static func get_reluctance(day: Day, buyer: Household, payment: String) -> float:
	if payment == COIN:
		return get_coin_feeling(day, buyer)
	return EconomyBalance.COIN_SPARE_GOOD

static func get_coin_feeling(day: Day, household: Household) -> float:
	return feel(float(day.taste[household.id]), NationCoin.get_purse(household), int(day.wanted_coins[household.id]))

# What coin is worth to a family against its price: its taste, and more the emptier its purse is
# against what it wants there, less the fuller. So a rich purse is spent freely and an empty one filled,
# and coin comes round again instead of lying with whoever sells the food.
static func feel(taste: float, purse: int, wanted: int) -> float:
	return taste * pow(float(wanted) / maxf(float(purse), float(wanted) * EconomyBalance.COIN_EMPTY_PURSE), EconomyBalance.COIN_PURSE_PULL)

static func strike(day: Day, buyer: Household, deal: Dictionary) -> void:
	var seller: Household = deal["seller"]
	var good: String = deal["good"]
	var payment: String = deal["payment"]
	var units: int = int(deal["units"])
	var paid: int = int(deal["paid"])
	move(seller, buyer, good, units)
	move(buyer, seller, payment, paid)
	if ForeignCoin.is_foreign(good):
		# Money for money, or goods for a foreign coin: an exchange, not a sale.
		ForeignCoin.take_fee(day.city, seller, paid if payment == COIN else 0)
		note(day.deals, "changed", 1)
	elif payment == COIN:
		CommunityLevers.take_toll(day.city, seller, paid)
	lower(day.offers[seller.id], good, units)
	lower(day.wants[buyer.id], good, units)
	if payment != COIN:
		lower(day.offers[buyer.id], payment, paid)
		lower(day.wants[seller.id], payment, paid)
	if ForeignCoin.is_foreign(good):
		return
	seller.market_sales += units
	note(day.traded, good, units)
	if good == "wood":
		note(day.wood_bought, buyer.id, units)
	if payment != FOOD and not ForeignCoin.is_coin(payment):
		note(day.traded, payment, paid)
		buyer.market_sales += paid
	var way: String = BY_COIN if payment == COIN else (BY_FOOD if payment == FOOD else BY_GOODS)
	note(day.deals, "foreign" if ForeignCoin.is_foreign(payment) else way, 1)
	if payment == COIN:
		note(day.deals, "coins", paid)
	elif payment == FOOD:
		note(day.food_paid, good, paid)

static func move(from: Household, to: Household, good: String, units: int) -> void:
	TownLedger.set_share(from, good, TownLedger.get_share(from, good) - units)
	TownLedger.set_share(to, good, TownLedger.get_share(to, good) + units)

static func lower(amounts: Dictionary, good: String, units: int) -> void:
	if amounts.has(good):
		amounts[good] = maxi(0, int(amounts[good]) - units)

static func note(tally: Dictionary, key: Variant, amount: int) -> void:
	tally[key] = int(tally.get(key, 0)) + amount

static func record(day: Day) -> void:
	var city: City = day.city
	for good: String in day.traded:
		city.market_last[good] = {"units": int(day.traded[good]), "price": TownMarket.get_price(city, good), "food": int(day.food_paid.get(good, 0))}
		city.market_traded[good] = int(city.market_traded.get(good, 0)) + int(day.traded[good])
	city.nation["month"] = day.deals
	TownMarket.note_wood_bought(city, day.wood_bought)

# --- Any day ----------------------------------------------------------------------------------------

# A family short of food today buys it with coin from families with food to spare, at the last market
# day's worth of a coin; those who ask least first. Returns the food it ate.
static func buy_food(city: City, household: Household, wanted: float) -> float:
	var value: float = NationCoin.get_value(city)
	if wanted <= 0.001 or value <= 0.0 or NationCoin.get_purse(household) <= 0:
		return 0.0
	var sellers: Array[Household] = city.households.filter(func(other: Household) -> bool: return other != household and TownMarket.get_food_budget(city, other) >= 1.0)
	sellers.sort_custom(func(a: Household, b: Household) -> bool:
		var taste_a: float = NationCoin.get_taste(a)
		var taste_b: float = NationCoin.get_taste(b)
		return a.id < b.id if is_equal_approx(taste_a, taste_b) else taste_a > taste_b)
	var bought: int = 0
	var need: int = int(ceil(wanted - 0.001))
	for seller: Household in sellers:
		var coin_worth: float = value * feel(NationCoin.get_taste(seller) * NationMint.get_faith(city, seller), NationCoin.get_purse(seller), get_wanted_coins(city, seller))
		var units: int = mini(need - bought, int(floor(TownMarket.get_food_budget(city, seller))))
		var coins: int = int(ceil(float(units) / coin_worth - 0.0001))
		if coins > NationCoin.get_purse(household):
			coins = NationCoin.get_purse(household)
			units = int(floor(float(coins) * coin_worth + 0.0001))
		if units <= 0 or coins <= 0:
			continue
		move(seller, household, FOOD, units)
		move(household, seller, COIN, coins)
		bought += units
		if bought >= need:
			break
	if bought <= 0:
		return 0.0
	city.nation["bought_hungry"] = int(city.nation.get("bought_hungry", 0)) + bought
	return TownCommons.give_from_own(city, household, minf(wanted, float(bought)))

# One market day's workings.
class Day:
	var city: City = null
	# By family id: {good: units} still offered and wanted, and how the family deals.
	var offers: Dictionary = {}
	var wants: Dictionary = {}
	# What its wants on sale here would cost, in the yardstick.
	var spending: Dictionary = {}
	var taste: Dictionary = {}
	var asks: Dictionary = {}
	var wanted_coins: Dictionary = {}
	var hungry: Dictionary = {}
	# By good.
	var supply: Dictionary = {}
	var demand: Dictionary = {}
	var prices: Dictionary = {}
	var sellers: Dictionary = {}
	var traded: Dictionary = {}
	var food_paid: Dictionary = {}
	# Deals by how they were paid, and the coins that changed hands.
	var deals: Dictionary = {}
	var wood_bought: Dictionary = {}
