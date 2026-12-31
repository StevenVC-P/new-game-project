class_name TroubledCountry
extends RefCounted

# What the land itself is prone to, and why (docs/PERILS.md): read from the generated world, never drawn from a list.
#
# - The weather of a year comes from three slow things: how wet the years run, how cold they run, and how the winds blow.
#   Each has a wave some years long, so bad years come together, and a year's own chance on top. What a dry year does
#   depends on the land: dry country fails first, a river floods where the hills above it hold snow, a coast takes the
#   storms, and woods burn after a drought.
# - How lawless a country is comes from who holds it, how far off the nearest town is, and whether the land hides people.
#
# Everything here is a pure function of the world's seed and the place, so nothing is saved but what `read` found.
# Numbers in EconomyBalance (Perils).

const FAIR: String = "fair"
const FLOOD: String = "flood"

const HILLS: Dictionary = {"Plains": 0.0, "Hills": 0.5, "Highlands": 0.8, "Mountains": 1.0, "Ice": 0.4}
const WOODS: Array[String] = ["woodland", "forest", "jungle"]

# The land round a town, as plain values: {"wet", "warm" (0 to 1), "river", "coast", "woods", "hills" (0 to 1), "country" (whose
# weather it shares), "lawless" (0 to 1), "law" [why], "hides" (where a band would lie up, "" nowhere), "others" (towns near by)}.
static func read(world: WorldMapData, position: Vector2, climate: Dictionary, site: Vector2i) -> Dictionary:
	var land: Dictionary = {"wet": float(climate.get("moisture", 0.5)), "warm": float(climate.get("temperature", 0.5)), "river": 0.0, "coast": 0.0, "woods": 0.0, "hills": 0.0,
		"country": [site.x / EconomyBalance.WEATHER_COUNTRY_TILES, site.y / EconomyBalance.WEATHER_COUNTRY_TILES], "lawless": 0.5, "law": [], "hides": "", "others": 0}
	var region: WorldMapData.Region = world.get_region(world.region_id_at(position)) if world != null else null
	if region == null:
		return land
	var facts: RegionFacts.Land = RegionFacts.of(world, region.id)
	land["river"] = clampf(facts.river_width / RegionFacts.BROAD_RIVER, 0.0, 1.0) if facts.river_width > 0.0 else 0.3 if region.has_river else 0.0
	land["coast"] = clampf(1.0 - facts.to_sea / RegionFacts.NEAR_SEA, 0.0, 1.0)
	land["hills"] = float(HILLS.get(region.landscape.get_slice(",", 0).get_slice(" ", 0), 0.0))
	land["woods"] = 1.0 if WOODS.any(func(kind: String) -> bool: return region.landscape.ends_with(kind)) else 0.2
	land["others"] = RegionFacts.count_towns_near(world, region)
	land.merge(judge_law(world, region, facts, land), true)
	return land

# How little law there is, and what makes it so.
static func judge_law(world: WorldMapData, region: WorldMapData.Region, facts: RegionFacts.Land, land: Dictionary) -> Dictionary:
	var why: Array[String] = []
	var lawless: float = EconomyBalance.PERIL_LAW["crown"]
	if region.is_contested():
		lawless = EconomyBalance.PERIL_LAW["contested"]
		why.append("more than one crown claims this land, and none keeps it")
	elif region.is_unclaimed():
		lawless = EconomyBalance.PERIL_LAW["unclaimed"]
		why.append("no crown holds this land")
	elif not RegionFacts.get_neighbour_crowns(world, region).is_empty():
		lawless += EconomyBalance.PERIL_LAW["border"]
		why.append("it lies on the border between crowns")
	var nearest: float = INF
	for town: WorldMapData.Settlement in world.settlements:
		nearest = minf(nearest, world.wrapped_distance(town.position, region.centroid))
	if nearest > RegionFacts.MARKET_REACH:
		lawless += EconomyBalance.PERIL_LAW["lonely"]
		why.append("no town is near enough to send help")
	var hides: String = ""
	if facts.landmarks.has(WorldLandmarks.PASS):
		hides = str(facts.landmarks[WorldLandmarks.PASS])
	elif float(land["woods"]) >= 1.0:
		hides = "the woods"
	elif float(land["hills"]) >= 0.5:
		hides = "the hills"
	if hides != "":
		lawless += EconomyBalance.PERIL_LAW["hides"]
		why.append("%s can hide a band" % hides)
	return {"lawless": clampf(lawless, 0.0, 1.0), "law": why, "hides": hides}

# --- The years ----------------------------------------------------------------------------------------------------

# How a year runs, -1 to 1: "rain" (dry to wet), "cold" (warm to cold), "wind" (still to stormy). Half of it is a wave some years
# long, so like years follow each other; half is the year's own.
static func get_run(world_seed: int, land: Dictionary, of: String, year: int) -> float:
	var lot: int = posmod(hash([world_seed, land["country"], of, "wave"]), 1000003)
	var span: float = lerpf(EconomyBalance.PERIL_WAVE_YEARS.x, EconomyBalance.PERIL_WAVE_YEARS.y, float(lot % 997) / 996.0)
	var wave: float = sin(TAU * (float(year) / span + float((lot / 997) % 1003) / 1002.0))
	var own: float = float(posmod(hash([world_seed, land["country"], of, year, "year"]), 2001)) / 1000.0 - 1.0
	return wave * EconomyBalance.PERIL_WAVE + own * (1.0 - EconomyBalance.PERIL_WAVE)

