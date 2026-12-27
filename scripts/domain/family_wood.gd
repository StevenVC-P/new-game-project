class_name FamilyWood
extends RefCounted

# A family's own wood: make, buy or draw (WOOD2; docs/sprint/briefs/WOOD2_scarcity_value.md), behind the
# city meta "wood_reckoning", off by default. Owner, 2026-12-03: families look at their own supply and
# needs, then decide how best to meet them; culture plays a part, as does the value of what they can
# produce against what they would have to buy or trade for.
#
# Monthly (HouseholdEconomy.advance_month, before the market day) each family reckons:
# - its need: its hearth over its planning horizon, 1, 3, 6 or 12 months from today by its values
#   (get_horizon_months; owner 2026-12-03: "families should be capable of planning needs for 1 month,
#   3 month, 6 months, or a year depending on values"), season by season (TownFuel.get_household_need),
#   so a one-month planner in autumn plans little and a twelve-month planner banks the winter. The horizon
#   replaces the earlier need-to-winter's-end and the thrifty pad (a thrifty family's long horizon is the
#   margin);
# - what it has: its own wood in the store, and, for a woodcutter, its own cutting over the same horizon;
# - its gap: need less has. No gap, nothing more to reckon ("have").
# Three ways to close a gap, each priced in food, each a scored term list with reasons (cheaper scores
# higher) and seeded noise (FamilyInitiative.get_noise), as every family decision is:
# - make: gather as side work. Its cost is what that time would have made in its own work (at its kept
#   share and the good's market price) over what the gathering yields; a family with no holding gives up
#   nothing; no woods in reach, no make;
# - buy: the market's wood price, as far as its food budget and what others offer allow;
# - draw: from the community's store, free in food but uncertain: its share of what the commons can give.
# Culture adds terms from existing values (hands-on make; common stores draw; coin-minded buy; insular
# pay more, hagglers less; a cautious family discounts the draw). Values the draw
# stance already reads (TownRelease: proud, self-reliant, private holdings, acquisitive...) are not added
# again here: a hoarding or proud stance is the one place they pull on drawing. The best way is the plan:
# Household.wood_plan, wood_gap and wood_plan_reason, written only with the meta on.
#
# Wood held beyond the planned need is surplus: it is on offer at market (get_offers reads get_keep), and a
# family that holds "sharing" gives part to kin and neighbours with short hearths, one that holds
# "common_stores" to the community's store, each month (share_surplus); "acquisitive" only sells.
#
# Plans are made twice a month: before the occupation review (HouseholdMigration.advance_month, so the
# review reads this month's plans, new arrivals' included) and again in HouseholdEconomy.advance_month
# (after the review has changed families' work, so the side-work choice reads a plan that knows it).
# Between them a plan is as of the month's start; the town's reading (get_unclosed) is live, and counts a
# family with no plan yet (an arrival) by its gap as unclosed.
#
# The seeded unknown on each way (+-FamilyInitiative.NOISE) is left as it is: it is how families with
# the same values differ, as in every family decision.
#
# Nothing here reads the whole town's wood store as a family's own supply: that is the defect this
# replaces (FamilyInitiative.get_waiting_risk read the whole store and so missed who held the wood).

const META: String = "wood_reckoning"
const HAVE: String = "have"
const MAKE: String = "make"
const BUY: String = "buy"
const DRAW: String = "draw"
const WAYS: Array[String] = [MAKE, BUY, DRAW]
# WOOD4 (S2): a fourth way beside them, under the meta "work_for_wood": cutting on shares at a woodcutter's camp.
const WORK: String = "work"
const META_WORK: String = "work_for_wood"
const WAYS_WITH_WORK: Array[String] = [MAKE, BUY, WORK, DRAW]
# WOOD5: under the meta "wood_need_value" (which needs work_for_wood), a family reckons the wood it would cut at what
# the wood is worth to it (get_family_worth), not at a market price that broke families keep low.
const META_NEED_VALUE: String = "wood_need_value"

# Whether the reckoning runs: the meta, and a town where it means something (a compact gives families
# goods of their own, fuel burns, families' own economy is on).
static func is_on(city: City) -> bool:
	return city.has_meta(META) and TownCompact.is_set(city) and TownFuel.is_on(city) and HouseholdEconomy.is_on(city)

# Whether families may cut on shares: "work_for_wood", which needs the reckoning.
static func is_work_on(city: City) -> bool:
	return city.has_meta(META_WORK) and is_on(city)

# Whether families value wood at their own need in the work bargain (WOOD5): "wood_need_value", which needs work.
static func is_need_value_on(city: City) -> bool:
	return city.has_meta(META_NEED_VALUE) and is_work_on(city)

static func get_ways(city: City) -> Array[String]:
	return WAYS_WITH_WORK if is_work_on(city) else WAYS

# Whether any family has a plan yet (before the first month's reckoning nothing reads it).
static func has_plans(city: City) -> bool:
	for household: Household in city.households:
		if household.wood_plan != "":
			return true
	return false

# --- Need and supply ---------------------------------------------------------------------------

# Months a family plans its wood over: 1, 3, 6 or 12, from its values (EconomyBalance.WOOD_HORIZON_LONG
# and _SHORT, a one-line why for each). Net strength of the long values less the short ones moves it from
# the neutral step; nothing random, so the same values always plan the same horizon.
static func get_horizon_months(household: Household) -> int:
	var net: int = 0
	for value_id: String in EconomyBalance.WOOD_HORIZON_LONG.keys():
		net += HouseholdCharacter.get_strength(household, value_id)
	for value_id: String in EconomyBalance.WOOD_HORIZON_SHORT.keys():
		net -= HouseholdCharacter.get_strength(household, value_id)
	var last: int = EconomyBalance.WOOD_HORIZON_MONTHS.size() - 1
	return EconomyBalance.WOOD_HORIZON_MONTHS[clampi(EconomyBalance.WOOD_HORIZON_NEUTRAL_STEP + net, 0, last)]

static func get_horizon_days(household: Household) -> int:
	return get_horizon_months(household) * Calendar.DAYS_PER_MONTH

# Why the horizon is what it is: the values that moved it, "" for a family with none of them.
static func describe_horizon(household: Household) -> String:
	var reasons: Array[String] = []
	for table: Dictionary in [EconomyBalance.WOOD_HORIZON_LONG, EconomyBalance.WOOD_HORIZON_SHORT]:
		for value_id: String in table.keys():
			if HouseholdCharacter.get_strength(household, value_id) > 0:
				reasons.append(str(table[value_id]))
	return "; ".join(reasons)

# The days of each season (spring..winter) within the next `days` days, today included. The year wraps:
# a 12-month planner counts the coming winter and the seasons after it.
static func get_season_days(city: City, days: int) -> Array[int]:
	var today: int = city.get_day_of_year() - 1
	var length: int = 3 * Calendar.DAYS_PER_MONTH
	var counted: Array[int] = []
	for season in range(4):
		var total: int = 0
		for lap in range(2):
			var start: int = season * length + lap * Calendar.DAYS_PER_YEAR
			var end: int = start + length
			total += maxi(0, mini(end, today + days) - maxi(start, today))
		counted.append(total)
	return counted

# Its hearth's wood over its planning horizon, season by season at each season's pace.
static func get_need(city: City, household: Household) -> float:
	return get_need_over(city, household, get_horizon_days(household))

static func get_need_over(city: City, household: Household, horizon: int) -> float:
	var days: Array[int] = get_season_days(city, horizon)
	var need: float = 0.0
	for season in range(4):
		if days[season] > 0:
			need += TownFuel.get_household_need(city, household, season) * float(days[season])
	return need

# Its own wood the hearth can burn: its share in the store, less what it has burned but not yet taken.
static func get_own_stock(household: Household) -> float:
	return maxf(0.0, float(TownLedger.get_share(household, "wood")) - household.share_fuel_owed)

# What its own cutting brings it over its planning horizon: its kept share of a woodcutter's work, through
# felling's seasons. Nothing for a family whose holding makes something else.
static func get_expected_cutting(city: City, household: Household) -> float:
	return get_cutting_over(city, household, get_horizon_days(household))

static func get_cutting_over(city: City, household: Household, horizon: int) -> float:
	var holding: Building = FamilyInitiative.get_holding(city, household)
	if holding == null or not holding.can_produce() or HouseholdEconomy.get_holding_output(holding) != TownInfluence.ACTIVITY_WOOD:
		return 0.0
	var days: Array[int] = get_season_days(city, horizon)
	var felling: float = 0.0
	for season in range(4):
		felling += float(days[season]) * EconomyBalance.WOOD_SEASON_YIELD[season]
	return FamilyInitiative.get_building_output(city, holding) * felling * (1.0 - TownCompact.get_rate(city, "wood"))

