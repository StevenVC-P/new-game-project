extends "res://tests/sim/growth_pressure_check.gd"

# Tool drain probe (TOOLR; docs/sprint/briefs/TOOLR_tool_reserve.md). Plays the growth pressure check
# unchanged (same options) and, at each season's end, prints one "[TOOLR] S" line: where the store's
# tools went that season, by sink (City._flows["tools"] by cause: upkeep, carvers' and sculptors'
# inputs "used", building sites "built", trade, raids), the upkeeps that came due and how they went
# (paid or missed, on worked and on empty workplaces), the toolmakers' days (worked, short of wood at
# the day's end, lost to hunger or cold, worn), the carvers' and sculptors' working days, proper
# workplaces by hand (and food workplaces by hand), and the community's and families' tools (start,
# low, end; families' by the holder's work). It only reads the town, and gives back any cache a
# reading fills, as the harness's own readings do, so a town plays as it does under the plain harness.
#
#   godot_run.ps1 tests/sim/tool_drain_probe.gd -ScriptArgs "--environments=balanced --starts=1 --from=3 --years=3 --arrivals=4 --meta=upkeep_tools_reach,vacant_not_producer --yearly" -Filter '^\[(TOOLR|GROW)\] (S|YEAR|END|LIMIT)'

const SEASON_DAYS: int = 90

var season: Dictionary = {}
var last: Dictionary = {}

func on_day(town: City, day: int, state: Dictionary) -> void:
	super.on_day(town, day, state)
	if bool(state["ended"]) or town.households.is_empty():
		return
	var saved: Dictionary = take_caches(town)
	tally_day(town)
	if day % SEASON_DAYS == SEASON_DAYS - 1:
		print("[TOOLR] S " + JSON.stringify(season_line(town, day, state)))
		season = {}
	give_back_caches(town, saved)

func add(key: String, amount: float) -> void:
	season[key] = float(season.get(key, 0.0)) + amount

static func base_of(building: Building) -> String:
	return BuildingTiers.get_base_type(building.type)

func tally_day(town: City) -> void:
	var community: int = TownLedger.get_community(town, "tools")
	if not season.has("days"):
		season["community_start"] = community
		season["families_start"] = TownLedger.get_shares_total(town, "tools")
		season["flows_start"] = (town._flows.get("tools", {}) as Dictionary).duplicate()
		season["mended_start"] = town.influence.mended_upkeep
		season["community_low"] = community
		season["wood_flows_start"] = (town._flows.get("wood", {}) as Dictionary).duplicate()
	season["days"] = int(season.get("days", 0)) + 1
	season["community_low"] = mini(int(season["community_low"]), community)
	var levels: Dictionary = last.get("levels", {})
	var graces: Dictionary = last.get("graces", {})
	var upkeep_per_day: float = 0.0
	var wood_per_tool: int = int((EconomyBalance.PRODUCTION["toolmaker"]["inputs"] as Dictionary)["wood"])
	var wood_reserve: int = TownFuel.get_reserve(town, "wood")
	var community_wood: int = TownLedger.get_community(town, "wood")
	add("wood_reserve_sum", wood_reserve)
	add("community_wood_sum", community_wood)
	if community_wood < wood_reserve + wood_per_tool:
		add("wood_under_reserve_days", 1)
	for building: Building in town.buildings:
		if building.is_house():
			continue
		var worked: bool = building.has_worker()
		if building.needs_maintenance():
			upkeep_per_day += float(building.get_maintenance_tool_cost()) / float(building.get_maintenance_interval()) if building.receives_maintenance else 0.0
			var due: bool = building.receives_maintenance and building.upkeep_grace_days == 0 and building.maintenance_timer == 0 and int(graces.get(building.id, 1)) == 0
			if due and levels.has(building.id):
				var missed: bool = building.maintenance_level < int(levels[building.id])
				var who: String = "family" if town.get_upkeep_payer(building) != null else "community"
				add(("missed_" if missed else "paid_") + ("worked_" if worked else "empty_") + who, 1)
			levels[building.id] = building.maintenance_level
			graces[building.id] = building.upkeep_grace_days
			if worked:
				add("proper_worked_days", 1)
				if building.is_working_by_hand():
					add("by_hand_days", 1)
					var chain: Dictionary = EconomyBalance.PRODUCTION.get(base_of(building), {})
					if str(chain.get("output", "")) == "food":
						add("food_by_hand_days", 1)
		if not worked:
			continue
		match base_of(building):
			"toolmaker":
				var household: Household = town.get_household_by_id(building.assigned_household_id)
				add("toolmaker_days", 1)
				var usable: int = TownLedger.get_community(town, "wood") - wood_reserve + (TownLedger.get_share(household, "wood") if household != null else 0)
				if usable < wood_per_tool:
					add("toolmaker_wood_short_days", 1)
				if town.skips_work_today(building.assigned_household_id):
					add("toolmaker_skipped_days", 1)
				if building.is_working_by_hand() or building.maintenance_level <= 0:
					add("toolmaker_worn_days", 1)
			"carver":
				add("carver_days", 1)
			"sculptor":
				add("sculptor_days", 1)
	last["levels"] = levels
	last["graces"] = graces
	add("upkeep_need", upkeep_per_day)
	add("projects_days", town.construction.projects.size())

