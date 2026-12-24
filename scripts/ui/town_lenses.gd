class_name TownLenses
extends RefCounted

# Map lenses (sprint GEO1a; docs/TOWN_MAP.md, Lenses): what the land holds, read off the town's
# own state so the player can decide by it. Each lens names the tiles it tints, with a kind and a
# value from 0 to 1, and a one-line summary; TownLensLayer draws them. Everything here only reads:
# no cache of the simulation is filled or changed, so a lens never alters how the town plays.
#
#   Soil          farmland open to a field and each field tile's soil (S12), where to till, what to rest
#   Water         water by kind, fishers' water, and how far open land lies from water (errands);
#                 under urb1_water (URB1a, TownWater) from drinking water only, with wells and their load
#   Woods         standing timber, woods kept and marked for clearing, where woodcutters fell
#   Stone & clay  deposits by kind with what is left in them (TownDeposits)
#   Pasture       open pasture, the pasture folds graze, and flocks against what it carries (S14)
#
# Not in the lens key's cycle: a commission's area (TownCommissions, C2), lit while the player hovers
# its button on the Planning page, with the clear sites a family would choose among.

const SOIL: String = "soil"
const WATER: String = "water"
const WOODS: String = "woods"
const DEPOSITS: String = "deposits"
const PASTURE: String = "pasture"
# The order the lens key cycles through; after the last, back to the plain map ("").
const ORDER: Array[String] = [SOIL, WATER, WOODS, DEPOSITS, PASTURE]
const NAMES: Dictionary = {SOIL: "Soil", WATER: "Water", WOODS: "Woods", DEPOSITS: "Stone & clay", PASTURE: "Pasture"}

# Reading thresholds, not rules of the economy: where the lens calls soil tired, a home far from
# water, and the distance at which the water gradient is at its darkest.
const TIRED_SOIL_BELOW: float = 0.6
const HOME_FAR_FROM_WATER: float = 10.0
const WATER_GRADIENT_TILES: float = 24.0
const DIAGONAL: float = 1.41421356

# What each lens's kinds are called, in legend order.
const LEGENDS: Dictionary = {
	SOIL: [["fertile", "Farmland open"], ["field", "Field soil"], ["tired", "Tired soil"]],
	WATER: [["river", "River"], ["lake", "Lake"], ["sea", "Sea"], ["fished", "Fishers' water"], ["well", "Well (red: crowded)"], ["dry", "Far from water"]],
	WOODS: [["woods", "Timber"], ["kept", "Kept"], ["clearing", "Marked to clear"], ["felling", "Being felled"]],
	DEPOSITS: [["stone", "Stone"], ["limestone", "Limestone"], ["clay", "Clay"], ["iron", "Iron"], ["copper", "Copper"], ["tin", "Tin"], ["coal", "Coal"], ["salt", "Salt"], ["sand", "Sand"]],
	PASTURE: [["pasture", "Open pasture"], ["grazed", "Grazed by a fold"]],
}

static func next_lens(current: String) -> String:
	var index: int = ORDER.find(current)
	return ORDER[index + 1] if index + 1 < ORDER.size() else ""

static func get_lens_name(lens: String) -> String:
	if TownCommissions.is_lens(lens):
		return TownCommissions.get_lens_name(lens)
	return str(NAMES.get(lens, ""))

const COMMISSION_LEGEND: Array = [["site", "Clear ground for it"], ["area", "In the area"]]

static func get_legend(lens: String) -> Array:
	if TownCommissions.is_lens(lens):
		return COMMISSION_LEGEND
	return LEGENDS.get(lens, [])

static func has_map(city: City) -> bool:
	return city != null and not city.local_map.is_empty()

# tile (Vector2i) -> {"kind": String, "value": float 0..1} for the lens; empty without a town map.
static func get_tiles(city: City, lens: String) -> Dictionary:
	if not has_map(city):
		return {}
	if TownCommissions.is_lens(lens):
		return TownCommissions.get_lens_tiles(city, lens)
	match lens:
		SOIL:
			return get_soil_tiles(city)
		WATER:
			return get_water_tiles(city)
		WOODS:
			return get_woods_tiles(city)
		DEPOSITS:
			return get_deposit_tiles(city)
		PASTURE:
			return get_pasture_tiles(city)
	return {}

static func get_summary(city: City, lens: String) -> String:
	if not has_map(city):
		return ""
	if TownCommissions.is_lens(lens):
		return TownCommissions.get_lens_summary(city, lens)
	match lens:
		SOIL:
			return get_soil_summary(city)
		WATER:
			return get_water_summary(city)
		WOODS:
			return get_woods_summary(city)
		DEPOSITS:
			return get_deposit_summary(city)
		PASTURE:
			return get_pasture_summary(city)
	return ""

