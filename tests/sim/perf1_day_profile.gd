extends "res://tests/sim/growth_pressure_check.gd"

# PERF1 day profile: the growth pressure check (same options, same towns, same lines) played by a
# stand-in whose day is timed by system. City.tick, the month's household lifecycle and
# HouseholdMigration.advance_month are copied here call for call, in their order, with a clock
# around each call, so play is the same as the harness's (compare the END lines). It changes
# nothing in game code. Prints, besides the harness's [GROW] lines:
#   "[PERF] MONTH" on each month's lifecycle day: the day's total, the lifecycle's phases, and the
#     month's daily tick phases summed (ms), with the town's size;
#   "[PERF] SLOW" any other day over SLOW_DAY_MS, with its phases.
#   <godot> --headless --path . --script res://tests/sim/perf1_day_profile.gd -- --from=1 --seed=190248778 --years=3 --arrivals=4 > perf.log
# Copies: City.tick, City.advance_household_lifecycle_month, HouseholdMigration.advance_month and
# StandInPlayer.play's loop as they stand at 995f01f. If any of them changes, update the copy (or
# the END lines will stop matching the harness's).

const SLOW_DAY_MS: float = 1000.0
const TOP_PHASES: int = 8

# The harness's play, with the profiling stand-in.
func play(site: Dictionary, start: int, label: String) -> Array:
	var city: City = Divergence.found(site, start)
	for meta: String in metas:
		city.set_meta(meta, true)
	if compact != "":
		TownCompact.set_preset(city, compact)
	Divergence.prepare_founders(city, "led_wise" if player == "led" else "wise", start + int(site["seed"]))
	var state: Dictionary = {
		"label": label, "seed": int(site["seed"]), "lines": [], "reached": {}, "ended": false,
		"limits": {}, "limit_detail": {}, "blocker_streak": {"reason": "", "months": 0},
		"made_window": [], "need_window": [], "made_total": 0,
		"last_short": {}, "last_cold": {}, "events": [], "pops": {},
		"counters": {"departed": 0, "turned_away": 0, "ended": 0, "deaths": 0, "arrived": 0},
		"fuel_samples": [], "month_seen": 0, "no_home_block_day": -1,
		"boom": {"came": 0, "blocked": {}}, "player_acts": 0,
		"day_ms": [], "last_usec": Time.get_ticks_usec(),
	}
	var scenario: Dictionary = Divergence.BASE.duplicate(true)
	scenario["each_day"] = func(town: City, day: int, _player) -> void:
		on_day(town, day, state)
	ProfilingPlayer.new().play(city, scenario, years * YEAR_DAYS)
	if not bool(state["ended"]):
		report_line(state, "END", measure(city, years * YEAR_DAYS - 1, state, "end"))
	if (state["limits"] as Dictionary).is_empty():
		report_line(state, "LIMIT", {"town": label, "seed": state["seed"], "limit": "none"})
	if "--probe" in OS.get_cmdline_user_args():
		probe(city)
	return state["lines"]

# After the run's lines (so play is untouched): the grown town's costly calls, each timed alone
# and printed once at the end, so no print falls inside a timing. Primitives are read-only and
# averaged over PROBE_REPS calls (ms per call); the month's passes then run once each, in the
# month's order (they change the town, which no longer matters).
const PROBE_REPS: int = 20