static func get_gap(city: City, household: Household) -> int:
	return maxi(0, int(ceil(get_gap_over(city, household, get_horizon_days(household)))))

# Its hearth's wood short over `horizon` days, from the community.
static func get_gap_over(city: City, household: Household, horizon: int) -> float:
	return maxf(0.0, get_need_over(city, household, horizon) - get_own_stock(household) - get_cutting_over(city, household, horizon))

# --- The three ways ----------------------------------------------------------------------------

# Gathering: {"possible", "per_wood" (food), "per_day" (wood a day at full share), "out" (why not)}.
# Only a family with a holding gives side time at all.
# The cost is the food its own work would have made in that time at its kept share, as
# HouseholdEconomy.work_day counts the work given up, over what the time gathers (produce_secondary).
# Why gathering costs a family nothing: a compact that pools all of a holding's output means its time costs
# nothing of its own; "free" only where the family has no work that time would have gone to.
static func get_free_reason(city: City, household: Household) -> String:
	var holding: Building = FamilyInitiative.get_holding(city, household)
	if holding != null and HouseholdEconomy.get_holding_output(holding) != "":
		return "its work goes to the community, so gathering costs it nothing of its own"
	return "its time is free for gathering"

static func get_make(city: City, household: Household) -> Dictionary:
	var result: Dictionary = {"possible": false, "per_wood": 0.0, "per_day": 0.0, "out": ""}
	# WOOD4: each reason on its own line, in the order a family meets them: a home to gather from, side time
	# to give, then woods. (Woods used to be checked first, so "no woods within reach" also meant "no home"
	# and "no work to give side time from".) With no map there is no home to read.
	if city.logistics.has_map() and household.residence_building_id < 0:
		result["out"] = "it has no home to gather from"
		return result
	var holding: Building = FamilyInitiative.get_holding(city, household)
	# Gathering is side work, and HouseholdEconomy.decide_time gives none to a family with no holding, no
	# hands, or in a town run without side work: a plan nobody can carry out is no plan.
	if holding == null or household.labor_capacity <= 0 or city.has_meta("economy_no_secondary"):
		result["out"] = "it has no work of its own to give side time from"
		return result
	var land: float = HouseholdEconomy.get_woods_land(city, household)
	if land <= 0.0:
		var kept: bool = city.logistics.has_map() and city.land.count_near(city.logistics.get_home_tile(household), Vector2i.ONE, HouseholdEconomy.WOODS_REACH, "woods") > 0
		result["out"] = "the woods within reach of home are kept, not for felling" if kept else "there are no woods within reach to gather"
		return result
	if HouseholdEconomy.get_holding_output(holding) == TownInfluence.ACTIVITY_WOOD:
		result["out"] = "it already cuts wood, and that is counted in what it has"
		return result
	var per_day: float = city.get_base_building_output_amount("woodcutter") * EconomyBalance.TIER0_OUTPUT_FRACTION * city.get_family_labor_factor(household) * HouseholdEconomy.get_output_factor(city, household, "woodcutter") * HouseholdEffort.get_output_factor(city, household) * land
	if per_day <= 0.0:
		result["out"] = "it has no hands to spare for gathering"
		return result
	var lost: float = get_lost_per_day(city, household, holding)
	result["possible"] = true
	result["per_day"] = per_day
	result["per_wood"] = lost / per_day
	return result

# The food a day of side time costs a family: what its holding would have made that day at its kept share and
# the good's market price. Nothing when the holding makes nothing of its own to give up.
static func get_lost_per_day(city: City, household: Household, holding: Building) -> float:
	var good: String = HouseholdEconomy.get_holding_output(holding)
	if good == "":
		return 0.0
	var made: float = city.get_base_building_output_amount(holding.type) * city.get_family_labor_factor(household) * HouseholdEconomy.get_output_factor(city, household, holding.type) * city.land.get_reach_factor(holding)
	return made * (1.0 - TownCompact.get_rate(city, good)) * TownMarket.get_price(city, good)

# Buying: {"possible", "units", "price" (what it pays a unit), "out"}. Up to its food budget and what
# others offer, as the market day limits it (TownMarket.hold). Computed from the offers directly, not
# through TownMarket.get_want, which reads the plan.
static func get_buy(city: City, household: Household, gap: int, context: Dictionary = {}) -> Dictionary:
	var result: Dictionary = {"possible": false, "units": 0, "price": 0.0, "out": ""}
	var price: float = TownMarket.get_price(city, "wood")
	# An insular family brings less to market, so its trade costs more; hagglers' trade costs less.
	var cost: float = price / maxf(0.01, TownMarket.get_market_share(household) * TownMarket.get_haggle_weight(household))
	result["price"] = cost
	var afford: int = int(floor(TownMarket.get_buying_power(city, household) / maxf(price, EconomyBalance.WOOD_PRICE_EPSILON)))
	if afford <= 0:
		result["out"] = "it has no food to spare to buy wood"
		return result
	if context.is_empty():
		context = get_context(city)
	var offered: int = int(context["offered"]) - int((context["offers"] as Dictionary).get(household.id, 0))
	if offered <= 0:
		result["out"] = "no one offers wood at market"
		return result
	result["units"] = mini(gap, mini(afford, offered))
	result["possible"] = true
	return result

# What the community can give over `horizon` days (WOOD3: a flow over the family's own planning
# horizon, not the store plus the rest of the calendar year): the store's wood the release makes
# available now, and what the compact's share of the woodcutters' felling brings in over those days
# (today's working output through felling's seasons, as TownFuel.get_coming_wood reads the year).
# What the drawing hearths burn of it over the same days is the pool's need (get_pool_need), which the
# supply is shared against. What tools and builders take from the store is not counted: the trace
# found it in spring (126-134 a month), when the fuel reserve holds workshops back only in the
# hearths' months, and a month's flow of it is not known to the family.
static func get_supply_over(city: City, horizon: int) -> float:
	var store: float = maxf(0.0, float(TownLedger.get_community(city, "wood") - TownRelease.get_held_back(city, "wood")))
	var days: Array[int] = get_season_days(city, horizon)
	var felling: float = 0.0
	for season in range(4):
		felling += float(days[season]) * EconomyBalance.WOOD_SEASON_YIELD[season]
	return store + FamilyInitiative.get_working_output(city, TownInfluence.ACTIVITY_WOOD) * felling * TownCompact.get_rate(city, "wood")

# The supply over a horizon, worked out once per horizon for a pass (it does not change within one).
static func get_supply_in(city: City, context: Dictionary, horizon: int) -> float:
	var table: Dictionary = context["supply"]
	if not table.has(horizon):
		table[horizon] = get_supply_over(city, horizon)
	return float(table[horizon])

# What the town offers and can give, worked out once for a pass (advance_month, a count) instead of per
# family: {"supply" (horizon days -> get_supply_over, filled as asked), "offers" (id -> units on offer at
# market), "offered" (their sum)}.
static func get_context(city: City) -> Dictionary:
	var offers: Dictionary = {}
	var offered: int = 0
	for household: Household in city.households:
		var units: int = int(floor(float(maxi(0, int(TownMarket.get_offers(city, household).get("wood", 0)))) * TownMarket.get_market_share(household)))
		offers[household.id] = units
		offered += units
	# "rejected" (families turned away by every camp that would take them this month, work_for_wood) and
	# "neighbours" (a cutter's neighbours' ids, filled as asked) belong to the pass, as the rest does.
	return {"supply": {}, "offers": offers, "offered": offered, "rejected": {}, "released": {}, "neighbours": {}}

# The families whose hearths draw on the store, as a pool: {"ids" (id -> true), "all" (every family
# with a gap), "need" (horizon days -> their need of the store over it, filled as asked)}.
static func make_pool(ids: Dictionary = {}, all: bool = false) -> Dictionary:
	return {"ids": ids, "all": all, "need": {}}

static func is_pooled(pool: Dictionary, household: Household) -> bool:
	return bool(pool["all"]) or (pool["ids"] as Dictionary).has(household.id)

# What the pool's hearths burn of the community's wood over `horizon` days: each one's need less its
# own wood and cutting.
static func get_pool_need(city: City, pool: Dictionary, horizon: int) -> float:
	var table: Dictionary = pool["need"]
	if not table.has(horizon):
		var total: float = 0.0
		for household: Household in city.households:
			if is_pooled(pool, household):
				total += get_gap_over(city, household, horizon)
		table[horizon] = total
	return float(table[horizon])

