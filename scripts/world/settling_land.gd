class_name SettlingLand
extends RefCounted

# Land beyond the first town's own country, looked over by families who would found a town there (docs/REALM.md, R2).
# The game's rules run on one piece of the planet, fixed when the first town is founded. Its good land was full at about
# fourteen towns, and a realm could then only grow where it stood. This is another piece as large, wherever the map is
# looked at while settlers wait, prepared as the first was (main.prepare_neighbourhood) and let go once they have a place.
#
# Tiles are counted as the first country's are, so these can be below zero or past its size.

# Its first tile, and how many each way.
var corner: Vector2i = Vector2i.ZERO
var size: Vector2i = Vector2i.ZERO
var tiles: Array = []
var regions: PackedInt32Array = PackedInt32Array()
var frozen: PackedByteArray = PackedByteArray()
# The world's towns here: [name, tile].
var towns: Array = []
# Where a town could stand but for the player's own and for whose land it is.
var open_ground: Array[Vector2i] = []
# A town must be able to see this far round it, so one can't be founded nearer to the edge of what is known.
var margin: int = 0

static func from_window(data: Dictionary, at: Vector2i, edge: int) -> SettlingLand:
	var land: SettlingLand = SettlingLand.new()
	land.corner = at
	land.tiles = data["tiles"]
	land.size = Vector2i((land.tiles[0] as Array).size(), land.tiles.size())
	land.regions = data["regions"]
	land.frozen = data["frozen"]
	land.margin = edge
	for entry: Array in data["settlements"]:
		land.towns.append([entry[0], (entry[1] as Vector2i) + at])
	for site: Vector2i in data["sites"]:
		if land.has(site + at):
			land.open_ground.append(site + at)
	return land

func has(tile: Vector2i, edge: int = -1) -> bool:
	return get_rect().grow(-(margin if edge < 0 else edge)).has_point(tile)

func get_rect() -> Rect2i:
	return Rect2i(corner, size)

func get_tile(tile: Vector2i) -> Dictionary:
	return tiles[tile.y - corner.y][tile.x - corner.x]

func get_region_id(tile: Vector2i) -> int:
	return regions[(tile.y - corner.y) * size.x + tile.x - corner.x]

func read_site(tile: Vector2i, reach: int) -> SettlementSiteProfile:
	return SettlementSiteProfile.analyze(Vector2(tile - corner), tiles, reach)

# Why no town can stand on a tile, in FoundingSiteHelper's words. `held` are where the player's towns are.
func get_why_not(tile: Vector2i, held: PackedVector2Array, least_apart: int) -> String:
	var ground: String = FoundingSiteHelper.get_founding_tile_invalid_reason(tiles, [] as Array[City], tile - corner, least_apart)
	if ground != FoundingSiteHelper.VALID_FOUNDING_SITE:
		return ground
	if frozen[(tile.y - corner.y) * size.x + tile.x - corner.x] != 0:
		return FoundingSiteHelper.REASON_FROZEN
	for town: Array in towns:
		if Vector2(tile).distance_to(Vector2(town[1] as Vector2i)) < least_apart:
			return FoundingSiteHelper.REASON_TOO_CLOSE_NEUTRAL
	return FoundingSiteHelper.REASON_TOO_CLOSE_TOWN if is_near(tile, held, least_apart) else FoundingSiteHelper.VALID_FOUNDING_SITE

static func is_near(tile: Vector2i, held: PackedVector2Array, least_apart: int) -> bool:
	for town: Vector2 in held:
		if town.distance_to(Vector2(tile)) < least_apart:
			return true
	return false

func get_nearest_town(tile: Vector2i) -> String:
	var nearest: String = ""
	var least: float = INF
	for town: Array in towns:
		var distance: float = Vector2(town[1] as Vector2i).distance_to(Vector2(tile))
		if distance < least:
			least = distance
			nearest = town[0]
	return nearest
