class_name TownCommissions
extends RefCounted

# Commissioning commons (brief C2, docs/COMMISSIONING_BRIEF.md; owner decision 2 of
# docs/CITIES_DIRECTION.md). The player says what the community needs and roughly where, never
# which tile; a family chooses the spot, and builders raise it through TownConstruction like any
# other project.
#
# 1. The player commissions a work in a named area (commission): a predicate over tiles the town
#    map already holds (among the homes, at the heart, by the water, out toward the edge, anywhere).
#    The record goes into City.commissions with the cost shown first; nothing is deducted.
# 2. The next day (advance_day, after TownPetitions.advance_day) a family sites it: of the households
#    with a home in the area (or nearest it), the one with the highest civic desire (communal labour
#    and deference, less self-governing and solitary, as TownSocial.on_project_finished reads them)
#    plus FamilyInitiative.get_noise; ties to the lower id. Every clear site in the area (one
#    TownConstruction.validate passes) is ranked by its distance terms, the best COMMISSION_ROUGH_KEEP
#    are weighed in full, and the best one builders can carry to wins (ties to the earlier tile, row
#    by row). The terms read stored state only (buildings, home tiles, the town map), never a day's
#    working values, so a load cannot change the pick; no game RNG is used.
# 3. The siting is a request through the existing pipeline: REQUESTED_BY_TOWN, the siting family as
#    the requester, the player's chosen material. Its project records the commission and the siting
#    family's reasons (ConstructionProject.commission_id, site_note), so a load never re-picks.
# 4. With no clear ground in the area the commission stays open, says so, and looks again every
#    COMMISSION_RETRY_DAYS. Finished (on_project_finished, from TownConstruction.complete), the
#    siting family gains standing and a civic act; the builders' regard is TownSocial's, as for any
#    communal work.
#
# C2a commissions the storehouse. C2b adds every commons kind: the well (under urb1_water), the watch
# post and the meeting hall (under standing policies), each with its own terms; the petition that asks
# for one near the asking family's home (TownPetitions.COMMONS, from get_needs); the council's
# readings for each; the player's direct placement of these four retired while the switch is on
# (retires_placement); and a commissioned
# commons' first claim on the town's free builders (order_builders, director after C2a's measure: a
# storehouse waited about a year, mostly for builders), with what families' own building gave up kept
# on the record (note_builders).
#
# Off unless the town's switch City.commissions_enabled is on (the meta "c2_commissions" sets it for
# comparison runs, WholeWorld in every new town); a town that never commissions plays
# exactly as before (tests/town_commissions_validation.gd). Numbers in EconomyBalance (Commissioning
# commons).

const META: String = "c2_commissions"

const HOMES: String = "homes"
const HEART: String = "heart"
const WATER: String = "water"
const EDGE: String = "edge"
const ANYWHERE: String = "anywhere"
# A petition's area (C2b): near the asking family's home. Never a button: only "Commission it" opens it.
const NEAR: String = "near"
# The areas the player chooses from, in the order the Planning page offers them.
const AREAS: Array[String] = [HOMES, HEART, WATER, EDGE, ANYWHERE]
const AREA_NAMES: Dictionary = {HOMES: "among the homes", HEART: "at the heart", WATER: "by the water", EDGE: "out toward the edge", ANYWHERE: "anywhere in the town", NEAR: "near the family's home"}
const AREA_BUTTONS: Dictionary = {HOMES: "Among the homes", HEART: "At the heart", WATER: "By the water", EDGE: "Toward the edge", ANYWHERE: "Anywhere"}
# What can be commissioned, in the order the Planning page offers it: the storehouse (keeps food dry),
# the well (under urb1_water), the watch post, the meeting hall (under standing policies). get_works.
const WORKS: Array[String] = [Building.BUILDING_STOREHOUSE, Building.BUILDING_WELL, Building.BUILDING_WATCH_POST, Building.BUILDING_MEETING_HALL]
# The player's placing tools these replace while commissions are on (retires_placement).
const RETIRED_TOOLS: Array[String] = [Building.BUILDING_STOREHOUSE, Building.BUILDING_WELL, Building.BUILDING_WATCH_POST, Building.BUILDING_MEETING_HALL]

const SOURCE_COUNCIL: String = "council"
const SOURCE_PLAYER: String = "player"
const SOURCE_PETITION: String = "petition"

const WAITING: String = "waiting"
const BUILDING: String = "building"
const DONE: String = "done"
const CANCELLED: String = "cancelled"
const WITHDRAWN: String = "withdrawn"

# The map lens that lights an area while its button is hovered (TownLenses): "commission:<work>:<area>".
const LENS_PREFIX: String = "commission:"

# The clear sites of each area for the Planning page's counts and the lens, read again when the town
# changes. A view's memo only: siting never reads it.
const SITES_MEMO: String = "known_sites"

static func is_on(city: City) -> bool:
	return city.role == City.ROLE_PLAYER and city.influence.enabled and (city.commissions_enabled or city.has_meta(META))

# The works this town can commission: the well only where water costs time (urb1_water), the meeting
# hall only where standing policies keep by-laws in one.
static func get_works(city: City) -> Array[String]:
	var works: Array[String] = []
	for work: String in WORKS:
		if work == Building.BUILDING_WELL and not TownWater.is_on(city):
			continue
		if work == Building.BUILDING_MEETING_HALL and not TownPolicies.is_on(city) and not TownHalls.is_on(city):
			continue
		works.append(work)
	return works

# With commissions on the player no longer places the commons (brief C2, "What happens to direct
# placement"): the Planning page drops their rows and main.gd ignores their keys and a map click with
# their tools.
static func retires_placement(city: City) -> bool:
	return city != null and is_on(city)

# And, since C2c, every building: a family's home or workplace is the family's to build (owner,
# 2026-12-12). What is left to the player's tools is land: roads, plots, woods, fields, work ground.
static func is_retired_tool(city: City, tool: String) -> bool:
	return (RETIRED_TOOLS.has(tool) or EconomyBalance.BUILD_COSTS.has(tool)) and retires_placement(city)

# --- Commissioning -------------------------------------------------------------------------------

# The player commissions `work` in `area`. Returns the record, or {} when commissions are off, the
# work or area is unknown, or COMMISSIONS_OPEN_MAX are open. With no source given it is the council's
# while one sits, else the player's own. NEAR (a petition's answer) needs the asking household.
static func commission(city: City, work: String, area: String, source: String = "", household_id: int = -1) -> Dictionary:
	if not is_on(city) or not get_works(city).has(work) or count_open(city) >= EconomyBalance.COMMISSIONS_OPEN_MAX:
		return {}
	if not AREAS.has(area) and not (area == NEAR and city.get_household_by_id(household_id) != null):
		return {}
	if source == "":
		source = SOURCE_COUNCIL if TownPetitions.is_council_open(city) else SOURCE_PLAYER
	# Communal work is built of what the player has chosen (owner D6), fixed at commissioning.
	var material: String = city.construction.resolve_material(work, ConstructionProject.REQUESTED_BY_PLAYER, "")
	var record: Dictionary = {
		"id": city.next_commission_id,
		"work": work,
		"area": area,
		"day": city.construction.day,
		"source": source,
		"season": city.council_season if source == SOURCE_COUNCIL else -1,
		"household": household_id,
		"material": material,
		"cost": EconomyBalance.get_build_cost(work, material),
		"work_days": EconomyBalance.get_build_work_days(work, material),
		"state": WAITING,
		"obstacle": "",
		"tried_day": -1,
		"project": -1,
		"site": Vector2i(-1, -1),
		"siter": -1,
		"note": "",
		"sited_day": -1,
		"helpers": [],
		"closed_day": -1,
		# Its first claim on the free builders (order_builders, note_builders): the days it went ahead
		# of other sites, the builder-days free families gave it on those days, and the site-days the
		# families' own projects and the others waited with no builder on them.
		"first_days": 0,
		"first_builders": 0,
		"families_waited": 0,
		"others_waited": 0,
	}
	city.next_commission_id += 1
	city.commissions.append(record)
	return record

