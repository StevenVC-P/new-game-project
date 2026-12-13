extends "res://tests/sim/growth_pressure_check.gd"

# C1b trace (docs/market/MARKET_MEASURE.md, C1b). Plays the growth pressure check unchanged (same
# options) and prints, every `--every=N` days up to `--until=D` (and every market day), one "[C1B] D"
# line: the community's tools, wood and food against its keeps, the tool flows since the last line by
# cause, each working toolmaker's family (its food, what it owes, its keep and budget, its tools and
# wood), the wood and tool prices, and on market days what traded. Only reads the town, and gives back
# any cache a reading fills, as the harness's own readings do.
#
#   godot_run.ps1 tests/sim/c1b_trace.gd -ScriptArgs "--environments=marginal --starts=1 --from=0 --years=1 --meta=family_market,market_work,market_worth,community_market --until=400 --every=5" -Filter '^\[(C1B|GROW)\]'

var every: int = 5
var until: int = 400
var last_flows: Dictionary = {}
var last_month: int = -1

func run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--every="):
			every = int(argument.trim_prefix("--every="))
		elif argument.begins_with("--until="):
			until = int(argument.trim_prefix("--until="))
	super.run()

func on_day(town: City, day: int, state: Dictionary) -> void:
	super.on_day(town, day, state)
	if bool(state["ended"]) or town.households.is_empty() or day > until:
		return
	var month: int = int(town.resources.get("migration_month_index", 0))
	var market_day: bool = month != last_month
	last_month = month
	if day % every != 0 and not market_day:
		return
	var saved: Dictionary = take_caches(town)
	print("[C1B] D " + JSON.stringify(read(town, day, market_day)))
	give_back_caches(town, saved)

func read(town: City, day: int, market_day: bool) -> Dictionary:
	var flows: Dictionary = {}
	for good: String in ["tools", "wood", "food"]:
		var now: Dictionary = (town._flows.get(good, {}) as Dictionary).duplicate()
		var before: Dictionary = last_flows.get(good, {})
		var diff: Dictionary = {}
		for cause: String in now.keys():
			var d: float = float(now[cause]) - float(before.get(cause, 0))
			if absf(d) > 0.001:
				diff[cause] = snappedf(d, 0.1)
		flows[good] = diff
		last_flows[good] = now
	var reserve: Dictionary = town.influence.get_protected_reserve()
	var row: Dictionary = {
		"day": day, "market_day": market_day, "people": town.get_total_population(), "households": town.households.size(),
		"tools_c": TownLedger.get_community(town, "tools"), "tools_f": TownLedger.get_shares_total(town, "tools"),
		"wood_c": TownLedger.get_community(town, "wood"), "wood_f": TownLedger.get_shares_total(town, "wood"),
		"food_c": TownLedger.get_community(town, "food"), "food_f": TownLedger.get_shares_total(town, "food"),
		"commons_reserve": TownCommons.get_reserve(town), "fuel_reserve": TownFuel.get_reserve(town, "wood"),
		"wood_target": TownMarket.get_community_wood_target(town),
		"price": town.market_prices.duplicate(), "flows": flows, "occupations": count_occupations(town),
	}
	if FamilyMarket.is_community_on(town):
		row["keep_wood"] = FamilyMarket.get_community_keep(town, "wood", reserve, true)
		row["keep_tools"] = FamilyMarket.get_community_keep(town, "tools", reserve, true)
		row["dealings"] = FamilyMarket.get_community_dealings(town)
		row["c_budget"] = FamilyMarket.get_community_food_budget(town)
	if market_day:
		row["market_last"] = town.market_last.duplicate(true)
	var makers: Array = []
	for building: Building in town.buildings:
		if BuildingTiers.get_base_type(building.type) != Building.BUILDING_TOOLMAKER:
			continue
		var worker: Household = town.get_household_by_id(building.assigned_household_id) if building.assigned_household_id >= 0 else null
		var entry: Dictionary = {"b": building.id, "type": building.type, "produce": building.can_produce(), "maint": building.maintenance_level}
		if worker != null:
			entry["hh"] = worker.id
			entry["size"] = worker.total_population
			entry["food"] = TownLedger.get_share(worker, "food")
			entry["food_owed"] = snappedf(worker.share_food_owed, 0.01)
			entry["inputs_owed"] = snappedf(worker.inputs_food_owed, 0.01)
			entry["food_keep"] = TownMarket.get_keep(town, worker, "food")
			entry["budget"] = snappedf(TownMarket.get_food_budget(town, worker), 0.01)
			entry["tools"] = TownLedger.get_share(worker, "tools")
			entry["wood"] = TownLedger.get_share(worker, "wood")
		makers.append(entry)
	row["toolmakers"] = makers
	return row