func probe(city: City) -> void:
	var h: Household = city.households[0]
	var holding: Building = FamilyInitiative.get_holding(city, h)
	var primitives: Dictionary = {
		"FI.get_holding": func() -> void: FamilyInitiative.get_holding(city, h),
		"FI.get_noise": func() -> void: FamilyInitiative.get_noise(city, h, "effort"),
		"FI.get_food_ratio": func() -> void: FamilyInitiative.get_food_ratio(city),
		"FI.get_food_coverage": func() -> void: FamilyInitiative.get_food_coverage(city),
		"FI.get_working_output(food)": func() -> void: FamilyInitiative.get_working_output(city, TownInfluence.ACTIVITY_FOOD),
		"FI.get_working_output(wood)": func() -> void: FamilyInitiative.get_working_output(city, TownInfluence.ACTIVITY_WOOD),
		"FI.get_hardship": func() -> void: FamilyInitiative.get_hardship(city, h),
		"FI.get_cold_hardship": func() -> void: FamilyInitiative.get_cold_hardship(city, h),
		"FI.get_waiting_risk(food)": func() -> void: FamilyInitiative.get_waiting_risk(city, TownInfluence.ACTIVITY_FOOD),
		"FI.get_waiting_risk(wood)": func() -> void: FamilyInitiative.get_waiting_risk(city, TownInfluence.ACTIVITY_WOOD),
		"FI.get_waiting_risk(tools)": func() -> void: FamilyInitiative.get_waiting_risk(city, TownInfluence.ACTIVITY_TOOLS),
		"FI.get_use(wood,90)": func() -> void: FamilyInitiative.get_use(city, TownInfluence.ACTIVITY_WOOD, 90),
		"FI.get_reachable_wood": func() -> void: FamilyInitiative.get_reachable_wood(city, h),
		"FI.get_wood_plenty": func() -> void: FamilyInitiative.get_wood_plenty(city, h),
		"FI.get_work_desire(farm)": func() -> void: FamilyInitiative.get_work_desire(city, h, Building.BUILDING_FARM),
		"FI.get_work_desire(woodcutter)": func() -> void: FamilyInitiative.get_work_desire(city, h, Building.BUILDING_WOODCUTTER),
		"TownFuel.get_need_over(90)": func() -> void: TownFuel.get_need_over(city, 90),
		"TownFood.get_expected_loss(90)": func() -> void: TownFood.get_expected_loss(city, 90),
		"GW.is_short_of(food)": func() -> void: GuidingWisdom.is_short_of(city, TownInfluence.ACTIVITY_FOOD),
		"GW.is_short_of(wood)": func() -> void: GuidingWisdom.is_short_of(city, TownInfluence.ACTIVITY_WOOD),
		"Effort.get_coverage": func() -> void: HouseholdEffort.get_coverage(city, h),
		"Effort.is_below_middle": func() -> void: HouseholdEffort.is_below_middle(city, h),
		"Effort.has_waiting_site": func() -> void: HouseholdEffort.has_waiting_site(city, h),
		"Effort.get_desire": func() -> void: HouseholdEffort.get_desire(city, h),
		"land.get_reach_factor(holding)": func() -> void: city.land.get_reach_factor(holding) if holding != null else 0.0,
		"logistics.get_travel_share(holding)": func() -> void: city.logistics.get_travel_share(holding) if holding != null else 0.0,
		"OR.weigh": func() -> void: OccupationReview.weigh(city, h, holding) if holding != null else {},
	}
	var per_call: Dictionary = {}
	for name: String in primitives:
		var started: int = Time.get_ticks_usec()
		for i in range(PROBE_REPS):
			(primitives[name] as Callable).call()
		per_call[name] = snappedf((Time.get_ticks_usec() - started) / 1000.0 / PROBE_REPS, 0.001)
	var passes: Array = [
		["FamilyAmbitions.advance_month", func() -> void: FamilyAmbitions.advance_month(city)],
		["OccupationReview.advance_month", func() -> void: OccupationReview.advance_month(city)],
		["HouseholdEconomy.advance_month", func() -> void: HouseholdEconomy.advance_month(city)],
		["TownMarket.hold", func() -> void: TownMarket.hold(city)],
		["HouseholdEffort.advance_month", func() -> void: HouseholdEffort.advance_month(city)],
		["social.review_month", func() -> void: city.social.review_month()],
		["city.consume_food", func() -> void: city.consume_food()],
		["FamilyInitiative.advance", func() -> void: FamilyInitiative.advance(city)],
		["HouseholdEconomy.plan_day", func() -> void: HouseholdEconomy.plan_day(city)],
	]
	var pass_ms: Dictionary = {}
	for entry: Array in passes:
		var started: int = Time.get_ticks_usec()
		(entry[1] as Callable).call()
		pass_ms[entry[0]] = snappedf((Time.get_ticks_usec() - started) / 1000.0, 0.1)
	print("[PERF] PROBE " + JSON.stringify({"households": city.households.size(), "buildings": city.buildings.size(),
		"projects": city.construction.projects.size(), "reps": PROBE_REPS, "per_call_ms": per_call, "pass_ms": pass_ms}))


