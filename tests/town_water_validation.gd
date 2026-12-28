extends SceneTree

# Water costs time (URB1a, meta "urb1_water"; TownWater; docs/sprint/briefs/URB1_urban_pressures.md):
# off, the town plays exactly as before (the IND1a reference town, field for field); a family of five
# ten open tiles from a river pays about a tenth of its day, less on a road; the sea is not drinking
# water; a finished well becomes the nearest source and a crowded one adds a queue; water comes out
# of the day before side work and the holding and never past the cap, and the shortfall is counted;
# a family with no holding loses no output; families weigh water at hand when choosing a home; the
# water lens shows wells; and a town with a well comes back from a save and plays on exactly.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const Reference = preload("res://tests/ind1_reference_town.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_the_rule()
	test_off_is_unchanged()
	test_ten_tiles_from_a_river()
	test_sea_is_not_drinking_water()
	test_a_well_becomes_the_source()
	test_a_crowded_well_queues()
	test_water_comes_first_and_stops_at_the_cap()
	test_no_holding_no_output_lost()
	test_home_sites_weigh_water()
	test_the_lens_shows_wells()
	test_inert_without_a_map()
	test_save_round_trip()
	test_an_old_save_has_no_water_yet()
	test_switching_water_on_drops_sea_errands()
	test_the_families_it_serves_dig_the_well()
	test_the_site_survey_names_a_dry_heart()
	test_a_commissioned_well()
	test_families_dig_their_own_well()
	test_a_whole_world_has_water()
	if failure_count > 0:
		push_error("Town water validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Town water validation passed.")
	quit()

# --- Towns ---------------------------------------------------------------------------------------

# Open ground with a north-south river along x = RIVER_X (or sea), the stockpile wherever the town
# puts it. Families start without homes; home() gives one.
const RIVER_X: int = 20

static func make_map(kind: String) -> Array:
	var rows: Array = []
	for y in range(44):
		var row: Array = []
		for x in range(64):
			var tile: Dictionary = {"type": "ground", "has_trees": false, "is_fertile": y < 6, "occupied": false, "water_kind": "", "resource": "none", "has_road": false}
			if x == RIVER_X and kind != "":
				tile["type"] = "water"
				tile["water_kind"] = kind
			row.append(tile)
		rows.append(row)
	return rows

static func town(kind: String = "river", on: bool = true) -> City:
	var city: City = City.new("Water Town", Vector2(20, 20), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES)
	city.local_map = make_map(kind)
	city.resources["food"] = 5000
	city.resources["wood"] = 300
	if on:
		city.set_meta(TownWater.META, true)
	return city

static func home(city: City, household: Household, tile: Vector2i) -> Building:
	var house: Building = Building.new(-1, Building.BUILDING_HOUSE, tile, Vector2i.ONE)
	city.add_building(house, household)
	return house

static func errand_tile(city: City, household: Household) -> Vector2i:
	return city.errands.get_errand(household, TownErrands.WATER)["tile"]

# --- Tests ---------------------------------------------------------------------------------------

func test_the_rule() -> void:
	_check(is_equal_approx(TownWater.get_trips(5), 2.5), "a family of five makes 2.5 trips a day")
	_check(is_equal_approx(float(TownWater.get_share(5, 10.0)["share"]), 0.10), "ten tiles each way is a tenth of a family of five's day")
	var far: Dictionary = TownWater.get_share(5, 40.0)
	_check(is_equal_approx(float(far["share"]), EconomyBalance.WATER_TIME_CAP) and bool(far["short"]), "forty tiles away it pays the cap and is short of water")
	var none: Dictionary = TownWater.get_share(5, INF)
	_check(is_equal_approx(float(none["share"]), EconomyBalance.WATER_TIME_CAP) and bool(none["short"]), "with no drinking water it pays the cap and is short")
	_check(TownWater.get_queue(EconomyBalance.WELL_PEOPLE) == 0.0 and is_equal_approx(TownWater.get_queue(2 * EconomyBalance.WELL_PEOPLE), EconomyBalance.WELL_QUEUE_TILES), "a well queues only past what it serves; at twice that a trip waits WELL_QUEUE_TILES")

