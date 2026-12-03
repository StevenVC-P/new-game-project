class_name FamilyWood
extends RefCounted

# A family's own wood: make, buy or draw (WOOD2; docs/sprint/briefs/WOOD2_scarcity_value.md), behind the
# city meta "wood_reckoning", off by default. Owner, 2026-12-03: families look at their own supply and
# needs, then decide how best to meet them; culture plays a part, as does the value of what they can
# produce against what they would have to buy or trade for.
#
# Monthly (HouseholdEconomy.advance_month, before the market day) each family reckons:
# - its need: its hearth from today to winter's end (TownFuel.get_household_need by season), padded by
#   a thrifty family's margin;
# - what it has: its own wood in the store, and, for a woodcutter, its own cutting to winter's end;
# - its gap: need less has. No gap, nothing more to reckon ("have").
# Three ways to close a gap, each priced in food, each a scored term list with reasons (cheaper scores
# higher) and seeded noise (FamilyInitiative.get_noise), as every family decision is:
# - make: gather as side work. Its cost is what that time would have made in its own work (at its kept
#   share and the good's market price) over what the gathering yields; a family with no holding gives up
#   nothing; no woods in reach, no make;
# - buy: the market's wood price, as far as its food budget and what others offer allow;
# - draw: from the community's store, free in food but uncertain: its share of what the commons can give.
# Culture adds terms from existing values (self-reliant and hands-on make; common stores draw, private
# holdings and a proud stance don't; coin-minded buy; insular pay more, hagglers less; thrifty plan
# earlier; a cautious family discounts the draw). The best way is the plan: Household.wood_plan,
# wood_gap and wood_plan_reason, written only with the meta on.
#
# Nothing here reads the whole town's wood store as a family's own supply: that is the defect this
# replaces (FamilyInitiative.get_waiting_risk read the whole store and so missed who held the wood).

const META: String = "wood_reckoning"
const HAVE: String = "have"
const MAKE: String = "make"
const BUY: String = "buy"
const DRAW: String = "draw"
const WAYS: Array[String] = [MAKE, BUY, DRAW]

# Whether the reckoning runs: the meta, and a town where it means something (a compact gives families
# goods of their own, fuel burns, families' own economy is on).
static func is_on(city: City) -> bool:
	return city.has_meta(META) and TownCompact.is_set(city) and TownFuel.is_on(city) and HouseholdEconomy.is_on(city)

# Whether any family has a plan yet (before the first month's reckoning nothing reads it).
static func has_plans(city: City) -> bool:
	for household: Household in city.households:
		if household.wood_plan != "":
			return true
	return false

# --- Need and supply ---------------------------------------------------------------------------

# The days left in each season to the year's end (winter's end), today included.
static func get_season_days(city: City) -> Array[int]:
	var today: int = city.get_day_of_year() - 1
	var length: int = 3 * Calendar.DAYS_PER_MONTH
	var days: Array[int] = []
	for season in range(4):
		var start: int = season * length
		var end: int = Calendar.DAYS_PER_YEAR if season == 3 else start + length
		days.append(maxi(0, end - maxi(start, today)))
	return days

# Its hearth's wood from today to winter's end, before any thrifty margin.
static func get_bare_need(city: City, household: Household) -> float:
	var days: Array[int] = get_season_days(city)
	var need: float = 0.0
	for season in range(4):
		if days[season] > 0:
			need += TownFuel.get_household_need(city, household, season) * float(days[season])
	return need

# What it plans for: the bare need, and a thrifty family's margin on top.
static func get_need(city: City, household: Household) -> float:
	return get_bare_need(city, household) * (1.0 + EconomyBalance.WOOD_THRIFTY_PAD * float(HouseholdCharacter.get_strength(household, "thrifty")))

# Its own wood the hearth can burn: its share in the store, less what it has burned but not yet taken.
static func get_own_stock(household: Household) -> float:
	return maxf(0.0, float(TownLedger.get_share(household, "wood")) - household.share_fuel_owed)

