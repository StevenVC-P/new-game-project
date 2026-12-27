class_name TownMarket
extends RefCounted

# The market day (sprint S9, docs/ECONOMIC_FOUNDATIONS_ROADMAP.md; owner decision D2;
# PROPERTY_AND_COMMUNAL_RESOURCES.md §4.5). Under a compact, once a month, families barter what they
# hold beyond their own needs for what they lack. Food is the medium: a good's price in food is its
# worth scaled by the town's own demand against supply. It clears in aggregate, good by good: nothing
# is owed afterwards, no credit. Goods stay in the one store; only whose they are changes.
#
# Values decide how families deal: Insular families bring less to market, Hagglers take a larger cut
# of what buyers pay. A family short of food on any day may sell goods for food to a family with food
# to spare (sell_for_food; D2: the calendar never blocks a necessary exchange). Wealth is a level
# (get_wealth) that prosperity reads under a compact. Pooled towns hold nothing of their own to trade.

static func is_on(city: City) -> bool:
	return TownCompact.is_set(city)

# A good's worth in food.
static func get_base_price(good: String) -> float:
	return TownCompact.get_value(good) / TownCompact.get_value("food")

# The price at the last market day, else its worth.
static func get_price(city: City, good: String) -> float:
	return float(city.market_prices.get(good, get_base_price(good)))

# What a family keeps before it offers any: its months of food and winter fuel, and what its own
# sites still wait for.
static func get_keep(city: City, household: Household, good: String) -> int:
	var keep: float = 0.0
	if FamilyMarket.is_on(city):
		# Its own needs of food, wood and tools over its planning horizon (FamilyMarket).
		keep += FamilyMarket.get_need_keep(city, household, good)
	elif good == "food":
		keep += HouseholdEconomy.get_daily_need(household) * float(EconomyBalance.MARKET_KEEPS_FOOD_DAYS)
	elif good == "wood" and FamilyWood.is_on(city):
		# WOOD2: its hearth's need to winter's end (padded as a thrifty family plans), not a winter's
		# days at the winter's pace.
		keep += FamilyWood.get_keep(city, household)
	elif good == "wood" and TownFuel.is_on(city):
		keep += TownFuel.get_household_need(city, household, 3) * float(EconomyBalance.MARKET_WANTS_FUEL_DAYS)
	keep += float(get_project_need(city, household, good))
	# TOOLS2: under its metas, the tools its holding's coming upkeep needs while the community can't
	# pay it, and a month of its workshop's inputs, are its own needs too, so it neither offers nor
	# sells them.
	if good == "tools":
		keep += float(get_upkeep_tools_keep(city, household))
	keep += float(get_workshop_input_need(city, household, good))
	# C3a: a toolmaker keeps a month of its iron work (IronLine.get_own_keep).
	keep += float(IronLine.get_own_keep(city, household, good))
	return int(ceil(keep))

# --- Goods reach the work that needs them (TOOLS2, docs/sprint/briefs/TOOLS1_tool_collapse.md) ---
# Each fix behind its own city meta; "upkeep_tools_reach" is on by default (SprintDefaults, off with
# "no_upkeep_tools_reach"), "workshop_inputs_at_market" off.
const UPKEEP_TOOLS_REACH: String = "upkeep_tools_reach"
const WORKSHOP_INPUTS_AT_MARKET: String = "workshop_inputs_at_market"

# Whether a family wants tools for its holding's upkeep: when it keeps the holding up itself
# (City.get_upkeep_payer), and under "upkeep_tools_reach" also while the community's tools are
# below the protected reserve, because then its own tools pay the upkeep the community can't
# (City.update_building_maintenance).
static func wants_upkeep_tools(city: City, household: Household, holding: Building) -> bool:
	if holding == null:
		return false
	if city.get_upkeep_payer(holding) == household:
		return true
	return SprintDefaults.is_on(city, UPKEEP_TOOLS_REACH) and holding.needs_maintenance() and holding.receives_maintenance and is_short_of_upkeep_tools(city)

static func is_short_of_upkeep_tools(city: City) -> bool:
	return TownLedger.get_community(city, "tools") < int(city.influence.get_protected_reserve().get("tools", 0))

# The tools a family keeps for its holding's coming upkeep under "upkeep_tools_reach": only while
# the community's tools are below the protected reserve (TOOLS1's rule), whoever paid for it.
static func get_upkeep_tools_keep(city: City, household: Household) -> int:
	if not SprintDefaults.is_on(city, UPKEEP_TOOLS_REACH):
		return 0
	var holding: Building = FamilyInitiative.get_holding(city, household)
	if holding == null or not holding.needs_maintenance() or not holding.receives_maintenance or not is_short_of_upkeep_tools(city):
		return 0
	return EconomyBalance.UPKEEP_REACH_UPKEEPS * holding.get_maintenance_tool_cost()