static func entry(kind: String, value: float) -> Dictionary:
	return {"kind": kind, "value": clampf(value, 0.0, 1.0)}

static func footprint(building: Building) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	for y in range(building.tile.y, building.tile.y + building.size.y):
		for x in range(building.tile.x, building.tile.x + building.size.x):
			tiles.append(Vector2i(x, y))
	return tiles

static func is_inside(city: City, tile: Vector2i) -> bool:
	return tile.y >= 0 and tile.y < city.local_map.size() and tile.x >= 0 and tile.x < (city.local_map[tile.y] as Array).size()

static func get_fields(city: City) -> Array[Building]:
	var fields: Array[Building] = []
	for building: Building in city.buildings:
		if TownLogistics.is_field(building):
			fields.append(building)
	return fields

static func percent(value: float) -> int:
	return roundi(value * 100.0)

static func thousands(value: int) -> String:
	var digits: String = str(absi(value))
	var out: String = ""
	while digits.length() > 3:
		out = "," + digits.substr(digits.length() - 3) + out
		digits = digits.substr(0, digits.length() - 3)
	return ("-" if value < 0 else "") + digits + out

# --- Soil --------------------------------------------------------------------------------------

# Farmland nothing stands on yet: where a field could go.
static func is_open_farmland(tile: Dictionary) -> bool:
	return tile["is_fertile"] == true and tile["type"] == "ground" and tile["has_trees"] != true and tile["occupied"] != true and tile.get("has_road", false) != true

static func get_soil_tiles(city: City) -> Dictionary:
	var tiles: Dictionary = {}
	for y in range(city.local_map.size()):
		var row: Array = city.local_map[y]
		for x in range(row.size()):
			if is_open_farmland(row[x]):
				tiles[Vector2i(x, y)] = entry("fertile", TownLand.get_tile_fertility(row[x]))
	for field: Building in get_fields(city):
		for tile: Vector2i in footprint(field):
			if is_inside(city, tile):
				var fertility: float = TownLand.get_tile_fertility(city.local_map[tile.y][tile.x])
				tiles[tile] = entry("tired" if fertility < TIRED_SOIL_BELOW else "field", fertility)
	return tiles

static func get_soil_summary(city: City) -> String:
	var open: int = 0
	for row: Array in city.local_map:
		for tile: Dictionary in row:
			if is_open_farmland(tile):
				open += 1
	var text: String = "Soil: %d fertile tile%s open" % [open, "" if open == 1 else "s"]
	var fields: Array[Building] = get_fields(city)
	if fields.is_empty():
		return text + "; no fields yet"
	var total: float = 0.0
	var tired: int = 0
	for field: Building in fields:
		var fertility: float = city.land.get_fertility_at(field.tile, field.size)
		total += fertility
		if fertility < TIRED_SOIL_BELOW:
			tired += 1
	text += "; fields average %d%%" % percent(total / fields.size())
	if tired > 0:
		text += ", %d tired (below %d%%)" % [tired, percent(TIRED_SOIL_BELOW)]
	else:
		text += " (tired below %d%%)" % percent(TIRED_SOIL_BELOW)
	return text

# --- Water -------------------------------------------------------------------------------------

# Straight-line distance, in tiles, from every tile to the nearest water (INF without water): a
# two-pass distance transform, steps of 1 and the diagonal, close to the straight distance the
# errand to the nearest bank goes by (TownErrands.nearest_of). Under urb1_water, from drinking water:
# river and lake water and finished wells, not the sea.
static func get_water_distances(city: City) -> Array:
	var height: int = city.local_map.size()
	var width: int = (city.local_map[0] as Array).size()
	var drinking_only: bool = TownWater.is_on(city)
	var distance: Array = []
	for y in range(height):
		var row: PackedFloat32Array = PackedFloat32Array()
		row.resize(width)
		for x in range(width):
			var tile: Dictionary = city.local_map[y][x]
			var source: bool = TownWater.is_fresh(tile) if drinking_only else tile["type"] == "water"
			row[x] = 0.0 if source else INF
		distance.append(row)
	if drinking_only:
		for well: Building in TownWater.get_wells(city):
			var well_row: PackedFloat32Array = distance[well.tile.y]
			well_row[well.tile.x] = 0.0
			distance[well.tile.y] = well_row
	for y in range(height):
		var row: PackedFloat32Array = distance[y]
		for x in range(width):
			var best: float = row[x]
			if x > 0:
				best = minf(best, row[x - 1] + 1.0)
			if y > 0:
				var above: PackedFloat32Array = distance[y - 1]
				best = minf(best, above[x] + 1.0)
				if x > 0:
					best = minf(best, above[x - 1] + DIAGONAL)
				if x + 1 < width:
					best = minf(best, above[x + 1] + DIAGONAL)
			row[x] = best
		distance[y] = row
	for y in range(height - 1, -1, -1):
		var row: PackedFloat32Array = distance[y]
		for x in range(width - 1, -1, -1):
			var best: float = row[x]
			if x + 1 < width:
				best = minf(best, row[x + 1] + 1.0)
			if y + 1 < height:
				var below: PackedFloat32Array = distance[y + 1]
				best = minf(best, below[x] + 1.0)
				if x + 1 < width:
					best = minf(best, below[x + 1] + DIAGONAL)
				if x > 0:
					best = minf(best, below[x - 1] + DIAGONAL)
			row[x] = best
		distance[y] = row
	return distance

