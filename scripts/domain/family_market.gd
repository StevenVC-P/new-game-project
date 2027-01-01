class_name FamilyMarket
extends RefCounted

# Families reckon every good at market from their own current and future needs, and prices come from
# supply and demand alone (owner, 2026-12-03: "no price caps/floors when it comes to bartering";
# 2026-12-12: "prices are supposed to be driven by supply and demand, and families figure out what their
# demand is based on their current and future needs"). Behind the city meta "family_market", off by
# default; docs/MARKET_MODEL.md.
#
# Under the meta, each family plans over the horizon its values set (FamilyWood.get_horizon_months: 1, 3,
# 6 or 12 months). What it keeps back from market:
# - food: its eating over the horizon. Food comes in at harvest, so what its fields will bring is not
#   counted against it: a family keeps what it will eat until then.
# - wood: its hearth over the horizon, season by season, less its own cutting over the same days
#   (FamilyWood.get_keep).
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

# The whole living market as a town plays with it (City.live_market, saved; WholeWorld turns it on). The metas
# turn one part on alone, for comparison runs.
# Not among the parts: "community_inputs_paid", which charges a workshop twice under the shared compact.
static func turn_on(city: City) -> void:
	city.live_market = true

static func has_part(city: City, part: String) -> bool:
	return city.live_market or city.has_meta(part)

static func is_on(city: City) -> bool:
	return has_part(city, META) and TownMarket.is_on(city)

# The price demand and supply make, uncapped: supply is above zero (no price without it), so the ratio
# is finite; no demand reads as the lowest price a division may take (WOOD_PRICE_EPSILON).
static func get_uncapped_price(good: String, demand: int, supply: int) -> float:
	return maxf(snappedf(TownMarket.get_base_price(good) * sqrt(float(demand) / float(supply)), 0.01), EconomyBalance.WOOD_PRICE_EPSILON)

# C1c: the price paying demand makes. A want a buyer's food can't pay for is a want, not demand: at a
# price p each buyer's demand is what it would buy, limited by what its food budget pays at p (the
# trade's own limit, TownMarket.hold), plus units paid for in work. Paying demand falls as the price
# rises, so the price is where p = worth * sqrt(paying demand at p / supply), the same rule as before,
# found by bisection (deterministic). `unpaid_price` is the price from every want: when buyers can pay
# it, it is the price, as before. `supply` is at least one: paying wants with nothing offered raise the
# price against a nominal one (C1d). With no paying demand at all the caller leaves the last price
# (C1d: under C1c it fell to 0.01, and with nothing offered afterwards it stayed there for years).
# Before C1c one spare tool against forty wants no one could pay priced tools at 6.3 times their worth
# (fertile_valley_s2, docs/market/MARKET_MEASURE.md).
const PAYING_PRICE_STEPS: int = 40

static func get_paying_price(good: String, supply: int, buying: Dictionary, budget: Dictionary, ids: Array[int], unpaid_price: float) -> float:
	var low: float = EconomyBalance.WOOD_PRICE_EPSILON
	var high: float = unpaid_price
	if high <= low or get_paying_gap(good, supply, buying, budget, ids, high) >= 0.0:
		return high
	if get_paying_gap(good, supply, buying, budget, ids, low) < 0.0:
		return low
	for step in range(PAYING_PRICE_STEPS):
		var middle: float = (low + high) * 0.5
		if get_paying_gap(good, supply, buying, budget, ids, middle) >= 0.0:
			low = middle
		else:
			high = middle
	return maxf(snappedf(low, 0.01), EconomyBalance.WOOD_PRICE_EPSILON)

# How far the price paying demand at `price` makes lies above `price` (falls as `price` rises).
static func get_paying_gap(good: String, supply: int, buying: Dictionary, budget: Dictionary, ids: Array[int], price: float) -> float:
	return TownMarket.get_base_price(good) * sqrt(float(get_paying_demand(buying, budget, ids, price)) / float(supply)) - price

