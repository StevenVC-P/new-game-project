extends RefCounted

# OPEN1: a monthly trace of one town's workplaces, tools, wood and who stays, to see what runs out
# before an open town collapses (docs/sprint/results/OPEN1_trace.md). Read only: play is identical
# with it on or off. One JSON line a month (--open1-trace=DIR in the divergence check).

var founder_ids: Array = []
var last_flows: Dictionary = {}
var last_kinds: Dictionary = {}

# Each family's work and reasons, and the building sites, for the founding months only.
const FAMILY_MONTHS: int = 14

static func describe_families(city: City) -> Array:
	var rows: Array = []
	for household: Household in city.households:
		var holding: Building = FamilyInitiative.get_holding(city, household)
		rows.append({
			"id": household.id, "people": household.total_population, "hands": household.labor_capacity,
			"work": holding.type if holding != null else "none", "pace": snappedf(city.get_work_time_factor(holding) * HouseholdEconomy.get_output_factor(city, household, holding.type) * city.get_family_labor_factor(household), 0.01) if holding != null else 0.0,
			"side": "%s %.1f" % [household.secondary_activity, household.secondary_share], "short": household.short_days_this_month,
			"own_food": snappedf(HouseholdEconomy.get_own_food(household), 0.1), "note": household.initiative_note,
		})
	return rows

# Households by life stage, and hands: whether a town is dying out rather than starving.
static func ages(city: City) -> Dictionary:
	var stages: Dictionary = {"hands": 0}
	for household: Household in city.households:
		stages[household.lifecycle_stage] = int(stages.get(household.lifecycle_stage, 0)) + 1
		stages["hands"] = int(stages["hands"]) + (1 if household.labor_capacity > 0 else 0)
	return stages

static func describe_sites(city: City) -> Array:
	return city.construction.projects.map(func(p: ConstructionProject) -> String: return "%s for %d needs %s" % [p.building_type, p.claimant_household_id, str(p.get_remaining_materials())])