# Off, the IND1a reference town plays exactly as before URB1a, its new saved fields aside; on, the
# same town (it has a lake) plays differently.
func test_off_is_unchanged() -> void:
	var off: City = Reference.make()
	Reference.play(off)
	var md5: String = Reference.fingerprint(off)
	_check(md5 == Reference.REFERENCE_MD5, "with urb1_water off the reference town plays as before: %s, expected %s" % [md5, Reference.REFERENCE_MD5])
	var shares: float = 0.0
	for household: Household in off.households:
		shares += household.water_share + household.water_short_days
	_check(shares == 0.0, "off, no family pays water time or counts a short day")
	var on: City = Reference.make()
	on.set_meta(TownWater.META, true)
	Reference.play(on)
	_check(Reference.fingerprint(on) != md5, "on, the same town plays differently")

func test_ten_tiles_from_a_river() -> void:
	var city: City = town()
	var family: Household = city.households[0]
	family.total_population = 5
	home(city, family, Vector2i(RIVER_X + 11, 20))
	TownWater.plan_day(city)
	_check(errand_tile(city, family) == Vector2i(RIVER_X + 1, 20), "the family fetches from the bank straight west, got %s" % str(errand_tile(city, family)))
	_check(absf(family.water_share - 0.10) < 0.012, "ten open tiles from the river a family of five pays about 0.10 of its day, got %.3f" % family.water_share)
	_check(family.water_short_days == 0, "and is not short of water")
	var open_share: float = family.water_share
	# A road along the way: the walk is easier (paths and roads shorten water as any walk).
	var road: City = town()
	var on_road: Household = road.households[0]
	on_road.total_population = 5
	home(road, on_road, Vector2i(RIVER_X + 11, 20))
	for x in range(RIVER_X + 1, RIVER_X + 11):
		road.local_map[20][x]["has_road"] = true
	road.logistics.mark_layout_changed()
	TownWater.plan_day(road)
	_check(on_road.water_share < open_share * 0.75, "on a road it pays less (%.3f against %.3f)" % [on_road.water_share, open_share])

func test_sea_is_not_drinking_water() -> void:
	var off: City = town("sea", false)
	home(off, off.households[0], Vector2i(RIVER_X + 5, 20))
	_check(errand_tile(off, off.households[0]) == Vector2i(RIVER_X + 1, 20), "off, families fetch from the sea's shore as before")
	var city: City = town("sea")
	var family: Household = city.households[0]
	home(city, family, Vector2i(RIVER_X + 5, 20))
	TownWater.plan_day(city)
	_check(errand_tile(city, family).x < 0, "on, a sea shore is no drinking water")
	_check(is_equal_approx(family.water_share, EconomyBalance.WATER_TIME_CAP) and family.water_short_days == 1, "with no drinking water the family pays the cap and counts a short day")
	var lake: City = town("lake")
	home(lake, lake.households[0], Vector2i(RIVER_X + 5, 20))
	_check(errand_tile(lake, lake.households[0]) == Vector2i(RIVER_X + 1, 20), "a lake shore is drinking water")

func test_a_well_becomes_the_source() -> void:
	var city: City = town("")
	var family: Household = city.households[0]
	family.total_population = 5
	home(city, family, Vector2i(40, 20))
	TownWater.plan_day(city)
	_check(errand_tile(city, family).x < 0 and family.water_short_days == 1, "a dry site has no water until a well is dug")
	# Through the one pipeline: the player plans it, nobody claims it as work, and it is built.
	var project: ConstructionProject = city.construction.request_building(Building.BUILDING_WELL, Vector2i(43, 20))
	_check(project != null and project.size == Vector2i.ONE, "a well is a one-tile common work the player plans")
	if project == null:
		return
	_check(project.claimant_household_id < 0, "no family waits for a well as its workplace")
	_check(is_equal_approx(project.work_required, EconomyBalance.get_build_work_days(Building.BUILDING_WELL)), "on flat ground it takes a well's work")
	var day: int = ConstructionTest.run_until_built(city, project, 120)
	_check(day > 0, "the well is built")
	var well: Building = null
	for building: Building in city.buildings:
		if building.is_well():
			well = building
	_check(well != null and not well.is_production_building() and well.assigned_household_id < 0, "a finished well is nobody's workplace")
	TownWater.plan_day(city)
	_check(errand_tile(city, family) == Vector2i(43, 20), "the finished well becomes the family's nearest water")
	_check(family.water_share < 0.05, "three tiles from a well it pays little (%.3f)" % family.water_share)
	var hill: City = town("")
	hill.local_map[20][43]["is_hill"] = true
	var dig: ConstructionProject = hill.construction.request_building(Building.BUILDING_WELL, Vector2i(43, 20))
	_check(dig != null and is_equal_approx(dig.work_required, EconomyBalance.get_build_work_days(Building.BUILDING_WELL) * EconomyBalance.WELL_HILL_WORK_FACTOR), "on a hill the dig takes twice the work")
	_check(city.construction.validate(Building.BUILDING_WELL, Vector2i(RIVER_X, 20))["is_valid"] == true, "a dry site's ground takes a well anywhere open")
	var wet: City = town()
	_check(wet.construction.validate(Building.BUILDING_WELL, Vector2i(RIVER_X, 20))["is_valid"] != true, "not in the water")