# The season numbered `count` (0 the first spring), {"kind", "why": [what brought it, the weightiest first]}, and with a drought
# "fire": whether the woods burn. `harvest`: what the
# nation's harvest was, which its own country's summer has to answer for.
static func get_season(world_seed: int, land: Dictionary, count: int, harvest: String = NationPolicy.PEACE) -> Dictionary:
	# The first year's spring, summer and autumn are kind: a new town has no store to meet a bad season with.
	if count < TownWeather.WINTER:
		return {"kind": FAIR, "why": []}
	var year: int = count / 4
	var rain: float = get_run(world_seed, land, "rain", year)
	var cold: float = get_run(world_seed, land, "cold", year)
	match count % 4:
		TownWeather.SPRING:
			return get_spring(world_seed, land, year, rain, cold)
		TownWeather.SUMMER:
			return get_summer(world_seed, land, year, rain, harvest)
		TownWeather.AUTUMN:
			var wind: float = get_run(world_seed, land, "wind", year) + EconomyBalance.PERIL_COAST_STORMS * (float(land["coast"]) - 0.5)
			if wind > EconomyBalance.PERIL_STORMS_AT:
				return {"kind": TownWeather.STORMS, "why": ["a run of stormy years"] + (["the sea is near"] if float(land["coast"]) > 0.5 else [])}
			return {"kind": TownWeather.GOLDEN_AUTUMN if wind < -EconomyBalance.PERIL_KIND_AT else FAIR, "why": ["still, dry years"] if wind < -EconomyBalance.PERIL_KIND_AT else []}
	# Winter is told by the year it begins in. Where it is seldom cold, the houses and the woodpiles aren't made for it.
	if cold > EconomyBalance.PERIL_COLD_AT + EconomyBalance.PERIL_WARM_SPARES * (float(land["warm"]) - 0.5):
		return {"kind": TownWeather.HARD_WINTER, "why": ["a run of cold years"] + (["the high ground holds the cold"] if float(land["hills"]) >= 0.5 else [])}
	return {"kind": TownWeather.MILD_WINTER if cold < -EconomyBalance.PERIL_COLD_AT else FAIR, "why": ["a run of warm years"] if cold < -EconomyBalance.PERIL_COLD_AT else []}

# Snow from a cold winter comes down the river at once; a cold year brings frost after the sowing.
static func get_spring(world_seed: int, land: Dictionary, year: int, rain: float, cold: float) -> Dictionary:
	var snow: float = maxf(0.0, get_run(world_seed, land, "cold", year - 1)) * (0.4 + 0.6 * float(land["hills"]))
	var water: float = float(land["river"]) * (snow + maxf(0.0, rain))
	if water > EconomyBalance.PERIL_FLOOD_AT:
		return {"kind": FLOOD, "why": (["the snow of a cold winter came down the river"] if snow > maxf(0.0, rain) else ["the wet years filled the river"])}
	if cold > EconomyBalance.PERIL_FROST_AT + EconomyBalance.PERIL_WARM_SPARES * (float(land["warm"]) - 0.5):
		return {"kind": TownWeather.LATE_FROST, "why": ["a run of cold years"]}
	return {"kind": TownWeather.EARLY_SPRING if cold < -EconomyBalance.PERIL_KIND_AT else FAIR, "why": ["a run of warm years"] if cold < -EconomyBalance.PERIL_KIND_AT else []}

static func get_summer(world_seed: int, land: Dictionary, year: int, rain: float, harvest: String) -> Dictionary:
	var dry_land: float = 0.5 - float(land["wet"])
	var dry: bool = rain < -EconomyBalance.PERIL_RAIN_AT + EconomyBalance.PERIL_LAND_TELLS * dry_land
	var wet: bool = rain > EconomyBalance.PERIL_RAIN_AT + EconomyBalance.PERIL_LAND_TELLS * dry_land
	var nation: Array = []
	if harvest == NationPolicy.POOR_HARVEST and not wet and not dry:
		dry = rain < EconomyBalance.PERIL_LAND_TELLS * dry_land
		wet = not dry
		nation = ["harvests failed across the nation"]
	elif harvest == NationPolicy.GOOD_YEARS:
		return {"kind": TownWeather.KIND_SUMMER, "why": ["good years across the nation"]}
	if dry:
		var why: Array = nation + (["a second dry year running"] if get_run(world_seed, land, "rain", year - 1) < -0.4 else ["a dry year"]) + (["dry country"] if dry_land > 0.1 else [])
		return {"kind": TownWeather.DROUGHT, "why": why, "fire": float(land["woods"]) >= 1.0 and posmod(hash([world_seed, land["country"], year, "spark"]), 100) < EconomyBalance.PERIL_SPARK}
	if wet:
		return {"kind": TownWeather.WET_SUMMER, "why": nation + ["a wet year"] + (["wet country"] if dry_land < -0.1 else [])}
	return {"kind": TownWeather.KIND_SUMMER if absf(rain) < EconomyBalance.PERIL_KIND_RAIN else FAIR, "why": []}
