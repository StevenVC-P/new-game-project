class_name HorseCountry
extends RefCounted

# Where wild horses run (docs/MILITARY_UNITS_AND_BATTLES_PROPOSAL.md, Sections 1 and 10; numbers in
# EconomyBalance, Horses). As with MineralDeposits, a pure function of place: a slow noise makes some
# districts horse country, and the site's own land must be open enough to run in, so woods, hills and marsh
# have few or none. Never rolled, so a site can be surveyed before it is settled.
#
# A town with the product lines on keeps the answer it found first (City.product_lines), since felling and
# building change the map. A town with no wild horses can still breed from a pair it bought, slowly.

const NONE: int = 0
const FEW: int = 1
const HERDS: int = 2
const KEY: String = "horse_country"
const LAND: String = "horses"
const NOISE_SEED: int = 7390

static var _noise: Array = []

static func is_horse_district(at: Vector2i) -> bool:
	if _noise.is_empty():
		var noise: FastNoiseLite = LocalCityMapGenerator.make_noise(NOISE_SEED, EconomyBalance.HORSE_DISTRICT_FREQUENCY)
		_noise = [noise, LocalCityMapGenerator.noise_above(noise, EconomyBalance.HORSE_DISTRICT_SHARE)]
	return (_noise[0] as FastNoiseLite).get_noise_2d(at.x, at.y) >= float(_noise[1])

# The share of a site that is level ground without trees.
static func get_open_share(local_map: Array) -> float:
	var open: int = 0
	var tiles: int = 0
	for row: Array in local_map:
		for tile: Dictionary in row:
			tiles += 1
			if tile["type"] == "ground" and not tile.get("is_hill", false) and not tile.get("has_trees", false):
				open += 1
	return float(open) / maxf(1.0, float(tiles))

static func get_level_at(local_map: Array, global_site: Vector2i) -> int:
	var open: float = get_open_share(local_map)
	if is_horse_district(global_site * LocalCityMapGenerator.TOWN_TILES_PER_REGIONAL_TILE):
		return HERDS if open >= EconomyBalance.HORSE_OPEN_HERDS else (FEW if open >= EconomyBalance.HORSE_OPEN_FEW else NONE)
	return FEW if open >= EconomyBalance.HORSE_OPEN_ANYWHERE else NONE

# The town's, found once. Without a town map the land holds everything (ProductLines.survey_land).
static func get_level(city: City) -> int:
	if city.local_map.is_empty():
		return HERDS
	if not city.product_lines.has(KEY):
		city.product_lines[KEY] = get_level_at(city.local_map, city.global_site if city.global_site.x >= 0 else Vector2i(city.tile))
	return int(city.product_lines[KEY])

static func get_pace(city: City) -> float:
	return 1.0 if get_level(city) == HERDS else EconomyBalance.HORSE_FEW_PACE

static func describe(level: int) -> String:
	return ["no wild horses", "a few wild horses", "herds of wild horses"][level]