# The share of a pooled family's gap the community can cover over `horizon` days: the supply against
# the pool's hearths' burn over the same days (the family's own counted once), 0 to 1. The one figure
# the draw's cover and the unclosed count both read.
static func get_cover_share(city: City, household: Household, pool: Dictionary, context: Dictionary, horizon: int) -> float:
	var burn: float = get_pool_need(city, pool, horizon)
	if not is_pooled(pool, household):
		burn += get_gap_over(city, household, horizon)
	return clampf(get_supply_in(city, context, horizon) / maxf(1.0, burn), 0.0, 1.0)

# Drawing: the units a family can expect of the community's wood, its gap by the share of the pool's
# burn the supply covers (get_cover_share, passed as `share`), doubted by a cautious family.
static func get_draw_cover(household: Household, gap: int, share: float) -> float:
	var cover: float = float(gap) * share
	# A cautious family doubts it, as it weighs the town's cold (FamilyInitiative.get_cold_hardship).
	var risk: int = HouseholdCharacter.get_axis(household, HouseholdCharacter.RISK)
	var temperament: float = 1.0 + 0.25 * maxi(0, -risk) - 0.1 * maxi(0, risk)
	return minf(float(gap), cover / temperament)

# The pool of the plans as saved: families who plan to draw (a family with no plan yet is counted as
# a drawer, as the first pass of the month counts every gap).
static func get_saved_pool(city: City) -> Dictionary:
	var ids: Dictionary = {}
	for household: Household in city.households:
		if household.wood_plan == DRAW:
			ids[household.id] = true
	return make_pool(ids)

# --- Work for wood (WOOD4 S2; docs/sprint/briefs/WOOD4_work_for_wood.md) -------------------------
# The fourth way, under the meta "work_for_wood": a family with side time and no wood goes to a woodcutter's
# camp and cuts on shares. A day of its side time fells what gathering would, at the camp's felling factor, less
# the walk there (which comes out of the day); every whole unit is split as it is cut (the family's part to the
# family as gathered wood is, the cutter's part through the compact like the rest of its cutting), so nothing is
# owed either way. The family takes no less than that time would have earned at its own work; above it the
# bargain follows each side's weight: haggling, and for the cutter wood's price over its base. Each camp chooses
# its helpers by its own culture and ties (at most EconomyBalance.WOOD_HANDS_PER_CAMP), and families it turns away
# plan another way. Only families whose side time is free (none, or wood) compete for a place: one on other side
# work plans to cut and asks again next month, when its side work has wound down.

# The share of its day a family counts on giving to side work when it reckons what cutting covers: the top
# step of its choices (3 days in 10).
static func get_side_share() -> float:
	return HouseholdEconomy.SECONDARY_STEPS.back()

# Producing camps with trees to fell, in id order, each {"building", "cutter", "factor"}; worked out once per
# pass (the context).
static func get_camps(city: City, context: Dictionary) -> Array:
	if not context.has("camps"):
		var camps: Array = []
		for building: Building in city.woodland.get_woodcutters():
			if building.assigned_household_id < 0:
				continue
			var cutter: Household = city.get_household_by_id(building.assigned_household_id)
			if cutter == null:
				continue
			var factor: float = city.woodland.get_felling_factor(building)
			if factor > 0.0:
				camps.append({"building": building, "cutter": cutter, "factor": factor})
		camps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["building"] as Building).id < (b["building"] as Building).id)
		context["camps"] = camps
	return context["camps"]

# The camps a family asks, nearest to its home first (ties in id order), at most WOOD_CAMPS_ASKED.
static func get_asked_camps(city: City, household: Household, context: Dictionary) -> Array:
	var camps: Array = []
	for entry: Dictionary in get_camps(city, context):
		if (entry["cutter"] as Household) != household:
			camps.append(entry)
	if city.logistics.has_map():
		var home: Vector2i = city.logistics.get_home_tile(household)
		var near: Dictionary = {}
		for entry: Dictionary in camps:
			var camp: Building = entry["building"]
			near[camp.id] = (TownLogistics.center_tile(camp.tile, camp.size) - home).length_squared()
		camps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var da: int = int(near[(a["building"] as Building).id])
			var db: int = int(near[(b["building"] as Building).id])
			return da < db or (da == db and (a["building"] as Building).id < (b["building"] as Building).id))
	return camps.slice(0, EconomyBalance.WOOD_CAMPS_ASKED)

# The walk from a family's home to a camp, as a worker's commute is (TownLogistics.route_between, cached with
# the commute routes). INF when there is no way. Cost: a route search per family and camp while the cache is
# cold (it clears when the layout changes); left for a later performance pass.
static func get_commute_effort(city: City, household: Household, camp: Building) -> float:
	var logistics: TownLogistics = city.logistics
	if not logistics.has_map():
		return 0.0
	var home: Vector2i = logistics.get_home_tile(household)
	if home.x < 0:
		return 0.0
	logistics.ensure_ready()
	logistics.refresh_cache()
	var key: Array = [camp.id, household.id, home]
	if not logistics.commute_cache.has(key):
		logistics.commute_cache[key] = logistics.route_between(home, TownLogistics.center_tile(camp.tile, camp.size))
	return float(logistics.commute_cache[key]["effort"])

# The share of a day the walk to a camp and back takes (a way that is not there takes all of it).
static func get_commute_share(city: City, household: Household, camp: Building) -> float:
	var effort: float = get_commute_effort(city, household, camp)
	if is_inf(effort):
		return 1.0
	return minf(2.0 * effort / EconomyBalance.DAY_EFFORT_TILES, EconomyBalance.MAX_TRAVEL_SHARE)

# Wood a full day of side time fells at a camp: what gathering fells a day, at the camp's felling factor.
static func get_work_rate(city: City, household: Household, factor: float) -> float:
	return city.get_base_building_output_amount("woodcutter") * EconomyBalance.TIER0_OUTPUT_FRACTION * city.get_family_labor_factor(household) * HouseholdEconomy.get_output_factor(city, household, "woodcutter") * HouseholdEffort.get_output_factor(city, household) * factor

# Wood a day of full side time cuts when a family gives `side` of its day to it: the walk comes out of that
# share, so it cuts for (side - walk) of a day, per full day of side time.
static func get_work_haul(city: City, household: Household, factor: float, commute_share: float, side: float) -> float:
	if side <= 0.0:
		return 0.0
	return get_work_rate(city, household, factor) * maxf(0.0, side - commute_share) / side

# The bargain at one camp for a family with a holding: {"ok", "why", "haul" (wood a day at full side time, at the
# top step of side share), "side", "camp", "least" (the family's least share), "share" (its share), "per_wood"
# (food its time costs per wood it receives), "price"}.
#   least = what its side time would have made at its own work, in wood at today's price, over the haul;
#   share = least + (1 - least) x w_hand / (w_hand + w_cutter), the weights being the two sides' haggling, and
#           the cutter's raised by wood's price over its base when above it.
# No deal when least reaches 1: that time is worth more at home.
# What a family counts wood worth in its least-share reckoning (WOOD5, "wood_need_value"): the market price, or when
# its hearth is not covered, base price x the share of its planned need the community leaves uncovered over its own
# planning horizon (get_cover_share), whichever is more. The market price itself is not touched: it stays what
# others' coin makes it, and the cutter's haggle weight still reads it. Off, it is the market price, as before.
static func get_family_worth(city: City, household: Household, pool: Dictionary = {}, context: Dictionary = {}) -> float:
	var price: float = maxf(TownMarket.get_price(city, "wood"), EconomyBalance.WOOD_PRICE_EPSILON)
	if not is_need_value_on(city):
		return price
	if context.is_empty():
		context = get_context(city)
	if pool.is_empty():
		pool = make_pool({}, true)
	var base: float = maxf(TownMarket.get_base_price("wood"), EconomyBalance.WOOD_PRICE_EPSILON)
	var uncovered: float = 1.0 - get_cover_share(city, household, pool, context, get_horizon_days(household))
	return maxf(price, base * uncovered)