# The player takes back a commission no family has sited yet. A sited one is a project, cancelled as
# any project is.
static func withdraw(city: City, id: int) -> bool:
	var record: Dictionary = get_record(city, id)
	if record.is_empty() or str(record["state"]) != WAITING:
		return false
	record["state"] = WITHDRAWN
	record["closed_day"] = city.construction.day
	TownLandOpening.finish(city, record)
	return true

static func get_record(city: City, id: int) -> Dictionary:
	for record: Dictionary in city.commissions:
		if int(record["id"]) == id:
			return record
	return {}

static func is_open(record: Dictionary) -> bool:
	return str(record["state"]) == WAITING or str(record["state"]) == BUILDING

static func count_open(city: City) -> int:
	var count: int = 0
	for record: Dictionary in city.commissions:
		count += 1 if is_open(record) else 0
	return count

static func get_open(city: City) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for record: Dictionary in city.commissions:
		if is_open(record):
			found.append(record)
	return found

# --- The day -------------------------------------------------------------------------------------

# Daily, at the end of City.tick. With no commission it only notes the comparison meta.
static func advance_day(city: City) -> void:
	if city.has_meta(META):
		city.commissions_enabled = true
	if city.commissions.is_empty():
		return
	var today: int = city.construction.day
	for record: Dictionary in city.commissions:
		match str(record["state"]):
			WAITING:
				var tried: int = int(record["tried_day"])
				if is_on(city) and today > int(record["day"]) and (tried < 0 or today - tried >= EconomyBalance.COMMISSION_RETRY_DAYS or TownLandOpening.is_cleared(city, record)):
					site(city, record, today)
			BUILDING:
				follow(city, record, today)
	prune(city)

# A family sites the commission, and its project is requested; or the commission says why it waits.
static func site(city: City, record: Dictionary, today: int) -> void:
	record["tried_day"] = today
	# The town is asking who would give ground for it (GroundQuarrels).
	if today < int(record.get("wait_until", 0)):
		record["obstacle"] = "the town is asking who will give ground"
		return
	# The opened ground is clear (C2c): the opening is over, whatever the family finds.
	if TownLandOpening.is_cleared(city, record):
		TownLandOpening.finish(city, record)
	# A petition's commission whose family has left the town has no "near" left: it closes.
	if str(record["area"]) == NEAR and city.get_household_by_id(int(record["household"])) == null:
		record["state"] = CANCELLED
		record["obstacle"] = "the family that asked for it has gone"
		record["closed_day"] = today
		TownLandOpening.finish(city, record)
		return
	var area: PackedByteArray = get_area(city, str(record["area"]), int(record["household"]))
	var siter: Household = choose_siter(city, area)
	if siter == null:
		record["obstacle"] = "no family to site it"
		return
	var area_name: String = get_area_name(city, str(record["area"]), int(record["household"]))
	# Staked on an exact spot by the player (FoundingStakes), while it can still stand there.
	var chosen: Dictionary = {}
	if record.has("spot") and city.construction.validate(str(record["work"]), record["spot"])["is_valid"] == true:
		chosen = {"tile": record["spot"], "note": str(record.get("spot_note", "where you staked it")), "obstacle": ""}
	else:
		chosen = choose_site(city, str(record["work"]), area, str(record["area"]), area_name, record.get("avoid", Rect2i()))
	if (chosen["tile"] as Vector2i).x < 0:
		record["obstacle"] = chosen["obstacle"]
		return
	if FoundingStakes.asks_for_work(city, record, siter, chosen):
		record["obstacle"] = "it waits to hear from you where to stand"
		return
	if GroundQuarrels.contest_work(city, record, chosen["tile"]):
		record["obstacle"] = "it would stand at a family's door, and waits for your word"
		return
	if record.has("avoid"):
		siter = GroundQuarrels.honour_giver(city, siter, str(record["work"]))
	var project: ConstructionProject = city.construction.request_building(str(record["work"]), chosen["tile"], ConstructionProject.REQUESTED_BY_TOWN, siter.id, -1, str(record["material"]))
	if project == null:
		record["obstacle"] = "no clear ground %s" % area_name
		return
	project.commission_id = int(record["id"])
	project.site_note = str(chosen["note"])
	record["state"] = BUILDING
	record["obstacle"] = ""
	record["project"] = project.id
	record["site"] = chosen["tile"]
	record["siter"] = siter.id
	record["note"] = chosen["note"]
	record["sited_day"] = today
	TownLandOpening.finish(city, record)
	FamilyInitiative.note(city, siter, "Chose where the town's %s goes: %s" % [BuildingTiers.get_display_name(str(record["work"])).to_lower(), chosen["note"]])

# A sited commission while it is built: who has worked on it, and a project cancelled under it.
static func follow(city: City, record: Dictionary, today: int) -> void:
	var project: ConstructionProject = city.construction.get_project(int(record["project"]))
	if project == null:
		# A finished one was closed by on_project_finished; this one was cancelled.
		record["state"] = CANCELLED
		record["closed_day"] = today
		return
	add_helpers(record, project.crew_household_ids)

static func add_helpers(record: Dictionary, ids: Array) -> void:
	var helpers: Array = record["helpers"]
	for id: int in ids:
		if not helpers.has(id):
			helpers.append(id)

# TownConstruction.complete: the commissioned work stands. The siting family is honoured for it; the
# builders' trust and memories are TownSocial's, as for any communal work.
static func on_project_finished(city: City, project: ConstructionProject) -> void:
	var record: Dictionary = get_record(city, project.commission_id)
	if record.is_empty() or str(record["state"]) != BUILDING:
		return
	add_helpers(record, project.crew_household_ids)
	add_helpers(record, city.social.communal_contributors.get(str(project.id), []))
	record["state"] = DONE
	record["closed_day"] = city.construction.day
	var siter: Household = city.get_household_by_id(int(record["siter"]))
	if siter != null and city.social.enabled:
		city.social.adjust_standing(siter, EconomyBalance.COMMISSION_SITER_STANDING)
		siter.civic_acts += 1
	# The homes a finished well serves (it lies nearer than the water they fetch now, read before their
	# errands find it) think better of the town for it. The other commons serve no home in particular.
	if TownWater.is_well_type(project.building_type) and city.social.enabled:
		for household: Household in city.households:
			if TownWater.will_draw_from(city, household, project.tile):
				city.social.adjust_trust(household, EconomyBalance.COMMISSION_SERVED_TRUST, "a well near home")

# Closed commissions beyond the newest COMMISSIONS_KEPT_CLOSED are dropped, oldest first.
static func prune(city: City) -> void:
	var closed: int = city.commissions.size() - count_open(city)
	var index: int = 0
	while closed > EconomyBalance.COMMISSIONS_KEPT_CLOSED and index < city.commissions.size():
		if is_open(city.commissions[index]):
			index += 1
			continue
		city.commissions.remove_at(index)
		closed -= 1

# --- Areas ---------------------------------------------------------------------------------------

# The area as the card names it: "among the homes", or a petition's "near Household 3".
static func get_area_name(city: City, area: String, household_id: int = -1) -> String:
	if area == NEAR and household_id >= 0:
		return "near %s" % city.get_household_label(household_id)
	return str(AREA_NAMES.get(area, area))