static func get_paying_demand(buying: Dictionary, budget: Dictionary, ids: Array[int], price: float) -> int:
	var demand: int = 0
	for id: int in ids:
		var units: int = int(buying.get(id, 0))
		if units > 0:
			demand += mini(units, int(floor(maxf(0.0, float(budget[id])) / price)))
	return demand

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
	if not (has_part(city, META_WORK) and is_on(city) and good != TownInfluence.ACTIVITY_FOOD and city.market_prices.has(good)):
		return false
	return is_live(city, good) or not is_review_on(city)

# C1f (meta "market_review", needs market_work; off by default): families act on prices. Before it a price
# weighed in a family's choice of work but never made it look: reviews came of hunger, cold, a calling or
# a shortage. balanced_s0's families would have cut wood by 4 to 9 points from day 240, with wood at 5
# times its worth, and none reviewed its work between days 180 and 330 (work_choice_trace.gd,
# docs/market/MARKET_MEASURE.md, C1f). Two rules:
# - a live price is news (gets_price_news): another good at PRICE_REVIEW_HIGH times its worth or more has
#   a family look at its work again (OccupationReview.PRICE). Not a good some family is already setting up
#   to make: its price can't have answered yet;
# - a price no one has paid lately tells nothing (is_live): PRICE_LIVE_DAYS after paying demand last set
#   it, families judge the work by who else does it, as before there was a price.
# A dear good calls families in; a cheap one sends none away (C1g). A price falls when buyers can't pay as
# much as when there is plenty: fertile_valley_2's woodcutters left cheap wood one by one while the town's
# store ran out, then its tools, then its food (work_change_trace.gd). A cheap good still weighs on a
# family that looks for another reason. Food has no market price, so dear goods don't call a family from
# food work while the town's food is insecure: nothing would speak for staying.
const META_REVIEW: String = "market_review"

static func is_review_on(city: City) -> bool:
	return has_part(city, META_REVIEW) and has_part(city, META_WORK) and is_on(city)

static func is_live(city: City, good: String) -> bool:
	return city.market_priced_days.has(good) and city.construction.day - int(city.market_priced_days[good]) <= EconomyBalance.PRICE_LIVE_DAYS

# Paying demand set a good's price today (TownMarket.hold).
static func note_priced(city: City, good: String) -> void:
	if is_review_on(city):
		city.market_priced_days[good] = city.construction.day

# Whether the market's prices give a family making `own` reason to look at its work again.
static func gets_price_news(city: City, own: String) -> bool:
	if not is_review_on(city):
		return false
	if own == TownInfluence.ACTIVITY_FOOD and FamilyInitiative.get_food_insecurity(city) >= OccupationReview.SHORTAGE_TRIGGER:
		return false
	for occupation: String in FamilyInitiative.get_occupations(city):
		var good: String = FamilyInitiative.get_activity(occupation)
		if good != own and reads_price(city, good) and get_price_ratio(city, good) >= EconomyBalance.PRICE_REVIEW_HIGH and not is_being_set_up(city, good):
			return true
	return false

static func is_being_set_up(city: City, good: String) -> bool:
	for project: ConstructionProject in city.construction.projects:
		if project.kind == ConstructionProject.KIND_BUILDING and FamilyInitiative.get_activity(project.building_type) == good:
			return true
	return false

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