# Under "workshop_inputs_at_market": a month of a working workshop's input of a good at its base
# pace (EconomyBalance.PRODUCTION), less what it can already draw of the community's (what lies
# beyond the hearths' reserve, as City.apply_input_output_production draws it).
static func get_workshop_input_need(city: City, household: Household, good: String) -> int:
	if not is_workshop_input(good) or not city.has_meta(WORKSHOP_INPUTS_AT_MARKET):
		return 0
	var holding: Building = FamilyInitiative.get_holding(city, household)
	if holding == null or not holding.can_produce():
		return 0
	var chain: Dictionary = EconomyBalance.PRODUCTION.get(BuildingTiers.get_base_type(holding.type), {})
	var per_unit: int = int((chain.get("inputs", {}) as Dictionary).get(good, 0))
	if per_unit <= 0:
		return 0
	var need: int = int(ceil(city.get_base_building_output_amount(holding.type) * float(per_unit * EconomyBalance.WORKSHOP_INPUT_MARKET_DAYS)))
	var drawable: int = maxi(0, TownLedger.get_community(city, good) - TownFuel.get_reserve(city, good))
	return maxi(0, need - drawable)

# Goods some workshop uses (EconomyBalance.PRODUCTION's inputs), gathered once, so a good no
# workshop uses never looks up a family's holding. Not tools: a carver or sculptor would want 60 a
# month against a farm's upkeep of 2 and take most of a toolmaker's month; tools for upkeep are
# "upkeep_tools_reach"'s (TOOLS2 review).
static var _workshop_inputs: Dictionary = {}

static func is_workshop_input(good: String) -> bool:
	if _workshop_inputs.is_empty():
		for chain: Dictionary in EconomyBalance.PRODUCTION.values():
			for input: String in (chain["inputs"] as Dictionary).keys():
				if input != "tools":
					_workshop_inputs[input] = true
	return _workshop_inputs.has(good)

# The inputs of a family's workshop that the market's usual goods leave out (wool for a weaver), so
# get_wants asks for them too under "workshop_inputs_at_market". Empty otherwise.
static func get_workshop_inputs_beyond_shown(city: City, household: Household) -> Array[String]:
	var goods: Array[String] = []
	if not city.has_meta(WORKSHOP_INPUTS_AT_MARKET):
		return goods
	var holding: Building = FamilyInitiative.get_holding(city, household)
	if holding == null:
		return goods
	var chain: Dictionary = EconomyBalance.PRODUCTION.get(BuildingTiers.get_base_type(holding.type), {})
	for good: String in (chain.get("inputs", {}) as Dictionary).keys():
		if is_workshop_input(good) and not TownLedger.SHOWN_GOODS.has(good):
			goods.append(good)
	goods.sort()
	return goods

static func get_project_need(city: City, household: Household, good: String) -> int:
	var need: int = 0
	for project: ConstructionProject in city.construction.projects:
		if project.requested_by == ConstructionProject.REQUESTED_BY_HOUSEHOLD and project.requester_household_id == household.id:
			need += int(project.get_remaining_materials().get(good, 0))
	return need

# What a family would buy, good -> units: wood for the winter, materials its own sites wait for,
# and tools for the holding it keeps up (TOOLS2's metas add the upkeep the community can't pay and
# a month of its workshop's inputs: get_keep). (It wants food too, but food is what goods are paid
# in: it gets food by selling.)
static func get_wants(city: City, household: Household) -> Dictionary:
	var wants: Dictionary = {}
	for good: String in TownLedger.SHOWN_GOODS:
		add_want(city, household, good, wants)
	if city.has_meta(WORKSHOP_INPUTS_AT_MARKET):
		for good: String in get_workshop_inputs_beyond_shown(city, household):
			add_want(city, household, good, wants)
	# C3a hook (meta "c3_iron"): a toolmaker family wants the iron it would work (IronLine). Nothing off.
	IronLine.add_market_wants(city, household, wants)
	return wants

static func add_want(city: City, household: Household, good: String, wants: Dictionary) -> void:
	var want: int = get_want(city, household, good)
	if want > 0:
		wants[good] = want

# How much of one good a family would buy (get_wants' entry for it; 0 or less when none).
static func get_want(city: City, household: Household, good: String) -> int:
	if good == "food":
		return 0
	var want: int = get_keep(city, household, good) - TownLedger.get_share(household, good)
	# WOOD2: what it wants of wood is what its plan says it will buy (a family not yet reckoned keeps
	# the old want), not its whole winter beyond what it holds.
	if good == "wood" and FamilyWood.is_on(city) and household.wood_plan != "":
		want = FamilyWood.get_buy_want(city, household)
	# A family keeping its own holding up wants two upkeeps of tools, short or not (as before TOOLS2;
	# under "upkeep_tools_reach" while the community is short, get_keep already counts them).
	# Under family_market the keep already counts the holding's upkeep over the family's horizon.
	if good == "tools" and not FamilyMarket.is_on(city):
		var holding: Building = FamilyInitiative.get_holding(city, household)
		if holding != null and city.get_upkeep_payer(holding) == household:
			want = maxi(want, 2 * holding.get_maintenance_tool_cost() + get_project_need(city, household, good) - TownLedger.get_share(household, good))
	return want

# What it would sell, good -> units: its own beyond what it keeps.
static func get_offers(city: City, household: Household) -> Dictionary:
	var offers: Dictionary = {}
	for good: String in household.stores_share.keys():
		# Food and coin are what goods are paid in.
		if good == "food" or ForeignCoin.is_coin(good):
			continue
		var spare: int = TownLedger.get_share(household, good) - get_keep(city, household, good)
		if spare > 0:
			offers[good] = spare
	return offers

# The food a family may pay with: its own in the store beyond its keep, less what it owes the
# community for inputs (C1b; 0 with the meta off).
static func get_food_budget(city: City, household: Household) -> float:
	return maxf(0.0, float(TownLedger.get_share(household, "food")) - household.share_food_owed - household.inputs_food_owed - float(get_keep(city, household, "food")))