class ProfilingPlayer extends "res://tests/sim/stand_in_player.gd":
	# Phase -> microseconds, for the current day and summed over the month.
	var day_acc: Dictionary = {}
	var month_acc: Dictionary = {}

	func lap(phase: String, since: int) -> int:
		var now: int = Time.get_ticks_usec()
		day_acc[phase] = int(day_acc.get(phase, 0)) + now - since
		return now

	# StandInPlayer.play for the growth check's scenario (Divergence.BASE): its flags that this
	# loop leaves out must be off.
	func play(city, scenario: Dictionary, days: int) -> Dictionary:
		for flag: String in ["planned", "trades", "defends", "guided", "hard_winter", "unfair", "fair", "instant"]:
			if scenario.get(flag, false):
				push_error("perf1_day_profile: scenario flag %s is not in the copied loop" % flag)
				return {}
		if scenario.get("families_develop", false):
			city.influence.enabled = true
			city.influence.reserved_builders = int(scenario.get("reserved_builders", 0))
		if scenario.get("hand_method", false):
			city.set_hand_method_fallback(true)
		if scenario.get("social", false):
			city.social.set_enabled(true)
			city.social.incentive = scenario.get("incentive", false)
			if scenario.get("promote", false):
				city.social.set_promoted(TownSocial.NORM_HELP, true)
				city.social.set_promoted(TownSocial.NORM_CLAIMS, true)
				player_actions += 2
			if scenario.get("restricted", false):
				city.influence.store_rule = TownInfluence.RULE_PRIORITIES
				city.influence.set_encouraged(TownInfluence.ACTIVITY_FOOD, true)
				player_actions += 2
		for entry: String in scenario.get("prebuild", []):
			if entry.ends_with("*"):
				while try_build(city, entry.trim_suffix("*"), scenario, 0):
					pass
			else:
				try_build(city, entry, scenario, 0)

		var calendar: Calendar = Calendar.new()
		var low_wood_streak: int = 0
		for day in range(days):
			var day_started: int = Time.get_ticks_usec()
			day_acc.clear()
			var month_before: int = calendar.current_month
			var season_before: String = calendar.get_current_season()
			calendar.advance_day()
			timed_tick(city)
			var lifecycle_day: bool = calendar.current_month != month_before
			if lifecycle_day:
				timed_lifecycle_month(city)
			var t: int = Time.get_ticks_usec()
			if calendar.get_current_season() != season_before:
				city.advance_household_birth_rolls_season(calendar, 0)
				t = lap("season.birth_rolls", t)
			for project: ConstructionProject in city.construction.projects:
				if project.blocked_reason == "no builders free":
					var kind: String = stall_kind(city, project)
					stalled_by_kind[kind] = int(stalled_by_kind.get(kind, 0)) + 1
			t = lap("player.stall_scan", t)
			if scenario.has("each_day"):
				(scenario["each_day"] as Callable).call(city, day, self)
			t = lap("harness.on_day (not in cost_ms)", t)
			if founders_housed_day < 0 and day > 0 and founders_housed(city):
				founders_housed_day = day
			if scenario.get("social", false) and day % 360 == 359:
				social_years.append(snapshot_social(city))
			t = lap("player.snapshots", t)
			if day % POLICY_INTERVAL_DAYS == 0 and day >= int(scenario.get("idle_until", 0)):
				if not scenario.get("families_develop", false):
					upgrade_one(city, scenario, day)
				var wanted: String = choose_build(city, scenario, day)
				if wanted == "":
					low_wood_streak = 0
				elif try_build(city, wanted, scenario, day) or try_build(city, tier0_fallback(wanted), scenario, day):
					low_wood_streak = 0
				elif int(city.resources["wood"]) < int(EconomyBalanceScript.get_build_cost(wanted).get("wood", 0)):
					low_wood_streak += POLICY_INTERVAL_DAYS
				t = lap("player.policy", t)
			for phase: String in day_acc:
				month_acc[phase] = int(month_acc.get(phase, 0)) + int(day_acc[phase])
			var day_ms: float = (Time.get_ticks_usec() - day_started) / 1000.0
			if lifecycle_day:
				print("[PERF] MONTH " + JSON.stringify({
					"day": day, "people": city.get_total_population(), "households": city.households.size(),
					"buildings": city.buildings.size(), "day_ms": snappedf(day_ms, 0.1),
					"day_top": top(day_acc), "month_ticks_top": top(month_acc, "tick.")}))
				month_acc.clear()
			elif day_ms > SLOW_DAY_MS:
				print("[PERF] SLOW " + JSON.stringify({"day": day, "people": city.get_total_population(), "day_ms": snappedf(day_ms, 0.1), "day_top": top(day_acc)}))
		return {}

	# The largest phases (ms), optionally only those starting with `prefix`.
	static func top(acc: Dictionary, prefix: String = "") -> Dictionary:
		var names: Array = acc.keys().filter(func(name: String) -> bool: return name.begins_with(prefix))
		names.sort_custom(func(a: String, b: String) -> bool: return int(acc[a]) > int(acc[b]))
		var result: Dictionary = {}
		for name: String in names.slice(0, TOP_PHASES):
			result[name] = snappedf(int(acc[name]) / 1000.0, 0.1)
		return result

	# City.tick, call for call.
	func timed_tick(city: City) -> void:
		var t: int = Time.get_ticks_usec()
		city.update_shelter_counts()
		city.resources["production_tick_count"] = int(city.resources["production_tick_count"]) + 1
		city.update_worker_counts()
		t = lap("tick.shelter_workers", t)
		city.consume_food()
		t = lap("tick.consume_food", t)
		city.refresh_operating_building_counts()
		t = lap("tick.operating_counts", t)
		city.construction.advance_day()
		t = lap("tick.construction", t)
		TownFuel.burn(city)
		t = lap("tick.fuel", t)
		if city.construction.day % FamilyDevelopment.INTERVAL_DAYS == 0:
			FamilyDevelopment.advance(city)
			t = lap("tick.family_development", t)
		if city.influence.enabled and city.construction.day % FamilyInitiative.INTERVAL_DAYS == 1:
			FocusedAppeal.gather(city)
			FamilyInitiative.advance(city)
			t = lap("tick.family_initiative", t)
		if city.influence.enabled and (not city.influence.appeals.is_empty() or FocusedAppeal.is_gathering_view(city)):
			FocusedAppeal.advance_day(city)
			t = lap("tick.focused_appeal", t)
		city.social.advance_day()
		t = lap("tick.social", t)
		city.land.advance_day()
		t = lap("tick.land", t)
		HouseholdEconomy.plan_day(city)
		t = lap("tick.economy_plan_day", t)
		for building: Building in city.buildings:
			if building.is_house():
				continue
			if building.needs_maintenance():
				if building.upkeep_grace_days > 0:
					building.upkeep_grace_days -= 1
				else:
					city.update_building_maintenance(building)
			if building.can_produce():
				city.apply_building_production(building)
		t = lap("tick.buildings_production", t)
		HouseholdEconomy.work_day(city)
		t = lap("tick.economy_work_day", t)
		city.logistics.advance_day()
		t = lap("tick.logistics", t)
		city.woodland.advance_day()
		t = lap("tick.woodland", t)
		city.farmland.advance_day()
		t = lap("tick.farmland", t)
		city.trade.advance_day()
		t = lap("tick.trade", t)
		city.defense.advance_day()
		t = lap("tick.defense", t)
		city.settlement.advance_day()
		t = lap("tick.settlement", t)
		city.resolve_soft_needs()
		t = lap("tick.soft_needs", t)
		HomeLadder.record_day(city)
		t = lap("tick.home_ladder", t)
		TownLedger.settle(city)
		t = lap("tick.ledger", t)
		TownFood.advance_day(city)
		if city.resources["food_shortage"] == true:
			city.resources["shortage_days_this_month"] = int(city.resources["shortage_days_this_month"]) + 1
		t = lap("tick.food_spoil", t)
		TownPetitions.advance_day(city)
		t = lap("tick.petitions", t)

	# City.advance_household_lifecycle_month(0), call for call.
	func timed_lifecycle_month(city: City) -> void:
		var t: int = Time.get_ticks_usec()
		city.log_household_lifecycle_event(0, -1, "MonthAgingPass", "households=" + str(city.households.size()))
		for household: Household in city.households:
			var before_state: Dictionary = city.get_household_lifecycle_log_state(household)
			household.advance_lifecycle_month()
			city.log_household_lifecycle_event(0, household.id, "MonthAged", "age_in_stage=" + str(household.age_in_stage) + " child_age_months=" + str(household.child_age_months))
			city.log_household_lifecycle_state_changes(0, household, before_state)
		city.recalculate_household_succession_pressures(0)
		t = lap("life.aging", t)
		city.advance_new_family_formation_month(0)
		city.recalculate_household_succession_pressures(0)
		t = lap("life.family_formation", t)
		city.advance_old_couple_lifecycle_completion_month(0)
		city.recalculate_household_succession_pressures(0)
		t = lap("life.old_couples", t)
		city.advance_work_succession_vacancies(0)
		t = lap("life.work_succession", t)
		timed_migration_month(city)
		t = Time.get_ticks_usec()
		city.update_shelter_counts()
		city.update_worker_counts()
		t = lap("life.shelter_workers", t)

	# HouseholdMigration.advance_month(city, 0), call for call.
	func timed_migration_month(city: City) -> void:
		var t: int = Time.get_ticks_usec()
		var month_index: int = int(city.resources["migration_month_index"]) + 1
		city.resources["migration_month_index"] = month_index
		FamilyAmbitions.advance_month(city)
		t = lap("mig.ambitions", t)
		HomeLadder.advance_month(city)
		t = lap("mig.home_ladder", t)
		OccupationReview.advance_month(city)
		t = lap("mig.occupation_review", t)
		HouseholdEconomy.advance_month(city)
		t = lap("mig.household_economy", t)
		TownMarket.hold(city)
		t = lap("mig.market", t)
		TownCompact.advance_month(city)
		t = lap("mig.compact", t)
		TownCommons.advance_month(city)
		t = lap("mig.commons", t)
		TownRelease.advance_month(city)
		t = lap("mig.release", t)
		HouseholdEffort.advance_month(city)
		t = lap("mig.effort", t)
		city.social.share_in_shortage()
		t = lap("mig.share_in_shortage", t)
		HouseholdMigration.update_hardship(city)
		t = lap("mig.hardship", t)
		HouseholdMortality.advance_month(city, 0)
		t = lap("mig.mortality", t)
		city.social.review_month()
		t = lap("mig.social_review", t)
		for household: Household in city.households:
			household.shortage_hardship_adjust = 0
			household.long_weeks_this_month = 0
			household.short_days_this_month = 0
			household.cold_days_this_month = 0
		HouseholdMigration.resolve_departure(city, 0)
		t = lap("mig.departure", t)
		if month_index % HouseholdMigration.POOL_REFILL_MONTHS == 0:
			city.resources["regional_migrant_families"] = min(HouseholdMigration.POOL_MAX_FAMILIES, int(city.resources["regional_migrant_families"]) + 1)
		HouseholdMigration.resolve_arrival(city, 0, month_index)
		t = lap("mig.arrival", t)
		city.resources["households_considering_departure"] = HouseholdMigration.get_households_considering_departure(city).size()
		city.resources["shortage_days_this_month"] = 0
		t = lap("mig.tail", t)
