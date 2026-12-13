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
# C2a commissions the storehouse; the well, watch post and meeting hall, and the petition that asks
# for a commons, are C2b. Off unless the town's switch City.commissions_enabled is on (the meta
# "c2_commissions" sets it for comparison runs, "--commissions" at founding for a playtest); a town
# that never commissions plays exactly as before (tests/town_commissions_validation.gd). Numbers in
# EconomyBalance (Commissioning commons).

const META: String = "c2_commissions"

const HOMES: String = "homes"
const HEART: String = "heart"
const WATER: String = "water"
const EDGE: String = "edge"
const ANYWHERE: String = "anywhere"
# The areas the player chooses from, in the order the Planning page offers them.
const AREAS: Array[String] = [HOMES, HEART, WATER, EDGE, ANYWHERE]
const AREA_NAMES: Dictionary = {HOMES: "among the homes", HEART: "at the heart", WATER: "by the water", EDGE: "out toward the edge", ANYWHERE: "anywhere in the town"}
const AREA_BUTTONS: Dictionary = {HOMES: "Among the homes", HEART: "At the heart", WATER: "By the water", EDGE: "Toward the edge", ANYWHERE: "Anywhere"}
# What can be commissioned (C2a: the storehouse, which keeps food dry).
const WORKS: Array[String] = [Building.BUILDING_STOREHOUSE]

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
static var _sites_memo: Dictionary = {}

static func is_on(city: City) -> bool:
	return city.role == City.ROLE_PLAYER and city.influence.enabled and (city.commissions_enabled or city.has_meta(META))

# --- Commissioning -------------------------------------------------------------------------------

# The player commissions `work` in `area`. Returns the record, or {} when commissions are off, the
# work or area is unknown, or COMMISSIONS_OPEN_MAX are open. With no source given it is the council's
# while one sits, else the player's own.
static func commission(city: City, work: String, area: String, source: String = "", household_id: int = -1) -> Dictionary:
	if not is_on(city) or not WORKS.has(work) or not AREAS.has(area) or count_open(city) >= EconomyBalance.COMMISSIONS_OPEN_MAX:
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
				if is_on(city) and today > int(record["day"]) and (tried < 0 or today - tried >= EconomyBalance.COMMISSION_RETRY_DAYS):
					site(city, record, today)
			BUILDING:
				follow(city, record, today)
	prune(city)

# A family sites the commission, and its project is requested; or the commission says why it waits.
static func site(city: City, record: Dictionary, today: int) -> void:
	record["tried_day"] = today
	var area: PackedByteArray = get_area(city, str(record["area"]))
	var siter: Household = choose_siter(city, area)
	if siter == null:
		record["obstacle"] = "no family to site it"
		return
	var chosen: Dictionary = choose_site(city, str(record["work"]), area, str(record["area"]))
	if (chosen["tile"] as Vector2i).x < 0:
		record["obstacle"] = chosen["obstacle"]
		return
	var project: ConstructionProject = city.construction.request_building(str(record["work"]), chosen["tile"], ConstructionProject.REQUESTED_BY_TOWN, siter.id, -1, str(record["material"]))
	if project == null:
		record["obstacle"] = "no clear ground %s" % AREA_NAMES[record["area"]]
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

# Which tiles an area holds, one byte a tile row by row (1 inside); empty without a town map.
static func get_area(city: City, area: String) -> PackedByteArray:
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
# and the obstacle said when there is none.
static func choose_site(city: City, work: String, area: PackedByteArray, area_id: String) -> Dictionary:
	var none: Dictionary = {"tile": Vector2i(-1, -1), "terms": [], "note": "", "obstacle": "no clear ground %s" % AREA_NAMES[area_id]}
	var sites: Array[Vector2i] = get_sites(city, work, area, false)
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
		return {"tile": entry["tile"], "terms": entry["terms"], "note": describe_site(city, work, entry["tile"], context, area_id), "obstacle": ""}
	none["obstacle"] = "no clear ground %s that builders can carry to" % AREA_NAMES[area_id]
	return none

# What every site is weighed against: the stores, the workplaces that carry to them and how far,
# and the homes. Stored state only.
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
	return {"work": work, "size": city.construction.get_size(work), "stores": stores, "workplaces": workplaces, "homes": homes, "heart": TownLogistics.center_tile(city.logistics.stockpile_tile, TownLogistics.STOCKPILE_SIZE)}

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

static func count_homes_near(tile: Vector2i, context: Dictionary) -> int:
	var count: int = 0
	for home: Vector2i in context["homes"]:
		count += 1 if Vector2(tile).distance_to(Vector2(home)) <= EconomyBalance.STOREHOUSE_SITE_HOME_REACH else 0
	return count

# The distance terms of get_terms as one number, for ranking every site in the area.
static func get_rough_score(_city: City, _work: String, tile: Vector2i, context: Dictionary) -> float:
	return EconomyBalance.STOREHOUSE_SITE_HAUL_WEIGHT * float(get_haul_saved(tile, context)["tiles"]) + EconomyBalance.STOREHOUSE_SITE_HOME_WEIGHT * mini(count_homes_near(tile, context), EconomyBalance.STOREHOUSE_SITE_HOMES_MAX)