# What a family can pay, in food: its spare food, and in a nation's town its coin.
static func get_buying_power(city: City, household: Household) -> float:
	return get_food_budget(city, household) + float(NationCoin.get_purse(household)) * NationCoin.get_value(city)

# What a family could buy of a good at the market as it stands: its own want, what the others
# would bring, and what its food would pay for at the last price, each as the market day limits it
# (hold). Nothing here decides or trades.
static func get_obtainable(city: City, household: Household, good: String) -> int:
	if not is_on(city):
		return 0
	# Only this good: its entry in get_wants and in each other family's get_offers, as scale() rounds them.
	if not TownLedger.SHOWN_GOODS.has(good) and not get_workshop_inputs_beyond_shown(city, household).has(good):
		return 0
	var paid_in_work: int = FamilyWood.get_work_want(city, household) if good == "wood" else 0
	var want: int = int(floor(float(maxi(0, get_want(city, household, good) - paid_in_work)) * get_market_share(household)))
	if want <= 0 or good == "food":
		return 0
	var offered: int = 0
	for other: Household in city.households:
		if other != household:
			offered += int(floor(float(maxi(0, TownLedger.get_share(other, good) - get_keep(city, other, good))) * get_market_share(other)))
	# Not the community's offers under C1b: its goods are counted whole by every caller (own +
	# community's + obtainable, FamilyInitiative.get_reachable).
	return mini(mini(want, offered), int(floor(get_buying_power(city, household) / get_price(city, good))))

# How much of what it would deal an Insular family brings to market.
static func get_market_share(household: Household) -> float:
	return maxf(EconomyBalance.MARKET_SHARE_MIN, 1.0 - EconomyBalance.INSULAR_MARKET_SHARE * float(HouseholdCharacter.get_strength(household, "insular")))

static func get_haggle_weight(household: Household) -> float:
	return 1.0 + EconomyBalance.HAGGLE_PER_POINT * float(HouseholdCharacter.get_strength(household, "hagglers"))

# --- The market day -----------------------------------------------------------------------------

# Monthly (HouseholdMigration.advance_month). Good by good, in a fixed order: the price from demand
# and supply; buyers' wants limited by the food they can pay; what changes hands is the lesser of
# what's offered and what's wanted, shared among sellers and buyers in proportion; buyers pay food,
# which the sellers share by what each sold (Hagglers' shares weigh more). Food a seller earns can
# buy its next good.
static func hold(city: City) -> void:
	DayRunner.run_all([get_parts.bind(city)])

# The market day in parts (DayRunner). A town without coin still barters in one go.
static func get_parts(city: City) -> Array:
	if not is_on(city):
		return []
	var ordered: Array[Household] = city.households.duplicate()
	ordered.sort_custom(func(a: Household, b: Household) -> bool: return a.id < b.id)
	# A nation's town has coin: families strike their own deals, in coin or barter (CoinMarket).
	if NationCoin.is_on(city):
		return [CoinMarket.get_parts.bind(city, ordered), hold_community_wood.bind(city, ordered)]
	return [barter.bind(city, ordered)]

