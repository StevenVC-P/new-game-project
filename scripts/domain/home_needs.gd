class_name HomeNeeds
extends RefCounted

# What a home needs beyond its roof, food, fire and clothes, need by need (owner, 2026-12-24;
# docs/PRODUCTION_LINES_AS_BUILT.md, What homes need). With the product lines on, "household goods" is no
# longer one heap: a home wants something for its table, light, washing, comfort, treats, beauty and
# learning (EconomyBalance.HOME_NEED_GOODS), and a thing for one does nothing for another.
#
# Each home meets each need for itself. When the last thing it had for a need is used up or worn out it
# takes another: its own first, then the community's, then one bought from a family with one to spare, in
# coin where the town has a coin and else in food, and only where that costs it a small part of what it
# has. So a home may be lit and have no soap, and a poor one goes without wine.
#
# A home counts as having household goods (HomeLadder) with any HOME_NEEDS_FOR_GOODS of them. What
# each need does besides, and what families want of them, is WayOfLife.
#
# Kept in Household.ladder_supplied under "home:<need>": the day until which the home has it.

const PREFIX: String = "home:"
const NAMES: Dictionary = {
	"table": "A well-laid table", "light": "Light after dark", "washing": "Soap and washing", "comfort": "Comfortable rooms",
	"treats": "Drink and sweet things", "beauty": "Fine things to look at", "learning": "Books and learning",
}

static func is_on(city: City) -> bool:
	return ProductLines.is_on(city) and HomeLadder.is_on(city)

static func get_needs() -> Array:
	return EconomyBalance.HOME_NEED_GOODS.keys()

static func has(city: City, household: Household, need: String) -> bool:
	return int(household.ladder_supplied.get(PREFIX + need, -1)) > city.construction.day

static func get_met(city: City, household: Household) -> Array:
	return get_needs().filter(func(need: String) -> bool: return has(city, household, need))

static func is_furnished(city: City, household: Household) -> bool:
	return get_met(city, household).size() >= EconomyBalance.HOME_NEEDS_FOR_GOODS

# How many housed homes have each need met.
static func count(city: City) -> Dictionary:
	var counts: Dictionary = {}
	for need: String in get_needs():
		counts[need] = get_housed(city).filter(func(h: Household) -> bool: return has(city, h, need)).size()
	return counts

static func get_housed(city: City) -> Array[Household]:
	return city.households.filter(func(h: Household) -> bool: return h.housing_status == Household.RESIDENCE_HOUSED)

# --- The day ---------------------------------------------------------------------------------------------

# Every home sees to its needs, the best off first, as the store shares goods out (HomeLadder.get_supplied).
# Returns the household goods result City.resolve_soft_needs keeps: homes, and homes that have them.
static func resolve_day(city: City) -> Dictionary:
	var bucket: String = GoodsNeedBucketHelper.BUCKET_HOUSEHOLD_GOODS
	var before: int = city.get_available_need_bucket_amount(bucket)
	var homes: Array[Household] = get_housed(city)
	homes.sort_custom(func(a: Household, b: Household) -> bool: return a.ladder_rung > b.ladder_rung or (a.ladder_rung == b.ladder_rung and a.id < b.id))
	var furnished: int = 0
	# What the town has any of today, by need: most homes that go without look through goods no one has.
	var about: Dictionary = {}
	for need: String in get_needs():
		about[need] = (EconomyBalance.HOME_NEED_GOODS[need] as Dictionary).keys().filter(func(good: String) -> bool: return int(city.resources.get(good, 0)) > 0)
	for household: Household in homes:
		for need: String in WayOfLife.get_order(city, household):
			if not has(city, household, need):
				var good: String = take(city, household, need, about[need]) if not (about[need] as Array).is_empty() else ""
				if good != "":
					household.ladder_supplied[PREFIX + need] = city.construction.day + int(EconomyBalance.HOME_NEED_GOODS[need][good])
		if is_furnished(city, household):
			furnished += 1
	var status: String = "none" if homes.is_empty() else ("met" if furnished == homes.size() else ("low" if furnished > 0 else "unmet"))
	var severity: String = "neutral" if homes.is_empty() else ("positive" if status == "met" else "warning")
	return city.make_soft_need_result(bucket, status, severity, homes.size(), before, city.get_available_need_bucket_amount(bucket), furnished)

# Uses up one thing for a need and returns it, "" when the home must go without.
static func take(city: City, household: Household, need: String, goods: Array) -> String:
	for good: String in goods:
		if TownLedger.get_share(household, good) > 0 and int(city.resources.get(good, 0)) > 0:
			use(city, household, good, need)
			return good
	for good: String in goods:
		if mini(TownLedger.get_community(city, good), city.get_need_good_amount(good)) > 0:
			use(city, null, good, need)
			return good
	for good: String in goods:
		if city.get_need_good_amount(good) > 0 and buy(city, household, good, WayOfLife.get_spending(city, household, need)):
			use(city, household, good, need)
			return good
	return ""

static func use(city: City, owner: Household, good: String, need: String) -> void:
	city.remove_resource(good, 1, "home_" + need)
	if owner != null:
		TownLedger.set_share(owner, good, TownLedger.get_share(owner, good) - 1)

# One of a good from the family with the most of it, more than the one it keeps for its own home.
static func buy(city: City, household: Household, good: String, spending: float = EconomyBalance.HOME_NEED_SPENDING) -> bool:
	# Whether it can pay comes first, the cheapest question first: most homes that go without can't, and reckoning a
	# family's budget and looking through every other's goods for each cost a city's worth of time.
	var price: float = TownMarket.get_price(city, good)
	var payment: String = "food"
	var paid: int = int(ceil(price))
	if NationCoin.is_on(city) and NationCoin.get_value(city) > 0.0:
		var coins: int = int(ceil(price / NationCoin.get_value(city)))
		if float(coins) <= float(NationCoin.get_purse(household)) * spending:
			payment = NationCoin.COIN
			paid = coins
	var held: int = TownLedger.get_share(household, payment)
	if held < paid:
		return false
	if payment == "food" and (float(paid) > float(held) * spending or float(paid) > TownMarket.get_food_budget(city, household) * spending):
		return false
	var seller: Household = null
	for other: Household in city.households:
		if other != household and TownLedger.get_share(other, good) > (1 if seller == null else TownLedger.get_share(seller, good)):
			seller = other
	if seller == null:
		return false
	CoinMarket.move(household, seller, payment, paid)
	CoinMarket.move(seller, household, good, 1)
	if payment == NationCoin.COIN:
		CommunityLevers.take_toll(city, seller, paid)
	seller.market_sales += 1
	return true

# --- For the player ----------------------------------------------------------------------------------------

static func get_lines(city: City) -> Array[String]:
	var homes: int = get_housed(city).size()
	var counts: Dictionary = count(city)
	var lines: Array[String] = []
	for need: String in get_needs():
		lines.append("%s: %d of %d homes" % [NAMES[need], int(counts[need]), homes])
	return lines

static func get_answer(need: String) -> String:
	var goods: Array[String] = []
	for good: String in EconomyBalance.HOME_NEED_GOODS[need]:
		goods.append(GoodsNeedBucketHelper.get_good_display_name(good).to_lower())
	return "%s: %s." % [NAMES[need], ", ".join(goods)]