func record(city: City, month: int, label: String) -> Dictionary:
	if founder_ids.is_empty():
		founder_ids = city.households.map(func(h: Household) -> int: return h.id)
	var by_type: Dictionary = {}
	for building: Building in city.buildings:
		if not building.needs_maintenance():
			continue
		var base: String = BuildingTiers.get_base_type(building.type)
		var row: Dictionary = by_type.get(base, {"n": 0, "level_sum": 0, "low": 0, "zero": 0, "by_hand": 0, "worked": 0})
		row["n"] = int(row["n"]) + 1
		row["level_sum"] = int(row["level_sum"]) + building.maintenance_level
		row["low"] = int(row["low"]) + (1 if building.maintenance_level < 75 else 0)
		row["zero"] = int(row["zero"]) + (1 if building.maintenance_level <= 0 else 0)
		row["by_hand"] = int(row["by_hand"]) + (1 if building.is_working_by_hand() else 0)
		row["worked"] = int(row["worked"]) + (1 if building.has_worker() else 0)
		by_type[base] = row
	for base: String in by_type.keys():
		var row: Dictionary = by_type[base]
		row["level_mean"] = snappedf(float(row["level_sum"]) / maxf(1.0, float(row["n"])), 0.1)
		row.erase("level_sum")
	var flows: Dictionary = {}
	var month_flow: Dictionary = {}
	for good: String in ["food", "wood", "tools"]:
		var now: Dictionary = (city._flows.get(good, {}) as Dictionary).duplicate()
		flows[good] = now
		var before: Dictionary = last_flows.get(good, {})
		var delta: Dictionary = {}
		for key: String in now.keys():
			delta[key] = int(now[key]) - int(before.get(key, 0))
		month_flow[good] = delta
	last_flows = flows
	# Founders (here at the start), town-born households (a parent household) and newcomers (neither); and
	# who has gone since last month, by the kind they were.
	var kinds: Dictionary = {}
	var here: Dictionary = {"founder": [0, 0], "town_born": [0, 0], "newcomer": [0, 0]}
	for household: Household in city.households:
		var kind: String = "founder" if founder_ids.has(household.id) else ("town_born" if household.parent_household_id >= 0 else "newcomer")
		kinds[household.id] = kind
		here[kind][0] = int(here[kind][0]) + 1
		here[kind][1] = int(here[kind][1]) + household.total_population
	var gone: Dictionary = {"founder": 0, "town_born": 0, "newcomer": 0}
	for id: Variant in last_kinds.keys():
		if not kinds.has(id):
			gone[last_kinds[id]] = int(gone[last_kinds[id]]) + 1
	last_kinds = kinds
	var stock: Dictionary = {}
	for good: String in ["food", "wood", "tools"]:
		stock[good] = {"all": int(city.resources.get(good, 0)), "community": TownLedger.get_community(city, good)}
	# TOOLW slice 1: the tools outlook (ToolOutlook, a pure reader), logged to replay it against the wall.
	# cover_months is -1 when the town keeps up (no deficit); a negative balance is the deficit.
	var outlook: Dictionary = ToolOutlook.read(city)
	var cover: float = float(outlook["cover_months"])
	var tools_outlook: Dictionary = {
		"cover_months": snappedf(cover, 0.01) if not is_inf(cover) else -1.0,
		"balance": snappedf(float(outlook["balance"]), 0.1), "per_maker": snappedf(float(outlook["per_maker"]), 0.01),
		"use": snappedf(float(outlook["use"]), 0.1), "making": snappedf(float(outlook["making"]), 0.1),
		"winter_share": snappedf(float(outlook["winter_share"]), 0.01), "makers": int(outlook["makers"]), "workplaces": int(outlook["workplaces"]),
	}
	return {
		"label": label, "month": month, "people": city.get_total_population(), "households": city.households.size(),
		"here_hh_people": here, "gone_hh_since_last_month": gone,
		"cover_months": tools_outlook["cover_months"], "balance": tools_outlook["balance"], "per_maker": tools_outlook["per_maker"],
		"tools_outlook": tools_outlook,
		"cards": SidebarOverviewPage.get_attention(city).map(func(card: Dictionary) -> String: return str(card["title"])),
		"ages": ages(city), "deaths": {"hunger": int(city.hardship_deaths.get("hunger", 0)), "cold": int(city.hardship_deaths.get("cold", 0))}, "family_short_days": city.influence.household_short_days,
		"calls": (city.common_calls.get("log", []) as Array).filter(func(entry: Dictionary) -> bool: return city.construction.day - int(entry["day"]) < Calendar.DAYS_PER_MONTH),
		"road": (city.wagon_train.get("road", {}) as Dictionary).duplicate(), "wagon_news": (city.wagon_train.get("news", {}) as Dictionary).get("lines", []),
		"food_work": describe_food_work(city),
		"woods": CommonWoods.get_outlook(city), "woods_rule": CommonWoods.get_rule(city), "woods_breakers": CommonWoods.get_breakers(city).size(), "planted": int(city.common_woods.get("planted", 0)),
		"spare_wood": city.households.reduce(func(total: int, h: Household) -> int: return total + CommonCall.get_spare(city, h, "wood"), 0),
		"market": describe_market(city),
		"stock": stock, "month_flow": month_flow, "workplaces": by_type,
		"families": describe_families(city) if month < FAMILY_MONTHS else [], "sites": describe_sites(city) if month < FAMILY_MONTHS else [],
		"departed": int(city.resources.get("departed_households", 0)), "leaving_now": int(city.resources.get("households_considering_departure", 0)),
		"houses": city.buildings.filter(func(b: Building) -> bool: return BuildingTiers.get_base_type(b.type) == "house").size(),
		"empty_houses": city.get_empty_house_building_ids().size(),
	}