# Which tiles an area holds, one byte a tile row by row (1 inside); empty without a town map. NEAR is
# around `household_id`'s home (empty if it has gone).
static func get_area(city: City, area: String, household_id: int = -1) -> PackedByteArray:
	var mask: PackedByteArray = PackedByteArray()
	if city.local_map.is_empty():
		return mask
	city.logistics.ensure_ready()
	var size: Vector2i = city.logistics.map_size()
	mask.resize(size.x * size.y)
	mask.fill(0)
	var heart: Vector2i = TownLogistics.center_tile(city.logistics.stockpile_tile, TownLogistics.STOCKPILE_SIZE)
	match area:
		ANYWHERE:
			mask.fill(1)
		HOMES:
			var sources: Array[Vector2i] = []
			for building: Building in city.buildings:
				if building.is_house():
					sources.append(TownLogistics.center_tile(building.tile, building.size))
			for y in range(size.y):
				for x in range(size.x):
					if HomeSites.get_land(city, Vector2i(x, y)) != HomeSites.LAND_NONE:
						sources.append(Vector2i(x, y))
			stamp(mask, size, sources, EconomyBalance.COMMISSION_HOMES_RADIUS)
		HEART:
			if city.logistics.stockpile_tile.x >= 0:
				stamp(mask, size, [heart] as Array[Vector2i], EconomyBalance.COMMISSION_HEART_RADIUS)
		NEAR:
			var household: Household = city.get_household_by_id(household_id)
			if household != null:
				stamp(mask, size, [city.logistics.get_home_tile(household)] as Array[Vector2i], EconomyBalance.COMMISSION_NEAR_RADIUS)
		WATER:
			var sources: Array[Vector2i] = []
			for y in range(size.y):
				for x in range(size.x):
					if TownWater.is_fresh(city.local_map[y][x]):
						sources.append(Vector2i(x, y))
			stamp(mask, size, sources, EconomyBalance.COMMISSION_WATER_RADIUS)
		EDGE:
			if city.logistics.stockpile_tile.x >= 0:
				var near: float = EconomyBalance.COMMISSION_EDGE_NEAR * EconomyBalance.COMMISSION_EDGE_NEAR
				var far: float = EconomyBalance.COMMISSION_EDGE_FAR * EconomyBalance.COMMISSION_EDGE_FAR
				for y in range(size.y):
					for x in range(size.x):
						var d2: float = float((x - heart.x) * (x - heart.x) + (y - heart.y) * (y - heart.y))
						if d2 >= near and d2 <= far:
							mask[y * size.x + x] = 1
	return mask

# Marks every tile within `radius` (straight line) of a source.
static func stamp(mask: PackedByteArray, size: Vector2i, sources: Array[Vector2i], radius: float) -> void:
	var reach: int = floori(radius)
	var offsets: Array[Vector2i] = []
	for dy in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			if float(dx * dx + dy * dy) <= radius * radius:
				offsets.append(Vector2i(dx, dy))
	for source: Vector2i in sources:
		for offset: Vector2i in offsets:
			var at: Vector2i = source + offset
			if at.x >= 0 and at.y >= 0 and at.x < size.x and at.y < size.y:
				mask[at.y * size.x + at.x] = 1

static func in_area(city: City, area: PackedByteArray, tile: Vector2i) -> bool:
	var width: int = city.logistics.map_size().x
	var index: int = tile.y * width + tile.x
	return tile.x >= 0 and tile.y >= 0 and tile.x < width and index < area.size() and area[index] == 1

# Every clear site for `work` in the area, in row order: its footprint on open ground (no water, rock,
# trees, road or anything planned or standing) and, with `validated`, TownConstruction.validate passing.
static func get_sites(city: City, work: String, area: PackedByteArray, validated: bool = true) -> Array[Vector2i]:
	var sites: Array[Vector2i] = []
	if area.is_empty():
		return sites
	var size: Vector2i = city.logistics.map_size()
	var footprint_size: Vector2i = city.construction.get_size(work)
	for y in range(size.y - footprint_size.y + 1):
		for x in range(size.x - footprint_size.x + 1):
			if area[y * size.x + x] != 1:
				continue
			var tile: Vector2i = Vector2i(x, y)
			if is_open_ground(city, tile, footprint_size) and (not validated or city.construction.validate(work, tile)["is_valid"] == true):
				sites.append(tile)
	return sites

static func is_open_ground(city: City, origin: Vector2i, footprint_size: Vector2i) -> bool:
	for tile: Vector2i in TownLogistics.footprint(origin, footprint_size):
		var data: Dictionary = city.local_map[tile.y][tile.x]
		if data["type"] != "ground" or data["has_trees"] == true or data.get("occupied", false) == true or data.get("has_road", false) == true:
			return false
	return true

# --- Who sites it --------------------------------------------------------------------------------

# The siting family: of the households with a home in the area, else those whose homes lie nearest
# it, else (no one housed yet) every household, the one with the highest civic desire.
static func choose_siter(city: City, area: PackedByteArray) -> Household:
	var housed: Array[Household] = []
	for household: Household in city.households:
		if household.residence_building_id >= 0:
			housed.append(household)
	var pool: Array[Household] = []
	for household: Household in housed:
		if in_area(city, area, city.logistics.get_home_tile(household)):
			pool.append(household)
	if pool.is_empty() and not housed.is_empty() and not area.is_empty():
		var gaps: PackedInt32Array = get_gaps(city, area)
		var width: int = city.logistics.map_size().x
		var nearest: int = -1
		for household: Household in housed:
			var home: Vector2i = city.logistics.get_home_tile(household)
			var gap: int = gaps[home.y * width + home.x]
			if gap < 0:
				continue
			if nearest < 0 or gap < nearest:
				nearest = gap
				pool.clear()
			if gap == nearest:
				pool.append(household)
	if pool.is_empty():
		pool.assign(city.households)
	var best: Household = null
	var best_score: float = 0.0
	for household: Household in pool:
		var score: float = get_civic_desire(city, household)
		if best == null or score > best_score or (score == best_score and household.id < best.id):
			best = household
			best_score = score
	return best

# How much a family cares for the town's common works (TownSocial.on_project_finished's regard), with
# its seeded noise.
static func get_civic_desire(city: City, household: Household) -> float:
	var regard: int = HouseholdCharacter.get_strength(household, "communal_labor") + HouseholdCharacter.get_strength(household, "deferential") - HouseholdCharacter.get_strength(household, "self_governing") - HouseholdCharacter.get_strength(household, "solitary")
	return float(regard) + FamilyInitiative.get_noise(city, household, "commons_site")

# Each tile's distance in tiles (eight ways) to the nearest tile of the area; -1 where none reaches.
static func get_gaps(city: City, area: PackedByteArray) -> PackedInt32Array:
	var size: Vector2i = city.logistics.map_size()
	var gaps: PackedInt32Array = PackedInt32Array()
	gaps.resize(size.x * size.y)
	gaps.fill(-1)
	var queue: PackedInt32Array = PackedInt32Array()
	for index in range(area.size()):
		if area[index] == 1:
			gaps[index] = 0
			queue.append(index)
	var head: int = 0
	while head < queue.size():
		var index: int = queue[head]
		head += 1
		var x: int = index % size.x
		var y: int = index / size.x
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var nx: int = x + dx
				var ny: int = y + dy
				if nx < 0 or ny < 0 or nx >= size.x or ny >= size.y or gaps[ny * size.x + nx] >= 0:
					continue
				gaps[ny * size.x + nx] = gaps[index] + 1
				queue.append(ny * size.x + nx)
	return gaps

# --- Where it goes -------------------------------------------------------------------------------