static func get_deal(city: City, household: Household, entry: Dictionary, holding: Building, pool: Dictionary = {}, context: Dictionary = {}) -> Dictionary:
	var camp: Building = entry["building"]
	var cutter: Household = entry["cutter"]
	var side: float = get_side_share()
	var deal: Dictionary = {"ok": false, "why": "", "haul": 0.0, "side": side, "camp": camp, "least": 0.0, "share": 0.0, "per_wood": 0.0, "price": 0.0}
	var commute: float = get_commute_share(city, household, camp)
	if commute >= 1.0:
		deal["why"] = "there is no way to the camp"
		return deal
	var haul: float = get_work_haul(city, household, float(entry["factor"]), commute, side)
	if haul <= 0.0:
		deal["why"] = "the walk to the camp takes the time it has to give"
		return deal
	var lost: float = get_lost_per_day(city, household, holding) if holding != null else 0.0
	var price: float = maxf(TownMarket.get_price(city, "wood"), EconomyBalance.WOOD_PRICE_EPSILON)
	var base: float = maxf(TownMarket.get_base_price("wood"), EconomyBalance.WOOD_PRICE_EPSILON)
	var worth: float = get_family_worth(city, household, pool, context)
	var least: float = lost / (worth * haul)
	if least >= 1.0:
		deal["why"] = "its time is worth more at its own work"
		return deal
	var w_hand: float = TownMarket.get_haggle_weight(household)
	var w_cutter: float = TownMarket.get_haggle_weight(cutter) * maxf(1.0, price / base)
	var share: float = least + (1.0 - least) * w_hand / (w_hand + w_cutter)
	deal["ok"] = true
	deal["haul"] = haul
	deal["least"] = least
	deal["share"] = share
	deal["per_wood"] = lost / (share * haul)
	deal["price"] = price
	deal["worth"] = worth
	return deal

# Whether a household is among a cutter's neighbours (TownSocial's grid; none without it), the cutter's
# neighbours worked out once a pass.
static func is_neighbour(city: City, cutter: Household, other: Household, context: Dictionary) -> bool:
	if city.social == null:
		return false
	var table: Dictionary = context["neighbours"] if context.has("neighbours") else {}
	if not table.has(cutter.id):
		var ids: Dictionary = {}
		for neighbour: Household in city.social.get_neighbours(cutter):
			ids[neighbour.id] = true
		table[cutter.id] = ids
	return (table[cutter.id] as Dictionary).has(other.id)

# A cutter's own reckoning of taking a family's hands at its camp: {"takes", "score", "terms", "why"}. Culture
# decides first: a coin-minded cutter wants food, not hands, and refuses; an insular one takes only kin and
# neighbours. For the rest, scored terms: the rent its part of the hand's day brings (after the compact's rate,
# at the price over base), weighed against its own day's output so a strong hand near by counts for more than a
# weak one far off; acquisitive takes what work brings; sharing helps its own people; the values the two
# share and clash on; a grievance against the family; and the seeded unknown every family decision carries.
static func get_hands_offer(city: City, cutter: Household, hand: Household, deal: Dictionary, context: Dictionary) -> Dictionary:
	var terms: Array = []
	if HouseholdCharacter.get_strength(cutter, "coin_minded") > 0:
		return {"takes": false, "score": -INF, "terms": terms, "why": "it wants food, not hands"}
	var kin: bool = HouseholdMemory.is_kin(cutter, hand) or (city.social != null and city.social.get_kin(cutter).has(hand))
	var own: bool = kin or is_neighbour(city, cutter, hand, context)
	if HouseholdCharacter.get_strength(cutter, "insular") > 0 and not own:
		return {"takes": false, "score": -INF, "terms": terms, "why": "it keeps its camp to kin and neighbours"}
	var base: float = maxf(TownMarket.get_base_price("wood"), EconomyBalance.WOOD_PRICE_EPSILON)
	var own_day: float = maxf(FamilyInitiative.get_building_output(city, deal["camp"] as Building), 0.01)
	var brought: float = (1.0 - float(deal["share"])) * float(deal["haul"]) * float(deal["side"]) * (1.0 - TownCompact.get_rate(city, "wood")) * float(deal["price"]) / base
	FamilyInitiative.add(terms, EconomyBalance.WOOD_HANDS_RENT_WEIGHT * brought / own_day, "its part of the hand's day pays it")
	add_value(terms, cutter, "acquisitive", EconomyBalance.WOOD_HANDS_ACQUISITIVE_WEIGHT, "it takes what the work brings")
	if own:
		add_value(terms, cutter, "sharing", EconomyBalance.WOOD_HANDS_SHARING_WEIGHT, "it helps its own people")
	var held: Array[String] = HouseholdCharacter.get_held_values(cutter)
	var theirs: Array[String] = HouseholdCharacter.get_held_values(hand)
	var shared: int = 0
	var clashing: int = 0
	for value_id: String in held:
		if theirs.has(value_id):
			shared += 1
		var opposite: String = HouseholdCharacter.get_opposite(value_id)
		if opposite != "" and theirs.has(opposite):
			clashing += 1
	shared = mini(shared, EconomyBalance.WOOD_HANDS_VALUE_CAP)
	clashing = mini(clashing, EconomyBalance.WOOD_HANDS_VALUE_CAP)
	if shared > 0:
		FamilyInitiative.add(terms, EconomyBalance.WOOD_HANDS_SHARED_VALUE_WEIGHT * float(shared), "they hold to the same ways")
	if clashing > 0:
		FamilyInitiative.add(terms, -EconomyBalance.WOOD_HANDS_CLASH_WEIGHT * float(clashing), "their ways clash")
	var tie: Dictionary = HouseholdMemory.get_tie(cutter, hand.id)
	if not tie.is_empty() and str(tie.get("grievance", "")) != "":
		FamilyInitiative.add(terms, -EconomyBalance.WOOD_HANDS_GRIEVANCE_WEIGHT, "it holds a grievance (%s)" % str(tie["grievance"]))
	var score: float = FamilyInitiative.sum(terms) + FamilyInitiative.get_noise(city, cutter, "wood_hands:%d" % hand.id)
	var takes: bool = score >= EconomyBalance.WOOD_HANDS_ACCEPT_AT
	var why: String = ""
	if not takes:
		var against: Array[String] = FamilyInitiative.get_reasons(terms, false, 1)
		why = against[0] if not against.is_empty() else "it sees little in the hands"
	return {"takes": takes, "score": score, "terms": terms, "why": why}

# The work way for one family: {"possible", "out", "offers"}. Offers are the camps that would take its hands,
# nearest first: {"camp_id", "cutter_id", "share", "least", "haul", "per_wood", "price", "score"}.
static func get_work(city: City, household: Household, context: Dictionary, pool: Dictionary = {}) -> Dictionary:
	var result: Dictionary = {"possible": false, "out": "", "offers": []}
	if city.logistics.has_map() and household.residence_building_id < 0:
		result["out"] = "it has no home to cut from"
		return result
	var holding: Building = FamilyInitiative.get_holding(city, household)
	if holding == null or household.labor_capacity <= 0 or city.has_meta("economy_no_secondary"):
		result["out"] = "it has no work of its own to give side time from"
		return result
	if HouseholdEconomy.get_holding_output(holding) == TownInfluence.ACTIVITY_WOOD:
		result["out"] = "it already cuts wood, and that is counted in what it has"
		return result
	var asked: Array = get_asked_camps(city, household, context)
	if asked.is_empty():
		result["out"] = "no woodcutter works in the town"
		return result
	if (context["rejected"] as Dictionary).has(household.id):
		result["out"] = "the camps that would take its hands have their helpers"
		return result
	if (context["released"] as Dictionary).has(household.id):
		result["out"] = "at the camp's terms another way suits it better"
		return result
	var refusals: Array[String] = []
	var offers: Array = []
	for entry: Dictionary in asked:
		var camp: Building = entry["building"]
		var cutter: Household = entry["cutter"]
		var name: String = city.get_household_label(cutter.id)
		var deal: Dictionary = get_deal(city, household, entry, holding, pool, context)
		if not bool(deal["ok"]):
			refusals.append("%s's camp: %s" % [name, deal["why"]])
			continue
		var offer: Dictionary = get_hands_offer(city, cutter, household, deal, context)
		if not bool(offer["takes"]):
			refusals.append("%s would not take its hands (%s)" % [name, offer["why"]])
			continue
		offers.append({"camp_id": camp.id, "cutter_id": cutter.id, "share": deal["share"], "least": deal["least"], "haul": deal["haul"], "per_wood": deal["per_wood"], "price": deal["price"], "score": offer["score"]})
	if offers.is_empty():
		result["out"] = "no woodcutter will take its hands (%s)" % "; ".join(refusals)
		return result
	result["possible"] = true
	result["offers"] = offers
	return result

# The family's scored terms for cutting at an offered camp: its cost per wood received against base; hands-on,
# self-reliant and proud families would rather work for wood than take it; what its side time does not cover.
static func get_work_terms(city: City, household: Household, gap: int, offer: Dictionary, base: float) -> Array:
	var terms: Array = []
	var cost: float = float(offer["per_wood"])
	FamilyInitiative.add(terms, -EconomyBalance.WOOD_COST_WEIGHT * cost / base, "cutting on shares costs it %s food of its own work a unit" % format_food(cost) if cost > 0.0 else get_free_reason(city, household))
	add_value(terms, household, "hands_on", EconomyBalance.WOOD_WORK_HANDS_ON_WEIGHT, "it would rather work with its hands")
	add_value(terms, household, "self_reliant", EconomyBalance.WOOD_WORK_SELF_RELIANT_WEIGHT, "it would rather work for its wood than be given it")
	add_value(terms, household, "proud", EconomyBalance.WOOD_WORK_PROUD_WEIGHT, "work is no charity")
	var uncovered: float = 1.0 - minf(float(gap), get_work_cover(household, float(offer["share"]), float(offer["haul"]), get_side_share(), get_horizon_days(household))) / float(gap)
	if uncovered > 0.0:
		FamilyInitiative.add(terms, -EconomyBalance.WOOD_DRAW_SHORT_WEIGHT * uncovered, "its side time may not cut it all")
	return terms

