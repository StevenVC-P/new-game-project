class_name OutsideDemand
extends RefCounted

# What other towns would buy, as a reason to take up work (off unless the city has the meta SWITCH).
# Towns live off what their land gives in plenty and trade for what it lacks (owner, 2026-12-25). Until
# this, a family weighed only its own town's wants, so a second quarry was always one too many.
#
# For a trade whose goods the nation's towns would take:
# - "others already make it" and "the town has more than it uses" count for less, as far as the towns
#   still have room for what the town already holds;
# - work that earns more there than a farm feeds here draws families, more on good land, less as hunger
#   nears.
# Both fade as the pile at home grows: goods nobody carries off are no living.

const SWITCH: String = "outside_demand"

static func is_on(city: City) -> bool:
	return city.has_meta(SWITCH) and NationTrade.is_on(city) and not NationTrade.get_towns(city).is_empty()

# {"room": 0-1, how far the towns would take more than the town holds; "earns": a day's work there against
# a farm's, in food; "town": who pays best}. Nothing when off or when no town would buy it.
static func read(city: City, occupation: String) -> Dictionary:
	var nothing: Dictionary = {"room": 0.0, "earns": 0.0, "town": ""}
	if not is_on(city):
		return nothing
	if not FamilyInitiative.has_memo(city):
		return work_out(city, occupation, nothing)
	var memo: Dictionary = FamilyInitiative.get_memo_table(city, "outside_demand")
	if not memo.has(occupation):
		memo[occupation] = work_out(city, occupation, nothing)
	return memo[occupation]

static func work_out(city: City, occupation: String, nothing: Dictionary) -> Dictionary:
	var good: String = FamilyInitiative.get_activity(occupation)
	if good == "" or not NationTrade.get_goods(city).has(good):
		return nothing
	var best: float = 0.0
	var buyer: String = ""
	var taken: float = 0.0
	for town: Dictionary in NationTrade.get_towns(city):
		if NationTrade.get_ban(city, town, good, NationTrade.COIN) != "":
			continue
		taken += NationTrade.get_wanted(city, town, good) * EconomyBalance.TRADE_STOCK_PART
		var price: float = NationTrade.get_price(city, town, good) * (1.0 - NationTrade.get_duty(city, town))
		if price > best:
			best = price
			buyer = str(town["name"])
	if buyer == "" or taken <= 0.0:
		return nothing
	for input: String in EconomyBalance.PRODUCTION[occupation]["inputs"]:
		best -= float(EconomyBalance.PRODUCTION[occupation]["inputs"][input]) * NationTrade.get_local_price(city, input)
	# Food the town will eat before the next harvest is no surplus to sell.
	var spare: float = float(city.resources.get(good, 0))
	if good == TownInfluence.ACTIVITY_FOOD and FamilyInitiative.get_food_ratio(city) < EconomyBalance.OUTSIDE_FOOD_RATIO:
		return nothing
	return {
		"room": clampf(1.0 - spare / taken, 0.0, 1.0),
		"earns": maxf(0.0, best) * city.get_base_building_output_amount(occupation) / EconomyBalance.FARM_FOOD_PER_DAY,
		"town": buyer,
	}

# How much of the town's own "enough of that" still counts: 1 when no one outside would buy.
static func get_enough_part(city: City, occupation: String) -> float:
	var outside: Dictionary = read(city, occupation)
	return 1.0 - float(outside["room"]) * clampf(float(outside["earns"]), 0.0, 1.0)

# `reach` is how good the land is where the family would work; `comfort` falls to 0 as hunger nears.
static func add_term(city: City, occupation: String, reach: float, comfort: float, terms: Array) -> void:
	var outside: Dictionary = read(city, occupation)
	var earns: float = float(outside["earns"]) * reach
	if earns <= 1.0 or float(outside["room"]) <= 0.0 or comfort <= 0.0:
		return
	var weight: float = EconomyBalance.OUTSIDE_DEMAND_WEIGHT * minf(1.0, log(earns) / log(2.0)) * float(outside["room"]) * comfort
	if weight >= 0.05:
		var name: String = GoodsNeedBucketHelper.get_good_display_name(FamilyInitiative.get_activity(occupation)).to_lower()
		FamilyInitiative.add(terms, weight, "%s would pay well for %s" % [outside["town"], name])
