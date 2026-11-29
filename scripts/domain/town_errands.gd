class_name TownErrands
extends RefCounted

# A family's own trips from home, besides work (owner, 2026-10-27): fetching food and goods from
# the store, water from the nearest bank, firewood from the edge of the woods, and visits to its
# kin. They wear paths and trample fields like any walking (TownLogistics.add_traffic), but cost
# the family's workplace nothing: they are the household's own time.
#
# How often a family makes each errand is get_rates, the one place cultural values will shape it
# later (docs/CULTURE_AND_VALUES_MODEL.md): kin-minded families visiting more, town-loving ones
# going to the store more. Today every family keeps the same rates.
# Design: docs/TOWN_BUILDING_MODEL.md (Errands). A town without a town map runs no errands.
#
# Under the meta "urb1_water" (URB1a, TownWater) water comes only from drinking water: banks beside a
# river or lake, not the sea, and finished wells; and the walk costs the family's day (TownWater).

const STORE: String = "store"
const WATER: String = "water"
const FIREWOOD: String = "firewood"
const KIN: String = "kin"
const KINDS: Array[String] = [STORE, WATER, FIREWOOD, KIN]

# The town this belongs to, held weakly: City owns this object, and a strong reference back
# would keep both alive forever.
var _city_ref: WeakRef = null
var city: City:
	get:
		return _city_ref.get_ref() as City
# [household id, kind] -> {"tile", "home", "route", "month"}. A family keeps an errand's route
# while its home and destination stay the same, found again at most once a month, so a town's
# many errands cost little (the routes still bend onto new paths, a month late at worst). The
# banks and wooded tiles errands go to are found again whenever the layout changes.
var _errands: Dictionary = {}
var _banks: Array[Vector2i] = []
var _woods: Array[Vector2i] = []
var _version: int = -1
# Whether the banks were found as drinking water (urb1_water), so a switch finds them again. Under it
# the version kept with each errand is offset by DRINKING_EPOCH, so switching water on (or off) makes
# every kept errand look for its destination again at once (no family keeps a sea bank). Off, the
# version is the layout's own, as before URB1a.
var _drinking_only: bool = false
const DRINKING_EPOCH: int = 1 << 30
# Distance in tiles from every tile to the nearest water source (TownWater: banks and wells), for
# HomeSites' "water at hand"; found once per layout (get_water_distance).
var _water_distances: Array = []
var _water_distances_version: int = -1
const ROUTE_DAYS: int = 30
# Today's water share by household id (TownWater.get_share_of), a cache of Household.water_share.
var water_shares: Dictionary = {}
var water_shares_day: int = -1

func _init(owner: City) -> void:
	_city_ref = weakref(owner)

# The routes families keep, for saved games (GameState): a loaded town must walk the routes the
# original kept, not find fresh ones over today's paths, or the two wear different paths. The banks
# and woods are found again from the town map.
func get_saved() -> Dictionary:
	return _errands.duplicate(true)

func restore_saved(saved: Dictionary) -> void:
	_errands = saved.duplicate(true)

# The kept routes themselves, to read without copying (TownWater's readings). Never change them.
func get_kept() -> Dictionary:
	return _errands

# Where families fetch water: banks, and under urb1_water finished wells.
func get_water_sources() -> Array[Vector2i]:
	refresh()
	return _banks

# The straight distance in tiles from `tile` to the nearest water source (INF with none): a two-pass
# distance transform over the map from get_water_sources, steps of 1 and the diagonal, found once
# per layout so a family weighing many home sites reads a table.
func get_water_distance(tile: Vector2i) -> float:
	refresh()
	if _water_distances_version != _version:
		_water_distances_version = _version
		_water_distances = build_distances(_banks, city.logistics.map_size())
	if _water_distances.is_empty() or tile.y < 0 or tile.y >= _water_distances.size():
		return INF
	var row: PackedFloat32Array = _water_distances[tile.y]
	return float(row[tile.x]) if tile.x >= 0 and tile.x < row.size() else INF

static func build_distances(sources: Array[Vector2i], size: Vector2i) -> Array:
	var distance: Array = []
	for y in range(size.y):
		var row: PackedFloat32Array = PackedFloat32Array()
		row.resize(size.x)
		row.fill(INF)
		distance.append(row)
	for source: Vector2i in sources:
		var row: PackedFloat32Array = distance[source.y]
		row[source.x] = 0.0
		distance[source.y] = row
	var diagonal: float = sqrt(2.0)
	for y in range(size.y):
		var row: PackedFloat32Array = distance[y]
		var above: PackedFloat32Array = distance[y - 1] if y > 0 else PackedFloat32Array()
		for x in range(size.x):
			var best: float = row[x]
			if x > 0:
				best = minf(best, row[x - 1] + 1.0)
			if y > 0:
				best = minf(best, above[x] + 1.0)
				if x > 0:
					best = minf(best, above[x - 1] + diagonal)
				if x + 1 < size.x:
					best = minf(best, above[x + 1] + diagonal)
			row[x] = best
		distance[y] = row
	for y in range(size.y - 1, -1, -1):
		var row: PackedFloat32Array = distance[y]
		var below: PackedFloat32Array = distance[y + 1] if y + 1 < size.y else PackedFloat32Array()
		for x in range(size.x - 1, -1, -1):
			var best: float = row[x]
			if x + 1 < size.x:
				best = minf(best, row[x + 1] + 1.0)
			if y + 1 < size.y:
				best = minf(best, below[x] + 1.0)
				if x + 1 < size.x:
					best = minf(best, below[x + 1] + diagonal)
				if x > 0:
					best = minf(best, below[x - 1] + diagonal)
			row[x] = best
		distance[y] = row
	return distance