static func get_water_distance_at(distances: Array, tile: Vector2i) -> float:
	return float((distances[tile.y] as PackedFloat32Array)[tile.x])

static func get_water_kind(tile: Dictionary) -> String:
	var kind: String = str(tile.get("water_kind", ""))
	return kind if kind == "river" or kind == "lake" or kind == "sea" else "lake"

static func get_fishers(city: City) -> Array[Building]:
	var fishers: Array[Building] = []
	for building: Building in city.buildings:
		if BuildingTiers.get_base_type(building.type) == Building.BUILDING_FISHER:
			fishers.append(building)
	return fishers

static func get_water_tiles(city: City) -> Dictionary:
	var tiles: Dictionary = {}
	var fished: Array[Rect2i] = []
	for fisher: Building in get_fishers(city):
		fished.append(TownLand.get_reach_rect(fisher.type, fisher.tile, fisher.size))
	var distances: Array = get_water_distances(city)
	for y in range(city.local_map.size()):
		var row: Array = city.local_map[y]
		for x in range(row.size()):
			var tile: Dictionary = row[x]
			var at: Vector2i = Vector2i(x, y)
			if tile["type"] == "water":
				var in_reach: bool = fished.any(func(rect: Rect2i) -> bool: return rect.has_point(at))
				tiles[at] = entry("fished" if in_reach else get_water_kind(tile), 1.0)
			elif LocalCityMapGenerator.is_buildable(tile) and tile["occupied"] != true:
				var distance: float = get_water_distance_at(distances, at)
				if not is_inf(distance):
					tiles[at] = entry("dry", distance / WATER_GRADIENT_TILES)
	# Wells (urb1_water): red as the people drawing on one pass twice what it serves comfortably.
	if TownWater.is_on(city):
		for well: Dictionary in TownWater.get_well_loads(city):
			tiles[(well["building"] as Building).tile] = entry("well", float(well["load"]) / (2.0 * EconomyBalance.WELL_PEOPLE))
	return tiles

static func get_water_summary(city: City) -> String:
	var kinds: Array[String] = []
	for row: Array in city.local_map:
		for tile: Dictionary in row:
			if tile["type"] == "water" and not kinds.has(get_water_kind(tile)):
				kinds.append(get_water_kind(tile))
	if kinds.is_empty():
		return "Water: none on this land"
	var ordered: Array[String] = []
	for kind: String in ["river", "lake", "sea"]:
		if kinds.has(kind):
			ordered.append(kind)
	# Any water holds fish (TownLand.get_capacity); the stock is a share of what it can hold.
	var text: String = "Water: " + " and ".join(ordered) + "; fish %d%% of what it holds" % percent(city.land.fish_stock)
	var distances: Array = get_water_distances(city)
	var homes: int = 0
	var far: int = 0
	for building: Building in city.buildings:
		if building.is_house():
			homes += 1
			if get_water_distance_at(distances, TownLogistics.center_tile(building.tile, building.size)) > HOME_FAR_FROM_WATER:
				far += 1
	if homes > 0:
		text += "; %d of %d home%s more than %d tiles from %swater" % [far, homes, "" if homes == 1 else "s", int(HOME_FAR_FROM_WATER), "drinking " if TownWater.is_on(city) else ""]
	if TownWater.is_on(city):
		text += get_wells_summary(city)
	return text