# The family's choice of site in the area: {"tile", "terms", "note", "obstacle"}, the tile (-1, -1)
# and the obstacle said when there is none. `area_name` is how the card names the area (a petition's
# "near Household 3"); by default the area's own name.
static func choose_site(city: City, work: String, area: PackedByteArray, area_id: String, area_name: String = "", avoid: Rect2i = Rect2i()) -> Dictionary:
	if area_name == "":
		area_name = str(AREA_NAMES.get(area_id, area_id))
	var none: Dictionary = {"tile": Vector2i(-1, -1), "terms": [], "note": "", "obstacle": "no clear ground %s" % area_name}
	var sites: Array[Vector2i] = get_sites(city, work, area, false)
	if avoid.has_area():
		sites = sites.filter(func(tile: Vector2i) -> bool: return not avoid.intersects(Rect2i(tile, city.construction.get_size(work))))
	if sites.is_empty():
		return none
	var context: Dictionary = get_context(city, work)
	var by_score: Callable = func(a: Dictionary, b: Dictionary) -> bool: return float(a["score"]) > float(b["score"]) or (float(a["score"]) == float(b["score"]) and int(a["index"]) < int(b["index"]))
	var rough: Array[Dictionary] = []
	for index in range(sites.size()):
		rough.append({"tile": sites[index], "score": get_rough_score(city, work, sites[index], context), "index": index})
	rough.sort_custom(by_score)
	# The best COMMISSION_ROUGH_KEEP sites that pass validate, validated down the ranking: the same
	# sites as validating every one first, at a fraction of the cost.
	var ranked: Array[Dictionary] = []
	for entry: Dictionary in rough:
		if ranked.size() >= EconomyBalance.COMMISSION_ROUGH_KEEP:
			break
		if city.construction.validate(work, entry["tile"])["is_valid"] != true:
			continue
		var terms: Array = get_terms(city, work, entry["tile"], context)
		ranked.append({"tile": entry["tile"], "terms": terms, "score": FamilyInitiative.sum(terms), "index": entry["index"]})
	if ranked.is_empty():
		return none
	ranked.sort_custom(by_score)
	# Builders carry the materials from a store: the best site they can reach wins.
	for entry: Dictionary in ranked.slice(0, EconomyBalance.COMMISSION_SHORTLIST):
		var centre: Vector2i = TownLogistics.center_tile(entry["tile"], city.construction.get_size(work))
		if is_inf(city.logistics.get_site_haul_days_per_unit(centre)):
			continue
		return {"tile": entry["tile"], "terms": entry["terms"], "note": describe_site(city, work, entry["tile"], context, area_name), "obstacle": ""}
	none["obstacle"] = "no clear ground %s that builders can carry to" % area_name
	return none

# What every site is weighed against, stored state only: the stores, the workplaces that carry to them
# and how far, the homes and the heart; for a well also each family's home, its round trips a day for
# water and how far it walks for water now (the town's water sources: banks and finished wells).
static func get_context(city: City, work: String) -> Dictionary:
	var stores: Array[Vector2i] = city.logistics.get_store_tiles()
	var workplaces: Array[Dictionary] = []
	var homes: Array[Vector2i] = []
	for building: Building in city.buildings:
		if building.is_house():
			homes.append(TownLogistics.center_tile(building.tile, building.size))
		elif building.is_production_building():
			var loads: float = TownLogistics.get_daily_units(city, building) / EconomyBalance.CARRY_LOAD
			if loads <= 0.0:
				continue
			var at: Vector2i = TownLogistics.center_tile(building.tile, building.size)
			workplaces.append({"tile": at, "trips": 2.0 * loads, "now": HomeSites.nearest(Vector2(at), stores)})
	var context: Dictionary = {"work": work, "size": city.construction.get_size(work), "stores": stores, "workplaces": workplaces, "homes": homes, "heart": TownLogistics.center_tile(city.logistics.stockpile_tile, TownLogistics.STOCKPILE_SIZE)}
	if TownWater.is_well_type(work):
		var drinkers: Array[Dictionary] = []
		for household: Household in city.households:
			var home: Vector2i = city.logistics.get_home_tile(household)
			if home.x < 0 or household.total_population <= 0:
				continue
			var now: float = city.errands.get_water_distance(home)
			drinkers.append({"home": home, "people": household.total_population, "trips": TownWater.get_trips(household.total_population), "now": EconomyBalance.WELL_SITE_DRY_WALK if is_inf(now) else now})
		context["drinkers"] = drinkers
	return context

# The walk a storehouse here would save a day: each workplace's loads, there and back, over what is
# nearer here than its store now; and how many workplaces would carry less.
static func get_haul_saved(tile: Vector2i, context: Dictionary) -> Dictionary:
	var here: Vector2 = Vector2(tile)
	var saved: float = 0.0
	var count: int = 0
	for workplace: Dictionary in context["workplaces"]:
		var gain: float = float(workplace["now"]) - here.distance_to(Vector2(workplace["tile"]))
		if gain > 0.0:
			saved += float(workplace["trips"]) * gain
			count += 1 if gain >= 1.0 else 0
	return {"tiles": saved, "count": count}

static func count_homes_near(tile: Vector2i, context: Dictionary, reach: float = EconomyBalance.STOREHOUSE_SITE_HOME_REACH) -> int:
	var count: int = 0
	for home: Vector2i in context["homes"]:
		count += 1 if Vector2(tile).distance_to(Vector2(home)) <= reach else 0
	return count

# The walk for water a well here would save a day: each family that would fetch from it (it is nearer
# than its water now), its round trips there and back over the difference, nearest-gain first and only
# for the first WELL_PEOPLE people (beyond them the well queues). With `capped` false, every family, for
# the rough ranking. {"tiles", "families"}.
static func get_walk_saved(tile: Vector2i, context: Dictionary, capped: bool = true) -> Dictionary:
	var here: Vector2 = Vector2(tile)
	var gains: Array[Dictionary] = []
	var saved: float = 0.0
	for drinker: Dictionary in context["drinkers"]:
		var gain: float = float(drinker["now"]) - here.distance_to(Vector2(drinker["home"]))
		if gain <= 0.0:
			continue
		if not capped:
			saved += 2.0 * float(drinker["trips"]) * gain
			continue
		gains.append({"gain": gain, "people": int(drinker["people"]), "trips": float(drinker["trips"])})
	if not capped:
		return {"tiles": saved, "families": 0}
	# Largest gain first; equal gains keep the households' order (a stable insertion, not sort_custom).
	var ordered: Array[Dictionary] = []
	for entry: Dictionary in gains:
		var at: int = ordered.size()
		while at > 0 and float(ordered[at - 1]["gain"]) < float(entry["gain"]):
			at -= 1
		ordered.insert(at, entry)
	var room: int = EconomyBalance.WELL_PEOPLE
	var families: int = 0
	for entry: Dictionary in ordered:
		if room <= 0:
			break
		var share: float = minf(1.0, float(room) / float(entry["people"]))
		saved += 2.0 * float(entry["trips"]) * float(entry["gain"]) * share
		room -= int(entry["people"])
		families += 1
	return {"tiles": saved, "families": families}

# The distance terms of get_terms as one number, for ranking every site in the area.
static func get_rough_score(_city: City, work: String, tile: Vector2i, context: Dictionary) -> float:
	var here: Vector2 = Vector2(tile)
	match work:
		Building.BUILDING_WELL:
			return EconomyBalance.WELL_SITE_WALK_WEIGHT * float(get_walk_saved(tile, context, false)["tiles"])
		Building.BUILDING_WATCH_POST:
			return EconomyBalance.WATCH_SITE_DISTANCE_WEIGHT * minf(here.distance_to(Vector2(context["heart"])), EconomyBalance.COMMISSION_EDGE_FAR) + EconomyBalance.WATCH_SITE_HOME_WEIGHT * mini(count_homes_near(tile, context, EconomyBalance.WATCH_SITE_SIGHT), EconomyBalance.WATCH_SITE_HOMES_MAX)
		Building.BUILDING_MEETING_HALL:
			return -EconomyBalance.HALL_SITE_HOME_WEIGHT * get_mean_home_walk(tile, context) - EconomyBalance.HALL_SITE_HEART_WEIGHT * here.distance_to(Vector2(context["heart"]))
	return EconomyBalance.STOREHOUSE_SITE_HAUL_WEIGHT * float(get_haul_saved(tile, context)["tiles"]) + EconomyBalance.STOREHOUSE_SITE_HOME_WEIGHT * mini(count_homes_near(tile, context), EconomyBalance.STOREHOUSE_SITE_HOMES_MAX)