# The terms for one site, each a reason in the family's words, in tiles of walking.
static func get_terms(city: City, _work: String, tile: Vector2i, context: Dictionary) -> Array:
	var terms: Array = []
	var haul: Dictionary = get_haul_saved(tile, context)
	HomeSites.add(terms, "haul", EconomyBalance.STOREHOUSE_SITE_HAUL_WEIGHT * float(haul["tiles"]), "where %s would carry less" % TownPetitions.plural(int(haul["count"]), "workplace", "workplaces"), "where little carrying is saved")
	var homes: int = count_homes_near(tile, context)
	HomeSites.add(terms, "homes", EconomyBalance.STOREHOUSE_SITE_HOME_WEIGHT * mini(homes, EconomyBalance.STOREHOUSE_SITE_HOMES_MAX), "beside %s" % TownPetitions.plural(homes, "home", "homes"), "away from the homes")
	var fertile: bool = is_on_farmland(city, tile, context["size"])
	HomeSites.add(terms, "ground", -EconomyBalance.STOREHOUSE_SITE_FERTILE_WEIGHT if fertile else 0.0, "on poor soil", "on good farmland")
	if has_road_at_door(city, tile, context["size"]):
		HomeSites.add(terms, "road", EconomyBalance.STOREHOUSE_SITE_ROAD_WEIGHT, "with a road at the door", "off the roads")
	return terms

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

# Why the family sited it here, as the card says it: "3 tiles from the stockpile and beside 9 homes,
# where 4 workplaces would carry less, on poor soil, with a road at the door". A site far from every
# home says so plainly.
static func describe_site(city: City, work: String, tile: Vector2i, context: Dictionary, area_id: String) -> String:
	var here: Vector2 = Vector2(tile)
	var first: String = "%s from the stockpile" % TownPetitions.plural(roundi(here.distance_to(Vector2(context["heart"]))), "tile", "tiles")
	var homes: int = count_homes_near(tile, context)
	if homes > 0:
		first += " and beside %s" % TownPetitions.plural(homes, "home", "homes")
	elif not (context["homes"] as Array).is_empty():
		first += " and %s from the nearest home (the best clear ground %s)" % [TownPetitions.plural(roundi(HomeSites.nearest(here, context["homes"])), "tile", "tiles"), AREA_NAMES[area_id]]
	var parts: Array[String] = [first]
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
	var key: int = hash([city.get_instance_id(), work, area, city.logistics.layout_version, city.woodland.land_version, city.farmland.land_version, city.construction.next_project_id, city.construction.projects.size(), city.buildings.size(), HomeSites.count_land(city)])
	if not _sites_memo.has(key):
		if _sites_memo.size() > 32:
			_sites_memo.clear()
		_sites_memo[key] = get_sites(city, work, get_area(city, area))
	var sites: Array[Vector2i] = []
	sites.assign(_sites_memo[key])
	return sites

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

# Who asked for it and when: "you at the spring council", "you on day 40", or the petitioning family.
static func get_requester_text(city: City, record: Dictionary) -> String:
	match str(record["source"]):
		SOURCE_COUNCIL:
			return "you at the %s council" % TownPetitions.SEASON_NAMES[clampi(int(record["season"]), 0, 3)]
		SOURCE_PETITION:
			return city.get_household_label(int(record["household"]))
	return "you on day %d" % int(record["day"])

# Who commissioned it, when and where: "commissioned by you at the spring council; area: among the homes".
static func get_origin_text(city: City, record: Dictionary) -> String:
	var by: String = ("asked for by %s" if str(record["source"]) == SOURCE_PETITION else "commissioned by %s") % get_requester_text(city, record)
	return "%s; area: %s" % [by, AREA_NAMES[record["area"]]]

# Where the commission stands, in a sentence.
static func get_stage_text(city: City, record: Dictionary) -> String:
	match str(record["state"]):
		WAITING:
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
			notices.append({"title": "%s %s" % [card["title"], "waits for ground" if state == WAITING else "finished"], "lines": card["lines"], "waiting": state == WAITING, "id": int(record["id"])})
	return notices

# The council's lines for the commons (TownPetitions.get_council_lines): what argues for a storehouse,
# and what is already commissioned.
static func get_council_lines(city: City) -> Array:
	var lines: Array = []
	if not is_on(city):
		return lines
	var total: float = TownFood.get_mix_total(city)
	if total > 0.0:
		lines.append("Food under a roof: %d%% of the store; the rest spoils faster in the open." % roundi(clampf(TownFood.get_roofed(city) / total, 0.0, 1.0) * 100.0))
	var open: Array[Dictionary] = get_open(city)
	if open.is_empty():
		lines.append("A common work can be commissioned on the Planning page: you name the work and the area, a family chooses the spot.")
	else:
		var parts: Array[String] = []
		for record: Dictionary in open:
			parts.append("%s %s" % [BuildingTiers.get_display_name(str(record["work"])).to_lower(), "being built" if str(record["state"]) == BUILDING else "waiting to be sited"])
		lines.append("Commissioned: %s." % ", ".join(parts))
	return lines
