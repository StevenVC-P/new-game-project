extends RefCounted

# OPEN1: a monthly trace of one town's workplaces, tools, wood and who stays, to see what runs out
# before an open town collapses (docs/sprint/results/OPEN1_trace.md). Read only: play is identical
# with it on or off. One JSON line a month (--open1-trace=DIR in the divergence check).

var founder_ids: Array = []
var last_flows: Dictionary = {}
var last_kinds: Dictionary = {}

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
		"stock": stock, "month_flow": month_flow, "workplaces": by_type,
		"departed": int(city.resources.get("departed_households", 0)), "leaving_now": int(city.resources.get("households_considering_departure", 0)),
		"houses": city.buildings.filter(func(b: Building) -> bool: return BuildingTiers.get_base_type(b.type) == "house").size(),
		"empty_houses": city.get_empty_house_building_ids().size(),
	}

static func append(path: String, line: Dictionary) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	file.seek_end()
	file.store_line(JSON.stringify(line))
	file.close()