static func barter(city: City, ordered: Array[Household]) -> void:
	var offers: Dictionary = {}
	var wants: Dictionary = {}
	var budget: Dictionary = {}
	# Who deals, in id order: the families, and under C1b the community first (TownLedger.COMMUNITY).
	var ids: Array[int] = []
	var by_id: Dictionary = {}
	if FamilyMarket.is_community_on(city):
		var dealings: Dictionary = FamilyMarket.get_community_dealings(city)
		ids.append(TownLedger.COMMUNITY)
		offers[TownLedger.COMMUNITY] = dealings["offers"]
		wants[TownLedger.COMMUNITY] = dealings["wants"]
		budget[TownLedger.COMMUNITY] = float(FamilyMarket.get_community_food_budget(city))
	for household: Household in ordered:
		var share: float = get_market_share(household)
		offers[household.id] = scale(get_offers(city, household), share)
		wants[household.id] = scale(get_wants(city, household), share)
		budget[household.id] = get_food_budget(city, household)
		ids.append(household.id)
		by_id[household.id] = household
	city.market_last = {}
	_wood_bought_today.erase(city.get_instance_id())
	var goods: Array = []
	for id: int in ids:
		for good: String in (offers[id] as Dictionary).keys():
			if not goods.has(good):
				goods.append(good)
	# family_market (M3): goods only wanted are read too, so the player sees what no one offers.
	if FamilyMarket.is_on(city):
		FamilyMarket.clear_reading(city)
		for id: int in ids:
			for good: String in (wants[id] as Dictionary).keys():
				if not goods.has(good):
					goods.append(good)
	goods.sort()
	for good: String in goods:
		var supply: int = 0
		var demand: int = 0
		var sellers: int = 0
		var buyers: int = 0
		for id: int in ids:
			var offered_units: int = int((offers[id] as Dictionary).get(good, 0))
			var wanted_units: int = int((wants[id] as Dictionary).get(good, 0))
			supply += offered_units
			demand += wanted_units
			sellers += 1 if offered_units > 0 else 0
			buyers += 1 if wanted_units > 0 else 0
		if FamilyMarket.is_on(city):
			var reading: Dictionary = {"offered": supply, "wanted": demand, "sellers": sellers, "buyers": buyers}
			if offers.has(TownLedger.COMMUNITY):
				# C1b: the community's part, so the card can name it among the sellers and buyers.
				reading["community_offered"] = int((offers[TownLedger.COMMUNITY] as Dictionary).get(good, 0))
				reading["community_wanted"] = int((wants[TownLedger.COMMUNITY] as Dictionary).get(good, 0))
			FamilyMarket.note_good(city, good, reading)
		# With no supply or no demand the last price stands (base worth before there was one). Under
		# family_market (C1c, C1d) the price moves only on demand that can pay
		# (FamilyMarket.get_paying_price): no paying demand leaves the last price, and paying wants with
		# nothing offered raise it against a nominal supply of one.
		var paying: bool = FamilyMarket.is_on(city)
		if demand <= 0 or (supply <= 0 and not paying):
			continue
		var priced_supply: int = maxi(supply, 1)
		var price: float = get_base_price(good) * clampf(sqrt(float(demand) / float(priced_supply)), EconomyBalance.MARKET_PRICE_MIN, EconomyBalance.MARKET_PRICE_MAX)
		if FamilyMarket.is_uncapped(city, good):
			# Owner, 2026-12-03: no price caps or floors in bartering. The price is what demand against
			# supply makes it, so families read how scarce a good is. Only the division by a price is
			# guarded (WOOD_PRICE_EPSILON). Wood under wood_reckoning, every good under family_market.
			price = FamilyMarket.get_uncapped_price(good, demand, priced_supply)
		# What each buys for food (WOOD4 S3: wood a family pays for in work counts in demand, not in what
		# it buys), and the units paid for in work.
		var buying: Dictionary = {}
		var in_work: int = 0
		for id: int in ids:
			var wanted_units: int = int((wants[id] as Dictionary).get(good, 0))
			if good == "wood" and FamilyWood.is_work_on(city) and by_id.has(id):
				var household: Household = by_id[id]
				var for_food: int = int(floor(float(maxi(0, get_want(city, household, good) - FamilyWood.get_work_want(city, household))) * get_market_share(household)))
				in_work += maxi(0, wanted_units - for_food)
				wanted_units = for_food
			buying[id] = wanted_units
		if paying:
			# C1c: the price paying demand makes, not wants no one can pay for. C1d: with none that can
			# pay at any price, nothing could trade and nothing is learnt, so the last price stands.
			if FamilyMarket.get_paying_demand(buying, in_work, budget, ids, EconomyBalance.WOOD_PRICE_EPSILON) <= 0:
				continue
			price = FamilyMarket.get_paying_price(good, priced_supply, buying, in_work, budget, ids, price)
		price = TownLaws.hold_price(city, good, price)
		city.market_prices[good] = snappedf(price, 0.01)
		FamilyMarket.note_priced(city, good)
		if supply <= 0:
			continue
		var effective: Dictionary = {}
		var wanted: int = 0
		for id: int in ids:
			var can: int = mini(int(buying[id]), int(floor(float(budget[id]) / price)))
			if can > 0:
				effective[id] = can
				wanted += can
		var traded: int = mini(supply, wanted)
		if traded <= 0:
			continue
		var bought: Dictionary = allocate_ids(effective, wanted, traded, ids)
		if FamilyMarket.is_uncapped(city, good):
			# No trade for nothing (not a price floor: wood still sells at whatever demand and supply make
			# it): a buyer whose units would be paid for with nothing, the payment rounding to 0 food, does
			# not trade, as the community's purchase refuses the same (community_buys_wood). The rest are
			# shared out again among the buyers who do pay.
			while traded > 0:
				var free: Array = []
				for id: int in ids:
					var units: int = int(bought.get(id, 0))
					if units > 0 and int(round(float(units) * price)) <= 0:
						free.append(id)
				if free.is_empty():
					break
				for id: int in free:
					effective.erase(id)
				wanted = 0
				for units: int in effective.values():
					wanted += units
				traded = mini(supply, wanted)
				bought = allocate_ids(effective, wanted, traded, ids) if traded > 0 else {}
			if traded <= 0:
				continue
		if good == "wood":
			_wood_bought_today[city.get_instance_id()] = bought.duplicate()
		var sold_from: Dictionary = {}
		for id: int in ids:
			var offered: int = int((offers[id] as Dictionary).get(good, 0))
			if offered > 0:
				sold_from[id] = offered
		var sold: Dictionary = allocate_ids(sold_from, supply, traded, ids)
		# Goods stay in the one store: only whose they are changes. The community's goods and food are
		# the store less every family's share, so moving a family's share moves the community's the
		# other way; the community's own side needs no entry (deal_share skips it).
		var pool: int = 0
		for id: int in ids:
			var units: int = int(bought.get(id, 0))
			if units <= 0:
				continue
			var paid: int = mini(int(round(float(units) * price)), get_held(city, by_id, id, "food"))
			deal_share(by_id, id, "food", -paid)
			deal_share(by_id, id, good, units)
			budget[id] = float(budget[id]) - float(paid)
			pool += paid
		var weights: Dictionary = {}
		for id: int in ids:
			if int(sold.get(id, 0)) > 0:
				weights[id] = float(sold[id]) * (get_haggle_weight(by_id[id]) if by_id.has(id) else 1.0)
		var earned: Dictionary = split_ids(pool, weights, ids)
		for id: int in ids:
			var units: int = int(sold.get(id, 0))
			if units <= 0:
				continue
			deal_share(by_id, id, good, -units)
			deal_share(by_id, id, "food", int(earned.get(id, 0)))
			budget[id] = float(budget[id]) + float(earned.get(id, 0))
			if by_id.has(id):
				(by_id[id] as Household).market_sales += units
		city.market_last[good] = {"units": traded, "price": snappedf(price, 0.01), "food": pool}
		city.market_traded[good] = int(city.market_traded.get(good, 0)) + traded
	hold_community_wood(city, ordered)

