extends "res://tests/sim/perf1_day_profile.gd"

# PERF2 review probe: PERF1's day profile (same options, same play, same lines), with a finer probe
# of the occupation review after the run. For every family with work, and every trade it could
# change to, it times FamilyInitiative.get_work_desire, choose_site and the site's reach factor, and
# replays choose_site's ring search with a clock on each part (tiles visited, the validation, the
# store distance, the land), then the same with the review's memo open ("[PERF2] MEMO"). Read-only
# on the grown town: nothing here runs before the run's lines.
#   <godot> --headless --path . --script res://tests/sim/perf2_review_probe.gd -- --from=1 --seed=190248778 --years=3 --arrivals=4 --probe

func probe(city: City) -> void:
	var by_trade: Dictionary = {}
	var ring: Dictionary = {"tiles": 0, "validated": 0, "valid": 0, "validate_us": 0, "store_us": 0, "land_us": 0, "searches": 0, "radius_sum": 0}
	var weigh_us: int = 0
	var weighed: int = 0
	for household: Household in city.households:
		var holding: Building = FamilyInitiative.get_holding(city, household)
		if holding == null or FamilyInitiative.get_activity(holding.type) == "":
			continue
		var started: int = Time.get_ticks_usec()
		OccupationReview.weigh(city, household, holding)
		weigh_us += Time.get_ticks_usec() - started
		weighed += 1
		for occupation: String in FamilyInitiative.get_occupations(city):
			var entry: Dictionary = by_trade.get(occupation, {"n": 0, "desire_us": 0, "site_us": 0, "reach_us": 0, "hardship_us": 0})
			started = Time.get_ticks_usec()
			FamilyInitiative.get_work_desire(city, household, occupation)
			entry["desire_us"] += Time.get_ticks_usec() - started
			started = Time.get_ticks_usec()
			FamilyInitiative.get_hardship(city, household)
			FamilyInitiative.get_cold_hardship(city, household)
			entry["hardship_us"] += Time.get_ticks_usec() - started
			if TownLand.get_reach_kind(occupation) != "":
				var hand_work: String = BuildingTiers.get_hand_work_type(occupation)
				started = Time.get_ticks_usec()
				var site: Vector2i = FamilyInitiative.choose_site(city, household, hand_work)
				entry["site_us"] += Time.get_ticks_usec() - started
				if site.x >= 0:
					started = Time.get_ticks_usec()
					city.land.get_reach_factor_at(hand_work, site, city.construction.get_size(hand_work))
					entry["reach_us"] += Time.get_ticks_usec() - started
				replay_ring(city, household, hand_work, ring)
			entry["n"] += 1
			by_trade[occupation] = entry
	for occupation: String in by_trade:
		var entry: Dictionary = by_trade[occupation]
		for key: String in ["desire_us", "site_us", "reach_us", "hardship_us"]:
			entry[key.replace("_us", "_ms")] = snappedf(float(entry[key]) / 1000.0 / maxf(1.0, float(entry["n"])), 0.01)
			entry.erase(key)
	print("[PERF2] PROBE " + JSON.stringify({"households": city.households.size(), "buildings": city.buildings.size(),
		"weighed": weighed, "weigh_ms_per_family": snappedf(float(weigh_us) / 1000.0 / maxf(1.0, float(weighed)), 0.1),
		"per_trade_ms_per_family": by_trade, "ring_totals": ring}))
	probe_memo(city)