# How hard a family goes on making wood or tools no one will take: at full pace while the town holds less than
# GLUT_DAYS of its use, then less and less, down to GLUT_LEAST. What other towns or the town's order want counts as
# wanted. Two woodcutters once cut 14,000 wood in five years for a town that burned 500 a year. Food is never a glut
# here (it feeds and spoils), and the product lines keep their own targets. 1 with the living market off.
static func get_glut_pace(city: City, building: Building) -> float:
	var good: String = FamilyInitiative.get_activity(building.type)
	if not city.live_market or not good in [TownInfluence.ACTIVITY_WOOD, TownInfluence.ACTIVITY_TOOLS]:
		return 1.0
	var stock: float = float(int(city.resources.get(good, 0)))
	if stock <= EconomyBalance.GLUT_FLOOR:
		return 1.0
	var enough: float = EconomyBalance.GLUT_FLOOR + get_season_use(city, good)
	var pace: float = clampf(2.0 - stock / enough, EconomyBalance.GLUT_LEAST, 1.0)
	if pace >= 1.0:
		return 1.0
	return 1.0 - (1.0 - pace) * TownOrders.get_enough_part(city, BuildingTiers.get_base_type(building.type), building)

# What the town will use of a good over GLUT_DAYS. While the workplaces work it is counted once (City.open_work): every
# workplace of the trade asks, and a count goes over them all. Any other time it is counted afresh, or a town saved and
# loaded since would find another figure than one that wasn't.
const USE_TODAY: String = "season_use"

static func get_season_use(city: City, good: String) -> float:
	if not city._notes.has(USE_TODAY):
		return FamilyInitiative.get_use(city, good, EconomyBalance.GLUT_DAYS)
	var uses: Dictionary = city._notes[USE_TODAY]
	if not uses.has(good):
		uses[good] = FamilyInitiative.get_use(city, good, EconomyBalance.GLUT_DAYS)
	return float(uses[good])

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

# A price that no trade stood behind is forgotten bit by bit: it goes back towards the good's usual worth. Without this one
# odd market day (a single load of wood in a cold month) set a price for years, and toolmakers stood idle beside full
# wood stores because wood was still thought dearer than tools (inputs_outworth).
const PART_FADES: String = "price_fades"

static func fade_prices(city: City, priced: Array[String]) -> void:
	if not WholeWorld.has_part(city, PART_FADES):
		return
	for good: String in city.market_prices:
		if not good in priced and good != "food" and not ForeignCoin.is_coin(good):
			city.market_prices[good] = snappedf(lerpf(float(city.market_prices[good]), TownMarket.get_base_price(good), EconomyBalance.PRICE_FADES), 0.01)

static func is_worth_on(city: City) -> bool:
	return has_part(city, META_WORTH) and is_on(city)

# `yields`: how many of the good the inputs make at once. Food put by is counted at what keeping it costs:
# what goes into the smokehouse or the cheese press would have spoiled.
static func inputs_outworth(city: City, output: String, inputs: Dictionary, yields: int = 1) -> bool:
	if inputs.is_empty() or not is_worth_on(city):
		return false
	var cost: float = 0.0
	for input: String in inputs.keys():
		if output != "food" or not (input in ["food", "milk"]):
			cost += TownMarket.get_price(city, input) * float(inputs[input])
	return cost > maxf(TownMarket.get_price(city, output), TownMarket.get_base_price(output)) * float(yields)

# --- The community's store comes to market (C1b, meta "community_market"; docs/MARKET_MODEL.md) -----
# Under the shared compact the community holds most of a town's goods, and workshops drew them free, so
# a price set from families' goods alone could say "tools cheap" while the community's tools ran out, or
# "glut" to the only toolmaker (docs/market/MARKET_MEASURE.md, the crash towns). Under the meta:
# - on market day the community is one more participant (TownLedger.COMMUNITY, first in id order): it
#   offers what it holds beyond its keep and wants what its keep is short of, paying and paid in its food
#   beyond the common table's reserve (TownCommons.get_reserve), so the price reads the whole town;
# - under its own meta "community_inputs_paid" (off in every arm), a workshop that draws the community's
#   goods buys them at the last market price, in food from its family's own beyond its keep, and draws
#   only what that food pays for (pay_for_inputs). Kept apart because it double-charges under the shared
#   compact, which already takes most of a workshop's output in return for supplying its inputs, and
#   because it locks a new workshop out: a family that has made nothing holds no food of its own to buy
#   its first inputs with (the marginal_s0 toolmaker made no tool in six years; MARKET_MEASURE, C1b).
#   The worth rule (market_worth) already stops a workshop burning inputs dearer than its goods.
# Its keep is the player's protected reserve of the good (TownInfluence.get_protected_reserve), the
# materials building sites wait for, and for wood the month it supplies (get_community_keep). The tool
# reserve W1 stays the player's to set (owner, 2026-12-03): nothing here turns it on.
const META_COMMUNITY: String = "community_market"