# The wood each family bought today, for the community's sale after it.
static func note_wood_bought(city: City, bought: Dictionary) -> void:
	_wood_bought_today[city.get_instance_id()] = bought

# The community's own dealings in wood, after the families' market, by the player's winter options.
static func hold_community_wood(city: City, ordered: Array[Household]) -> void:
	# Buying wins the month: while W2 is on and the community still wants wood (before today's purchase),
	# it neither sells nor trades its own.
	var buying: bool = WinterOptions.is_on(city, WinterOptions.W2) and get_community_wood_want(city) > 0
	if WinterOptions.is_on(city, WinterOptions.W2):
		community_buys_wood(city, ordered)
	# WIN1b: the community's own wood, after the families' market and its purchase.
	if not buying and WinterOptions.is_on(city, WinterOptions.SELL):
		community_sells_wood(city, ordered)
	if not buying and WinterOptions.get_barter_good(city) != "":
		community_barters_wood(city, ordered)

# --- The community buys wood (WOOD1, city meta "community_buys_wood"; docs/sprint/briefs/TOOLR_tool_reserve.md) ---
# Under a compact the families who could pay at market hold almost no food of their own (it is the
# community's), so the woodcutters' spare wood never sells, while the community's own wood goes to the
# hearths and its toolmakers stand idle. Under the meta, after the families' market, the community buys
# from what families still offer: enough for the hearths' reserve, a month of the hearths it warms, and
# a month of its working toolmakers' wood, less what it holds. It pays at the market's wood price from
# its food beyond the table's reserve (TownCommons.get_reserve); sellers share the food by what each
# sold. Survival first still holds: the hearths' reserve fills before a toolmaker draws.
const COMMUNITY_BUYS_WOOD: String = "community_buys_wood"

# The wood the community would buy today (0 or more).
static func get_community_wood_want(city: City) -> int:
	if not TownFuel.is_on(city):
		return 0
	return maxi(0, FamilyMarket.get_community_wood_buy_target(city) - TownLedger.get_community(city, "wood"))

# The wood the community buys up to: the hearths' reserve, a month of the hearths it warms, and a month
# of its working toolmakers' wood (0 without winter fuel). `season` (C1e, community_buys): the same
# target at another season's cold, today's families and stores; -1 is today's.
static func get_community_wood_target(city: City, season: int = -1) -> int:
	if not TownFuel.is_on(city):
		return 0
	var days: float = float(EconomyBalance.COMMUNITY_WOOD_DAYS)
	var hearths: float = get_hearths_wood_month(city, season)
	var workshops: float = 0.0
	for building: Building in city.buildings:
		if BuildingTiers.get_base_type(building.type) == Building.BUILDING_TOOLMAKER and building.can_produce():
			workshops += city.get_base_building_output_amount(building.type) * float(EconomyBalance.TOOLMAKER_WOOD_PER_TOOL) * days
	var reserve: int = TownFuel.get_reserve(city, "wood")
	if season >= 0:
		reserve = int(ceil(TownFuel.get_daily_need(city, season) * EconomyBalance.FUEL_RESERVE_DAYS))
	return reserve + int(ceil(hearths + workshops))

# A month of the hearths the community warms, in wood: the families who will draw (WOOD2's planned gaps),
# else each hearth's need over the month less its family's own wood (also what the community keeps
# when it sells, WIN1b).
static func get_hearths_wood_month(city: City, season: int = -1) -> float:
	if not TownFuel.is_on(city):
		return 0.0
	var days: float = float(EconomyBalance.COMMUNITY_WOOD_DAYS)
	if season < 0:
		season = city.get_season_index()
	var hearths: float = 0.0
	if FamilyWood.is_on(city) and FamilyWood.has_plans(city):
		# WOOD2: the community buys for the families who will draw (their planned gaps), in place of a
		# month of every hearth it warms.
		# A month of each drawer's gap, not the whole of it: its gap is the need over its planning
		# horizon, and a long-horizon family's market would otherwise spend the community's spare food on
		# all of it at once.
		for household: Household in city.households:
			if household.wood_plan == FamilyWood.DRAW:
				hearths += float(household.wood_gap) * minf(1.0, days / float(FamilyWood.get_horizon_days(household)))
	else:
		for household: Household in city.households:
			var own: float = maxf(0.0, float(TownLedger.get_share(household, "wood")) - household.share_fuel_owed)
			hearths += maxf(0.0, TownFuel.get_household_need(city, household, season) * days - own)
	return hearths