# Under urb1_water: the wells and the people drawing on each against what it serves; the families'
# water time (median of today's shares) and how many are short of water.
static func get_wells_summary(city: City) -> String:
	var text: String = ""
	var wells: Array[Dictionary] = TownWater.get_well_loads(city)
	if wells.is_empty():
		text += "; no wells"
	else:
		var loads: Array[String] = []
		for well: Dictionary in wells:
			loads.append("%d" % int(well["load"]))
		text += "; %d well%s drawing %s of %d people each" % [wells.size(), "" if wells.size() == 1 else "s", ", ".join(loads), EconomyBalance.WELL_PEOPLE]
	var shares: Array[float] = []
	var short: int = 0
	for household: Household in city.households:
		shares.append(household.water_share)
		short += 1 if household.water_share >= EconomyBalance.WATER_TIME_CAP else 0
	if not shares.is_empty():
		shares.sort()
		text += "; families spend %d%% of the day on water (middle family), %d at the limit" % [percent(shares[shares.size() / 2]), short]
	return text

# --- Woods -------------------------------------------------------------------------------------

# Where a woodcutter fells now, judged without touching TownWoodland's search caches: the nearest
# woods marked for clearing, else the nearest trees it may fell, by straight distance (ties by row,
# then column). The game also needs a route there; on open land the two agree.
static func get_felling_target(city: City, building: Building) -> Vector2i:
	var origin: Vector2i = TownLogistics.center_tile(building.tile, building.size)
	var best: Vector2i = Vector2i(-1, -1)
	var best_distance: int = 1 << 30
	for tile: Vector2i in city.woodland.marked.keys():
		var distance: int = (tile - origin).length_squared()
		if distance < best_distance or (distance == best_distance and TownWoodland.is_before(tile, best)):
			best = tile
			best_distance = distance
	if best.x >= 0:
		return best
	for y in range(city.local_map.size()):
		for x in range((city.local_map[y] as Array).size()):
			var tile: Vector2i = Vector2i(x, y)
			if city.woodland.is_fellable(tile):
				var distance: int = (tile - origin).length_squared()
				if distance < best_distance:
					best = tile
					best_distance = distance
	return best

static func get_woodcutters(city: City) -> Array[Building]:
	var woodcutters: Array[Building] = []
	for building: Building in city.buildings:
		if BuildingTiers.get_base_type(building.type) == Building.BUILDING_WOODCUTTER:
			woodcutters.append(building)
	return woodcutters

static func get_woods_tiles(city: City) -> Dictionary:
	var tiles: Dictionary = {}
	for y in range(city.local_map.size()):
		var row: Array = city.local_map[y]
		for x in range(row.size()):
			var tile: Dictionary = row[x]
			if tile["has_trees"] != true:
				continue
			var at: Vector2i = Vector2i(x, y)
			var timber: float = float(TownWoodland.get_timber(tile)) / float(EconomyBalance.TIMBER_PER_TILE)
			var kind: String = "woods"
			if city.woodland.is_protected(at):
				kind = "kept"
			elif city.woodland.is_marked(at):
				kind = "clearing"
			tiles[at] = entry(kind, timber)
	for woodcutter: Building in get_woodcutters(city):
		var target: Vector2i = get_felling_target(city, woodcutter)
		if target.x >= 0 and tiles.has(target):
			tiles[target] = entry("felling", float(tiles[target]["value"]))
	return tiles

static func get_woods_summary(city: City) -> String:
	var standing: int = 0
	var kept: int = 0
	for y in range(city.local_map.size()):
		var row: Array = city.local_map[y]
		for x in range(row.size()):
			var timber: int = TownWoodland.get_timber(row[x])
			standing += timber
			if city.woodland.is_protected(Vector2i(x, y)):
				kept += timber
	if standing == 0:
		return "Woods: none standing"
	var text: String = "Woods: %s timber may be felled" % thousands(standing - kept)
	if kept > 0:
		text += ", %s kept" % thousands(kept)
	var distances: Array[int] = []
	for woodcutter: Building in get_woodcutters(city):
		var target: Vector2i = get_felling_target(city, woodcutter)
		if target.x >= 0:
			distances.append(roundi(Vector2(target - TownLogistics.center_tile(woodcutter.tile, woodcutter.size)).length()))
	if distances.is_empty():
		return text + "; no woodcutter felling"
	distances.sort()
	if distances.size() == 1 or distances[0] == distances[-1]:
		text += "; felling %d tiles out" % distances[0]
	else:
		text += "; felling %d-%d tiles out" % [distances[0], distances[-1]]
	return text + " (full wood within %d)" % int(EconomyBalance.WOODCUTTER_FULL_DISTANCE)

# --- Stone and clay ----------------------------------------------------------------------------

const OTHER_DEPOSITS: Array[String] = ["iron", "copper", "tin", "coal", "salt", "sand"]