const META_INPUTS_PAID: String = "community_inputs_paid"

static func is_community_on(city: City) -> bool:
	return has_part(city, META_COMMUNITY) and is_on(city)

static func is_inputs_paid_on(city: City) -> bool:
	return city.has_meta(META_INPUTS_PAID) and is_community_on(city)

# C1e (meta "community_buys", needs community_market; off by default): the community reckons its wood a
# season ahead, as a family's keep looks over its horizon. It keeps back from sale the larger of this
# month's wood target and the coming season's (TownMarket.get_community_wood_target), so it doesn't
# offer in summer the wood its hearths burn in autumn. Under C1b the balanced_s0 community offered 51
# summer wood (the summer target is 0), wood fell to 0.3, every family farmed, and the community ran out
# in autumn (docs/market/MARKET_MEASURE.md, premise test). What it buys is unchanged: its hearths'
# reserve and its own sites, at C1d's paying-demand price from its food beyond the table's reserve.
# Buying wood ahead stays W2's, a player setting (owner, 2026-12-03): with W2 on it buys up to the same
# season-ahead keep, so the player's choice bids for winter wood in autumn (get_community_wood_buy_target;
# director's call under the owner's 2026-12-14 word).
const META_BUYS: String = "community_buys"

static func is_buys_on(city: City) -> bool:
	return has_part(city, META_BUYS) and is_community_on(city)

# The goods the community brings to market: those the town's stores show (TownLedger.get_shown_goods:
# iron under the iron line) and the workshops' inputs. Not food (what goods are paid in), and not
# clothing or pottery, which the home ladder hands out from the community's store (not at market yet:
# docs/MARKET_MODEL.md, Not in scope). Per town: one town's iron line must not list iron for another.
static func get_community_goods(city: City) -> Array[String]:
	var goods: Dictionary = {}
	for good: String in TownLedger.get_shown_goods(city):
		goods[good] = true
	for chain: Dictionary in EconomyBalance.PRODUCTION.values():
		for input: String in (chain["inputs"] as Dictionary).keys():
			goods[input] = true
	for left_out: String in [TownInfluence.ACTIVITY_FOOD, "clothing", Industries.POTTERY]:
		goods.erase(left_out)
	var sorted: Array[String] = []
	for good: String in goods.keys():
		sorted.append(good)
	sorted.sort()
	return sorted

# The wood the community keeps back from sale beyond its sites: the month it supplies, and under
# community_buys the coming season's month when that is more.
static func get_community_wood_sell_keep(city: City) -> int:
	var keep: int = TownMarket.get_community_wood_target(city)
	if is_buys_on(city):
		keep = maxi(keep, TownMarket.get_community_wood_target(city, (city.get_season_index() + 1) % 4))
	return keep

# The wood the community buys up to under W2: the month it supplies, and under community_buys the coming
# season's when that is more (what it keeps from sale, so it never buys back what it sold).
static func get_community_wood_buy_target(city: City) -> int:
	return get_community_wood_sell_keep(city)