# What its own cutting brings it to winter's end: its kept share of a woodcutter's work, through
# felling's seasons. Nothing for a family whose holding makes something else.
static func get_expected_cutting(city: City, household: Household) -> float:
	var holding: Building = FamilyInitiative.get_holding(city, household)
	if holding == null or not holding.can_produce() or HouseholdEconomy.get_holding_output(holding) != TownInfluence.ACTIVITY_WOOD:
		return 0.0
	var days: Array[int] = get_season_days(city)
	var felling: float = 0.0
	for season in range(4):
		felling += float(days[season]) * EconomyBalance.WOOD_SEASON_YIELD[season]
	return FamilyInitiative.get_building_output(city, holding) * felling * (1.0 - TownCompact.get_rate(city, "wood"))

static func get_gap(city: City, household: Household) -> int:
	return maxi(0, int(ceil(get_need(city, household) - get_own_stock(household) - get_expected_cutting(city, household))))

# --- The three ways ----------------------------------------------------------------------------

# Gathering: {"possible", "per_wood" (food), "per_day" (wood a day at full share), "out" (why not)}.
# The cost is the food its own work would have made in that time at its kept share, as
# HouseholdEconomy.work_day counts the work given up, over what the time gathers (produce_secondary).
static func get_make(city: City, household: Household) -> Dictionary:
	var result: Dictionary = {"possible": false, "per_wood": 0.0, "per_day": 0.0, "out": ""}
	var land: float = HouseholdEconomy.get_woods_land(city, household)
	if land <= 0.0:
		result["out"] = "there are no woods within reach to gather"
		return result
	var holding: Building = FamilyInitiative.get_holding(city, household)
	if holding != null and HouseholdEconomy.get_holding_output(holding) == TownInfluence.ACTIVITY_WOOD:
		result["out"] = "it already cuts wood, and that is counted in what it has"
		return result
	var per_day: float = city.get_base_building_output_amount("woodcutter") * EconomyBalance.TIER0_OUTPUT_FRACTION * city.get_family_labor_factor(household) * HouseholdEconomy.get_output_factor(city, household, "woodcutter") * HouseholdEffort.get_output_factor(city, household) * land
	if per_day <= 0.0:
		result["out"] = "it has no hands to spare for gathering"
		return result
	var lost: float = 0.0
	if holding != null:
		var good: String = HouseholdEconomy.get_holding_output(holding)
		if good != "":
			var made: float = city.get_base_building_output_amount(holding.type) * city.get_family_labor_factor(household) * HouseholdEconomy.get_output_factor(city, household, holding.type) * city.land.get_reach_factor(holding)
			lost = made * (1.0 - TownCompact.get_rate(city, good)) * TownMarket.get_price(city, good)
	result["possible"] = true
	result["per_day"] = per_day
	result["per_wood"] = lost / per_day
	return result

# Buying: {"possible", "units", "price" (what it pays a unit), "out"}. Up to its food budget and what
# others offer, as the market day limits it (TownMarket.hold). Computed from the offers directly, not
# through TownMarket.get_want, which reads the plan.
static func get_buy(city: City, household: Household, gap: int) -> Dictionary:
	var result: Dictionary = {"possible": false, "units": 0, "price": 0.0, "out": ""}
	var price: float = TownMarket.get_price(city, "wood")
	# An insular family brings less to market, so its trade costs more; hagglers' trade costs less.
	var cost: float = price / maxf(0.01, TownMarket.get_market_share(household) * TownMarket.get_haggle_weight(household))
	result["price"] = cost
	var afford: int = int(floor(TownMarket.get_food_budget(city, household) / maxf(price, EconomyBalance.WOOD_PRICE_EPSILON)))
	if afford <= 0:
		result["out"] = "it has no food to spare to buy wood"
		return result
	var offered: int = 0
	for other: Household in city.households:
		if other != household:
			offered += int(floor(float(maxi(0, int(TownMarket.get_offers(city, other).get("wood", 0)))) * TownMarket.get_market_share(other)))
	if offered <= 0:
		result["out"] = "no one offers wood at market"
		return result
	result["units"] = mini(gap, mini(afford, offered))
	result["possible"] = true
	return result