# What a share of the haul covers of a family's gap over `days`, at the side share it gives.
static func get_work_cover(_household: Household, share: float, haul: float, side: float, days: int) -> float:
	return share * haul * side * float(days)

# The camps choose (deferred acceptance, so the result is the same for the same state): each family that plans
# to work and whose side time is free asks the camps that would take it, nearest first; a camp keeps the
# best-scored of those who ask it, up to WOOD_HANDS_PER_CAMP (ties in id order), and the rest ask on. A family
# every camp turned away is marked rejected. A family on other side work holds no place and waits ("waiting"). Writes
# each kept family's offer into its plan as "contract". Returns how many families were newly turned away.
static func match_hands(plans: Dictionary, ordered: Array[Household], context: Dictionary) -> int:
	var next: Dictionary = {}
	var queue: Array[int] = []
	for household: Household in ordered:
		var plan: Dictionary = plans[household.id]
		if plan["plan"] == WORK:
			plan.erase("contract")
			plan.erase("waiting")
			if household.secondary_activity != "" and household.secondary_activity != TownInfluence.ACTIVITY_WOOD:
				plan["waiting"] = true
				continue
			next[household.id] = 0
			queue.append(household.id)
	var kept: Dictionary = {}
	var turned_away: int = 0
	while not queue.is_empty():
		var id: int = queue.pop_front()
		var offers: Array = (plans[id]["work"] as Dictionary)["offers"]
		var index: int = int(next[id])
		if index >= offers.size():
			(context["rejected"] as Dictionary)[id] = true
			turned_away += 1
			continue
		next[id] = index + 1
		var offer: Dictionary = offers[index]
		var camp_id: int = int(offer["camp_id"])
		var list: Array = kept.get(camp_id, [])
		list.append({"id": id, "offer": offer})
		list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var sa: float = float((a["offer"] as Dictionary)["score"])
			var sb: float = float((b["offer"] as Dictionary)["score"])
			return sa > sb or (sa == sb and int(a["id"]) < int(b["id"])))
		if list.size() > EconomyBalance.WOOD_HANDS_PER_CAMP:
			var dropped: Dictionary = list.pop_back()
			queue.append(int(dropped["id"]))
		kept[camp_id] = list
	for camp_id: int in kept.keys():
		for entry: Dictionary in kept[camp_id]:
			if not (context["rejected"] as Dictionary).has(int(entry["id"])):
				(plans[int(entry["id"])] as Dictionary)["contract"] = entry["offer"]
	return turned_away

# After the camps' choice a family knows its real terms: it scores the work way again at the camp it got (the
# way was scored at its nearest willing camp) and, if another way now wins, lets the place go (and does not ask
# again this month). Returns how many contracts were released.
static func rescore_contracts(city: City, ordered: Array[Household], plans: Dictionary, context: Dictionary) -> int:
	var released: int = 0
	var base: float = maxf(TownMarket.get_base_price("wood"), EconomyBalance.WOOD_PRICE_EPSILON)
	for household: Household in ordered:
		var plan: Dictionary = plans[household.id]
		if plan["plan"] != WORK or not plan.has("contract"):
			continue
		var offer: Dictionary = plan["contract"]
		var offers: Array = (plan["work"] as Dictionary)["offers"]
		if int((offers[0] as Dictionary)["camp_id"]) == int(offer["camp_id"]):
			continue
		var gap: int = int(plan["gap"])
		var ways: Dictionary = plan["ways"]
		var terms: Array = get_work_terms(city, household, gap, offer, base)
		var score: float = FamilyInitiative.sum(terms) + FamilyInitiative.get_noise(city, household, "wood_" + WORK)
		ways[WORK] = {"possible": true, "score": score, "terms": terms, "out": ""}
		var best_kind: String = ""
		var best: float = score
		for kind: String in get_ways(city):
			var entry: Dictionary = ways[kind]
			if kind != WORK and bool(entry["possible"]) and float(entry["score"]) > best:
				best = float(entry["score"])
				best_kind = kind
		if best_kind != "":
			plan["plan"] = best_kind
			plan.erase("contract")
			(context["released"] as Dictionary)[household.id] = true
			released += 1
		plan["reason"] = describe(str(plan["plan"]), gap, ways, get_horizon_months(household), get_ways(city))
	return released

# The camp a family with the plan to work is cutting at: its contract's, while that camp still stands, is held by
# the cutter it was struck with, produces and has trees to fell (a contract whose camp is gone, idle or in other
# hands lapses, as HouseholdEconomy asks). Building ids are indices into city.buildings.
static func get_contract_camp(city: City, household: Household) -> Building:
	if household.wood_work_camp < 0 or household.wood_plan != WORK or not is_work_on(city):
		return null
	if household.wood_work_camp >= city.buildings.size():
		return null
	var building: Building = city.buildings[household.wood_work_camp]
	if BuildingTiers.get_base_type(building.type) == Building.BUILDING_WOODCUTTER and building.can_produce() and building.assigned_household_id >= 0 and building.assigned_household_id == household.wood_work_cutter:
		return building
	return null

# A contract whose camp no longer holds (gone, idle, or in other hands) lapses: the family cuts nothing there.
static func lapse_contract(city: City, household: Household) -> void:
	if household.wood_work_camp >= 0 and is_work_on(city) and get_contract_camp(city, household) == null:
		household.wood_work_camp = -1
		household.wood_work_cutter = -1
		household.wood_work_share = 0.0

# The share of its day a contracted family is giving to cutting now: what it chose, when its side work is wood.
static func get_contract_side(household: Household) -> float:
	return household.secondary_share if household.secondary_activity == TownInfluence.ACTIVITY_WOOD else 0.0

# What the contract covers of a gap over `days` now (live: the real side share, the camp's felling factor and the
# walk as they stand). 0 while its side time is not wood.
static func get_contract_cover(city: City, household: Household, days: int) -> float:
	var camp: Building = get_contract_camp(city, household)
	var side: float = get_contract_side(household)
	if camp == null or side <= 0.0:
		return 0.0
	var haul: float = get_work_haul(city, household, city.woodland.get_felling_factor(camp), get_commute_share(city, household, camp), side)
	return get_work_cover(household, household.wood_work_share, haul, side, days)

# One day of a family's side time at its camp (HouseholdEconomy.produce_secondary): the walk comes out of the
# day's share, and the haul is split as it is cut. The family's part and the cutter's part each gather toward a
# whole unit (the cutter's pending part is held in its own gathered_wood, free because a cutter gathers nothing
# else); each whole unit is felled from the camp's trees and delivered at once, the family's as gathered wood is,
# the cutter's through the compact (its rate to the community). Nothing is owed either way. Returns the haul
# (the side work's output).
static func cut_on_shares(city: City, household: Household, share: float) -> float:
	var camp: Building = get_contract_camp(city, household)
	var cutter: Household = city.get_household_by_id(camp.assigned_household_id) if camp != null else null
	var factor: float = city.woodland.get_felling_factor(camp) if cutter != null else 0.0
	if cutter == null or factor <= 0.0:
		household.wood_work_camp = -1
		household.wood_work_cutter = -1
		household.wood_work_share = 0.0
		return 0.0
	var haul: float = get_work_rate(city, household, factor) * maxf(0.0, share - get_commute_share(city, household, camp))
	var part: float = household.wood_work_share
	household.gathered_wood += haul * part
	cutter.gathered_wood += haul * (1.0 - part)
	while household.gathered_wood >= 1.0:
		if city.woodland.take_timber(camp, 1) < 1:
			household.gathered_wood = 0.0
			break
		household.gathered_wood -= 1.0
		HouseholdEconomy.deliver_wood(city, household)
	while cutter.gathered_wood >= 1.0:
		if city.woodland.take_timber(camp, 1) < 1:
			cutter.gathered_wood = 0.0
			break
		cutter.gathered_wood -= 1.0
		TownCompact.deliver_output(city, camp, TownInfluence.ACTIVITY_WOOD, 1, {})
	return haul

# --- The reckoning -----------------------------------------------------------------------------

