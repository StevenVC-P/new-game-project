class_name TownWater
extends RefCounted

# Water costs time (URB1a; on in every whole world, WholeWorld.has_part, or by the city meta "urb1_water"; brief:
# docs/sprint/briefs/URB1_urban_pressures.md). Every family fetches its water from the nearest
# drinking water: a bank beside a river or lake (never the sea, which is salt) or a finished well.
# Its daily round trips grow with its people (EconomyBalance, Water), and the walk there and back
# along the route its errand keeps (TownErrands), plus any wait at a crowded well, is a share of its
# day. That share comes out of the day before side work and the holding (HouseholdEconomy.plan_day,
# City.get_work_time_factor), up to WATER_TIME_CAP; past the cap, or with no drinking water it can
# reach, the family carries less and the day counts as short of water (Household.water_short_days;
# URB1b will turn it into sickness). A family with no holding loses no output, only its own time.
#
# Wells shorten the walk of the families around them. Families whose water takes too much of their day dig one
# themselves, one at a time in the town (dig_where_walks_are_long); the player may commission others sooner, or
# where they would serve more homes. No population count enters: the
# share comes from (home tile, people) and the route, so a later record standing for several
# families gets the same answer. Shares are found once a day, O(households); a family's route effort
# is kept with its errand and found again when the errand is (at most monthly, or on a new layout).

const META: String = "urb1_water"
# A comparison run's switch: families wait for the player to commission their wells.
const NO_OWN_WELLS: String = "no_own_wells"
# Kept on a family's water errand (TownErrands): the effort of its route, found once per route.
const EFFORT_KEY: String = "water_effort"

static func is_on(city: City) -> bool:
	return WholeWorld.has_part(city, META)

static func is_well_type(building_type: String) -> bool:
	return building_type == Building.BUILDING_WELL

# --- The rule (pure: home, people, route) ---------------------------------------------------------

# Round trips a day for a family of `people`.
static func get_trips(people: int) -> float:
	return float(people) * EconomyBalance.WATER_LITRES_PER_PERSON / EconomyBalance.WATER_CARRY_LITRES

# The share of the day `people` spend on water with a walk of `effort` effort-tiles each way and a
# wait of `queue` effort-tiles a trip, before the cap.
static func get_raw_share(people: int, effort: float, queue: float = 0.0) -> float:
	return get_trips(people) * 2.0 * (effort + queue) / EconomyBalance.DAY_EFFORT_TILES

# The wait a trip to a well costs, in effort-tiles, with `load` people drawing on it.
static func get_queue(load: int) -> float:
	if load <= EconomyBalance.WELL_PEOPLE:
		return 0.0
	return EconomyBalance.WELL_QUEUE_TILES * (float(load) / EconomyBalance.WELL_PEOPLE - 1.0)

# {"share", "short"}: the share of the day paid, capped, and whether the family carried less than it
# needs. `effort` INF means no drinking water it can reach.
static func get_share(people: int, effort: float, queue: float = 0.0) -> Dictionary:
	if is_inf(effort):
		return {"share": EconomyBalance.WATER_TIME_CAP, "short": people > 0, "raw": INF}
	var raw: float = get_raw_share(people, effort, queue)
	return {"share": minf(raw, EconomyBalance.WATER_TIME_CAP), "short": raw > EconomyBalance.WATER_TIME_CAP, "raw": raw}

# --- Sources --------------------------------------------------------------------------------------

static func get_wells(city: City) -> Array[Building]:
	var wells: Array[Building] = []
	for building: Building in city.buildings:
		if building.is_well():
			wells.append(building)
	return wells

# Whether a water tile is fresh: river or lake water, not sea.
static func is_fresh(tile: Dictionary) -> bool:
	return tile["type"] == "water" and str(tile.get("water_kind", "")) != "sea"

# A well can be dug where any building can stand (not rock, road, trees or water); on a hill the dig
# is deeper and takes WELL_HILL_WORK_FACTOR times the work.
static func get_dig_factor(city: City, building_type: String, origin: Vector2i) -> float:
	if not is_well_type(building_type) or city.local_map.is_empty():
		return 1.0
	var tile: Dictionary = city.local_map[origin.y][origin.x]
	return EconomyBalance.WELL_HILL_WORK_FACTOR if tile.get("is_hill", false) == true else 1.0

# Whether a family would fetch from a well at `tile` once it is dug: it lies nearer its home than the
# water it fetches now (straight line), or the family has none. The families a well will serve are
# the ones who dig it (TownConstruction.get_spare_time_project; director, URB1a2).
static func will_draw_from(city: City, household: Household, tile: Vector2i) -> bool:
	if not is_on(city):
		return false
	var home: Vector2i = city.logistics.get_home_tile(household)
	var kept: Dictionary = city.errands.get_kept().get([household.id, TownErrands.WATER], {})
	var now: Vector2i = kept.get("tile", Vector2i(-1, -1))
	if now.x < 0:
		return true
	return (tile - home).length_squared() < (now - home).length_squared()