# Drawing: the community's wood the release makes available, shared by the gaps of the families who
# will draw (`draw_total`, this family's own included). Returns the units it can expect.
static func get_draw_cover(city: City, household: Household, gap: int, draw_total: int) -> float:
	var available: float = maxf(0.0, float(TownLedger.get_community(city, "wood") - TownRelease.get_held_back(city, "wood")))
	var cover: float = float(gap) * minf(1.0, available / maxf(1.0, float(maxi(draw_total, gap))))
	# A cautious family doubts it, as it weighs the town's cold (FamilyInitiative.get_cold_hardship).
	var risk: int = HouseholdCharacter.get_axis(household, HouseholdCharacter.RISK)
	var temperament: float = 1.0 + 0.25 * maxi(0, -risk) - 0.1 * maxi(0, risk)
	return minf(float(gap), cover / temperament)

# --- The reckoning -----------------------------------------------------------------------------

# One family's reckoning: {"plan", "gap", "reason", "ways": way -> {"possible", "score", "terms", "out"}}.
# `draw_total` is the gap of all the families who will draw, this one's included (-1: every family with
# a gap, the most the commons are asked for).
static func reckon(city: City, household: Household, draw_total: int = -1) -> Dictionary:
	var gap: int = get_gap(city, household)
	if gap <= 0:
		return {"plan": HAVE, "gap": 0, "reason": "Has its winter's wood.", "ways": {}}
	if draw_total < 0:
		draw_total = 0
		for other: Household in city.households:
			draw_total += get_gap(city, other)
	var base: float = maxf(TownMarket.get_base_price("wood"), EconomyBalance.WOOD_PRICE_EPSILON)
	var ways: Dictionary = {}
	# Make.
	var make: Dictionary = get_make(city, household)
	var make_terms: Array = []
	if bool(make["possible"]):
		var per_wood: float = float(make["per_wood"])
		FamilyInitiative.add(make_terms, -EconomyBalance.WOOD_COST_WEIGHT * per_wood / base, "gathering costs it %s food of its own work a unit" % format_food(per_wood) if per_wood > 0.0 else "its time is free for gathering")
		add_value(make_terms, household, "self_reliant", EconomyBalance.WOOD_SELF_RELIANT_WEIGHT, "it would rather cut its own")
		add_value(make_terms, household, "hands_on", EconomyBalance.WOOD_HANDS_ON_WEIGHT, "it would rather cut its own")
	ways[MAKE] = way(city, household, MAKE, make_terms, bool(make["possible"]), str(make["out"]))
	# Buy.
	var buy: Dictionary = get_buy(city, household, gap)
	var buy_terms: Array = []
	if bool(buy["possible"]):
		FamilyInitiative.add(buy_terms, -EconomyBalance.WOOD_COST_WEIGHT * float(buy["price"]) / base, "wood costs %s food a unit at market" % format_food(float(buy["price"])))
		add_value(buy_terms, household, "coin_minded", EconomyBalance.WOOD_COIN_MINDED_WEIGHT, "it is coin-minded")
		var short: int = gap - int(buy["units"])
		if short > 0:
			# What the market can't give leaves part of the gap to the next way.
			FamilyInitiative.add(buy_terms, -EconomyBalance.WOOD_DRAW_SHORT_WEIGHT * float(short) / float(gap), "the market can't give it all")
	ways[BUY] = way(city, household, BUY, buy_terms, bool(buy["possible"]), str(buy["out"]))
	# Draw: always open to it; what it is worth is what the store can cover.
	var cover: float = get_draw_cover(city, household, gap, draw_total)
	var draw_terms: Array = []
	var uncovered: float = 1.0 - cover / float(gap)
	if uncovered > 0.0:
		FamilyInitiative.add(draw_terms, -EconomyBalance.WOOD_DRAW_SHORT_WEIGHT * uncovered, "the community's store may not cover it (%d of %d)" % [int(floor(cover)), gap])
	else:
		FamilyInitiative.add(draw_terms, 0.0, "the community's store covers it at no cost in food")
	add_value(draw_terms, household, "common_stores", EconomyBalance.WOOD_COMMON_STORES_WEIGHT, "the community's stores are for everyone")
	add_value(draw_terms, household, "private_holdings", -EconomyBalance.WOOD_PRIVATE_HOLDINGS_WEIGHT, "it keeps to its own")
	match TownRelease.get_stance(city, household):
		TownRelease.HOARDS:
			FamilyInitiative.add(draw_terms, EconomyBalance.WOOD_HOARDER_DRAW_WEIGHT, "it takes from the stores first")
		TownRelease.PROUD:
			FamilyInitiative.add(draw_terms, -EconomyBalance.WOOD_PROUD_DRAW_WEIGHT, "it is too proud to take from the stores")
	ways[DRAW] = way(city, household, DRAW, draw_terms, true, "")
	# The best way, ties to the earlier (make, buy, draw).
	var plan: String = DRAW
	var best: float = -INF
	for kind: String in WAYS:
		var entry: Dictionary = ways[kind]
		if bool(entry["possible"]) and float(entry["score"]) > best:
			best = float(entry["score"])
			plan = kind
	return {"plan": plan, "gap": gap, "reason": describe(plan, gap, ways), "ways": ways}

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