# The terms for one site, each a reason in the family's words, in tiles of walking.
static func get_terms(city: City, work: String, tile: Vector2i, context: Dictionary) -> Array:
	var terms: Array = []
	var here: Vector2 = Vector2(tile)
	match work:
		Building.BUILDING_WELL:
			var walk: Dictionary = get_walk_saved(tile, context)
			HomeSites.add(terms, "water", EconomyBalance.WELL_SITE_WALK_WEIGHT * float(walk["tiles"]), "where %s would fetch water nearer" % TownPetitions.plural(int(walk["families"]), "family", "families"), "where few would fetch from it")
			var hill: bool = TownWater.get_dig_factor(city, work, tile) > 1.0
			HomeSites.add(terms, "dig", -EconomyBalance.WELL_SITE_HILL_WEIGHT if hill else 0.0, "on level ground", "on a hill, twice the digging")
			var lane: int = get_lane(city, tile, context["size"])
			if lane != 0:
				HomeSites.add(terms, "lane", EconomyBalance.WELL_SITE_LANE_WEIGHT * float(lane), "beside a lane", "on a worn path, in the way")
		Building.BUILDING_WATCH_POST:
			HomeSites.add(terms, "edge", EconomyBalance.WATCH_SITE_DISTANCE_WEIGHT * minf(here.distance_to(Vector2(context["heart"])), EconomyBalance.COMMISSION_EDGE_FAR), "out toward the edge", "close to the stockpile")
			var homes: int = count_homes_near(tile, context, EconomyBalance.WATCH_SITE_SIGHT)
			HomeSites.add(terms, "sight", EconomyBalance.WATCH_SITE_HOME_WEIGHT * mini(homes, EconomyBalance.WATCH_SITE_HOMES_MAX), "in sight of %s" % TownPetitions.plural(homes, "home", "homes"), "out of sight of the homes")
			var wooded: int = count_wooded_near(city, tile, context["size"])
			HomeSites.add(terms, "view", -EconomyBalance.WATCH_SITE_WOODED_WEIGHT * float(wooded), "on open ground", "among trees")
		Building.BUILDING_MEETING_HALL:
			HomeSites.add(terms, "homes", -EconomyBalance.HALL_SITE_HOME_WEIGHT * get_mean_home_walk(tile, context), "central to the homes", "far from the homes")
			HomeSites.add(terms, "heart", -EconomyBalance.HALL_SITE_HEART_WEIGHT * here.distance_to(Vector2(context["heart"])), "near the stockpile", "far from the stockpile")
			var fertile_hall: bool = is_on_farmland(city, tile, context["size"])
			HomeSites.add(terms, "ground", -EconomyBalance.HALL_SITE_FERTILE_WEIGHT if fertile_hall else 0.0, "on poor soil", "on good farmland")
			if has_road_at_door(city, tile, context["size"]):
				HomeSites.add(terms, "road", EconomyBalance.HALL_SITE_ROAD_WEIGHT, "with a road at the door", "off the roads")
		_:
			var haul: Dictionary = get_haul_saved(tile, context)
			HomeSites.add(terms, "haul", EconomyBalance.STOREHOUSE_SITE_HAUL_WEIGHT * float(haul["tiles"]), "where %s would carry less" % TownPetitions.plural(int(haul["count"]), "workplace", "workplaces"), "where little carrying is saved")
			var homes_near: int = count_homes_near(tile, context)
			HomeSites.add(terms, "homes", EconomyBalance.STOREHOUSE_SITE_HOME_WEIGHT * mini(homes_near, EconomyBalance.STOREHOUSE_SITE_HOMES_MAX), "beside %s" % TownPetitions.plural(homes_near, "home", "homes"), "away from the homes")
			var fertile: bool = is_on_farmland(city, tile, context["size"])
			HomeSites.add(terms, "ground", -EconomyBalance.STOREHOUSE_SITE_FERTILE_WEIGHT if fertile else 0.0, "on poor soil", "on good farmland")
			if has_road_at_door(city, tile, context["size"]):
				HomeSites.add(terms, "road", EconomyBalance.STOREHOUSE_SITE_ROAD_WEIGHT, "with a road at the door", "off the roads")
	return terms

# The mean straight walk from the homes to a tile; 0 with no homes.
static func get_mean_home_walk(tile: Vector2i, context: Dictionary) -> float:
	var homes: Array = context["homes"]
	if homes.is_empty():
		return 0.0
	var total: float = 0.0
	for home: Vector2i in homes:
		total += Vector2(tile).distance_to(Vector2(home))
	return total / float(homes.size())

# A well and the lanes (worn paths and roads, TownLogistics): -1 when its footprint is on a worn path
# (it would stand in the way), 1 beside one, 0 neither.
static func get_lane(city: City, origin: Vector2i, footprint_size: Vector2i) -> int:
	for tile: Vector2i in TownLogistics.footprint(origin, footprint_size):
		if city.logistics.get_tile_path_level(tile) >= TownLogistics.PATH_WORN:
			return -1
	for y in range(origin.y - 1, origin.y + footprint_size.y + 1):
		for x in range(origin.x - 1, origin.x + footprint_size.x + 1):
			var at: Vector2i = Vector2i(x, y)
			if not city.construction.is_inside(at) or Rect2i(origin, footprint_size).has_point(at):
				continue
			if bool((city.local_map[y][x] as Dictionary).get("has_road", false)) or city.logistics.get_tile_path_level(at) >= TownLogistics.PATH_WORN:
				return 1
	return 0

# Wooded tiles within WATCH_SITE_OPEN_RADIUS of a footprint: what blocks a watch post's view.
static func count_wooded_near(city: City, origin: Vector2i, footprint_size: Vector2i) -> int:
	var reach: int = EconomyBalance.WATCH_SITE_OPEN_RADIUS
	var count: int = 0
	for y in range(origin.y - reach, origin.y + footprint_size.y + reach):
		for x in range(origin.x - reach, origin.x + footprint_size.x + reach):
			if city.construction.is_inside(Vector2i(x, y)) and bool((city.local_map[y][x] as Dictionary).get("has_trees", false)):
				count += 1
	return count

static func is_on_farmland(city: City, origin: Vector2i, footprint_size: Vector2i) -> bool:
	for tile: Vector2i in TownLogistics.footprint(origin, footprint_size):
		if bool((city.local_map[tile.y][tile.x] as Dictionary).get("is_fertile", false)):
			return true
	return false

static func has_road_at_door(city: City, origin: Vector2i, footprint_size: Vector2i) -> bool:
	for y in range(origin.y - 1, origin.y + footprint_size.y + 1):
		for x in range(origin.x - 1, origin.x + footprint_size.x + 1):
			if city.construction.is_inside(Vector2i(x, y)) and bool((city.local_map[y][x] as Dictionary).get("has_road", false)):
				return true
	return false