# Returns the wood bought (0 when nothing was).
static func community_buys_wood(city: City, ordered: Array[Household]) -> int:
	var want: int = get_community_wood_want(city)
	var price: float = get_price(city, "wood")
	var spare_food: int = TownLedger.get_community(city, "food") - TownCommons.get_reserve(city)
	var can: int = mini(want, int(floor(float(spare_food) / price)))
	if can <= 0:
		return 0
	var offered: Dictionary = {}
	var supply: int = 0
	for household: Household in ordered:
		var units: int = int(floor(float(maxi(0, int(get_offers(city, household).get("wood", 0)))) * get_market_share(household)))
		if units > 0:
			offered[household.id] = units
			supply += units
	var traded: int = mini(can, supply)
	if traded <= 0:
		return 0
	var sold: Dictionary = allocate(offered, supply, traded, ordered)
	var weights: Dictionary = {}
	for household: Household in ordered:
		if int(sold.get(household.id, 0)) > 0:
			weights[household.id] = float(sold[household.id]) * get_haggle_weight(household)
	# A purchase whose price rounds to nothing doesn't happen: no family hands over wood for no food.
	var payment: int = mini(spare_food, int(round(float(traded) * price)))
	if payment <= 0:
		return 0
	var earned: Dictionary = split(payment, weights, ordered)
	# Goods stay in the store: the sellers' wood becomes the community's, and the community's food theirs.
	for household: Household in ordered:
		var units: int = int(sold.get(household.id, 0))
		if units <= 0:
			continue
		TownLedger.set_share(household, "wood", TownLedger.get_share(household, "wood") - units)
		TownLedger.set_share(household, "food", TownLedger.get_share(household, "food") + int(earned.get(household.id, 0)))
		household.market_sales += units
	city.market_traded["wood"] = int(city.market_traded.get("wood", 0)) + traded
	WinterOptions.note(city, "wood_bought", traded)
	WinterOptions.note(city, "food_for_bought", payment)
	return traded

# --- The community sells and barters its wood (WIN1b, WinterOptions SELL and BARTER; docs/sprint/briefs/WIN1_winter_options.md) ---
# The community's wood is the player's: after the families' market (and its purchase, if W2 bought) it
# sells the wood it can spare for food, or trades it for the good the player chose. Every price is the
# market's, with no cap or floor under WOOD2's wood_reckoning (owner, 2026-12-03). No trade for a payment
# that rounds to nothing. Goods stay in the one store: only whose they are changes.

# The wood the community keeps: the hearths' reserve (with W4's ahead), a month of the hearths it warms,
# what its open sites still wait for, and what the release holds back for hearths in danger.
static func get_wood_keep(city: City) -> int:
	var keep: int = TownFuel.get_reserve(city, "wood") + int(ceil(get_hearths_wood_month(city))) + TownRelease.get_held_back(city, "wood")
	for project: ConstructionProject in city.construction.projects:
		keep += int(project.get_remaining_materials().get("wood", 0))
	return keep

# The wood the community could sell or trade: what it holds beyond its keep (0 or more).
static func get_spare_wood(city: City) -> int:
	return maxi(0, TownLedger.get_community(city, "wood") - get_wood_keep(city))

# What the families would buy of the community's wood now: each want as the market day limits it
# (scaled by its share), by household id.
# Wood a family already bought on this market day is not wanted again (under wood_reckoning a buying
# family's want is its whole planned gap, which hold() does not lower). Not saved: set by hold each month.
static var _wood_bought_today: Dictionary = {}

static func get_wood_wants(city: City, ordered: Array[Household]) -> Dictionary:
	var wants: Dictionary = {}
	var already: Dictionary = _wood_bought_today.get(city.get_instance_id(), {})
	for household: Household in ordered:
		var units: int = int(floor(float(maxi(0, get_want(city, household, "wood") - FamilyWood.get_work_want(city, household))) * get_market_share(household))) - int(already.get(household.id, 0))
		if units > 0:
			wants[household.id] = units
	return wants

# The price the community sells its wood at: the market's (this month's clearing, else the last price),
# and under wood_reckoning, when the families' market cleared no wood this month, what its supply
# against the families' demand makes it, uncapped.
static func get_sell_price(city: City, demand: int, supply: int) -> float:
	var price: float = get_price(city, "wood")
	if FamilyMarket.is_uncapped(city, "wood"):
		if not city.market_last.has("wood") and demand > 0 and supply > 0:
			price = snappedf(get_base_price("wood") * sqrt(float(demand) / float(supply)), 0.01)
		price = maxf(price, EconomyBalance.WOOD_PRICE_EPSILON)
	return price