# The market in a town with a coin (CoinMarket): the last market day's deals by how they were paid, prices in
# food, and what families would offer and want today, {good: [units, families]}; the share of families
# holding no spare good, no coin and no food to deal with, all of them and those short of food this month.
# Only reads.
static func describe_market(city: City) -> Dictionary:
	if not NationCoin.is_on(city) or not TownMarket.is_on(city):
		return {}
	var supply: Dictionary = {}
	var by_family: Dictionary = {}
	for household: Household in city.households:
		by_family[household.id] = CoinMarket.get_offers(city, household)
		tally(supply, by_family[household.id])
	var wanted: Dictionary = {}
	var short: int = 0
	var bare: int = 0
	var bare_short: int = 0
	var purses: Array[int] = []
	for household: Household in city.households:
		tally(wanted, CoinMarket.get_wants(city, household, supply))
		var purse: int = NationCoin.get_purse(household)
		purses.append(purse)
		var has_nothing: bool = purse <= 0 and not (by_family[household.id] as Dictionary).values().any(func(units: int) -> bool: return units > 0)
		var hungry: bool = CoinMarket.is_hungry(household)
		short += 1 if hungry else 0
		bare += 1 if has_nothing else 0
		bare_short += 1 if has_nothing and hungry else 0
	purses.sort()
	return {
		"last": city.market_last.duplicate(true), "prices": city.market_prices.duplicate(), "deals": (city.nation.get("month", {}) as Dictionary).duplicate(),
		"food_price": snappedf(CoinMarket.get_food_price(city), 0.01), "coin": city.nation.get("value", 0.0), "offered": supply, "wanted": wanted, "purses": purses,
		"hungry": short, "bare": bare, "hungry_bare": bare_short, "bought_hungry": int(city.nation.get("bought_hungry", 0)), "sold_hungry": city.market_emergency_sales,
	}

static func tally(into: Dictionary, goods: Dictionary) -> void:
	for good: String in goods:
		if int(goods[good]) > 0:
			var sum: Array = into.get(good, [0, 0])
			into[good] = [int(sum[0]) + int(goods[good]), int(sum[1]) + 1]

static func append(path: String, line: Dictionary) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	file.seek_end()
	file.store_line(JSON.stringify(line))
	file.close()

# What each food workplace's output is multiplied by today (City.apply_building_output_modifiers), a mean over
# the workplaces of each kind, so a fall in food per family can be put down to its cause.
static func describe_food_work(city: City) -> Dictionary:
	var kinds: Dictionary = {}
	for building: Building in city.buildings:
		var base: String = BuildingTiers.get_base_type(building.type)
		if not building.has_worker() or not base in [Building.BUILDING_FARM, Building.BUILDING_FISHER, Building.BUILDING_HUNTER]:
			continue
		var household: Household = city.get_household_by_id(building.assigned_household_id)
		if household == null:
			continue
		var fertile: int = 0
		for y in range(building.tile.y, building.tile.y + building.size.y):
			for x in range(building.tile.x, building.tile.x + building.size.x):
				fertile += 1 if city.local_map[y][x].get("is_fertile", false) == true else 0
		var parts: Dictionary = {
			"base": city.get_base_building_output_amount(building.type),
			"adults": city.get_family_labor_factor(household),
			"time": city.get_work_time_factor(building),
			"skill": HouseholdEconomy.get_output_factor(city, household, building.type),
			"home": HomeLadder.get_output_factor(city, household),
			"effort": HouseholdEffort.get_output_factor(city, household),
			"trample": 1.0 - city.logistics.get_field_trample_loss(building),
			"soil": city.land.get_fertility_at(building.tile, building.size),
			"fertile_part": float(fertile) / float(building.size.x * building.size.y),
			"reach": 1.0 if base == Building.BUILDING_FARM else city.land.get_reach_factor(building),
			"values": 0.01 * float(city.get_worker_output_percent(building)),
			"upkeep": 0.01 * float(building.maintenance_level),
			"by_hand": 1.0 if building.is_working_by_hand() else 0.0,
		}
		var row: Dictionary = kinds.get(base, {"n": 0})
		row["n"] = int(row["n"]) + 1
		for part: String in parts:
			row[part] = float(row.get(part, 0.0)) + float(parts[part])
		kinds[base] = row
	for base: String in kinds:
		for part: String in kinds[base]:
			if part != "n":
				kinds[base][part] = snappedf(float(kinds[base][part]) / float(kinds[base]["n"]), 0.001)
	return kinds