# One family's reckoning: {"plan", "gap", "reason", "ways": way -> {"possible", "score", "terms", "out"}}.
# `pool` is the families who will draw, this one's included or not (empty: every family with a gap, the
# most the commons are asked for).
static func reckon(city: City, household: Household, pool: Dictionary = {}, context: Dictionary = {}) -> Dictionary:
	var gap: int = get_gap(city, household)
	if gap <= 0:
		return {"plan": HAVE, "gap": 0, "reason": "Has the wood it plans for.", "ways": {}}
	if context.is_empty():
		context = get_context(city)
	if pool.is_empty():
		pool = make_pool({}, true)
	var base: float = maxf(TownMarket.get_base_price("wood"), EconomyBalance.WOOD_PRICE_EPSILON)
	var ways: Dictionary = {}
	# Make.
	var make: Dictionary = get_make(city, household)
	var make_terms: Array = []
	if bool(make["possible"]):
		var per_wood: float = float(make["per_wood"])
		FamilyInitiative.add(make_terms, -EconomyBalance.WOOD_COST_WEIGHT * per_wood / base, "gathering costs it %s food of its own work a unit" % format_food(per_wood) if per_wood > 0.0 else get_free_reason(city, household))
		add_value(make_terms, household, "hands_on", EconomyBalance.WOOD_HANDS_ON_WEIGHT, "it would rather cut its own")
	ways[MAKE] = way(city, household, MAKE, make_terms, bool(make["possible"]), str(make["out"]))
	# Buy.
	var buy: Dictionary = get_buy(city, household, gap, context)
	var buy_terms: Array = []
	if bool(buy["possible"]):
		FamilyInitiative.add(buy_terms, -EconomyBalance.WOOD_COST_WEIGHT * float(buy["price"]) / base, "wood costs %s food a unit at market" % format_food(float(buy["price"])))
		add_value(buy_terms, household, "coin_minded", EconomyBalance.WOOD_COIN_MINDED_WEIGHT, "it is coin-minded")
		var short: int = gap - int(buy["units"])
		if short > 0:
			# What the market can't give leaves part of the gap to the next way.
			FamilyInitiative.add(buy_terms, -EconomyBalance.WOOD_DRAW_SHORT_WEIGHT * float(short) / float(gap), "the market can't give it all")
	ways[BUY] = way(city, household, BUY, buy_terms, bool(buy["possible"]), str(buy["out"]))
	# Work (WOOD4, "work_for_wood"): cutting on shares at the camp that would take its hands, nearest first. Its
	# cost is its time at its own work per wood it receives; hands-on, self-reliant and proud families would
	# rather work for wood than take it; what its side time does not cover still draws.
	var work: Dictionary = {}
	if is_work_on(city):
		work = get_work(city, household, context, pool)
		var work_terms: Array = []
		if bool(work["possible"]):
			work_terms = get_work_terms(city, household, gap, (work["offers"] as Array)[0], base)
		ways[WORK] = way(city, household, WORK, work_terms, bool(work["possible"]), str(work["out"]))
	# Draw: always open to it; what it is worth is what the store can cover over its horizon.
	var cover: float = get_draw_cover(household, gap, get_cover_share(city, household, pool, context, get_horizon_days(household)))
	var draw_terms: Array = []
	var uncovered: float = 1.0 - cover / float(gap)
	if uncovered > 0.0:
		FamilyInitiative.add(draw_terms, -EconomyBalance.WOOD_DRAW_SHORT_WEIGHT * uncovered, "the community's store may not cover it (%d of %d)" % [int(floor(cover)), gap])
	else:
		FamilyInitiative.add(draw_terms, 0.0, "the community's store covers it at no cost in food")
	add_value(draw_terms, household, "common_stores", EconomyBalance.WOOD_COMMON_STORES_WEIGHT, "the community's stores are for everyone")
	match TownRelease.get_stance(city, household):
		TownRelease.HOARDS:
			FamilyInitiative.add(draw_terms, EconomyBalance.WOOD_HOARDER_DRAW_WEIGHT, "it takes from the stores first")
		TownRelease.PROUD:
			FamilyInitiative.add(draw_terms, -EconomyBalance.WOOD_PROUD_DRAW_WEIGHT, "it is too proud to take from the stores")
	ways[DRAW] = way(city, household, DRAW, draw_terms, true, "")
	# The best way, ties to the earlier (make, buy, draw).
	var plan: String = DRAW
	var best: float = -INF
	var kinds: Array[String] = get_ways(city)
	for kind: String in kinds:
		var entry: Dictionary = ways[kind]
		if bool(entry["possible"]) and float(entry["score"]) > best:
			best = float(entry["score"])
			plan = kind
	var plan_result: Dictionary = {"plan": plan, "gap": gap, "reason": describe(plan, gap, ways, get_horizon_months(household), kinds), "ways": ways}
	if not work.is_empty():
		plan_result["work"] = work
	return plan_result

# A way's entry: its terms, the unknown on top, and why it is out when it is.
static func way(city: City, household: Household, kind: String, terms: Array, possible: bool, out: String) -> Dictionary:
	var score: float = FamilyInitiative.sum(terms) + FamilyInitiative.get_noise(city, household, "wood_" + kind) if possible else -INF
	return {"possible": possible, "score": score, "terms": terms, "out": out}

# A value's strength as a weighted term (negative weights for values against the way).
static func add_value(terms: Array, household: Household, value_id: String, weight: float, reason: String) -> void:
	var strength: int = HouseholdCharacter.get_strength(household, value_id)
	if strength > 0:
		FamilyInitiative.add(terms, weight * float(strength), reason)

static func format_food(amount: float) -> String:
	return "%.1f" % amount

const WAY_PHRASES: Dictionary = {MAKE: "gathering", BUY: "buying", WORK: "cutting on shares", DRAW: "counting on the community's store"}

# What the family says of its plan, one line: the gap, the way, its strongest reasons; and what the
# ways it could not take are out for.
static func describe(plan: String, gap: int, ways: Dictionary, months: int, kinds: Array[String] = WAYS) -> String:
	var text: String = "Short %d wood for the next %d months; %s" % [gap, months, str(WAY_PHRASES[plan])]
	var reasons: Array[String] = FamilyInitiative.get_reasons((ways[plan] as Dictionary)["terms"], true)
	if reasons.is_empty():
		reasons = FamilyInitiative.get_reasons((ways[plan] as Dictionary)["terms"], false, 1)
	if not reasons.is_empty():
		text += " (%s)" % "; ".join(reasons)
	var outs: Array[String] = []
	for kind: String in kinds:
		var out: String = str((ways[kind] as Dictionary)["out"])
		if out != "":
			outs.append("%s: %s" % [str(WAY_PHRASES[kind]).replace("counting on the community's store", "drawing"), out])
	if not outs.is_empty():
		text += "; " + "; ".join(outs)
	return text + "."

# --- The month ----------------------------------------------------------------------------------

# Monthly (see the header): plans in passes: the first as if every family with
# a gap drew (the commons asked for the most), each next with the commons shared among the families the
# pass before sent to draw, until the drawers are the same two passes running, at most MAX_PASSES passes
# (a few families can keep swapping; the last pass stands). Every pass is in id order from the same
# state, so the same state plans the same.
const MAX_PASSES: int = 3

static func advance_month(city: City) -> void:
	if not is_on(city):
		return
	var ordered: Array[Household] = city.households.duplicate()
	ordered.sort_custom(func(a: Household, b: Household) -> bool: return a.id < b.id)
	var context: Dictionary = get_context(city)
	var pool: Dictionary = make_pool({}, true)
	var drawers: Dictionary = {}
	var plans: Dictionary = {}
	var work_on: bool = is_work_on(city)
	for pass_index in range(MAX_PASSES):
		var next: Dictionary = {}
		for household: Household in ordered:
			# The commons shared by the hearths of the families drawing (this one's own counted once): the
			# first pass asks every family with a gap.
			var plan: Dictionary = reckon(city, household, pool, context)
			plans[household.id] = plan
			if plan["plan"] == DRAW:
				next[household.id] = true
		# The camps choose among the families who plan to work; a family turned away plans again without
		# the work way (it stays turned away for the month, so the passes end).
		var turned_away: int = 0
		var released: int = 0
		if work_on:
			turned_away = match_hands(plans, ordered, context)
			released = rescore_contracts(city, ordered, plans, context)
			# A place let go may take a family that was turned away: they ask again.
			if released > 0:
				(context["rejected"] as Dictionary).clear()
		var stable: bool = pass_index > 0 and next.keys() == drawers.keys() and turned_away == 0 and released == 0
		drawers = next
		pool = make_pool(drawers)
		if stable:
			break
	if work_on:
		# Families still turned away when the passes ran out plan once more, the camps' choice standing.
		for household: Household in ordered:
			var plan: Dictionary = plans[household.id]
			if plan["plan"] == WORK and not plan.has("contract") and not plan.has("waiting"):
				(context["rejected"] as Dictionary)[household.id] = true
				plans[household.id] = reckon(city, household, pool, context)
	for household: Household in ordered:
		var plan: Dictionary = plans[household.id]
		household.wood_plan = str(plan["plan"])
		household.wood_gap = int(plan["gap"])
		household.wood_plan_reason = str(plan["reason"])
		if work_on:
			var contract: Dictionary = plan.get("contract", {})
			household.wood_work_camp = int(contract.get("camp_id", -1))
			household.wood_work_share = float(contract.get("share", 0.0))
			household.wood_work_cutter = int(contract.get("cutter_id", -1))
	if work_on:
		note_contracts(city, ordered)