# Each month (HouseholdMigration.open_month): the family with the longest walk to water that has open ground near
# it sites a well there, and those who will draw from it dig it. One well at a time.
static func dig_where_walks_are_long(city: City) -> void:
	if not is_on(city) or city.has_meta(NO_OWN_WELLS) or not city.errands.has_map():
		return
	for project: ConstructionProject in city.construction.projects:
		if is_well_type(project.building_type):
			return
	var tried: int = 0
	for need: Dictionary in TownCommissions.get_well_needs(city):
		if tried >= EconomyBalance.WELL_SITERS_ASKED:
			return
		tried += 1
		var digger: Household = city.get_household_by_id(int(need["household"]))
		var area: PackedByteArray = TownCommissions.get_area(city, TownCommissions.NEAR, digger.id)
		var chosen: Dictionary = TownCommissions.choose_site(city, Building.BUILDING_WELL, area, TownCommissions.NEAR, TownCommissions.get_area_name(city, TownCommissions.NEAR, digger.id))
		if (chosen["tile"] as Vector2i).x < 0:
			continue
		var project: ConstructionProject = city.construction.request_building(Building.BUILDING_WELL, chosen["tile"], ConstructionProject.REQUESTED_BY_TOWN, digger.id)
		if project == null:
			continue
		project.site_note = str(chosen["note"])
		FamilyInitiative.note(city, digger, "Began a well near its home: water took %d%% of its day" % roundi(digger.water_share * 100.0))
		return

# --- The day ---------------------------------------------------------------------------------------

# Each family's water share for today (Household.water_share) and its short-water days. Called at the
# start of HouseholdEconomy.plan_day, before side work is planned, so water comes first.
static func plan_day(city: City) -> void:
	if not is_on(city) or not city.errands.has_map():
		return
	var errands: Array[Dictionary] = []
	var well_at: Dictionary = {}
	for well: Building in get_wells(city):
		well_at[well.tile] = well.id
	# Who draws on each well: the people whose nearest drinking water it is.
	var loads: Dictionary = {}
	for household: Household in city.households:
		var errand: Dictionary = city.errands.get_errand(household, TownErrands.WATER)
		errands.append(errand)
		if well_at.has(errand["tile"]):
			var well_id: int = well_at[errand["tile"]]
			loads[well_id] = int(loads.get(well_id, 0)) + household.total_population
	for index in range(city.households.size()):
		var household: Household = city.households[index]
		var errand: Dictionary = errands[index]
		var queue: float = get_queue(int(loads.get(well_at.get(errand["tile"], -1), 0)))
		var result: Dictionary = get_share(household.total_population, get_errand_effort(city, errand), queue)
		household.water_share = result["share"]
		if result["short"]:
			household.water_short_days += 1
	city.errands.water_shares.clear()
	for household: Household in city.households:
		city.errands.water_shares[household.id] = household.water_share
	city.errands.water_shares_day = city.construction.day

# The effort of an errand's route each way, kept with the errand; INF with nowhere to go.
static func get_errand_effort(city: City, errand: Dictionary) -> float:
	var target: Vector2i = errand["tile"]
	if target.x < 0:
		return INF
	if target == errand["home"]:
		return 0.0
	if (errand["route"] as Array).is_empty():
		return INF
	if not errand.has(EFFORT_KEY):
		errand[EFFORT_KEY] = city.logistics.route_effort(errand["route"])
	return float(errand[EFFORT_KEY])

# Today's water share of a family by id: 0 with the meta off. Read wherever the day's work is found
# (City.get_work_time_factor); before today's plan it is yesterday's, from the saved households.
static func get_share_of(city: City, household_id: int) -> float:
	if household_id < 0 or not is_on(city):
		return 0.0
	var errands: TownErrands = city.errands
	if errands.water_shares_day != city.construction.day or errands.water_shares.size() != city.households.size():
		errands.water_shares.clear()
		for household: Household in city.households:
			errands.water_shares[household.id] = household.water_share
		errands.water_shares_day = city.construction.day
	return float(errands.water_shares.get(household_id, 0.0))

# --- Reading it (lens, harness) --------------------------------------------------------------------

# The families whose water takes at least `share` of the day (their saved water_share, so a load reads
# the same), longest first, ties to the lower id; [] with the meta off. Commissioned commons (C2b,
# TownCommissions) read it for the well petition and the council's line.
static func get_long_walks(city: City, share: float) -> Array[Household]:
	var found: Array[Household] = []
	if not is_on(city):
		return found
	for household: Household in city.households:
		if household.water_share >= share:
			found.append(household)
	found.sort_custom(func(a: Household, b: Household) -> bool: return a.water_share > b.water_share or (a.water_share == b.water_share and a.id < b.id))
	return found

# Whether a well being built would serve this family (it lies nearer than the water it fetches now).
static func has_well_planned_for(city: City, household: Household) -> bool:
	for project: ConstructionProject in city.construction.projects:
		if is_well_type(project.building_type) and will_draw_from(city, household, project.tile):
			return true
	return false

# Each finished well and the people drawing on it today: [{"building", "load", "queue"}].
static func get_well_loads(city: City) -> Array[Dictionary]:
	var loads: Dictionary = {}
	var wells: Array[Building] = get_wells(city)
	var well_at: Dictionary = {}
	for well: Building in wells:
		well_at[well.tile] = well.id
	var saved: Dictionary = city.errands.get_kept()
	for household: Household in city.households:
		var errand: Dictionary = saved.get([household.id, TownErrands.WATER], {})
		if not errand.is_empty() and well_at.has(errand["tile"]):
			var well_id: int = well_at[errand["tile"]]
			loads[well_id] = int(loads.get(well_id, 0)) + household.total_population
	var result: Array[Dictionary] = []
	for well: Building in wells:
		var load: int = int(loads.get(well.id, 0))
		result.append({"building": well, "load": load, "queue": get_queue(load)})
	return result