# What the community keeps of a good. `selling`: what it keeps before it offers any, with the materials
# every open site waits for (sites draw the community's goods when their payer's own run out), as the
# community's wood keep counts them (TownMarket.get_wood_keep). Without it, what it buys up to: only its
# own sites, so a family's site isn't wanted twice at market.
# Wood it sells keeps the month ahead of what it supplies (TownMarket.get_community_wood_target: the
# hearths' reserve, a month of the hearths it warms, a month of its toolmakers' wood). With only the
# hearths' reserve (0 outside winter) the fertile_valley_s2 community offered the
# hearths' winter wood all summer; wood read as a glut, its woodcutter turned toolmaker, and the town
# met winter with no wood (docs/market/MARKET_MEASURE.md, C1b). It buys only to the hearths' reserve:
# buying for the month ahead is W2's, a player setting (owner, 2026-12-03), so under W2 it buys up to
# W2's target (and so never sells wood W2 would buy back).
static func get_community_keep(city: City, good: String, reserve: Dictionary, selling: bool) -> int:
	var keep: int = int(reserve.get(good, 0))
	for project: ConstructionProject in city.construction.projects:
		if selling or project.requested_by != ConstructionProject.REQUESTED_BY_HOUSEHOLD:
			keep += int(project.get_remaining_materials().get(good, 0))
	if good == TownInfluence.ACTIVITY_WOOD:
		if selling:
			return keep + get_community_wood_sell_keep(city)
		keep += TownFuel.get_reserve(city, good)
		if WinterOptions.is_on(city, WinterOptions.W2):
			keep = maxi(keep, get_community_wood_buy_target(city))
	return keep

# The community's offers and wants on a market day: {"offers": {good: units}, "wants": {good: units}}.
static func get_community_dealings(city: City) -> Dictionary:
	var offers: Dictionary = {}
	var wants: Dictionary = {}
	var reserve: Dictionary = city.influence.get_protected_reserve()
	for good: String in get_community_goods(city):
		var held: int = TownLedger.get_community(city, good)
		var spare: int = held - get_community_keep(city, good, reserve, true)
		if spare > 0:
			offers[good] = spare
			continue
		var short: int = get_community_keep(city, good, reserve, false) - held
		if short > 0:
			wants[good] = short
	return {"offers": offers, "wants": wants}

# The food the community may pay with: its own beyond the common table's reserve.
static func get_community_food_budget(city: City) -> int:
	return maxi(0, TownLedger.get_community(city, TownInfluence.ACTIVITY_FOOD) - TownCommons.get_reserve(city))

# Whether a workshop's family buys what it draws of the community's goods: "community_inputs_paid" on
# (with community_market, under a compact), and a family at the work. Pooled towns, unworked
# workplaces and towns without that meta draw as before.
static func buys_inputs(city: City, worker: Household) -> bool:
	return worker != null and is_inputs_paid_on(city)

# The food a family's draw of `output` units would cost: each input beyond its own share, at the last
# market price (its worth before any market day).
static func get_inputs_cost(city: City, worker: Household, input_costs: Dictionary, output: int) -> float:
	var cost: float = 0.0
	for input: String in input_costs.keys():
		var bought: int = maxi(0, output * int(input_costs[input]) - TownLedger.get_share(worker, input))
		if bought > 0:
			cost += float(bought) * TownMarket.get_price(city, input)
	return cost

# The most of `output` units its food beyond its keep pays the community's inputs for.
static func get_affordable_output(city: City, worker: Household, input_costs: Dictionary, output: int) -> int:
	var n: int = output
	if n <= 0 or get_inputs_cost(city, worker, input_costs, n) <= 0.0:
		return n
	var budget: float = TownMarket.get_food_budget(city, worker)
	while n > 0 and get_inputs_cost(city, worker, input_costs, n) > budget + 0.000001:
		n -= 1
	return n