# Writes each contract into both sides' plan lines: the family cuts at a camp and keeps a share; the cutter
# says whose hands it has and what they keep.
static func note_contracts(city: City, ordered: Array[Household]) -> void:
	var hands: Dictionary = {}
	for household: Household in ordered:
		if household.wood_plan != WORK or household.wood_work_camp < 0:
			continue
		var camp: Building = get_contract_camp(city, household)
		if camp == null:
			continue
		var cutter: Household = city.get_household_by_id(camp.assigned_household_id)
		if cutter == null:
			continue
		add_note(household, "Cuts on shares at %s's camp, keeping %d%% of the haul." % [city.get_household_label(cutter.id), roundi(household.wood_work_share * 100.0)])
		if not hands.has(cutter.id):
			hands[cutter.id] = []
		(hands[cutter.id] as Array).append(household)
	for cutter_id: int in hands.keys():
		var cutter: Household = city.get_household_by_id(cutter_id)
		var names: Array[String] = []
		var shares: Array[String] = []
		for hand: Household in hands[cutter_id]:
			names.append(city.get_household_label(hand.id))
			shares.append("%d%%" % roundi(hand.wood_work_share * 100.0))
		add_note(cutter, "%d %s cut on shares at its camp (%s), keeping %s." % [names.size(), "family" if names.size() == 1 else "families", ", ".join(names), ", ".join(shares)])

# --- Surplus: sell, share, or give to the community (WOOD2c) ----------------------------------------

# Wood a family holds beyond what it plans to keep (what market day would offer, TownMarket.get_keep).
static func get_surplus(city: City, household: Household) -> int:
	return maxi(0, int(floor(get_own_stock(household))) - TownMarket.get_keep(city, household, "wood"))

# Monthly, once (HouseholdEconomy.advance_month, after the plans): a family with surplus gives away a
# share of it by its values, a point of strength each month (WOOD_SHARE_SURPLUS_PER_STRENGTH of what it
# holds beyond its plan):
# - "sharing": to kin first, then neighbours, whose hearths are short (their gap), as much as the gap;
# - "common_stores": to the community's store (its share in the town's store becomes the community's);
# - "acquisitive" gives nothing away: its surplus is only what it offers at market (get_offers).
# What is left is on offer at market as before. Families go in id order, so the same state gives the same.
# Written into the plan reasons of both sides. Kin and neighbours come from TownSocial's grid; without it
# (no town map) sharing with people is skipped and the community's share still stands.
static func share_surplus(city: City) -> void:
	if not is_on(city):
		return
	var ordered: Array[Household] = city.households.duplicate()
	ordered.sort_custom(func(a: Household, b: Household) -> bool: return a.id < b.id)
	for household: Household in ordered:
		if HouseholdCharacter.get_strength(household, "acquisitive") > 0:
			continue
		var surplus: int = get_surplus(city, household)
		if surplus <= 0:
			continue
		var sharing: int = HouseholdCharacter.get_strength(household, "sharing")
		if sharing > 0 and city.social != null:
			var budget: int = mini(surplus, int(floor(float(surplus) * EconomyBalance.WOOD_SHARE_SURPLUS_PER_STRENGTH * float(sharing))))
			var neighbours: Array[Household] = city.social.get_kin(household)
			for other: Household in city.social.get_neighbours(household):
				if not neighbours.has(other):
					neighbours.append(other)
			for other: Household in neighbours:
				if budget <= 0:
					break
				var gift: int = mini(budget, get_gap(city, other))
				if gift <= 0:
					continue
				TownLedger.set_share(household, "wood", TownLedger.get_share(household, "wood") - gift)
				TownLedger.set_share(other, "wood", TownLedger.get_share(other, "wood") + gift)
				budget -= gift
				surplus -= gift
				add_note(household, "Shared %d of its spare wood with %s, whose hearth is short." % [gift, city.get_household_label(other.id)])
				add_note(other, "Was given %d wood by %s." % [gift, city.get_household_label(household.id)])
				other.wood_gap = maxi(0, other.wood_gap - gift)
		var common: int = HouseholdCharacter.get_strength(household, "common_stores")
		if common > 0 and surplus > 0:
			var gift: int = int(floor(float(surplus) * EconomyBalance.WOOD_SHARE_SURPLUS_PER_STRENGTH * float(common)))
			if gift > 0:
				TownLedger.set_share(household, "wood", TownLedger.get_share(household, "wood") - gift)
				add_note(household, "Gave %d of its spare wood to the community's store." % gift)

static func add_note(household: Household, note: String) -> void:
	if household.wood_plan_reason != "":
		household.wood_plan_reason += " "
	household.wood_plan_reason += note

# A plan for one family from the state as it stands (tests, readers): the commons shared by every
# family with a gap, as advance_month's first pass.
static func get_plan(city: City, household: Household) -> Dictionary:
	return reckon(city, household)

# --- What other systems read -------------------------------------------------------------------

# The wood its hearth is kept for at market (TownMarket.get_keep): its need over its planning horizon less
# what its own cutting will bring, as get_gap counts it (a woodcutter offers what it holds beyond that).
static func get_keep(city: City, household: Household) -> float:
	return maxf(0.0, get_need(city, household) - get_expected_cutting(city, household))

# The units it wants to buy on market day: its planned purchase, and what its own sites and workshop
# still wait for beyond the wood it holds past its hearth (TownMarket.get_project_need and
# get_workshop_input_need, which the old keep counted with the fuel). Plans are read as saved.
static func get_buy_want(city: City, household: Household) -> int:
	var planned: int = household.wood_gap if household.wood_plan == BUY else 0
	planned += get_work_want(city, household)
	var other_keep: int = TownMarket.get_project_need(city, household, "wood") + TownMarket.get_workshop_input_need(city, household, "wood")
	var spare: float = maxf(0.0, float(TownLedger.get_share(household, "wood")) - get_keep(city, household))
	return planned + maxi(0, int(ceil(float(other_keep) - spare)))

# WOOD4 S3: the wood a family planning to cut on shares wants at market, paid in work: what its contract covers over
# the coming month at the side time it really gives (at most the gap; a month, because market day weighs a month of
# offers, not a horizon's stock). It counts in the day's demand, so wood's price rises when many families work for
# wood and few offer; it takes nothing at market (TownMarket.hold leaves it out of what buyers pay for in food).
# 0 with the meta off, with no plan to work, no camp to cut at, or side time that is not wood.
static func get_work_want(city: City, household: Household) -> int:
	if household.wood_plan != WORK or household.wood_gap <= 0 or not is_work_on(city):
		return 0
	return mini(household.wood_gap, int(ceil(get_contract_cover(city, household, Calendar.DAYS_PER_MONTH))))

# Families' gaps that no plan closes (the town's honest reading of wood): what families who plan to
# draw are short beyond what the community can give over their horizons (store and expected intake, shared
# against the drawers' burn), what families who plan to
# buy are short beyond what their food pays for or the market offers, a plan to gather in a family that
# does not gather, and the gap of a family with no plan yet (an arrival).
# Memoized in the occupation review's pass (FamilyInitiative has_memo), where it is read for every family
# and trade; elsewhere worked out on each call.
static func get_unclosed(city: City) -> int:
	if FamilyInitiative.has_memo(city):
		var table: Dictionary = FamilyInitiative.get_memo_table(city, "wood_unclosed")
		if not table.has("total"):
			table["total"] = count_unclosed(city)
		return int(table["total"])
	return count_unclosed(city)

# Whether the family gathers or cuts wood, so a plan to gather is being carried out.
static func is_making(city: City, household: Household) -> bool:
	if household.secondary_activity == TownInfluence.ACTIVITY_WOOD:
		return true
	var holding: Building = FamilyInitiative.get_holding(city, household)
	return holding != null and HouseholdEconomy.get_holding_output(holding) == TownInfluence.ACTIVITY_WOOD