func test_a_crowded_well_queues() -> void:
	var city: City = town("")
	city.add_building(Building.new(-1, Building.BUILDING_WELL, Vector2i(40, 20), Vector2i.ONE))
	var size: int = 0
	# A family of five two tiles from the well; the others make the rest of twice what it serves.
	for index in range(city.households.size()):
		var household: Household = city.households[index]
		home(city, household, Vector2i(42 + index, 20))
		household.total_population = 5
	var rest: int = 2 * EconomyBalance.WELL_PEOPLE - 5
	for index in range(1, city.households.size()):
		var household: Household = city.households[index]
		household.total_population = rest / (city.households.size() - 1) + (rest % (city.households.size() - 1) if index == 1 else 0)
	for household: Household in city.households:
		size += household.total_population
	TownWater.plan_day(city)
	var family: Household = city.households[0]
	var effort: float = TownWater.get_errand_effort(city, city.errands.get_errand(family, TownErrands.WATER))
	var expected: float = minf(TownWater.get_raw_share(family.total_population, effort, TownWater.get_queue(size)), EconomyBalance.WATER_TIME_CAP)
	_check(size == 2 * EconomyBalance.WELL_PEOPLE and is_equal_approx(TownWater.get_queue(size), EconomyBalance.WELL_QUEUE_TILES), "twice the people a well serves draw on it")
	_check(is_equal_approx(family.water_share, expected) and family.water_share > minf(TownWater.get_raw_share(family.total_population, effort), EconomyBalance.WATER_TIME_CAP), "each trip waits at the crowded well (%.3f)" % family.water_share)
	var loads: Array[Dictionary] = TownWater.get_well_loads(city)
	_check(loads.size() == 1 and int(loads[0]["load"]) == size, "the well's load is the people drawing on it")

# Water is paid before side work and the holding, and never past the cap.
func test_water_comes_first_and_stops_at_the_cap() -> void:
	var city: City = town()
	city.influence.enabled = true
	var family: Household = city.households[0]
	family.total_population = 10
	home(city, family, Vector2i(62, 40))
	var farm: Building = Building.new(-1, Building.BUILDING_FARM, Vector2i(40, 1), city.construction.get_size(Building.BUILDING_FARM))
	city.add_building(farm, family)
	var before: float = city.get_work_time_factor(farm)
	HouseholdEconomy.plan_day(city)
	_check(is_equal_approx(family.water_share, EconomyBalance.WATER_TIME_CAP) and family.water_short_days == 1, "forty tiles from water a family of ten pays the cap, no more, and is short")
	var secondary: float = float(city.influence._secondary_today.get(family.id, 0.0))
	var free: float = 1.0 - city.logistics.get_travel_share(farm) - float(city.construction.spare_time_today.get(family.id, 0.0)) - family.water_share
	_check(secondary <= free + 0.0001, "side work takes only what water leaves (%.3f of %.3f)" % [secondary, free])
	_check(is_equal_approx(before - secondary - city.get_work_time_factor(farm), family.water_share) or city.get_work_time_factor(farm) == 0.0, "the holding loses the water time")
	family.secondary_share = 0.9
	family.secondary_activity = HouseholdEconomy.SECONDARY_WORK.keys()[0]
	HouseholdEconomy.plan_day(city)
	var squeezed: float = float(city.influence._secondary_today.get(family.id, 0.0))
	_check(squeezed <= free + 0.0001, "a family wanting most of its day for side work still pays water first (%.3f, %.3f left)" % [squeezed, free])