# A deposit tile's kind for the lens; "" for none.
static func get_deposit_kind(tile: Dictionary) -> String:
	if TownDeposits.is_deposit(tile, TownDeposits.CLAY):
		return "clay"
	if TownDeposits.is_stone(tile):
		return "limestone" if str(tile.get("stone_kind", "")) == TownDeposits.LIMESTONE else "stone"
	for kind: String in OTHER_DEPOSITS:
		if TownDeposits.is_deposit(tile, kind):
			return kind
	return ""

static func get_deposit_left(tile: Dictionary, kind: String) -> int:
	return TownDeposits.get_left(tile, TownDeposits.STONE if kind == "limestone" else kind)

static func get_deposit_tiles(city: City) -> Dictionary:
	var tiles: Dictionary = {}
	for y in range(city.local_map.size()):
		var row: Array = city.local_map[y]
		for x in range(row.size()):
			var kind: String = get_deposit_kind(row[x])
			if kind != "":
				var full: int = TownDeposits.get_units_per_tile(TownDeposits.STONE if kind == "limestone" else kind)
				tiles[Vector2i(x, y)] = entry(kind, float(get_deposit_left(row[x], kind)) / float(full))
	return tiles

static func get_deposit_summary(city: City) -> String:
	var counts: Dictionary = {}
	var left: Dictionary = {}
	for row: Array in city.local_map:
		for tile: Dictionary in row:
			var kind: String = get_deposit_kind(tile)
			if kind != "":
				counts[kind] = int(counts.get(kind, 0)) + 1
				left[kind] = int(left.get(kind, 0)) + get_deposit_left(tile, kind)
	if counts.is_empty():
		return "Stone & clay: no deposits on this land"
	var parts: Array[String] = []
	for kind: String in ["stone", "limestone", "clay"] + OTHER_DEPOSITS:
		if counts.has(kind):
			parts.append("%s %s left in %d tile%s" % [kind, thousands(int(left[kind])), int(counts[kind]), "" if int(counts[kind]) == 1 else "s"])
	return "Stone & clay: " + "; ".join(parts)

# --- Pasture -----------------------------------------------------------------------------------

static func get_folds(city: City) -> Array[Building]:
	var folds: Array[Building] = []
	for building: Building in city.buildings:
		if BuildingTiers.get_base_type(building.type) == Building.BUILDING_HERDER:
			folds.append(building)
	return folds

static func get_pasture_tiles(city: City) -> Dictionary:
	var tiles: Dictionary = {}
	var grazed: Array[Rect2i] = []
	for fold: Building in get_folds(city):
		grazed.append(TownLand.get_reach_rect(fold.type, fold.tile, fold.size))
	for y in range(city.local_map.size()):
		var row: Array = city.local_map[y]
		for x in range(row.size()):
			# Hill pasture counts double (TownLand.get_tile_worth), so it shows darker.
			var worth: int = TownLand.get_tile_worth(row[x], "pasture")
			if worth == 0:
				continue
			var at: Vector2i = Vector2i(x, y)
			var in_reach: bool = grazed.any(func(rect: Rect2i) -> bool: return rect.has_point(at))
			tiles[at] = entry("grazed" if in_reach else "pasture", float(worth) / 2.0)
	return tiles

# What a fold's pasture carries, in head, as TownLand.get_flock_capacity reckons it, without its cache.
static func get_flock_capacity(city: City, fold: Building) -> float:
	return EconomyBalance.FLOCK_FULL * city.land.get_land_factor_at(fold.type, fold.tile, fold.size, false)

static func get_pasture_summary(city: City) -> String:
	var folds: Array[Building] = get_folds(city)
	if folds.is_empty():
		var open: int = 0
		var hill: int = 0
		for row: Array in city.local_map:
			for tile: Dictionary in row:
				var worth: int = TownLand.get_tile_worth(tile, "pasture")
				open += 1 if worth > 0 else 0
				hill += 1 if worth == 2 else 0
		return "Pasture: no folds; %s tiles of open pasture (%s on hills, worth double)" % [thousands(open), thousands(hill)]
	var flock: float = 0.0
	var carried: float = 0.0
	for fold: Building in folds:
		# An unworked fold holds its starting flock on paper, but nothing breeds or culls it.
		if fold.assigned_household_id < 0:
			continue
		flock += city.land.get_flock(fold)
		carried += get_flock_capacity(city, fold)
	var text: String = "Pasture: %d fold%s; flocks %d of the %d head their pasture carries" % [folds.size(), "" if folds.size() == 1 else "s", roundi(flock), roundi(carried)]
	if carried > 0.0:
		text += " (%d%%)" % percent(flock / carried)
	return text