static func count_unclosed(city: City, context: Dictionary = {}) -> int:
	if context.is_empty():
		context = get_context(city)
	var price: float = maxf(TownMarket.get_price(city, "wood"), EconomyBalance.WOOD_PRICE_EPSILON)
	var buying: int = 0
	var payable: int = 0
	var uncovered: float = 0.0
	var uncarried: int = 0
	var pool: Dictionary = get_saved_pool(city)
	for household: Household in city.households:
		if household.wood_plan == BUY:
			buying += household.wood_gap
			# A buyer's gap is covered only as far as its food buys at the price.
			payable += mini(household.wood_gap, int(floor(TownMarket.get_buying_power(city, household) / price)))
		elif household.wood_plan == DRAW:
			# The share of its gap the community cannot cover over its own horizon (the figure its cover
			# reads): a drawer is short what the store and the intake do not reach, not what a calendar
			# year's wood adds up to.
			uncovered += float(household.wood_gap) * (1.0 - get_cover_share(city, household, pool, context, get_horizon_days(household)))
		elif household.wood_plan == MAKE:
			uncarried += 0 if is_making(city, household) else household.wood_gap
		elif household.wood_plan == WORK:
			# Cutting on shares closes what its side time cuts, and nothing while it does not cut (no camp
			# left, or its side time went elsewhere).
			if get_contract_camp(city, household) == null or household.secondary_activity != TownInfluence.ACTIVITY_WOOD:
				uncarried += household.wood_gap
			else:
				uncarried += maxi(0, household.wood_gap - int(floor(get_contract_cover(city, household, get_horizon_days(household)))))
		elif household.wood_plan == "":
			uncarried += get_gap(city, household)
	# Wood on offer is only for families who can pay (the buyers), the store's only for those who draw: a
	# woodcutter's pile does not warm a hearth that has no food to buy it with.
	return int(round(uncovered)) + (buying - mini(payable, int(context["offered"]))) + uncarried

# The town's need to winter's end (memoized with the unclosed count in the review's pass).
static func get_town_need(city: City) -> float:
	var table: Dictionary = FamilyInitiative.get_memo_table(city, "wood_unclosed") if FamilyInitiative.has_memo(city) else {}
	if table.has("need"):
		return float(table["need"])
	var need: float = 0.0
	for household: Household in city.households:
		need += get_need(city, household)
	table["need"] = need
	return need

# FamilyInitiative.get_waiting_risk for wood, 0 to WOOD_UNCLOSED_RISK: unclosed gaps against the town's
# need to winter's end.
static func get_waiting_risk(city: City) -> float:
	var need: float = get_town_need(city)
	if need <= 0.0:
		return 0.0
	var share: float = float(get_unclosed(city)) / need
	if share < EconomyBalance.WOOD_UNCLOSED_MIN_SHARE:
		return 0.0
	return EconomyBalance.WOOD_UNCLOSED_RISK * clampf(share / EconomyBalance.WOOD_UNCLOSED_FULL_SHARE, 0.0, 1.0)

# Taking up woodcutting (FamilyInitiative.get_work_desire): "it is short N wood and could cut its own",
# by the share of its need the gap is. Nothing for a family that has its wood.
static func add_own_cut_term(city: City, household: Household, terms: Array) -> void:
	if household.wood_plan == "" or household.wood_plan == HAVE or household.wood_gap <= 0:
		return
	var share: float = minf(1.0, float(household.wood_gap) / maxf(1.0, get_need(city, household)))
	FamilyInitiative.add(terms, EconomyBalance.WOOD_OWN_CUT_WEIGHT * share, "it is short %d wood and could cut its own" % household.wood_gap)

# The side-work pull toward gathering when gathering is its plan (HouseholdEconomy.get_secondary_desire).
static func add_make_term(city: City, household: Household, terms: Array) -> void:
	if household.wood_plan != MAKE or household.wood_gap <= 0:
		return
	var share: float = minf(1.0, float(household.wood_gap) / maxf(1.0, get_need(city, household)))
	FamilyInitiative.add(terms, EconomyBalance.WOOD_PLAN_MAKE_WEIGHT * share, "gathering is cheaper than buying or waiting on the store")

# A family that plans to cut but is still on other side work holds no place yet: it asks next month, and the pull
# toward wood winds its other side work down meanwhile (HouseholdEconomy.decide_time).
static func is_waiting(city: City, household: Household) -> bool:
	return is_work_on(city) and household.wood_plan == WORK and household.wood_gap > 0 and household.wood_work_camp < 0 and household.secondary_activity != TownInfluence.ACTIVITY_WOOD

# The side-work pull toward cutting on shares when that is its plan and a camp holds its contract (or it waits
# for a place, winding its other side work down).
static func add_work_term(city: City, household: Household, terms: Array) -> void:
	if household.wood_plan != WORK or household.wood_gap <= 0 or (get_contract_camp(city, household) == null and not is_waiting(city, household)):
		return
	var share: float = minf(1.0, float(household.wood_gap) / maxf(1.0, get_need(city, household)))
	FamilyInitiative.add(terms, EconomyBalance.WOOD_PLAN_WORK_WEIGHT * share, "cutting on shares is how it means to warm its hearth")

# The side-work cost of cutting on shares: its own work's worth per wood it receives (shares reckoned), as a
# share of wood's price, as gathering's (add_make_cost_term).
static func add_work_cost_term(city: City, household: Household, terms: Array) -> void:
	var camp: Building = get_contract_camp(city, household)
	if camp == null or household.wood_work_share <= 0.0:
		return
	var haul: float = get_work_haul(city, household, city.woodland.get_felling_factor(camp), get_commute_share(city, household, camp), get_side_share())
	var holding: Building = FamilyInitiative.get_holding(city, household)
	if holding == null or haul <= 0.0:
		return
	var per_wood: float = get_lost_per_day(city, household, holding) / (household.wood_work_share * haul)
	if per_wood <= 0.0:
		return
	# The wood is worth to it what it reckoned at the camp (WOOD5; the market price with the meta off).
	var base: float = get_family_worth(city, household, get_saved_pool(city), {"supply": {}}) if is_need_value_on(city) else maxf(TownMarket.get_price(city, "wood"), EconomyBalance.WOOD_PRICE_EPSILON)
	FamilyInitiative.add(terms, -EconomyBalance.WOOD_MAKE_COST_WEIGHT * per_wood / base, "it would take time from its own work (worth %s food a wood received)" % format_food(per_wood))

# The side-work cost of gathering wood: its own work's worth over what the time gathers, as a share of
# wood's price, at the weight the flat SECONDARY_COST had. Replaces that flat cost for wood.
static func add_make_cost_term(city: City, household: Household, terms: Array) -> void:
	var per_wood: float = float(get_make(city, household)["per_wood"])
	if per_wood <= 0.0:
		return
	var base: float = maxf(TownMarket.get_price(city, "wood"), EconomyBalance.WOOD_PRICE_EPSILON)
	FamilyInitiative.add(terms,-EconomyBalance.WOOD_MAKE_COST_WEIGHT * per_wood / base, "it would take time from its own work (worth %s food a wood)" % format_food(per_wood))

# --- Readings for the cards (WOOD2 slice 3; read-only, saved plans as they stand) -----------------------

# The fuel card's line: how families plan to close their wood gaps, and what no plan closes. "" when the
# reckoning is off or has not run yet.
static func get_plan_line(city: City) -> String:
	if not is_on(city) or not has_plans(city):
		return ""
	var counts: Dictionary = {HAVE: 0, MAKE: 0, BUY: 0, DRAW: 0, WORK: 0}
	for household: Household in city.households:
		if counts.has(household.wood_plan):
			counts[household.wood_plan] = int(counts[household.wood_plan]) + 1
	if is_work_on(city):
		return "For winter: %d families have their wood, %d gather, %d buy, %d cut on shares, %d count on the store (short %d in all)." % [counts[HAVE], counts[MAKE], counts[BUY], counts[WORK], counts[DRAW], get_unclosed(city)]
	return "For winter: %d families have their wood, %d gather, %d buy, %d count on the store (short %d in all)." % [counts[HAVE], counts[MAKE], counts[BUY], counts[DRAW], get_unclosed(city)]

# Families that want wood at market now (the market card's tag).
static func count_wanting(city: City) -> int:
	var wanting: int = 0
	for household: Household in city.households:
		if TownMarket.get_want(city, household, "wood") > 0:
			wanting += 1
	return wanting

# One family's line for its card ("" when the reckoning is off or has no plan for it yet).
static func get_family_line(city: City, household: Household) -> String:
	if not is_on(city) or household.wood_plan == "":
		return ""
	return household.wood_plan_reason