# A family with no holding pays water from its own time: no workplace loses output for it.
func test_no_holding_no_output_lost() -> void:
	var off: City = town("river", false)
	var on: City = town()
	var farms: Array[Building] = []
	for city: City in [off, on]:
		home(city, city.households[0], Vector2i(RIVER_X + 2, 10))
		home(city, city.households[1], Vector2i(60, 40))
		var farm: Building = Building.new(-1, Building.BUILDING_FARM, Vector2i(RIVER_X + 4, 1), city.construction.get_size(Building.BUILDING_FARM))
		city.add_building(farm, city.households[0])
		TownWater.plan_day(city)
		farms.append(farm)
	_check(on.households[1].water_share > 0.1 and on.households[1].assigned_building_ids.is_empty(), "the family far from water, with no holding, pays water time")
	var lost: float = off.get_work_time_factor(farms[0]) - on.get_work_time_factor(farms[1])
	_check(is_equal_approx(lost, on.households[0].water_share), "only the farming family's own water time comes off its farm (%.3f)" % lost)

func test_home_sites_weigh_water() -> void:
	var city: City = town()
	var family: Household = city.households[0]
	family.total_population = 5
	var context: Dictionary = HomeSites.get_context(city, family)
	var near: float = HomeSites.get_factor(HomeSites.get_terms(city, family, Vector2i(RIVER_X + 2, 20), context, false), "water")
	var far: float = HomeSites.get_factor(HomeSites.get_terms(city, family, Vector2i(RIVER_X + 20, 20), context, false), "water")
	_check(near > far and far < 0.0, "a family weighs water at hand: near %.2f, far %.2f" % [near, far])
	var worst: float = 0.0
	for tile: Vector2i in [Vector2i(30, 30), Vector2i(50, 10), Vector2i(22, 2)]:
		var distance_terms: float = 0.0
		for term: Dictionary in HomeSites.get_terms(city, family, tile, context, false):
			distance_terms += float(term["weight"]) if HomeSites.DISTANCE_FACTORS.has(term["factor"]) else 0.0
		worst = maxf(worst, absf(distance_terms - HomeSites.get_rough_score(city, tile, context)))
	_check(worst < 0.001, "the distance ranking still equals the distance terms (gap %.4f)" % worst)
	var off: City = town("river", false)
	var off_terms: Array = HomeSites.get_terms(off, off.households[0], Vector2i(RIVER_X + 20, 20), HomeSites.get_context(off, off.households[0]), false)
	_check(HomeSites.get_factor(off_terms, "water") == 0.0, "off, no family weighs water")

func test_the_lens_shows_wells() -> void:
	var city: City = town("sea")
	city.add_building(Building.new(-1, Building.BUILDING_WELL, Vector2i(40, 20), Vector2i.ONE))
	home(city, city.households[0], Vector2i(42, 20))
	TownWater.plan_day(city)
	var tiles: Dictionary = TownLenses.get_tiles(city, TownLenses.WATER)
	_check(str((tiles.get(Vector2i(40, 20), {}) as Dictionary).get("kind", "")) == "well", "the water lens shows the well")
	_check(is_equal_approx(float((tiles.get(Vector2i(40, 22), {}) as Dictionary).get("value", -1.0)) * TownLenses.WATER_GRADIENT_TILES, 2.0), "land two tiles from the well is two tiles from drinking water: %s" % str(tiles.get(Vector2i(40, 22), {})))
	var summary: String = TownLenses.get_summary(city, TownLenses.WATER)
	_check(summary.contains("1 well") and summary.contains("on water"), "the summary names the wells and the families' water time: " + summary)
	var off: City = town("sea", false)
	_check(not TownLenses.get_summary(off, TownLenses.WATER).contains("well"), "off, the lens is as before")

