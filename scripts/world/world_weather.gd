class_name WorldWeather
extends RefCounted

# One weather for the whole world (docs/PERILS.md; owner, 2026-12-31). Dry spells, wet ones, cold and storms are born somewhere,
# drift with the winds that laid down the world's rain (WorldGeography.blow_winds), weaken as they cross mountains, and are gone
# in a few years. So neighbours suffer the same years, a drought reaches one country after another, and whoever hears that the
# harvest failed upwind has been warned. Now and then comes a turning, a year when dry country drowns and wet country dries.
#
# A pure function of the world and the year: nothing in play changes it and nothing is saved but the years read off for a town
# (get_years). No pow() or exp(): they round differently on other threads. Numbers in EconomyBalance (Perils).

const RAIN: String = "rain"
const COLD: String = "cold"
const WIND: String = "wind"
const TRACKS: String = "weather_tracks"
const TOWNS_NEAR: int = 6
# In WorldWars' facts: the far towns and the crowns live under this weather too (games begun with Perils).
const SHARED: String = "shared_weather"
const CROWN_YEARS: String = "crown_harvests"

# --- The winds -------------------------------------------------------------------------------------------------------

# Which way weather goes at a latitude: 1 eastward (the middle latitudes' westerlies), -1 westward (the trades), near 0 in the calms.
static func get_wind(latitude: float) -> float:
	var away: float = absf(latitude)
	var westerly: float = smoothstep(24.0, 37.0, away) * (1.0 - smoothstep(60.0, 70.0, away) * 0.6)
	return westerly * 2.0 - 1.0

# --- What drifts on them ----------------------------------------------------------------------------------------------

static func part(world: WorldMapData, salt: Array) -> float:
	return float(posmod(hash([world.world_seed, "weather"] + salt), 100003)) / 100002.0

# The spells born in a year: [{"of", "strength" (-1 to 1), "reach", "at" [where it stands each year of its life], "left" [how much of
# it is left], "next" [where the wind would have it a year on]}].
static func get_born(world: WorldMapData, year: int) -> Array:
	if not world.has_meta(TRACKS):
		world.set_meta(TRACKS, {})
	var tracks: Dictionary = world.get_meta(TRACKS)
	if not tracks.has(year):
		var born: Array = []
		for of: String in EconomyBalance.SPELLS_BORN:
			for index: int in range(int(EconomyBalance.SPELLS_BORN[of])):
				born.append(follow(world, of, year, index))
		tracks[year] = born
	return tracks[year]

static func follow(world: WorldMapData, of: String, year: int, index: int) -> Dictionary:
	var salt: Array = [of, year, index]
	var strength: float = lerpf(0.65, 1.0, part(world, salt + ["strength"]))
	if of != WIND and part(world, salt + ["sign"]) < 0.5:
		strength = -strength
	var at: Vector2 = find_cradle(world, of, strength, salt)
	var spell: Dictionary = {"of": of, "strength": strength, "reach": lerpf(EconomyBalance.SPELL_REACH.x, EconomyBalance.SPELL_REACH.y, part(world, salt + ["reach"])), "at": [], "left": [], "next": []}
	var life: int = 2 + int(part(world, salt + ["life"]) * 2.99)
	var pace: float = lerpf(EconomyBalance.SPELL_PACE.x, EconomyBalance.SPELL_PACE.y, part(world, salt + ["pace"]))
	var strays: float = (part(world, salt + ["strays"]) - 0.5) * 0.5
	var whole: float = 1.0
	for age: int in range(life):
		spell["at"].append(at)
		spell["left"].append(whole * float(EconomyBalance.SPELL_AGES[age]))
		var wind: float = get_wind(world.latitude_at(at.y))
		spell["next"].append(world.wrap_position(at + Vector2(wind, 0.0) * pace))
		for _step: int in range(4):
			at = world.wrap_position(at + Vector2(get_wind(world.latitude_at(at.y)), strays) * pace * 0.25)
			if world.terrain_at(at).a > EconomyBalance.SPELL_RANGE:
				whole *= EconomyBalance.SPELL_CROSSES
	return spell

