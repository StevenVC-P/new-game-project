class_name MineralDeposits
extends RefCounted

# The deposits the product lines work, laid on the town map (owner, 2026-12-23: "everything needs to be
# put on the map"): tin, copper, more iron, coal, brine springs, clay pits, sand and hill stone. The map
# generator's own stone, ore and river clay stay as they are; these fill tiles that hold nothing.
#
# Where they lie is a pure function of place on the planet, never saved and never rolled, so a site can
# be surveyed before it is settled, and two towns that share land agree about it. Each kind is thick in
# some districts and thin elsewhere (a slow noise), and lies only in land that suits it: metals and stone
# on hills and rock, coal, clay, brine and sand in open country, sand along the sea. Numbers:
# EconomyBalance.LINE_DEPOSITS.
#
# They are laid when a town's product lines come on (ProductLines.turn_on), so a town without the lines
# keeps the map it always had. Only the tile's "resource" is written: nothing becomes impassable, and
# tiles someone has built on are left alone. Ore under woods is there, but the trees must go first.

static var _districts: Dictionary = {}

# The town tile at a map's corner, planet-wide (LocalCityMapGenerator.land).
static func get_origin(local_map: Array, global_site: Vector2i) -> Vector2i:
	var size: Vector2i = Vector2i((local_map[0] as Array).size(), local_map.size())
	return global_site * LocalCityMapGenerator.TOWN_TILES_PER_REGIONAL_TILE - size / 2 + Vector2i.ONE * (LocalCityMapGenerator.TOWN_TILES_PER_REGIONAL_TILE / 2)

# `climate`: the site's; on a living world it says where copper and tin lie (OreCountry).
static func lay(local_map: Array, global_site: Vector2i, climate: Dictionary = {}) -> void:
	if local_map.is_empty():
		return
	var origin: Vector2i = get_origin(local_map, global_site)
	for kind: String in EconomyBalance.LINE_DEPOSITS:
		lay_kind(local_map, origin, kind, climate.get("ores"))
	lay_sea_sand(local_map)

static func lay_kind(local_map: Array, origin: Vector2i, kind: String, ores: Variant = null) -> void:
	var rule: Dictionary = EconomyBalance.LINE_DEPOSITS[kind]
	var cell: int = EconomyBalance.LINE_DEPOSIT_CELL
	var reach: int = int(rule["radius"][1]) + 1
	var size: Vector2i = Vector2i((local_map[0] as Array).size(), local_map.size())
	var by_plates: bool = ores != null and OreCountry.KINDS.has(kind)
	for cell_y in range(floori(float(origin.y - reach) / cell), floori(float(origin.y + size.y + reach) / cell) + 1):
		for cell_x in range(floori(float(origin.x - reach) / cell), floori(float(origin.x + size.x + reach) / cell) + 1):
			var center: Vector2i = Vector2i(cell_x * cell + roll(cell_x, cell_y, kind, 1) % cell, cell_y * cell + roll(cell_x, cell_y, kind, 2) % cell)
			var chance: float = float(rule["chance"]) * (EconomyBalance.LINE_DEPOSIT_RICH if (OreCountry.is_rich(ores, kind, center) if by_plates else is_rich_district(kind, center)) else EconomyBalance.LINE_DEPOSIT_THIN)
			if float(roll(cell_x, cell_y, kind, 3) % 1000) >= chance * 1000.0:
				continue
			var radius: float = lerpf(float(rule["radius"][0]), float(rule["radius"][1]), float(roll(cell_x, cell_y, kind, 4) % 1000) / 1000.0)
			var limestone: bool = kind == TownDeposits.STONE and float(roll(cell_x, cell_y, kind, 5) % 1000) / 1000.0 < EconomyBalance.LIMESTONE_SHARE
			for y in range(maxi(0, center.y - origin.y - reach), mini(size.y, center.y - origin.y + reach + 1)):
				for x in range(maxi(0, center.x - origin.x - reach), mini(size.x, center.x - origin.x + reach + 1)):
					var at: Vector2i = origin + Vector2i(x, y)
					# A ragged edge: each tile's own reach differs by up to a tile.
					if Vector2(at).distance_to(Vector2(center)) > radius + float(roll(at.x, at.y, kind, 6) % 100) / 100.0 - 0.5 or not suits(local_map[y][x], str(rule["land"])):
						continue
					local_map[y][x]["resource"] = kind
					if limestone:
						local_map[y][x]["stone_kind"] = TownDeposits.LIMESTONE

