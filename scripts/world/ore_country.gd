class_name OreCountry
extends RefCounted

# Where the plates left copper and tin, on a living world (WorldMaker.LIVING). Copper comes up with the fires: by fire mountains living
# and dead, and along the edges where a sea floor goes under. Tin comes of old granite: where two lands have ground together, or one is
# drawing apart. So in some worlds the two lie apart, and a town of bronze must trade for one of them; in others about half the tin has copper by it.
#
# Older worlds keep their districts of chance (MineralDeposits.is_rich_district), and so does every other ore.
#
# A site carries the sources near it in its climate ("ores"), so the survey and the founded town read the same, and two towns that share
# land agree about it. Distances there are in town tiles, x beside the site. Numbers in EconomyBalance (Living worlds).

const COPPER: String = "copper"
const TIN: String = "tin"
const KINDS: Array[String] = [COPPER, TIN]

# [{"kind", "at", "reach"}] in world units.
static func find(world: WorldMapData) -> Array[Dictionary]:
	var ores: Array[Dictionary] = []
	for fire: Dictionary in world.fires:
		ores.append({"kind": COPPER, "at": fire["at"], "reach": float(fire["reach"]) + EconomyBalance.ORE_BY_FIRE})
	for fault: Dictionary in world.faults:
		for kind: String in KINDS:
			var reach: float = float((EconomyBalance.ORE_BY_EDGE[kind] as Dictionary).get(fault["kind"], 0.0))
			if reach > 0.0:
				ores.append({"kind": kind, "at": fault["at"], "reach": reach})
	return ores

# Those that reach a site or the country round it: [[kind, x, y, reach]] in the planet's town tiles.
static func get_near(world: WorldMapData, site: Vector2i) -> Array:
	var scale: float = LocalCityMapGenerator.TOWN_TILES_PER_REGIONAL_TILE / RegionalTerrain.TILE_WORLD_UNITS
	var here: Vector2 = (Vector2(site) + Vector2(0.5, 0.5)) * LocalCityMapGenerator.TOWN_TILES_PER_REGIONAL_TILE
	var near: Array = []
	for ore: Dictionary in world.ores:
		var at: Vector2 = ore["at"]
		var away: Vector2 = Vector2(world.wrapped_delta_x(here.x / scale, at.x), at.y - here.y / scale) * scale
		if away.length() < float(ore["reach"]) * scale + EconomyBalance.ORE_LOOKS_ROUND:
			near.append([ore["kind"], roundi(here.x + away.x), roundi(here.y + away.y), roundi(float(ore["reach"]) * scale)])
	return near

static func is_rich(ores: Array, kind: String, at: Vector2i) -> bool:
	return ores.any(func(ore: Array) -> bool: return ore[0] == kind and Vector2(at.x - int(ore[1]), at.y - int(ore[2])).length() < float(ore[3]))

# What a region's people say of the hills near them: "" where there is nothing to say.
static func describe(world: WorldMapData, position: Vector2) -> String:
	var found: Array[String] = []
	for kind: String in KINDS:
		if world.ores.any(func(ore: Dictionary) -> bool: return ore["kind"] == kind and world.wrapped_distance(position, ore["at"]) < float(ore["reach"])):
			found.append(kind)
	return "" if found.is_empty() else "%s in the hills" % " and ".join(found).capitalize()