# Sells the spare wood to the families that want it, for food from their own. Returns the wood sold.
static func community_sells_wood(city: City, ordered: Array[Household]) -> int:
	var spare: int = get_spare_wood(city)
	if spare <= 0:
		return 0
	var wants: Dictionary = get_wood_wants(city, ordered)
	var demand: int = 0
	for units: int in wants.values():
		demand += units
	if demand <= 0:
		return 0
	var price: float = get_sell_price(city, demand, spare)
	var effective: Dictionary = {}
	var wanted: int = 0
	for household: Household in ordered:
		var can: int = mini(int(wants.get(household.id, 0)), int(floor(get_food_budget(city, household) / price)))
		if can > 0:
			effective[household.id] = can
			wanted += can
	var traded: int = mini(spare, wanted)
	var bought: Dictionary = allocate(effective, wanted, traded, ordered) if traded > 0 else {}
	# No trade for nothing: a buyer whose units would be paid with nothing does not buy, and the rest are
	# shared out again among those who do pay.
	while traded > 0:
		var free: Array = []
		for household: Household in ordered:
			var units: int = int(bought.get(household.id, 0))
			if units > 0 and int(round(float(units) * price)) <= 0:
				free.append(household.id)
		if free.is_empty():
			break
		for id: int in free:
			effective.erase(id)
		wanted = 0
		for units: int in effective.values():
			wanted += units
		traded = mini(spare, wanted)
		bought = allocate(effective, wanted, traded, ordered) if traded > 0 else {}
	if traded <= 0:
		return 0
	var paid_total: int = 0
	for household: Household in ordered:
		var units: int = int(bought.get(household.id, 0))
		if units <= 0:
			continue
		var paid: int = mini(int(round(float(units) * price)), TownLedger.get_share(household, "food"))
		TownLedger.set_share(household, "food", TownLedger.get_share(household, "food") - paid)
		TownLedger.set_share(household, "wood", TownLedger.get_share(household, "wood") + units)
		paid_total += paid
	city.market_traded["wood"] = int(city.market_traded.get("wood", 0)) + traded
	WinterOptions.note(city, "wood_sold", traded)
	WinterOptions.note(city, "food_for_sold", paid_total)
	(WinterOptions.get_tally(city)["this"] as Dictionary)["sell_price"] = int(round(price * 100.0))
	return traded

# What the community would use of a good beyond what it holds: its building sites' remaining materials,
# a month of its workshops' inputs, and for tools the upkeep it can't pay (not the carvers').
static func get_barter_need(city: City, good: String) -> int:
	var need: int = 0
	for project: ConstructionProject in city.construction.projects:
		need += int(project.get_remaining_materials().get(good, 0))
	if good == "tools":
		if is_short_of_upkeep_tools(city):
			need += int(city.influence.get_protected_reserve().get("tools", 0))
	elif is_workshop_input(good):
		for building: Building in city.buildings:
			if not building.can_produce():
				continue
			var chain: Dictionary = EconomyBalance.PRODUCTION.get(BuildingTiers.get_base_type(building.type), {})
			var per_unit: int = int((chain.get("inputs", {}) as Dictionary).get(good, 0))
			if per_unit > 0:
				need += int(ceil(city.get_base_building_output_amount(building.type) * float(per_unit * EconomyBalance.WINTER_BARTER_USE_DAYS)))
	return maxi(0, need - TownLedger.get_community(city, good))

# What a family would trade of the chosen good at market (its offers as the market day limits them).
static func get_barter_offers(city: City, good: String, ordered: Array[Household]) -> Dictionary:
	var offers: Dictionary = {}
	for household: Household in ordered:
		var units: int = int(floor(float(maxi(0, int(get_offers(city, household).get(good, 0)))) * get_market_share(household)))
		if units > 0:
			offers[household.id] = units
	return offers

# Trades the spare wood for the chosen good with the families that want wood and offer it, at the
# market's relative prices (a unit of wood is worth price(wood) / price(good) of the good). Units go both
# ways, capped by both sides and by the community's use of the good; no food moves. Returns the wood given.
static func community_barters_wood(city: City, ordered: Array[Household]) -> int:
	var good: String = WinterOptions.get_barter_good(city)
	if good == "" or good == "wood" or good == "food":
		return 0
	var spare: int = get_spare_wood(city)
	var need: int = get_barter_need(city, good)
	if spare <= 0 or need <= 0:
		return 0
	var ratio: float = get_price(city, "wood") / maxf(get_price(city, good), EconomyBalance.WOOD_PRICE_EPSILON)
	if ratio <= 0.0:
		return 0
	var wants: Dictionary = get_wood_wants(city, ordered)
	var offers: Dictionary = get_barter_offers(city, good, ordered)
	var claims: Dictionary = {}
	var claimed: int = 0
	for household: Household in ordered:
		if wants.has(household.id) and offers.has(household.id):
			var units: int = mini(int(wants[household.id]), int(floor(float(offers[household.id]) / ratio)))
			if units > 0:
				claims[household.id] = units
				claimed += units
	var total: int = mini(mini(spare, int(floor(float(need) / ratio))), claimed)
	if total <= 0:
		return 0
	var given: Dictionary = allocate(claims, claimed, total, ordered)
	var wood_total: int = 0
	var good_total: int = 0
	for household: Household in ordered:
		var units: int = int(given.get(household.id, 0))
		if units <= 0:
			continue
		# What the family hands over is the wood's worth in its good, whole units; a trade that rounds to
		# nothing does not happen.
		var back: int = mini(int(round(float(units) * ratio)), int(offers[household.id]))
		if back <= 0:
			continue
		TownLedger.set_share(household, "wood", TownLedger.get_share(household, "wood") + units)
		TownLedger.set_share(household, good, TownLedger.get_share(household, good) - back)
		wood_total += units
		good_total += back
	if wood_total <= 0:
		return 0
	city.market_traded["wood"] = int(city.market_traded.get("wood", 0)) + wood_total
	WinterOptions.note(city, "wood_bartered", wood_total)
	WinterOptions.note(city, "good_bartered", good_total)
	return wood_total

static func scale(amounts: Dictionary, share: float) -> Dictionary:
	var scaled: Dictionary = {}
	for good: String in amounts.keys():
		var units: int = int(floor(float(amounts[good]) * share))
		if units > 0:
			scaled[good] = units
	return scaled