# Beach sand: open ground right by the sea.
static func lay_sea_sand(local_map: Array) -> void:
	for y in range(local_map.size()):
		for x in range((local_map[y] as Array).size()):
			if not suits(local_map[y][x], "open"):
				continue
			for offset: Vector2i in TownDeposits.NEIGHBOURS:
				var at: Vector2i = Vector2i(x, y) + offset
				if at.y >= 0 and at.y < local_map.size() and at.x >= 0 and at.x < (local_map[at.y] as Array).size() and str((local_map[at.y][at.x] as Dictionary).get("water_kind", "")) == "sea":
					local_map[y][x]["resource"] = TownDeposits.SAND
					break

# Free ground of the right sort: "hill" for hillside and rock, "open" for level open country.
static func suits(tile: Dictionary, land: String) -> bool:
	if tile["type"] == "water" or str(tile.get("resource", "none")) != "none" or tile.get("occupied", false) or tile.get("has_road", false):
		return false
	var hill: bool = tile["type"] == "rough" or tile.get("is_hill", false) == true
	return hill if land == "hill" else tile["type"] == "ground" and not hill

static func roll(x: int, y: int, kind: String, salt: int) -> int:
	return absi(hash([x, y, kind, salt, "mineral"]))

static func is_rich_district(kind: String, at: Vector2i) -> bool:
	if not _districts.has(kind):
		var noise: FastNoiseLite = LocalCityMapGenerator.make_noise(7300 + EconomyBalance.LINE_DEPOSITS.keys().find(kind), EconomyBalance.LINE_DISTRICT_FREQUENCY)
		_districts[kind] = [noise, LocalCityMapGenerator.noise_above(noise, EconomyBalance.LINE_DISTRICT_SHARE)]
	return (_districts[kind][0] as FastNoiseLite).get_noise_2d(at.x, at.y) >= float(_districts[kind][1])

# Tiles of each kind of deposit on a town map.
static func count(local_map: Array) -> Dictionary:
	var counts: Dictionary = {}
	for row: Array in local_map:
		for tile: Dictionary in row:
			var kind: String = str(tile.get("resource", "none"))
			if kind != "none" and TownDeposits.get_left(tile, kind) > 0:
				counts[kind] = int(counts.get(kind, 0)) + 1
				if str(tile.get("stone_kind", "")) == TownDeposits.LIMESTONE:
					counts[TownDeposits.LIMESTONE] = int(counts.get(TownDeposits.LIMESTONE, 0)) + 1
	return counts

# The land as the town will find it, its deposits laid. The map given is left alone.
static func get_laid(local_map: Array, global_site: Vector2i, climate: Dictionary = {}) -> Array:
	var map: Array = local_map.duplicate(true)
	lay(map, global_site, climate)
	return map

# The site survey's line on what lies in the ground.
static func describe_site(local_map: Array, global_site: Vector2i, climate: Dictionary = {}) -> String:
	var counts: Dictionary = count(get_laid(local_map, global_site, climate))
	var found: Array[String] = []
	for kind: String in ["iron", "copper", "tin", "coal", "salt", "stone", "limestone", "clay", "sand"]:
		if counts.has(kind):
			found.append(kind)
	return "In the ground: %s; %s" % [", ".join(found) if not found.is_empty() else "no deposits", HorseCountry.describe(HorseCountry.get_level_at(local_map, global_site))]