# Rain and storms come off the sea, dry spells out of dry country, cold from the high latitudes.
static func find_cradle(world: WorldMapData, of: String, strength: float, salt: Array) -> Vector2:
	var best: Vector2 = Vector2.ZERO
	var most: float = -INF
	for look: int in range(4):
		var at: Vector2 = Vector2(part(world, salt + ["x", look]) * world.world_size.x, lerpf(0.08, 0.92, part(world, salt + ["y", look])) * world.world_size.y)
		var ground: Color = world.terrain_at(at)
		var worth: float = part(world, salt + ["look", look]) * 0.5
		if of == COLD:
			worth += absf(world.latitude_at(at.y)) / 90.0 * signf(strength)
		elif of == RAIN and strength < 0.0:
			worth += 1.0 - ground.g if ground.r > 0.0 else 0.0
		else:
			worth += 0.6 if ground.r <= 0.0 else 0.0
		if worth > most:
			most = worth
			best = at
	return best

# Whole within half its reach, and fading to nothing at the edge of it.
static func fade(far: float, reach: float) -> float:
	return 1.0 - smoothstep(0.45, 1.0, far / reach)

# --- A year in a place --------------------------------------------------------------------------------------------------

# A turning: every so many years, never in the first.
static func is_turning(world: WorldMapData, year: int) -> bool:
	var span: int = EconomyBalance.TURNING_YEARS.x + int(part(world, ["turning"]) * (EconomyBalance.TURNING_YEARS.y - EconomyBalance.TURNING_YEARS.x + 0.99))
	return year > 0 and posmod(year - int(part(world, ["turning", "from"]) * span), span) == 0

# How a year runs in a place, -1 to 1: "rain" (dry to wet), "cold" (warm to cold), "wind" (still to stormy).
static func get_run(world: WorldMapData, position: Vector2, of: String, year: int) -> float:
	var run: float = get_own(world, position, of, year) * EconomyBalance.SPELL_OWN
	for born: int in range(year - 3, year + 1):
		var age: int = year - born
		for spell: Dictionary in get_born(world, born):
			if spell["of"] != of or age >= (spell["at"] as Array).size():
				continue
			var far: float = world.wrapped_distance(position, spell["at"][age])
			if far < float(spell["reach"]):
				run += float(spell["strength"]) * float(spell["left"][age]) * fade(far, spell["reach"])
	if of == RAIN and is_turning(world, year):
		run += (0.5 - world.terrain_at(position).g) * EconomyBalance.TURNING
	if of == COLD:
		run += RestlessGround.get_veil(world, year)
	return clampf(run, -1.0, 1.0)

# A year's own luck, which passes gradually from place to place.
static func get_own(world: WorldMapData, position: Vector2, of: String, year: int) -> float:
	var side: float = EconomyBalance.SPELL_OWN_SIDE
	var wide: int = roundi(world.world_size.x / side)
	var at: Vector2 = world.wrap_position(position) / side
	var x: int = floori(at.x)
	var y: int = floori(at.y)
	var own: Callable = func(cx: int, cy: int) -> float: return part(world, [of, year, posmod(cx, wide), cy, "own"]) * 2.0 - 1.0
	return lerpf(lerpf(own.call(x, y), own.call(x + 1, y), at.x - x), lerpf(own.call(x, y + 1), own.call(x + 1, y + 1), at.x - x), at.y - y)

# --- What can be heard of it -----------------------------------------------------------------------------------------------

# What a place hears at the end of a year of what the wind may bring in the next: [{"of", "strength", "town"}]. Only what travellers
# could tell: a spell that lies over a town they know, and the way the wind blows. It may break on the mountains, or stray.
static func hear(world: WorldMapData, position: Vector2, year: int) -> Array:
	var heard: Array = []
	for born: int in range(year - 3, year + 1):
		var age: int = year - born
		for spell: Dictionary in get_born(world, born):
			if age >= (spell["at"] as Array).size():
				continue
			var here: float = fade(world.wrapped_distance(position, spell["at"][age]), spell["reach"])
			var there: float = fade(world.wrapped_distance(position, spell["next"][age]), spell["reach"]) * absf(float(spell["strength"])) * float(spell["left"][age])
			if here > 0.35 or there < EconomyBalance.SPELL_HEARD:
				continue
			var town: WorldMapData.Settlement = null
			var near: float = float(spell["reach"]) * 0.7
			for each: WorldMapData.Settlement in world.settlements:
				var far: float = world.wrapped_distance(each.position, spell["at"][age])
				if not each.is_new and far < near:
					near = far
					town = each
			if town != null:
				heard.append({"of": spell["of"], "strength": spell["strength"], "town": town.name})
	return heard