# Why the family sited it here, as the card says it. A storehouse: "3 tiles from the stockpile and
# beside 9 homes, where 4 workplaces would carry less, on poor soil, with a road at the door"; a well:
# "5 tiles from the stockpile, where 4 families would fetch water nearer, on level ground, beside a
# lane"; a watch post: "12 tiles out from the stockpile, in sight of 6 homes, on open ground"; a meeting
# hall: "2 tiles from the stockpile and a mean 4 tiles from the homes, on poor soil". A site far from
# every home says so plainly.
static func describe_site(city: City, work: String, tile: Vector2i, context: Dictionary, area_name: String) -> String:
	var here: Vector2 = Vector2(tile)
	var from_heart: int = roundi(here.distance_to(Vector2(context["heart"])))
	var far_from_homes: String = ""
	if not (context["homes"] as Array).is_empty():
		far_from_homes = " and %s from the nearest home (the best clear ground %s)" % [TownPetitions.plural(roundi(HomeSites.nearest(here, context["homes"])), "tile", "tiles"), area_name]
	var parts: Array[String] = []
	match work:
		Building.BUILDING_WELL:
			var walk: Dictionary = get_walk_saved(tile, context)
			var first: String = "%s from the stockpile" % TownPetitions.plural(from_heart, "tile", "tiles")
			parts.append(first + (", where %s would fetch water nearer" % TownPetitions.plural(int(walk["families"]), "family", "families") if int(walk["families"]) > 0 else far_from_homes))
			parts.append("on a hill, twice the digging" if TownWater.get_dig_factor(city, work, tile) > 1.0 else "on level ground")
			var lane: int = get_lane(city, tile, context["size"])
			if lane != 0:
				parts.append("beside a lane" if lane > 0 else "on a worn path")
		Building.BUILDING_WATCH_POST:
			var sight: int = count_homes_near(tile, context, EconomyBalance.WATCH_SITE_SIGHT)
			parts.append("%s out from the stockpile%s" % [TownPetitions.plural(from_heart, "tile", "tiles"), (", in sight of %s" % TownPetitions.plural(sight, "home", "homes")) if sight > 0 else far_from_homes])
			parts.append("among trees" if count_wooded_near(city, tile, context["size"]) > 0 else "on open ground")
		Building.BUILDING_MEETING_HALL:
			var first_hall: String = "%s from the stockpile" % TownPetitions.plural(from_heart, "tile", "tiles")
			if not (context["homes"] as Array).is_empty():
				first_hall += " and a mean %s from the homes" % TownPetitions.plural(roundi(get_mean_home_walk(tile, context)), "tile", "tiles")
			parts.append(first_hall)
			parts.append("on good farmland" if is_on_farmland(city, tile, context["size"]) else "on poor soil")
			if has_road_at_door(city, tile, context["size"]):
				parts.append("with a road at the door")
		_:
			var first_store: String = "%s from the stockpile" % TownPetitions.plural(from_heart, "tile", "tiles")
			var homes: int = count_homes_near(tile, context)
			first_store += (" and beside %s" % TownPetitions.plural(homes, "home", "homes")) if homes > 0 else far_from_homes
			parts.append(first_store)
			var haul: Dictionary = get_haul_saved(tile, context)
			if int(haul["count"]) > 0:
				parts.append("where %s would carry less" % TownPetitions.plural(int(haul["count"]), "workplace", "workplaces"))
			parts.append("on good farmland" if is_on_farmland(city, tile, context["size"]) else "on poor soil")
			if has_road_at_door(city, tile, context["size"]):
				parts.append("with a road at the door")
	return ", ".join(parts)

# --- What the player sees ------------------------------------------------------------------------

# The clear sites in each area for the Planning page and the lens, remembered until the town's layout,
# woods, fields or residential land change (what a site's clearness depends on), not read every day.
static func get_known_sites(city: City, work: String, area: String) -> Array[Vector2i]:
	var key: int = hash([get_layout_key(city), work, area])
	var memo: Dictionary = city._notes.get_or_add(SITES_MEMO, {})
	if not memo.has(key):
		if memo.size() > 32:
			memo.clear()
		memo[key] = get_sites(city, work, get_area(city, area))
	var sites: Array[Vector2i] = []
	sites.assign(memo[key])
	return sites

# Changes whenever a site's clearness could.
static func get_layout_key(city: City) -> int:
	return hash([city.get_instance_id(), city.logistics.layout_version, city.woodland.land_version, city.farmland.land_version, city.construction.next_project_id, city.construction.projects.size(), city.buildings.size(), HomeSites.count_land(city)])

static func get_lens(work: String, area: String) -> String:
	return LENS_PREFIX + work + ":" + area

static func is_lens(lens: String) -> bool:
	return lens.begins_with(LENS_PREFIX)

# The area's tiles and, brighter, the clear sites in it, for TownLenses: tile -> {"kind", "value"}.
static func get_lens_tiles(city: City, lens: String) -> Dictionary:
	var parts: PackedStringArray = lens.trim_prefix(LENS_PREFIX).split(":")
	var tiles: Dictionary = {}
	if parts.size() != 2 or not AREAS.has(parts[1]) or city.local_map.is_empty():
		return tiles
	var area: PackedByteArray = get_area(city, parts[1])
	var width: int = city.logistics.map_size().x
	for index in range(area.size()):
		if area[index] == 1:
			tiles[Vector2i(index % width, index / width)] = {"kind": "area", "value": 0.0}
	var footprint_size: Vector2i = city.construction.get_size(parts[0])
	for site: Vector2i in get_known_sites(city, parts[0], parts[1]):
		for tile: Vector2i in TownLogistics.footprint(site, footprint_size):
			tiles[tile] = {"kind": "site", "value": 1.0}
	return tiles

static func get_lens_summary(city: City, lens: String) -> String:
	var parts: PackedStringArray = lens.trim_prefix(LENS_PREFIX).split(":")
	if parts.size() != 2 or not AREAS.has(parts[1]):
		return ""
	var count: int = get_known_sites(city, parts[0], parts[1]).size()
	return "%s for a %s %s; a family chooses among them" % [TownPetitions.plural(count, "clear site", "clear sites"), BuildingTiers.get_display_name(parts[0]).to_lower(), AREA_NAMES[parts[1]]]

# The legend's title reads "Commission area lens"; its summary names the area.
static func get_lens_name(_lens: String) -> String:
	return "Commission area"

# A full crew of free families, the quickest it goes up (spare-time builders take longer).
static func get_crew_days(record: Dictionary) -> int:
	return ceili(float(record["work_days"]) / float(EconomyBalance.MAX_CREW))

static func describe_cost(cost: Dictionary, work_days: float) -> String:
	var parts: Array[String] = []
	for good: String in cost.keys():
		if int(cost[good]) > 0:
			parts.append("%d %s" % [int(cost[good]), good.replace("_", " ")])
	parts.append("%s of building" % TownPetitions.plural(roundi(work_days), "family-day", "family-days"))
	return ", ".join(parts)

# Who asked for it and when: "you at the spring council", "you in spring, month 2, day 10", or the petitioning family.
static func get_requester_text(city: City, record: Dictionary) -> String:
	match str(record["source"]):
		SOURCE_COUNCIL:
			return "you at the %s council" % TownPetitions.SEASON_NAMES[clampi(int(record["season"]), 0, 3)]
		SOURCE_PETITION:
			return city.get_household_label(int(record["household"]))
	return "you in " + SettlementStage.format_day(city, int(record["day"]))

# Who commissioned it, when and where: "commissioned by you at the spring council; area: among the homes".
static func get_origin_text(city: City, record: Dictionary) -> String:
	var by: String = ("asked for by %s" if str(record["source"]) == SOURCE_PETITION else "commissioned by %s") % get_requester_text(city, record)
	return "%s; area: %s" % [by, get_area_name(city, str(record["area"]), int(record["household"]))]