const WAY_PHRASES: Dictionary = {MAKE: "gathering", BUY: "buying", DRAW: "counting on the community's store"}

# What the family says of its plan, one line: the gap, the way, its strongest reasons; and what the
# ways it could not take are out for.
static func describe(plan: String, gap: int, ways: Dictionary) -> String:
	var text: String = "Short %d wood for winter; %s" % [gap, str(WAY_PHRASES[plan])]
	var reasons: Array[String] = FamilyInitiative.get_reasons((ways[plan] as Dictionary)["terms"], true)
	if reasons.is_empty():
		reasons = FamilyInitiative.get_reasons((ways[plan] as Dictionary)["terms"], false, 1)
	if not reasons.is_empty():
		text += " (%s)" % "; ".join(reasons)
	var outs: Array[String] = []
	for kind: String in WAYS:
		var out: String = str((ways[kind] as Dictionary)["out"])
		if out != "":
			outs.append("%s: %s" % [str(WAY_PHRASES[kind]).replace("counting on the community's store", "drawing"), out])
	if not outs.is_empty():
		text += "; " + "; ".join(outs)
	return text + "."

# --- The month ----------------------------------------------------------------------------------

# Monthly (HouseholdEconomy.advance_month): every family's gap, then plans twice: first as if every
# family with a gap drew (the commons asked for the most), then with the commons shared among the
# families that first pass sent to draw. Both passes are in id order from the same state, so the same
# state plans the same.
static func advance_month(city: City) -> void:
	if not is_on(city):
		return
	var ordered: Array[Household] = city.households.duplicate()
	ordered.sort_custom(func(a: Household, b: Household) -> bool: return a.id < b.id)
	var gaps: Dictionary = {}
	var all_gaps: int = 0
	for household: Household in ordered:
		gaps[household.id] = get_gap(city, household)
		all_gaps += int(gaps[household.id])
	var drawing: int = 0
	var first: Dictionary = {}
	for household: Household in ordered:
		first[household.id] = reckon(city, household, all_gaps)["plan"] == DRAW
		if first[household.id]:
			drawing += int(gaps[household.id])
	for household: Household in ordered:
		var gap: int = int(gaps[household.id])
		var others: int = drawing - (gap if first[household.id] else 0)
		var plan: Dictionary = reckon(city, household, others + gap)
		household.wood_plan = str(plan["plan"])
		household.wood_gap = int(plan["gap"])
		household.wood_plan_reason = str(plan["reason"])