func test_inert_without_a_map() -> void:
	var city: City = City.new("Mapless", Vector2(20, 20), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES)
	city.set_meta(TownWater.META, true)
	city.resources["food"] = 5000
	for _day in range(5):
		city.tick()
	var total: float = 0.0
	for household: Household in city.households:
		total += household.water_share + household.water_short_days
	_check(total == 0.0, "a town without a town map fetches no water and pays nothing")

# A town with a well and families near and far: saved, loaded, and played on, it matches the
# original field for field. (Metas are comparison switches, set again on the loaded town as every
# meta test does.)
func test_save_round_trip() -> void:
	var city: City = town("lake")
	city.influence.enabled = true
	city.add_building(Building.new(-1, Building.BUILDING_WELL, Vector2i(48, 30), Vector2i.ONE))
	home(city, city.households[0], Vector2i(RIVER_X + 3, 12))
	home(city, city.households[1], Vector2i(50, 31))
	home(city, city.households[2], Vector2i(62, 2))
	for _day in range(40):
		city.tick()
	var loaded: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	loaded.set_meta(TownWater.META, true)
	for day in range(1, 41):
		city.tick()
		loaded.tick()
		if day % Calendar.DAYS_PER_MONTH == 0:
			city.advance_household_lifecycle_month()
			loaded.advance_household_lifecycle_month()
	var short: int = 0
	for household: Household in city.households:
		short += household.water_short_days
	_check(short > 0, "the far family has counted short-water days")
	_check(GameState.capture_city(loaded) == GameState.capture_city(city), "the loaded town plays on exactly as the original")

# A save from before URB1a has no water fields: its families restore with none paid and no short day.
func test_an_old_save_has_no_water_yet() -> void:
	var household: Household = town().households[0]
	household.water_share = 0.2
	household.water_short_days = 9
	var data: Dictionary = SaveCodec.capture(household)
	data.erase("water_share")
	data.erase("water_short_days")
	var copy: Household = Household.new(household.id, -1)
	SaveCodec.restore(copy, data)
	_check(copy.water_share == 0.0 and copy.water_short_days == 0, "an old save's family restores with water_share 0.0 and no short days")
	var city: City = town()
	var saved: Dictionary = GameState.capture_city(city)
	for family: Dictionary in saved["households"]:
		family.erase("water_share")
		family.erase("water_short_days")
	var loaded: City = GameState.restore_city(saved)
	_check(loaded.households.size() == city.households.size() and loaded.households.all(func(h: Household) -> bool: return h.water_share == 0.0 and h.water_short_days == 0), "an old save's town loads with no water paid yet")

# Switched on mid-game, water stops coming from the sea at once: kept errands look again.
func test_switching_water_on_drops_sea_errands() -> void:
	var city: City = town("sea", false)
	var family: Household = city.households[0]
	home(city, family, Vector2i(RIVER_X + 5, 20))
	_check(errand_tile(city, family) == Vector2i(RIVER_X + 1, 20), "off, the family fetches from the shore")
	city.set_meta(TownWater.META, true)
	_check(errand_tile(city, family).x < 0, "switched on the same day, the sea shore is no longer its water")
	city.remove_meta(TownWater.META)
	_check(errand_tile(city, family) == Vector2i(RIVER_X + 1, 20), "switched off again, the shore is its water again")

# Where families lead and help is a choice (TownSocial on), with every family at a holding: the
# families a well will serve dig it in their spare time, as they build their homes, and it is a
# communal work.
func test_the_families_it_serves_dig_the_well() -> void:
	var city: City = town("")
	city.influence.enabled = true
	city.social.enabled = true
	for index in range(city.households.size()):
		var household: Household = city.households[index]
		home(city, household, Vector2i(30 + 2 * index, 20))
		var farm: Building = Building.new(-1, Building.BUILDING_FARM, Vector2i(4 + 4 * index, 1), city.construction.get_size(Building.BUILDING_FARM))
		city.add_building(farm, household)
	var holding: bool = city.households.all(func(h: Household) -> bool: return h.assigned_workers > 0)
	_check(holding, "every family works a holding")
	var project: ConstructionProject = city.construction.request_building(Building.BUILDING_WELL, Vector2i(34, 22))
	_check(project != null and TownSocial.is_communal(project), "a well is a communal work")
	if project == null:
		return
	TownWater.plan_day(city)
	_check(TownWater.will_draw_from(city, city.households[0], project.tile), "a family with no water will draw from the well")
	var day: int = ConstructionTest.run_until_built(city, project, 200)
	_check(day > 0, "the families it will serve dig the well in their spare time (built on day %d)" % day)
	var well: Building = null
	for building: Building in city.buildings:
		if building.is_well():
			well = building
	_check(well != null and well.required_workers == 0 and well.assigned_workers == 0, "a well needs and gets no worker")
	var near: City = town()
	home(near, near.households[0], Vector2i(RIVER_X + 2, 20))
	TownWater.plan_day(near)
	_check(not TownWater.will_draw_from(near, near.households[0], Vector2i(RIVER_X + 12, 20)), "a family by the river would not draw from a well farther off")