# Where the commission stands, in a sentence.
static func get_stage_text(city: City, record: Dictionary) -> String:
	match str(record["state"]):
		WAITING:
			var opening: String = TownLandOpening.get_stage_text(city, record)
			if opening != "":
				return opening
			if str(record["obstacle"]) != "":
				return "%s: it stays open, and a family looks again every %d days." % [capitalize_first(str(record["obstacle"])), EconomyBalance.COMMISSION_RETRY_DAYS]
			return "Waiting for a family to site it."
		BUILDING:
			var project: ConstructionProject = city.construction.get_project(int(record["project"]))
			if project == null:
				return "Cancelled."
			var helped: String = "" if (record["helpers"] as Array).is_empty() else " %s helped so far." % TownPetitions.plural((record["helpers"] as Array).size(), "family has", "families have")
			if project.get_stage() == ConstructionProject.STAGE_BUILDING:
				return "Building, %.0f of %.0f family-days.%s" % [floorf(project.work_done), project.work_required, helped]
			if project.blocked_reason != "":
				return capitalize_first(project.blocked_reason) + "." + helped
			return capitalize_first(city.construction.get_status_text(project)) + "." + helped
		DONE:
			var helpers: int = (record["helpers"] as Array).size()
			return "%s helped. Done in %s (day %d)." % [TownPetitions.plural(helpers, "family", "families"), TownPetitions.plural(int(record["closed_day"]) - int(record["day"]), "day", "days"), int(record["closed_day"])]
		CANCELLED:
			if str(record["obstacle"]) != "":
				return "Closed: %s." % record["obstacle"]
			return "Cancelled before it was finished."
		WITHDRAWN:
			return "Withdrawn before a family sited it."
	return ""

static func capitalize_first(text: String) -> String:
	return text.substr(0, 1).to_upper() + text.substr(1) if text != "" else text

# The one card a commission shows (the Planning page's Underway, the Overview's notices): {"title",
# "lines"}. Sited: who chose where and why, with the cost; then the stage.
static func get_card(city: City, record: Dictionary) -> Dictionary:
	var lines: Array = [capitalize_first(get_origin_text(city, record)) + "."]
	if int(record["siter"]) >= 0 and str(record["note"]) != "":
		lines.append("Sited by %s, %s (%s)." % [city.get_household_label(int(record["siter"])), record["note"], describe_cost(record["cost"], float(record["work_days"]))])
	else:
		lines.append("Costs %s; nothing is taken until builders carry it." % describe_cost(record["cost"], float(record["work_days"])))
	lines.append(get_stage_text(city, record))
	return {"title": BuildingTiers.get_display_name(str(record["work"])), "lines": lines}

# The card as one paragraph: "Storehouse (commissioned by you at the spring council; area: among the
# homes). Sited by Household 3, ... Done in 19 days (day 214)."
static func describe(city: City, record: Dictionary) -> String:
	var card: Dictionary = get_card(city, record)
	var lines: Array = card["lines"]
	return "%s (%s). %s" % [card["title"], get_origin_text(city, record), " ".join(lines.slice(1))]

# The commission a project answers, {} for any other project.
static func get_record_for(city: City, project: ConstructionProject) -> Dictionary:
	if project.commission_id < 0:
		return {}
	return get_record(city, project.commission_id)

# For the Overview, beside the standing rules' notices: a commission waiting for clear ground, and one
# finished within COMMISSION_NOTICE_DAYS. {"title", "lines", "tone", "id"}.
static func get_notices(city: City) -> Array[Dictionary]:
	var notices: Array[Dictionary] = []
	var today: int = city.construction.day
	for record: Dictionary in city.commissions:
		var state: String = str(record["state"])
		if (state == WAITING and str(record["obstacle"]) != "") or (state == DONE and today - int(record["closed_day"]) < EconomyBalance.COMMISSION_NOTICE_DAYS):
			var card: Dictionary = get_card(city, record)
			var buttons: Array = [TownLandOpening.get_button(city, record)] if TownLandOpening.can_open(city, record) else []
			notices.append({"title": "%s %s" % [card["title"], "waits for ground" if state == WAITING else "finished"], "lines": card["lines"], "waiting": state == WAITING, "id": int(record["id"]), "buttons": buttons})
	return notices

# The council's lines for the commons (TownPetitions.get_council_lines): for each work the town can
# commission, the reading that argues for it (food under a roof, long walks for water, raids, rules
# paused for want of a hall), and what is already commissioned.
static func get_council_lines(city: City) -> Array:
	var lines: Array = []
	if not is_on(city):
		return lines
	var total: float = TownFood.get_mix_total(city)
	if total > 0.0:
		lines.append("Food under a roof: %d%% of the store; the rest spoils faster in the open." % roundi(clampf(TownFood.get_roofed(city) / total, 0.0, 1.0) * 100.0))
	var works: Array[String] = get_works(city)
	if works.has(Building.BUILDING_WELL):
		var walks: Array[Household] = TownWater.get_long_walks(city, EconomyBalance.POLICY_SIGNAL_WATER_SHARE)
		if not walks.is_empty():
			lines.append("Water: %s walk far for it; the longest walk takes %d%% of a family's day." % [TownPetitions.plural(walks.size(), "family", "families"), roundi(walks[0].water_share * 100.0)])
	if city.defense.raids > 0:
		lines.append("Raids: %d, %d driven off; %s kept." % [city.defense.raids, city.defense.raids_driven_off, TownPetitions.plural(city.defense.get_watch_posts_kept(), "watch post", "watch posts")])
	if works.has(Building.BUILDING_MEETING_HALL):
		var paused: Array[String] = TownPolicies.get_waiting_for_hall(city)
		if not paused.is_empty():
			lines.append("Rules waiting for a meeting hall: %d." % paused.size())
	var open: Array[Dictionary] = get_open(city)
	if open.is_empty():
		lines.append("A common work can be commissioned on the Planning page: you name the work and the area, a family chooses the spot.")
	else:
		var parts: Array[String] = []
		for record: Dictionary in open:
			parts.append("%s %s" % [BuildingTiers.get_display_name(str(record["work"])).to_lower(), "being built" if str(record["state"]) == BUILDING else "waiting to be sited"])
		lines.append("Commissioned: %s." % ", ".join(parts))
	return lines

# --- The petition for a commons (C2b; TownPetitions.COMMONS) ----------------------------------------

# What argues for each commons the town could commission now, as the families who would ask for one
# near their home, in asking order: [{"work", "household" (id), "why"}]. Only readings the town already
# shows: food lying in the open with little under a roof (TownFood), a family's long walk for water
# with no well planned it would fetch from (TownWater), rules paused for want of a meeting hall
# (TownPolicies), a raid not driven off or wolves at a workplace in winter with no watch post (the
# defense, TownLand). [] with commissions off, the open commissions at their cap, or a work already
# commissioned. Stored state only.
static func get_needs(city: City) -> Array[Dictionary]:
	var needs: Array[Dictionary] = []
	if not is_on(city) or count_open(city) >= EconomyBalance.COMMISSIONS_OPEN_MAX:
		return needs
	for work: String in get_works(city):
		if is_commissioned(city, work):
			continue
		match work:
			Building.BUILDING_STOREHOUSE:
				needs.append_array(get_storehouse_needs(city))
			Building.BUILDING_WELL:
				needs.append_array(get_well_needs(city))
			Building.BUILDING_WATCH_POST:
				needs.append_array(get_watch_needs(city))
			Building.BUILDING_MEETING_HALL:
				needs.append_array(get_hall_needs(city))
	return needs

static func is_commissioned(city: City, work: String) -> bool:
	for record: Dictionary in get_open(city):
		if str(record["work"]) == work:
			return true
	return false

# Whether the land near a family's home holds open ground for the work: a "Commission it" must be able
# to be sited.
static func has_ground_near(city: City, work: String, household_id: int) -> bool:
	return not get_sites(city, work, get_area(city, NEAR, household_id), false).is_empty()

# Households with a home, by id.
static func get_housed(city: City) -> Array[Household]:
	var housed: Array[Household] = []
	for household: Household in TownPetitions.get_ordered(city):
		if household.residence_building_id >= 0:
			housed.append(household)
	return housed

