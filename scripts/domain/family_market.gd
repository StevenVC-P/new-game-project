class_name FamilyMarket
extends RefCounted

# Families reckon every good at market from their own current and future needs, and prices come from
# supply and demand alone (owner, 2026-12-03: "no price caps/floors when it comes to bartering";
# 2026-12-12: "prices are supposed to be driven by supply and demand, and families figure out what their
# demand is based on their current and future needs"). Behind the city meta "family_market", off by
# default; docs/MARKET_MODEL.md.
#
# Under the meta, each family plans over the horizon its values set (FamilyWood.get_horizon_months: 1, 3,
# 6 or 12 months; the wood reckoning's horizon, now every good's). What it keeps back from market:
# - food: its eating over the horizon. Food comes in at harvest, so what its fields will bring is not
#   counted against it: a family keeps what it will eat until then.
# - wood: its hearth over the horizon, season by season, less its own cutting over the same days
#   (FamilyWood.get_keep), whether or not the wood reckoning's plans are on.
# - tools: its holding's upkeep over the horizon when it keeps the holding up, less what its own
#   toolmaking will bring it over the same days.
# Every good also keeps what its own sites still wait for, and the inputs its workshop uses
# (TownMarket.get_keep adds them, as without the meta). What it holds beyond its keep it offers; what
# its keep is short of what it holds it wants to buy, as far as its food beyond its keep pays.
#
# The price of every good is its worth scaled by the town's demand against supply, with no cap or
# floor (TownMarket.hold); only a division by a price is guarded (EconomyBalance.WOOD_PRICE_EPSILON).

const META: String = "family_market"
# M2, measured apart from M1: work choice reads market prices. Needs family_market.
const META_WORK: String = "market_work"

static func is_on(city: City) -> bool:
	return city.has_meta(META) and TownMarket.is_on(city)

# Whether a good's market price goes uncapped: every good under this meta, and wood under the wood
# reckoning (WOOD2, which uncapped wood first).
static func is_uncapped(city: City, good: String) -> bool:
	return is_on(city) or (good == TownInfluence.ACTIVITY_WOOD and FamilyWood.is_on(city))

# The price demand and supply make, uncapped: no trade is offered unless both are above zero, so the
# ratio is finite.
static func get_uncapped_price(good: String, demand: int, supply: int) -> float:
	return maxf(snappedf(TownMarket.get_base_price(good) * sqrt(float(demand) / float(supply)), 0.01), EconomyBalance.WOOD_PRICE_EPSILON)

static func get_horizon_days(household: Household) -> int:
	return FamilyWood.get_horizon_days(household)

# What the family keeps back of a good for its own needs over its horizon, before its sites and workshop
# (TownMarket.get_keep adds those). 0 for a good it has no standing need of.
static func get_need_keep(city: City, household: Household, good: String) -> float:
	var horizon: int = get_horizon_days(household)
	match good:
		TownInfluence.ACTIVITY_FOOD:
			return HouseholdEconomy.get_daily_need(household) * float(horizon)
		TownInfluence.ACTIVITY_WOOD:
			return FamilyWood.get_keep(city, household) if TownFuel.is_on(city) else 0.0
		TownInfluence.ACTIVITY_TOOLS:
			return maxf(0.0, get_upkeep_tools_over(city, household, horizon) - get_making_over(city, household, good, horizon))
	return 0.0

# The tools its holding's upkeep takes over `horizon` days, when it keeps the holding up itself.
static func get_upkeep_tools_over(city: City, household: Household, horizon: int) -> float:
	var holding: Building = FamilyInitiative.get_holding(city, household)
	if holding == null or not holding.needs_maintenance() or city.get_upkeep_payer(holding) != household:
		return 0.0
	return float(holding.get_maintenance_tool_cost()) * float(horizon) / float(maxi(1, holding.get_maintenance_interval()))

# --- Supply follows price (M2, meta "market_work") --------------------------------------------------------------------
# A family weighing a trade (FamilyInitiative.get_work_desire, and so the occupation review) reads what
# the trade's goods fetch at market against their worth: MARKET_PRICE_WEIGHT for each doubling of the
# price over the worth, as much against for each halving. Once the market has priced a good, the price
# is how a family judges whether the town has hands enough at the work, so the "others already make it"
# terms give way to it (they guessed at the same thing from a head count). Before any market day has
# priced a good, families judge by who else does the work, as without the meta. Food is what goods are
# paid in and has no price of its own: food work keeps its own terms.

# Whether a family judges a good's work by its market price: both metas on, a good other than food, and a
# price the market has set.
static func reads_price(city: City, good: String) -> bool:
	return city.has_meta(META_WORK) and is_on(city) and good != TownInfluence.ACTIVITY_FOOD and city.market_prices.has(good)

static func get_price_ratio(city: City, good: String) -> float:
	return maxf(TownMarket.get_price(city, good), EconomyBalance.WOOD_PRICE_EPSILON) / maxf(TownMarket.get_base_price(good), EconomyBalance.WOOD_PRICE_EPSILON)