# URB1a2 (director: no springs on the maps): the founding survey says when the heart has no
# drinking water near it, and the sea does not count.
func test_the_site_survey_names_a_dry_heart() -> void:
	var line: String = "No drinking water within %d tiles of the heart" % int(SiteSurvey.NEAR_HEART_TILES)
	SiteSurvey.water_time_on = false
	var off: String = "
".join(SiteSurvey.get_meaning_lines(SiteSurvey.get_assessment(make_map(""), null)))
	_check(not off.contains(line), "with water time off the survey makes no claim about wells")
	SiteSurvey.water_time_on = true
	var river: String = "\n".join(SiteSurvey.get_meaning_lines(SiteSurvey.get_assessment(make_map("river"), null)))
	var sea: String = "\n".join(SiteSurvey.get_meaning_lines(SiteSurvey.get_assessment(make_map("sea"), null)))
	var dry_lines: Array[String] = SiteSurvey.get_meaning_lines(SiteSurvey.get_assessment(make_map(""), null))
	_check(not river.contains(line), "a river by the heart is drinking water")
	_check(sea.contains(line), "a sea by the heart is not: " + sea)
	# This bare map has nothing to burn, so it is deadly land, and that is said first.
	_check("\n".join(dry_lines).contains(line) and not dry_lines[0].contains(line) and dry_lines[0].begins_with("A town is likely to die here"), "a dry heart is named among what the land lacks, after the warning: " + str(dry_lines))

# Commissioned commons, C2b (TownCommissions; docs/COMMISSIONING_BRIEF.md): families whose water is a
# long walk are the reading that argues for a well (the council's line, a family's petition); a
# commissioned well is sited by a family where it saves the most walking, a hill counts against a
# site, and once dug the families it serves think better of the town.
func test_a_commissioned_well() -> void:
	var city: City = town()
	city.influence.enabled = true
	city.social.enabled = true
	city.set_meta(TownCommissions.META, true)
	for index in range(4):
		city.households[index].total_population = 5
		home(city, city.households[index], Vector2i(44 + 2 * index, 20))
	city.logistics.ensure_ready()
	TownWater.plan_day(city)
	var walker: Household = city.households[0]
	_check(walker.water_share >= EconomyBalance.POLICY_SIGNAL_WATER_SHARE, "24 tiles from the river is a long walk (%.3f of the day)" % walker.water_share)
	_check(TownCommissions.get_works(city).has(Building.BUILDING_WELL), "with urb1_water a well can be commissioned")
	var asks: Array = TownCommissions.get_needs(city).filter(func(need: Dictionary) -> bool: return str(need["work"]) == Building.BUILDING_WELL)
	_check(not asks.is_empty() and str(asks[0]["why"]).contains("no well is near its home"), "the families who walk far would ask for a well: %s" % str(asks))
	_check(TownCommissions.get_council_lines(city).any(func(line: String) -> bool: return line.begins_with("Water: ")), "and the council reads their walk: %s" % str(TownCommissions.get_council_lines(city)))
	var record: Dictionary = TownCommissions.commission(city, Building.BUILDING_WELL, TownCommissions.ANYWHERE)
	_check(not record.is_empty(), "a well is commissioned anywhere in the town")
	city.construction.day += 1
	TownCommissions.advance_day(city)
	_check(str(record["state"]) == TownCommissions.BUILDING, "and sited the next day: %s" % str(record))
	var site: Vector2i = record["site"]
	_check(Vector2(site).distance_to(Vector2(47, 20)) <= 4.0, "among the homes it serves, not by the river: %s" % str(site))
	_check(str(record["note"]).contains("would fetch water nearer") and str(record["note"]).contains("on level ground"), "with the family's reasons: %s" % str(record["note"]))
	_check(TownWater.has_well_planned_for(city, walker) and TownCommissions.get_needs(city).filter(func(need: Dictionary) -> bool: return str(need["work"]) == Building.BUILDING_WELL).is_empty(), "once planned, no one asks for another")
	var context: Dictionary = TownCommissions.get_context(city, Building.BUILDING_WELL)
	var hill: City = town()
	hill.influence.enabled = true
	hill.set_meta(TownCommissions.META, true)
	hill.local_map[site.y][site.x]["is_hill"] = true
	var terms: Array = TownCommissions.get_terms(hill, Building.BUILDING_WELL, site, context)
	_check(terms.any(func(term: Dictionary) -> bool: return str(term["factor"]) == "dig" and is_equal_approx(float(term["weight"]), -EconomyBalance.WELL_SITE_HILL_WEIGHT)), "a hill counts against a site: %s" % str(terms))
	var project: ConstructionProject = city.construction.get_project(int(record["project"]))
	_check(project != null and project.requested_by == ConstructionProject.REQUESTED_BY_TOWN and project.claimant_household_id < 0, "the well is the town's, claimed by no family")
	if project == null:
		return
	_check(ConstructionTest.run_until_built(city, project, 200) > 0, "families dig it")
	_check(float(city.social.trust_by_source.get("a well near home", 0.0)) >= 4.0 * EconomyBalance.COMMISSION_SERVED_TRUST - 0.001, "the homes it serves think better of the town: %s" % str(city.social.trust_by_source))

