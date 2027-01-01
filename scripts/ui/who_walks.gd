class_name WhoWalks
extends RefCounted

# Who has worn a path, and where they go by it: for a player who points at one and wonders why it runs there. Read from the
# routes families keep (TownLogistics, TownErrands). It finds no route itself: one found early would be walked in play.

const ERRANDS: Dictionary = {TownErrands.STORE: "to the store", TownErrands.WATER: "for water", TownErrands.FIREWOOD: "for firewood", TownErrands.KIN: "to see kin"}

# How worn the ground is at a tile, or hard by it: the curve a path is drawn in may leave its tile.
static func get_level(city: City, tile: Vector2i) -> int:
	var level: int = TownLogistics.PATH_NONE
	for cell: Vector2i in get_cells(tile):
		level = maxi(level, city.logistics.get_cell_path_level(cell))
	return level

static func get_cells(tile: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y: int in range(tile.y * 2 - 1, tile.y * 2 + 4):
		for x: int in range(tile.x * 2 - 1, tile.x * 2 + 4):
			cells.append(Vector2i(x, y))
	return cells

static func passes(route: Array, tile: Vector2i) -> bool:
	# The two ends are a door: who only comes out beside a path doesn't walk it.
	return Rect2i(tile * 2 - Vector2i.ONE, Vector2i(5, 5)).has_point(route[route.size() / 2]) or route.slice(1, -1).any(func(cell: Vector2i) -> bool: return Rect2i(tile * 2 - Vector2i.ONE, Vector2i(5, 5)).has_point(cell)) if route.size() > 2 else false

# [{"household", "trips" (a day), "ways" [where they go], "routes" (theirs that pass here)}], the busiest first.
static func find(city: City, tile: Vector2i) -> Array[Dictionary]:
	var by_family: Dictionary = {}
	var note: Callable = func(household_id: int, trips: float, where: String, route: Array) -> void:
		var one: Dictionary = by_family.get_or_add(household_id, {"household": household_id, "trips": 0.0, "ways": [], "routes": []})
		one["trips"] = float(one["trips"]) + trips
		if not (one["ways"] as Array).has(where):
			one["ways"].append(where)
			one["routes"].append(route)
	for building: Building in city.buildings:
		if building.assigned_household_id < 0 or not building.can_produce():
			continue
		if passes(city.logistics.get_commute(building)["route"], tile):
			note.call(building.assigned_household_id, 2.0, "to work at the %s" % FamilyInitiative.describe_type(building.type, false), city.logistics.get_commute(building)["route"])
		if passes(city.logistics.get_store_route(building)["route"], tile):
			note.call(building.assigned_household_id, city.logistics.get_daily_units(city, building) / EconomyBalance.CARRY_LOAD * 2.0, "carrying what it makes to the store", city.logistics.get_store_route(building)["route"])
	var kept: Dictionary = city.errands.get_kept()
	for key: Array in kept:
		var household: Household = city.get_household_by_id(int(key[0]))
		if household != null and ERRANDS.has(key[1]) and passes(kept[key]["route"], tile):
			note.call(household.id, float(city.errands.get_rates(household).get(key[1], 0.0)), ERRANDS[key[1]], kept[key]["route"])
	var found: Array[Dictionary] = []
	found.assign(by_family.values())
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["trips"]) > float(b["trips"]) or float(a["trips"]) == float(b["trips"]) and int(a["household"]) < int(b["household"]))
	return found

# For a tile with a path on it: {"title", "text", "routes"}, the busiest family named and where its ways run; {} elsewhere. The map
# lights the routes, which says more of why a path runs there than words do.
static func tell(city: City, tile: Vector2i) -> Dictionary:
	var level: int = get_level(city, tile)
	if level == TownLogistics.PATH_NONE:
		return {}
	var title: String = "Worn by feet" if level == TownLogistics.PATH_WORN else "A trail"
	var found: Array[Dictionary] = find(city, tile)
	if found.is_empty():
		return {"title": title, "text": "No one walks here now.", "routes": []}
	var others: int = found.size() - 1
	return {"title": title, "routes": found[0]["routes"],
		"text": "%s, %s%s." % [city.get_household_label(int(found[0]["household"])), found[0]["ways"][0], "" if others == 0 else ", and %d more famil%s" % [others, "y" if others == 1 else "ies"]]}