static func add_price_term(city: City, good: String, terms: Array) -> void:
	if not reads_price(city, good):
		return
	var ratio: float = get_price_ratio(city, good)
	var weight: float = EconomyBalance.MARKET_PRICE_WEIGHT * log(ratio) / log(2.0)
	if absf(weight) < 0.01:
		return
	var name: String = GoodsNeedBucketHelper.get_good_display_name(good).to_lower()
	var price: String = "%.2f" % TownMarket.get_price(city, good)
	if ratio >= 1.0:
		FamilyInitiative.add(terms, weight, "%s fetch %s food at market, %.1f times their worth" % [name, price, ratio])
	else:
		FamilyInitiative.add(terms, weight, "%s fetch only %s food at market, under their worth" % [name, price])

# What its own holding will bring it of a good over `horizon` days: its output at today's pace, less the
# compact's share. Goods made all year only: wood's seasons are FamilyWood's, and food is kept whole.
static func get_making_over(city: City, household: Household, good: String, horizon: int) -> float:
	var holding: Building = FamilyInitiative.get_holding(city, household)
	if holding == null or not holding.can_produce() or HouseholdEconomy.get_holding_output(holding) != good:
		return 0.0
	return FamilyInitiative.get_building_output(city, holding) * float(horizon) * (1.0 - TownCompact.get_rate(city, good))

# --- Work's worth (C1, meta "market_worth"; docs/CITIES_DIRECTION.md) ------------------------------
# A workshop's family doesn't use up inputs that fetch more at market than what it makes of them is
# worth. Inputs are valued at their last market price (their worth before any market day). The output
# is valued at its market price or its worth, whichever is higher. A glut of the output is M2's to
# answer, through work choice. Valuing it at the glut price instead would stall a workshop for good,
# because a good no one offers keeps its last price.
# The trace that led here: under M1, cheap wood let the toolmaker glut the town with tools, and
# carvers then used the community's tools while they fetched 7 to 29 times their worth, until the
# farms' upkeep had none (docs/market/MARKET_MEASURE.md, C1 trace).
const META_WORTH: String = "market_worth"

static func is_worth_on(city: City) -> bool:
	return city.has_meta(META_WORTH) and is_on(city)

static func inputs_outworth(city: City, output: String, inputs: Dictionary) -> bool:
	if inputs.is_empty() or not is_worth_on(city):
		return false
	var cost: float = 0.0
	for input: String in inputs.keys():
		cost += TownMarket.get_price(city, input) * float(inputs[input])
	return cost > maxf(TownMarket.get_price(city, output), TownMarket.get_base_price(output))

# --- What the player reads (M3) ------------------------------------------------------------------
# The last market day's offers and wants by good, noted as the market day reckons them (TownMarket.hold),
# so the Overview reads them without working anything out again: a page read never touches the town.
# Not saved: a loaded game shows its market from the next market day.
static var _readings: Dictionary = {}

static func clear_reading(city: City) -> void:
	_readings[city.get_instance_id()] = {}

static func note_good(city: City, good: String, reading: Dictionary) -> void:
	var town: Dictionary = _readings.get(city.get_instance_id(), {})
	town[good] = reading
	_readings[city.get_instance_id()] = town

static func get_reading(city: City) -> Dictionary:
	return _readings.get(city.get_instance_id(), {})

# How far from its worth a good counts as dear or cheap on the card.
const DEAR_RATIO: float = 1.5
const CHEAP_RATIO: float = 0.67

# The market card's lines: each good that was dear, cheap, or wanted with none offered on the last
# market day, dearest first. Empty when nothing stood out.
static func get_card_lines(city: City) -> Array[String]:
	var notable: Array = []
	var reading: Dictionary = get_reading(city)
	for good: String in reading.keys():
		var r: Dictionary = reading[good]
		var name: String = GoodsNeedBucketHelper.get_good_display_name(good).to_lower()
		var wanted: String = "%d famil%s wanted %d" % [int(r["buyers"]), "y" if int(r["buyers"]) == 1 else "ies", int(r["wanted"])]
		var offered: String = "%d offered %d" % [int(r["sellers"]), int(r["offered"])]
		if int(r["wanted"]) > 0 and int(r["offered"]) <= 0:
			notable.append([INF, "No one offered %s: %s." % [name, wanted]])
			continue
		if int(r["wanted"]) <= 0 or int(r["offered"]) <= 0 or not city.market_last.has(good):
			continue
		var ratio: float = get_price_ratio(city, good)
		if ratio >= DEAR_RATIO:
			notable.append([ratio, "%s fetch %.1f times their worth: %s, %s." % [name.capitalize(), ratio, wanted, offered]])
		elif ratio <= CHEAP_RATIO:
			notable.append([ratio, "%s fetch under their worth: %s, %s." % [name.capitalize(), offered, wanted]])
	notable.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var lines: Array[String] = []
	for entry: Array in notable:
		lines.append(str(entry[1]))
	return lines