# The same with the review's memo open, as OccupationReview.advance_month holds it: a whole pass of
# weighing (no change of work, so the memo is never cleared), then each family's calls once more.
func probe_memo(city: City) -> void:
	FamilyInitiative.open_memo(city)
	var started: int = Time.get_ticks_usec()
	var weighed: int = 0
	for household: Household in city.households:
		var holding: Building = FamilyInitiative.get_holding(city, household)
		if holding != null and FamilyInitiative.get_activity(holding.type) != "":
			OccupationReview.weigh(city, household, holding)
			weighed += 1
	var first_pass_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	var parts: Dictionary = {}
	var timed: Dictionary = {
		"weigh": func(h: Household, holding: Building) -> void: OccupationReview.weigh(city, h, holding),
		"stay_desire": func(h: Household, holding: Building) -> void: OccupationReview.get_stay_desire(city, h, holding),
		"hardship": func(h: Household, _holding: Building) -> void: FamilyInitiative.get_hardship(city, h),
		"cold_hardship": func(h: Household, _holding: Building) -> void: FamilyInitiative.get_cold_hardship(city, h),
		"receptiveness": func(h: Household, _holding: Building) -> void: FamilyInitiative.get_receptiveness(h, city, CommunityPriority.KIND_DIRECTING),
		"unmet_need(wool)": func(_h: Household, _holding: Building) -> void: FamilyInitiative.get_unmet_need(city, "wool"),
		"means_to_build_with(stone)": func(h: Household, _holding: Building) -> void: FamilyInitiative.means_to_build_with(city, h, "stone"),
		"food_insecurity": func(_h: Household, _holding: Building) -> void: FamilyInitiative.get_food_insecurity(city),
		"shortage(tools)": func(_h: Household, _holding: Building) -> void: FamilyInitiative.get_shortage(city, TownInfluence.ACTIVITY_TOOLS),
		"is_short_of(wood)": func(_h: Household, _holding: Building) -> void: GuidingWisdom.is_short_of(city, TownInfluence.ACTIVITY_WOOD),
		"kept_term": func(h: Household, _holding: Building) -> void: KeptAtWork.add_kept_term(city, h, Building.BUILDING_FISHER, null, 1.0, []),
		"backed_term": func(h: Household, _holding: Building) -> void: TownPetitions.add_backed_term(city, h, Building.BUILDING_FISHER, []),
		"focused_appeal": func(h: Household, _holding: Building) -> void: FocusedAppeal.add_appeal(city, h, TownInfluence.ACTIVITY_FOOD, [], 1.0),
		"wisdom_appeal": func(h: Household, _holding: Building) -> void: GuidingWisdom.add_appeal(city, h, GuidingWisdom.PREPARE, []),
		"someone_could_take_over": func(h: Household, _holding: Building) -> void: OccupationReview.someone_could_take_over(city, h),
	}
	for occupation: String in FamilyInitiative.get_occupations(city):
		timed["desire(" + occupation + ")"] = func(h: Household, _holding: Building) -> void: FamilyInitiative.get_work_desire(city, h, occupation)
		if TownLand.get_reach_kind(occupation) != "":
			var hand_work: String = BuildingTiers.get_hand_work_type(occupation)
			timed["site(" + hand_work + ")"] = func(h: Household, _holding: Building) -> void: FamilyInitiative.choose_site(city, h, hand_work)
	for name: String in timed:
		var total: int = 0
		var n: int = 0
		for household: Household in city.households:
			var holding: Building = FamilyInitiative.get_holding(city, household)
			if holding == null or FamilyInitiative.get_activity(holding.type) == "":
				continue
			started = Time.get_ticks_usec()
			(timed[name] as Callable).call(household, holding)
			total += Time.get_ticks_usec() - started
			n += 1
		parts[name] = snappedf(float(total) / 1000.0 / maxf(1.0, float(n)), 0.01)
	FamilyInitiative.close_memo(city)
	print("[PERF2] MEMO " + JSON.stringify({"weighed": weighed, "first_pass_ms": snappedf(first_pass_ms, 0.1), "ms_per_family_call": parts}))

# choose_site's ring search, replayed with a clock on each part.
func replay_ring(city: City, household: Household, building_type: String, ring: Dictionary) -> void:
	var logistics: TownLogistics = city.logistics
	var size: Vector2i = city.construction.get_size(building_type)
	var anchor: Vector2i = FamilyInitiative.get_anchor(city, household)
	var stores: Array[Vector2i] = logistics.get_store_tiles()
	var lives_off_land: bool = TownLand.get_reach_kind(building_type) != ""
	var found: int = 0
	ring["searches"] += 1
	for radius in range(0, FamilyInitiative.SITE_SEARCH_RADIUS + 1):
		for y in range(anchor.y - radius, anchor.y + radius + 1):
			for x in range(anchor.x - radius, anchor.x + radius + 1):
				if maxi(absi(x - anchor.x), absi(y - anchor.y)) != radius:
					continue
				ring["tiles"] += 1
				var origin: Vector2i = Vector2i(x, y)
				var started: int = Time.get_ticks_usec()
				var ok: bool = city.influence.allows_site(origin, size) and city.construction.validate(building_type, origin)["is_valid"] == true
				ring["validate_us"] += Time.get_ticks_usec() - started
				ring["validated"] += 1
				if not ok:
					continue
				ring["valid"] += 1
				started = Time.get_ticks_usec()
				var center: Vector2 = Vector2(TownLogistics.center_tile(origin, size))
				var to_store: float = INF
				for store: Vector2i in stores:
					to_store = minf(to_store, center.distance_to(Vector2(store)))
				ring["store_us"] += Time.get_ticks_usec() - started
				if lives_off_land:
					started = Time.get_ticks_usec()
					city.land.get_reach_factor_at(building_type, origin, size)
					ring["land_us"] += Time.get_ticks_usec() - started
				found += 1
		if found >= FamilyInitiative.SITE_CANDIDATES:
			ring["radius_sum"] += radius
			break