# The years from `first` read off for a place, as plain values to keep: {"from", "rain", "cold", "wind" [a year each], "turnings" [years],
# "heard" [what each year's end tells of the next], "near" [the towns near by whose fields failed]}.
static func get_years(world: WorldMapData, position: Vector2, first: int, count: int) -> Dictionary:
	var years: Dictionary = {"from": first, RAIN: [], COLD: [], WIND: [], "turnings": [], "heard": [], "near": []}
	var towns: Array = world.settlements.filter(func(town: WorldMapData.Settlement) -> bool: return not town.is_new and world.wrapped_distance(town.position, position) < EconomyBalance.WORLD_WALK * 4.0)
	towns.sort_custom(func(a: WorldMapData.Settlement, b: WorldMapData.Settlement) -> bool: return [world.wrapped_distance(a.position, position), a.id] < [world.wrapped_distance(b.position, position), b.id])
	towns = towns.slice(0, TOWNS_NEAR)
	for year: int in range(first, first + count):
		for of: String in [RAIN, COLD, WIND]:
			years[of].append(snappedf(get_run(world, position, of, year), 0.001))
		if is_turning(world, year):
			years["turnings"].append(year)
		years["heard"].append(hear(world, position, year))
		var failed: Array = []
		for town: WorldMapData.Settlement in towns:
			var fails: String = TroubledCountry.judge_rain(get_run(world, town.position, RAIN, year), world.terrain_at(town.position).g)
			if fails != "":
				failed.append({"town": town.name, "why": fails})
		years["near"].append({"of": towns.size(), "failed": failed})
	return years

# --- The far towns and the crowns ----------------------------------------------------------------------------------------------

# A far region's crop against a fair one: too little rain or too much for that land, cold, and storms all cost it.
static func get_crop(world: WorldMapData, position: Vector2, year: int) -> float:
	var rain: float = get_run(world, position, RAIN, year)
	var fails: String = TroubledCountry.judge_rain(rain, world.terrain_at(position).g)
	var ill: float = absf(rain) * 0.5 + maxf(0.0, get_run(world, position, COLD, year)) * 0.3 + (0.5 if fails != "" else 0.0)
	return 1.0 + EconomyBalance.WORLD_WEATHER * (EconomyBalance.CROP_FAIR - ill)

# Writes on a nation what each year's harvest came to over its towns: "harvests", by year, as NationPolicy's events.
static func give_harvests(world: WorldMapData, nation: Dictionary) -> void:
	if not world.has_meta(CROWN_YEARS):
		world.set_meta(CROWN_YEARS, {})
	var known: Dictionary = world.get_meta(CROWN_YEARS)
	var id: int = int(nation["id"])
	if not known.has(id):
		var towns: Array = world.settlements.filter(func(town: WorldMapData.Settlement) -> bool: return town.kingdom_id == id and not town.is_new).slice(0, 8)
		var harvests: Array = []
		for year: int in range(EconomyBalance.PERIL_YEARS if not towns.is_empty() else 0):
			var failed: int = towns.filter(func(town: WorldMapData.Settlement) -> bool: return TroubledCountry.judge_rain(get_run(world, town.position, RAIN, year), world.terrain_at(town.position).g) != "").size()
			var kind: int = towns.filter(func(town: WorldMapData.Settlement) -> bool: return absf(get_run(world, town.position, RAIN, year)) < EconomyBalance.CROWN_KIND_RAIN).size()
			harvests.append(NationPolicy.POOR_HARVEST if failed >= EconomyBalance.CROWN_FAILS * towns.size() else NationPolicy.GOOD_YEARS if kind >= EconomyBalance.CROWN_KIND * towns.size() else NationPolicy.PEACE)
		known[id] = harvests
	nation["harvests"] = (known[id] as Array).duplicate()

# Every month (TownFront): the town's own crown and those it deals with. A crown is written on once.
static func follow_crowns(place: Dictionary, world: WorldMapData) -> void:
	var city: City = place["city"]
	if world == null or not Perils.is_felt(city):
		return
	for nation: Dictionary in ([city.nation] if NationCoin.has_crown(city) else []) + (city.defense.front.get("crowns", {}) as Dictionary).values():
		if nation.has("id") and not nation.has("harvests"):
			give_harvests(world, nation)