# A plan for one family from the state as it stands (tests, readers): the commons shared by every
# family with a gap, as advance_month's first pass.
static func get_plan(city: City, household: Household) -> Dictionary:
	return reckon(city, household)

# --- What other systems read -------------------------------------------------------------------

# The wood its hearth is kept for at market (TownMarket.get_keep): its need to winter's end.
static func get_keep(city: City, household: Household) -> float:
	return get_need(city, household)

# The units it wants to buy on market day: its planned purchase, and what its own sites and workshop
# still wait for beyond the wood it holds past its hearth (TownMarket.get_project_need and
# get_workshop_input_need, which the old keep counted with the fuel). Plans are read as saved.
static func get_buy_want(city: City, household: Household) -> int:
	var planned: int = household.wood_gap if household.wood_plan == BUY else 0
	var other_keep: int = TownMarket.get_project_need(city, household, "wood") + TownMarket.get_workshop_input_need(city, household, "wood")
	var spare: float = maxf(0.0, float(TownLedger.get_share(household, "wood")) - get_need(city, household))
	return planned + maxi(0, int(ceil(float(other_keep) - spare)))

# Families' gaps that no plan closes (the town's honest reading of wood): what families who plan to
# draw are short beyond what the community can give, and what families who plan to buy are short
# beyond what the market offers.
# Memoized in the occupation review's pass (FamilyInitiative has_memo), where it is read often.
static func get_unclosed(city: City) -> int:
	if FamilyInitiative.has_memo(city):
		var table: Dictionary = FamilyInitiative.get_memo_table("wood_unclosed")
		if not table.has("total"):
			table["total"] = count_unclosed(city)
		return int(table["total"])
	return count_unclosed(city)

static func count_unclosed(city: City) -> int:
	var buying: int = 0
	var drawing: int = 0
	var offered: int = 0
	for household: Household in city.households:
		if household.wood_plan == BUY:
			buying += household.wood_gap
		elif household.wood_plan == DRAW:
			drawing += household.wood_gap
		offered += int(floor(float(maxi(0, int(TownMarket.get_offers(city, household).get("wood", 0)))) * TownMarket.get_market_share(household)))
	var available: int = maxi(0, TownLedger.get_community(city, "wood") - TownRelease.get_held_back(city, "wood"))
	# Wood on offer is only for families who can pay (the buyers), the store's only for those who draw: a
	# woodcutter's pile does not warm a hearth that has no food to buy it with.
	return maxi(0, drawing - available) + maxi(0, buying - offered)

# FamilyInitiative.get_waiting_risk for wood, 0 to WOOD_UNCLOSED_RISK: unclosed gaps against the town's
# need to winter's end.
static func get_waiting_risk(city: City) -> float:
	var need: float = 0.0
	for household: Household in city.households:
		need += get_need(city, household)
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

# The side-work cost of gathering wood: its own work's worth over what the time gathers, as a share of
# wood's price, at the weight the flat SECONDARY_COST had. Replaces that flat cost for wood.
static func add_make_cost_term(city: City, household: Household, terms: Array) -> void:
	var per_wood: float = float(get_make(city, household)["per_wood"])
	if per_wood <= 0.0:
		return
	var base: float = maxf(TownMarket.get_price(city, "wood"), EconomyBalance.WOOD_PRICE_EPSILON)
	FamilyInitiative.add(terms,-EconomyBalance.WOOD_MAKE_COST_WEIGHT * per_wood / base, "it would take time from its own work (worth %s food a wood)" % format_food(per_wood))