# After the draw (TownLedger.charge's {input: {payer id: units}}): the community's units are the
# family's purchase. It owes their price in food, paid to the community in whole units as the owing
# adds up (Household.inputs_food_owed, as eating from a share pays: a draw of one cheap unit a day is
# paid, not given for nothing or blocked). The units are relabelled as the family's, so
# TownCompact.deliver_output returns their worth to the family that paid for them.
static func pay_for_inputs(city: City, worker: Household, paid: Dictionary) -> void:
	for input: String in paid.keys():
		var by_payer: Dictionary = paid[input]
		var bought: int = int(by_payer.get(TownLedger.COMMUNITY, 0))
		if bought <= 0:
			continue
		worker.inputs_food_owed += float(bought) * TownMarket.get_price(city, input)
		by_payer.erase(TownLedger.COMMUNITY)
		by_payer[worker.id] = int(by_payer.get(worker.id, 0)) + bought
		note_bought_input(city, input, bought)
	var whole: int = mini(int(floor(worker.inputs_food_owed + 0.000001)), TownLedger.get_share(worker, TownInfluence.ACTIVITY_FOOD))
	if whole > 0:
		# Goods stay in the store: the family's food becomes the community's.
		TownLedger.set_share(worker, TownInfluence.ACTIVITY_FOOD, TownLedger.get_share(worker, TownInfluence.ACTIVITY_FOOD) - whole)
		worker.inputs_food_owed = maxf(0.0, worker.inputs_food_owed - float(whole))

# Inputs workshops bought from the community, by good, for traces (not saved; the harness reads and
# clears it each year).
static func note_bought_input(city: City, good: String, units: int) -> void:
	var town: Dictionary = city._notes.get("bought_inputs", {})
	town[good] = int(town.get(good, 0)) + units
	city._notes["bought_inputs"] = town

static func take_bought_inputs(city: City) -> Dictionary:
	var town: Dictionary = city._notes.get("bought_inputs", {})
	city._notes.erase("bought_inputs")
	return town

# --- What the player reads (M3) ------------------------------------------------------------------
# The last market day's offers and wants by good, noted as the market day reckons them (TownMarket.hold),
# so the Overview reads them without working anything out again: a page read never touches the town.
# Not saved: a loaded game shows its market from the next market day.
static func clear_reading(city: City) -> void:
	city._notes["market_reading"] = {}

static func note_good(city: City, good: String, reading: Dictionary) -> void:
	var town: Dictionary = city._notes.get("market_reading", {})
	town[good] = reading
	city._notes["market_reading"] = town

static func get_reading(city: City) -> Dictionary:
	return city._notes.get("market_reading", {})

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
		var wanted: String = "%s wanted %d" % [get_dealers(int(r["buyers"]), int(r.get("community_wanted", 0)) > 0, true), int(r["wanted"])]
		var offered: String = "%s offered %d" % [get_dealers(int(r["sellers"]), int(r.get("community_offered", 0)) > 0, false), int(r["offered"])]
		if int(r["wanted"]) > 0 and int(r["offered"]) <= 0:
			notable.append([INF, "No one offered %s: %s." % [name, wanted]])
			continue
		if int(r["wanted"]) <= 0 or int(r["offered"]) <= 0 or not city.market_last.has(good):
			continue
		var ratio: float = get_price_ratio(city, good)
		if ratio >= DEAR_RATIO:
			notable.append([ratio, "%s: dear, at %.1f times the usual worth. %s, %s." % [name.capitalize(), ratio, wanted, offered]])
		elif ratio <= CHEAP_RATIO:
			notable.append([ratio, "%s: cheap, under the usual worth. %s, %s." % [name.capitalize(), offered, wanted]])
	notable.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var lines: Array[String] = []
	for entry: Array in notable:
		lines.append(str(entry[1]))
	return lines

# Who wanted or offered, for the card: "5 families" (or a bare "2" for sellers, as before C1b), and
# under C1b the community named among them ("the community and 2 families", "the community").
static func get_dealers(count: int, community: bool, say_families: bool) -> String:
	var families: int = count - (1 if community else 0)
	var named: String = "%d famil%s" % [families, "y" if families == 1 else "ies"]
	if not community:
		return named if say_families else str(families)
	return "the community" if families <= 0 else "the community and " + named