func season_line(town: City, day: int, state: Dictionary) -> Dictionary:
	var flows: Dictionary = {}
	var start: Dictionary = season.get("flows_start", {})
	var now: Dictionary = town._flows.get("tools", {})
	for cause: String in now.keys():
		var moved: int = int(now[cause]) - int(start.get(cause, 0))
		if moved != 0:
			flows[cause] = moved
	var by_work: Dictionary = {}
	for household: Household in town.households:
		var held: int = TownLedger.get_share(household, "tools")
		if held > 0:
			var work: String = TownDemographics.occupation_of(town, household)
			by_work[work] = int(by_work.get(work, 0)) + held
	var days: float = maxf(1.0, float(season.get("days", 1)))
	var wood_flows: Dictionary = {}
	var wood_start: Dictionary = season.get("wood_flows_start", {})
	for cause: String in (town._flows.get("wood", {}) as Dictionary).keys():
		var moved_wood: int = int(town._flows["wood"][cause]) - int(wood_start.get(cause, 0))
		if moved_wood != 0:
			wood_flows[cause] = moved_wood
	var wood_by_work: Dictionary = {}
	for household: Household in town.households:
		var held_wood: int = TownLedger.get_share(household, "wood")
		if held_wood > 0:
			var wood_work: String = TownDemographics.occupation_of(town, household)
			wood_by_work[wood_work] = int(wood_by_work.get(wood_work, 0)) + held_wood
	var proper: int = 0
	var by_hand: int = 0
	var food_proper: int = 0
	var food_by_hand: int = 0
	for building: Building in town.buildings:
		if not building.needs_maintenance() or not building.has_worker():
			continue
		var food: bool = str((EconomyBalance.PRODUCTION.get(base_of(building), {}) as Dictionary).get("output", "")) == "food"
		proper += 1
		food_proper += 1 if food else 0
		if building.is_working_by_hand():
			by_hand += 1
			food_by_hand += 1 if food else 0
	var counts: Dictionary = {}
	for key: String in season.keys():
		if key.begins_with("paid_") or key.begins_with("missed_") or key.ends_with("_days"):
			counts[key] = int(season[key])
	return {"town": state["label"], "seed": state["seed"], "day": day, "season": town.get_season_index(),
		"people": town.get_total_population(), "flows": flows,
		"mended": town.influence.mended_upkeep - int(season.get("mended_start", 0)),
		"upkeep_need_per_day": snappedf(float(season.get("upkeep_need", 0.0)) / days, 0.01),
		"projects_mean": snappedf(float(season.get("projects_days", 0.0)) / days, 0.1),
		"counts": counts,
		"by_hand_end": "%d/%d" % [by_hand, proper], "food_by_hand_end": "%d/%d" % [food_by_hand, food_proper],
		"tools": {"community_start": int(season.get("community_start", 0)), "community_low": int(season.get("community_low", 0)),
			"community_end": TownLedger.get_community(town, "tools"), "families_start": int(season.get("families_start", 0)),
			"families_end": TownLedger.get_shares_total(town, "tools"), "families_by_work": by_work},
		"wood": {"stock": int(town.resources.get("wood", 0)), "community": TownLedger.get_community(town, "wood"),
			"community_mean": roundi(float(season.get("community_wood_sum", 0.0)) / days), "reserve_mean": roundi(float(season.get("wood_reserve_sum", 0.0)) / days),
			"families_by_work": wood_by_work, "flows": wood_flows}}
