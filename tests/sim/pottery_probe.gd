extends "res://tests/sim/growth_pressure_check.gd"

# Pottery probe (IND1b; docs/INDUSTRIES.md, brief docs/sprint/briefs/IND1_industries.md). The growth
# check's lines plus, at each year's end, one "[IND1b] Y" line: people, pots made by source (kiln,
# firing pit), the families working them, pots in the store and the jars its food wants and holds,
# jars broken, the trailing household-goods share (honest counting) and homes that had goods today,
# food spoiled, wood burned in kilns (pots x POTTER_WOOD_PER_POT), bricks made and the brickworks (the
# clay competition), carved goods made, and the days hearths went short of fuel. At the start one
# "[IND1b] SITE" line gives the town map's clay tiles. Read-only, as the parent check.
#
#   godot_run.ps1 tests/sim/pottery_probe.gd -ScriptArgs "--environments=balanced --starts=1 --from=2 --years=3 --yearly --meta=ind1_needs,ind1_cloth,ind1_pottery"
# --list-clay instead prints the clay tiles of each start's map (--environments, --starts, --from)
# and plays nothing: how to find a site on clay.

func run() -> void:
	if not OS.get_cmdline_user_args().has("--list-clay"):
		super.run()
		return
	var list_envs: Array[String] = ["fertile_valley", "forested", "rocky_highland", "balanced", "marginal"]
	var list_starts: int = 12
	var list_from: int = 0
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--environments="):
			list_envs.assign(argument.trim_prefix("--environments=").split(","))
		elif argument.begins_with("--starts="):
			list_starts = int(argument.trim_prefix("--starts="))
		elif argument.begins_with("--from="):
			list_from = int(argument.trim_prefix("--from="))
	var groups: Dictionary = Divergence.classify(Divergence.collect_pool())
	for environment: String in list_envs:
		var sites: Array = (groups.get(environment, []) as Array).slice(list_from, list_from + list_starts)
		for index in range(sites.size()):
			var city: City = Divergence.found(sites[index], list_from + index)
			print("[IND1b] CLAY " + JSON.stringify({"environment": environment, "start": list_from + index, "seed": int(sites[index]["seed"]), "clay_tiles": count_clay(city), "best_factor": snappedf(TownDeposits.get_best_factor(city.local_map, TownDeposits.CLAY), 0.01)}))
	quit()

func count_clay(town: City) -> int:
	var clay: int = 0
	for row: Array in town.local_map:
		for tile: Dictionary in row:
			clay += 1 if TownDeposits.is_deposit(tile, TownDeposits.CLAY) else 0
	return clay

func on_day(town: City, day: int, state: Dictionary) -> void:
	if day == 0:
		print("[IND1b] SITE " + JSON.stringify({"town": state["label"], "seed": state["seed"], "metas": metas, "clay_tiles": count_clay(town), "best_factor": snappedf(TownDeposits.get_best_factor(town.local_map, TownDeposits.CLAY), 0.01)}))
	super.on_day(town, day, state)
	# The first pot: whether the family took up the craft in hard times.
	if not state.has("first_pot") and not (town.pottery.get("made", {}) as Dictionary).is_empty():
		state["first_pot"] = day
		var makers: Array = []
		for building: Building in town.buildings:
			if BuildingTiers.get_base_type(building.type) == Building.BUILDING_POTTER and building.has_worker():
				var family: Household = town.get_household_by_id(building.assigned_household_id)
				makers.append({"type": building.type, "short_days_this_month": family.short_days_this_month if family != null else -1})
		var hungry: int = 0
		for household: Household in town.households:
			hungry += 1 if household.short_today else 0
		print("[IND1b] FIRST " + JSON.stringify({"town": state["label"], "day": day, "season": town.get_season_index(), "people": town.get_total_population(), "food": int(town.resources.get("food", 0)),
			"food_insecurity": snappedf(FamilyInitiative.get_food_insecurity(town), 0.01), "hungry_today": hungry, "makers": makers}))
	if day % YEAR_DAYS == YEAR_DAYS - 1:
		print("[IND1b] Y " + JSON.stringify(measure_pottery(town, day, state)))

func measure_pottery(town: City, day: int, state: Dictionary) -> Dictionary:
	var made: Dictionary = (town.pottery.get("made", {}) as Dictionary).duplicate()
	var pots: int = 0
	for source: String in made:
		pots += int(made[source])
	var workers: Dictionary = {}
	for building: Building in town.buildings:
		var base: String = BuildingTiers.get_base_type(building.type)
		if base in [Building.BUILDING_POTTER, Building.BUILDING_BRICKWORKS, Building.BUILDING_CARVER] and building.has_worker():
			workers[building.type] = int(workers.get(building.type, 0)) + 1
	var furnished: int = 0
	var keep: int = EconomyBalance.LADDER_SOFT_GOODS_KEEP_DAYS
	for household: Household in town.households:
		var had: Dictionary = household.ladder_supplied
		furnished += 1 if had.has(HomeLadder.GOODS) and town.construction.day - int(had[HomeLadder.GOODS]) <= (0 if Industries.is_needs_on(town) else keep) else 0
	var flows: Dictionary = town._flows
	return {
		"town": state["label"], "seed": state["seed"], "year": (day + 1) / YEAR_DAYS, "people": town.get_total_population(), "homes": town.households.size(),
		"pots_made": pots, "pots_by_source": made, "workers": workers,
		"pots_in_store": int(town.resources.get(Industries.POTTERY, 0)), "jars_wanted": TownFood.get_jars_wanted(town), "jars_in_use": TownFood.get_jars_in_use(town),
		"jars_broken": int(town.pottery.get("broken", 0)), "kept_factor": snappedf(TownFood.get_kept_factor(town), 0.001),
		"goods_share_window": snappedf(float(town.soft_need_share.get(GoodsNeedBucketHelper.BUCKET_HOUSEHOLD_GOODS, -1.0)), 0.01), "homes_furnished_today": furnished,
		"food_spoiled": town.food_spoiled, "food": int(town.resources.get("food", 0)),
		"kiln_wood": pots * EconomyBalance.POTTER_WOOD_PER_POT, "wood": int(town.resources.get("wood", 0)),
		"bricks_made": int((flows.get("bricks", {}) as Dictionary).get("made", 0)), "carved_made": int((flows.get("carved_goods", {}) as Dictionary).get("made", 0)),
		"fuel_short_days": town.fuel_short_days, "rungs": HomeLadder.count_rungs(town),
	}