func has_map() -> bool:
	return not city.local_map.is_empty()

# Round trips a day a family makes on each errand.
func get_rates(_household: Household) -> Dictionary:
	return EconomyBalance.ERRAND_ROUND_TRIPS_PER_DAY.duplicate()

# Lays a day of every family's errands on the ground (called by TownLogistics.advance_day).
func add_daily_traffic() -> void:
	if not has_map():
		return
	for household: Household in city.households:
		var rates: Dictionary = get_rates(household)
		for kind: String in KINDS:
			var rate: float = float(rates.get(kind, 0.0))
			if rate <= 0.0:
				continue
			var route: Array = get_errand(household, kind)["route"]
			if not route.is_empty():
				city.logistics.add_traffic(route, rate * 2.0, household.id)

# Where a family goes on an errand and the way there from home: {"tile", "route"}; the route is
# empty when there is nowhere to go (no water, no woods, no kin) or no way there.
func get_errand(household: Household, kind: String) -> Dictionary:
	refresh()
	var key: Array = [household.id, kind]
	var home: Vector2i = city.logistics.get_home_tile(household)
	var month: int = city.construction.day / ROUTE_DAYS
	var kept: Dictionary = _errands.get(key, {})
	# Destinations only move when the layout does.
	if not kept.is_empty() and kept["home"] == home and int(kept["month"]) == month and int(kept["layout"]) == _version:
		return kept
	var target: Vector2i = find_destination(household, kind, home) if home.x >= 0 else Vector2i(-1, -1)
	if not kept.is_empty() and kept["tile"] == target and kept["home"] == home and int(kept["month"]) == month:
		kept["layout"] = _version
		return kept
	var errand: Dictionary = {"tile": target, "home": home, "route": [], "month": month, "layout": _version}
	if target.x >= 0 and target != home:
		errand["route"] = city.logistics.find_route(home, target)
	_errands[key] = errand
	return errand

func refresh() -> void:
	var drinking_only: bool = TownWater.is_on(city)
	var version: int = city.logistics.layout_version + (DRINKING_EPOCH if drinking_only else 0)
	if _version == version:
		return
	_version = version
	_drinking_only = drinking_only
	_banks.clear()
	_woods.clear()
	var size: Vector2i = city.logistics.map_size()
	for y in range(size.y):
		for x in range(size.x):
			var tile: Dictionary = city.local_map[y][x]
			if tile["has_trees"] == true:
				_woods.append(Vector2i(x, y))
			elif tile["type"] == "ground" and tile["occupied"] != true and is_beside_water(Vector2i(x, y), size, drinking_only):
				_banks.append(Vector2i(x, y))
	if drinking_only:
		for well: Building in TownWater.get_wells(city):
			_banks.append(well.tile)

# Beside water; with `fresh_only`, beside river or lake water (TownWater.is_fresh).
func is_beside_water(tile: Vector2i, size: Vector2i, fresh_only: bool = false) -> bool:
	for side: Vector2i in TownWoodland.SIDES:
		var next: Vector2i = tile + side
		if next.x >= 0 and next.y >= 0 and next.x < size.x and next.y < size.y:
			var data: Dictionary = city.local_map[next.y][next.x]
			if data["type"] == "water" and (not fresh_only or TownWater.is_fresh(data)):
				return true
	return false

func find_destination(household: Household, kind: String, home: Vector2i) -> Vector2i:
	match kind:
		STORE:
			return nearest_of(city.logistics.get_store_tiles(), home)
		WATER:
			return nearest_of(_banks, home)
		FIREWOOD:
			return nearest_of(_woods, home)
		KIN:
			var homes: Array[Vector2i] = []
			for kin: Household in get_kin(household):
				var kin_home: Vector2i = city.logistics.get_home_tile(kin)
				if kin_home.x >= 0 and kin_home != home:
					homes.append(kin_home)
			return nearest_of(homes, home)
	return Vector2i(-1, -1)

# A family's kin in town: the households it came from and the ones its children founded.
func get_kin(household: Household) -> Array[Household]:
	var kin: Array[Household] = []
	for other: Household in city.households:
		if other.id == household.id:
			continue
		var parent: bool = other.id == household.parent_household_id or other.id == household.second_parent_household_id
		var child: bool = other.parent_household_id == household.id or other.second_parent_household_id == household.id
		if parent or child:
			kin.append(other)
	return kin

# Nearest by distance, ties broken by row then column; (-1, -1) for none.
static func nearest_of(tiles: Array, from: Vector2i) -> Vector2i:
	var best: Vector2i = Vector2i(-1, -1)
	var best_distance: int = 1 << 30
	for tile: Vector2i in tiles:
		var distance: int = (tile - from).length_squared()
		if distance < best_distance or (distance == best_distance and TownWoodland.is_before(tile, best)):
			best = tile
			best_distance = distance
	return best