# `total` units shared among `claims` (id -> units claimed, summing to `claimed`) in proportion,
# whole units, the remainder one each in id order, never more than a claim.
static func allocate(claims: Dictionary, claimed: int, total: int, ordered: Array[Household]) -> Dictionary:
	return allocate_ids(claims, claimed, total, get_ids(ordered))

# allocate, by ids in their order (the market day's participants, the community among them under C1b).
static func allocate_ids(claims: Dictionary, claimed: int, total: int, ids: Array[int]) -> Dictionary:
	var given: Dictionary = {}
	var left: int = total
	for id: int in ids:
		if claims.has(id):
			var units: int = int(floor(float(claims[id]) * float(total) / float(claimed)))
			given[id] = units
			left -= units
	for id: int in ids:
		if left <= 0:
			break
		if claims.has(id) and int(given[id]) < int(claims[id]):
			given[id] = int(given[id]) + 1
			left -= 1
	return given

# `pool` whole units shared by weight; the remainder to the first in id order with a weight.
static func split(pool: int, weights: Dictionary, ordered: Array[Household]) -> Dictionary:
	return split_ids(pool, weights, get_ids(ordered))

static func split_ids(pool: int, weights: Dictionary, ids: Array[int]) -> Dictionary:
	var total: float = 0.0
	for id: int in weights.keys():
		total += float(weights[id])
	var shares: Dictionary = {}
	if total <= 0.0:
		return shares
	var left: int = pool
	for id: int in ids:
		if weights.has(id):
			var units: int = int(floor(float(pool) * float(weights[id]) / total))
			shares[id] = units
			left -= units
	for id: int in ids:
		if left <= 0:
			break
		if weights.has(id):
			shares[id] = int(shares[id]) + 1
			left -= 1
	return shares

static func get_ids(ordered: Array[Household]) -> Array[int]:
	var ids: Array[int] = []
	for household: Household in ordered:
		ids.append(household.id)
	return ids

# What a market-day participant holds of a good: a family's share, or the community's goods.
static func get_held(city: City, by_id: Dictionary, id: int, good: String) -> int:
	return TownLedger.get_share(by_id[id], good) if by_id.has(id) else TownLedger.get_community(city, good)

# Moves a family's share by `delta`. The community's side moves by itself (the store less every share).
static func deal_share(by_id: Dictionary, id: int, good: String, delta: int) -> void:
	if by_id.has(id):
		var household: Household = by_id[id]
		TownLedger.set_share(household, good, TownLedger.get_share(household, good) + delta)

# --- Any day ------------------------------------------------------------------------------------

# A family short of food today sells what it holds beyond its own needs for food, eaten at once, to
# families with food to spare, at the last market price. Insular families deal only with kin.
# Returns the food it got.
static func sell_for_food(city: City, household: Household, wanted: float) -> float:
	if not is_on(city):
		return 0.0
	var offers: Dictionary = get_offers(city, household)
	if offers.is_empty():
		return 0.0
	# A typed empty array: a bare [] here was an untyped Array, and assigning it raised an error
	# that stopped the sale, so with social life off (the builder's towns) no hungry family could
	# sell for food.
	var kin: Array[Household] = []
	if city.social.enabled:
		kin = city.social.get_kin(household)
	var buyers: Array[Household] = city.households.filter(func(other: Household) -> bool: return other != household and get_food_budget(city, other) >= 1.0 and (HouseholdCharacter.get_strength(other, "insular") < 2 or kin.has(other)))
	buyers.sort_custom(func(a: Household, b: Household) -> bool: return a.id < b.id)
	var got: float = 0.0
	var goods: Array = offers.keys()
	goods.sort()
	for good: String in goods:
		var price: float = get_price(city, good)
		var units: int = int(offers[good])
		for buyer: Household in buyers:
			while units > 0 and got < wanted - 0.001 and get_food_budget(city, buyer) >= price:
				var paid: float = TownCommons.give_from_own(city, buyer, price)
				if paid <= 0.0:
					break
				TownLedger.set_share(household, good, TownLedger.get_share(household, good) - 1)
				TownLedger.set_share(buyer, good, TownLedger.get_share(buyer, good) + 1)
				units -= 1
				got += paid
				city.market_emergency_sales += 1
	return got

# --- Wealth -------------------------------------------------------------------------------------

# A family's wealth, in food: its larder and its own goods at their worth.
static func get_wealth(household: Household, city: City = null) -> float:
	var wealth: float = household.larder
	for good: String in household.stores_share.keys():
		wealth += float(household.stores_share[good]) * (get_coin_value(city, good) if ForeignCoin.is_coin(good) and city != null else get_base_price(good))
	return wealth

static func get_coin_value(city: City, good: String) -> float:
	return NationCoin.get_value(city) if good == NationCoin.COIN else get_price(city, good)

# Under a compact, a family whose wealth is well above the town's middle reads as prosperous.
static func is_wealthy(city: City, household: Household) -> bool:
	if not is_on(city) or city.households.size() < 2:
		return false
	var levels: Array[float] = []
	for other: Household in city.households:
		levels.append(get_wealth(other, city))
	levels.sort()
	var middle: float = levels[levels.size() / 2]
	return get_wealth(household, city) > maxf(1.0, middle * EconomyBalance.PROSPEROUS_WEALTH_SHARE)