# With no word from the player, the families whose water is a long walk dig a well among their homes, one at a time.
func test_families_dig_their_own_well() -> void:
	var city: City = town()
	city.influence.enabled = true
	for index in range(4):
		city.households[index].total_population = 5
		home(city, city.households[index], Vector2i(44 + 2 * index, 20))
	city.logistics.ensure_ready()
	TownWater.plan_day(city)
	var before: float = city.households[0].water_share
	city.set_meta(TownWater.NO_OWN_WELLS, true)
	TownWater.dig_where_walks_are_long(city)
	_check(city.construction.projects.is_empty(), "with the switch they wait for the player")
	city.remove_meta(TownWater.NO_OWN_WELLS)
	TownWater.dig_where_walks_are_long(city)
	TownWater.dig_where_walks_are_long(city)
	var wells: Array = city.construction.projects.filter(func(p: ConstructionProject) -> bool: return TownWater.is_well_type(p.building_type))
	_check(wells.size() == 1, "they begin one well, and no second while it is dug: %d" % wells.size())
	if wells.is_empty():
		return
	var project: ConstructionProject = wells[0]
	_check(Vector2(project.tile).distance_to(Vector2(47, 20)) <= 6.0 and project.claimant_household_id < 0, "near their homes and nobody's own: %s" % str(project.tile))
	_check(ConstructionTest.run_until_built(city, project, 200) > 0, "and they dig it")
	TownWater.plan_day(city)
	_check(city.households[0].water_share < before * 0.5, "so water takes less of the day (%.3f, was %.3f)" % [city.households[0].water_share, before])
	TownWater.dig_where_walks_are_long(city)
	_check(not city.construction.projects.any(func(p: ConstructionProject) -> bool: return TownWater.is_well_type(p.building_type)), "with water near, no one digs another")

func test_a_whole_world_has_water() -> void:
	var bare: City = town()
	bare.remove_meta(TownWater.META)
	_check(not TownWater.is_on(bare) and not ToolOutlook.is_on(bare), "a bare city has neither the walk to water nor the tools outlook")
	WholeWorld.turn_on(bare)
	_check(TownWater.is_on(bare) and ToolOutlook.is_on(bare) and ToolOutlook.is_work_on(bare), "a whole world has both")
	bare.set_meta("no_" + TownWater.META, true)
	_check(not TownWater.is_on(bare), "unless a comparison run turns one off")

func _check(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error(message)