# Food lying in the open: the families who carry food in ask first, the farthest from a store first.
static func get_storehouse_needs(city: City) -> Array[Dictionary]:
	var needs: Array[Dictionary] = []
	var total: float = TownFood.get_mix_total(city)
	var roofed: float = minf(TownFood.get_roofed(city), total)
	if total <= 0.0 or total - roofed < EconomyBalance.COMMONS_PETITION_OPEN_FOOD or roofed / total >= EconomyBalance.COMMONS_PETITION_ROOFED_SHARE or city.construction.count_planned(Building.BUILDING_STOREHOUSE) > 0:
		return needs
	var why: String = "%d food lies in the open, %d%% of the store under a roof, and it spoils faster there." % [roundi(total - roofed), roundi(roofed / total * 100.0)]
	var stores: Array[Vector2i] = city.logistics.get_store_tiles()
	var ranked: Array[Dictionary] = []
	for household: Household in get_housed(city):
		var holding: Building = FamilyInitiative.get_holding(city, household)
		var far: float = -1.0
		if holding != null and FamilyInitiative.get_activity(holding.type) == TownInfluence.ACTIVITY_FOOD and not stores.is_empty():
			far = HomeSites.nearest(Vector2(TownLogistics.center_tile(holding.tile, holding.size)), stores)
		ranked.append({"household": household.id, "rank": far})
	ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["rank"]) > float(b["rank"]) or (float(a["rank"]) == float(b["rank"]) and int(a["household"]) < int(b["household"])))
	for entry: Dictionary in ranked:
		needs.append({"work": Building.BUILDING_STOREHOUSE, "household": int(entry["household"]), "why": why})
	return needs

# A family whose water takes a big share of its day, with no well planned it would fetch from: the
# longest walk first.
static func get_well_needs(city: City) -> Array[Dictionary]:
	var needs: Array[Dictionary] = []
	for household: Household in TownWater.get_long_walks(city, EconomyBalance.POLICY_SIGNAL_WATER_SHARE):
		if household.residence_building_id < 0 or TownWater.has_well_planned_for(city, household):
			continue
		needs.append({"work": Building.BUILDING_WELL, "household": household.id, "why": "Its water takes %d%% of its day, and no well is near its home." % roundi(household.water_share * 100.0)})
	return needs

# Rules paused for want of a meeting hall: the families who care most for the town's common works ask
# first (get_civic_desire, as for siting).
static func get_hall_needs(city: City) -> Array[Dictionary]:
	var needs: Array[Dictionary] = []
	var paused: Array[String] = TownPolicies.get_waiting_for_hall(city)
	if paused.is_empty() or city.construction.count_planned(Building.BUILDING_MEETING_HALL) > 0:
		return needs
	var names: Array[String] = []
	for kind: String in paused:
		names.append("the %s" % TownPolicies.RULE_NAMES.get(kind, "rule"))
	var why: String = "%s %s paused for want of a meeting hall." % [capitalize_first(", ".join(names)), "is" if names.size() == 1 else "are"]
	var ranked: Array[Dictionary] = []
	for household: Household in get_housed(city):
		ranked.append({"household": household.id, "desire": get_civic_desire(city, household)})
	ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["desire"]) > float(b["desire"]) or (float(a["desire"]) == float(b["desire"]) and int(a["household"]) < int(b["household"])))
	for entry: Dictionary in ranked:
		needs.append({"work": Building.BUILDING_MEETING_HALL, "household": int(entry["household"]), "why": why})
	return needs

# No watch post standing or planned, and bandits have raided without being driven off, or in winter
# wolves trouble a workplace at the woods' edge: the families wolves trouble ask first, then those whose
# homes lie farthest out from the stockpile.
static func get_watch_needs(city: City) -> Array[Dictionary]:
	var needs: Array[Dictionary] = []
	if city.construction.count_planned(Building.BUILDING_WATCH_POST) > 0 or city.buildings.any(func(b: Building) -> bool: return BuildingTiers.get_base_type(b.type) == Building.BUILDING_WATCH_POST):
		return needs
	var asked: Dictionary = {}
	if city.get_season_index() == TownDefense.SEASON_WINTER:
		for building: Building in city.buildings:
			if building.assigned_household_id >= 0 and not asked.has(building.assigned_household_id) and city.land.is_wolf_exposed(building):
				var household: Household = city.get_household_by_id(building.assigned_household_id)
				if household != null and household.residence_building_id >= 0:
					asked[household.id] = true
					needs.append({"work": Building.BUILDING_WATCH_POST, "household": household.id, "why": "Wolves come to its %s at the woods' edge this winter." % FamilyInitiative.describe_type(building.type, false)})
	var unanswered: int = city.defense.raids - city.defense.raids_driven_off
	if unanswered <= 0:
		return needs
	var heart: Vector2 = Vector2(TownLogistics.center_tile(city.logistics.stockpile_tile, TownLogistics.STOCKPILE_SIZE))
	var ranked: Array[Dictionary] = []
	for household: Household in get_housed(city):
		if not asked.has(household.id):
			ranked.append({"household": household.id, "far": heart.distance_to(Vector2(city.logistics.get_home_tile(household)))})
	ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["far"]) > float(b["far"]) or (float(a["far"]) == float(b["far"]) and int(a["household"]) < int(b["household"])))
	var why: String = "Bandits have raided the town (%s not driven off), and its home lies out toward the edge." % TownPetitions.plural(unanswered, "raid", "raids")
	for entry: Dictionary in ranked:
		needs.append({"work": Building.BUILDING_WATCH_POST, "household": int(entry["household"]), "why": why})
	return needs

# --- Builders (C2b; director, after C2a's measure) -----------------------------------------------

# A commissioned commons has first claim on the town's free builders: TownConstruction.advance_day
# hands its free families out down this order, so a council's commission is built on the council's
# rhythm rather than after a year in the queue (C2a's measure: a storehouse waited a median 274 to 389
# days, mostly "no builders free", for 19 to 25 days of work). The other sites keep their order
# behind it (homes first among them under the housing priority). Spare time is not reordered where
# families choose whom to help (TownSocial): a family's own site, the well it will fetch from and the
# work it chose to help come first as before; only a town without the gathering, whose spare time goes
# to the first site with room, follows this order there too. The same array when no commissioned site is
# workable, so a town that never commissions builds exactly as before.
static func order_builders(city: City, workable: Array[ConstructionProject]) -> Array[ConstructionProject]:
	if city.commissions.is_empty() or not is_on(city):
		return workable
	var ordered: Array[ConstructionProject] = []
	for project: ConstructionProject in workable:
		if project.commission_id >= 0:
			ordered.append(project)
	if ordered.is_empty():
		return workable
	for project: ConstructionProject in workable:
		if project.commission_id < 0:
			ordered.append(project)
	return ordered

# After the day's building, on a day order_builders put a commission ahead of other sites: what it
# took and what it cost the rest, kept on the commission's record for the measure. "first_days" counts
# those days; "first_builders" the free families who built on it then; "families_waited" and
# "others_waited" the families' own sites (REQUESTED_BY_HOUSEHOLD) and the other sites that had no
# builder at all those days, counted on the first commission that had free builders. The waits are an
# upper bound on what the order took from them: some would have waited anyway, which the switch-off arm
# of the measure gives.
static func note_builders(city: City, workable: Array[ConstructionProject]) -> void:
	var free_today: Array = city.construction.builders_today
	var credited: Dictionary = {}
	for project: ConstructionProject in workable:
		if project.commission_id < 0:
			continue
		var record: Dictionary = get_record(city, project.commission_id)
		if record.is_empty():
			continue
		var free: int = 0
		for id: int in project.crew_household_ids:
			free += 1 if free_today.has(id) else 0
		record["first_days"] = int(record.get("first_days", 0)) + 1
		record["first_builders"] = int(record.get("first_builders", 0)) + free
		if credited.is_empty() and free > 0:
			credited = record
	if credited.is_empty():
		return
	for project: ConstructionProject in workable:
		if project.commission_id >= 0 or not project.crew_household_ids.is_empty():
			continue
		var key: String = "families_waited" if project.requested_by == ConstructionProject.REQUESTED_BY_HOUSEHOLD else "others_waited"
		credited[key] = int(credited.get(key, 0)) + 1
