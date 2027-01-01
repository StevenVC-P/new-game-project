extends SceneTree

# What TroubledCountry makes of the land (docs/PERILS.md), without playing: how often each season goes wrong on different lands over
# a great many years, whether bad years come together, what they take from the fields against what good ones give, and how
# lawless the regions of some generated worlds are; then the worlds' own weather and plates (WorldWeather, RestlessGround): how often
# seasons fail in real places, whether neighbours share years and the weather moves with the wind, whether what is heard comes true,
# and how much the ground does. About a minute a world. -- [--worlds=61,62,63] [--no-lands]

const COUNTRIES: int = 200
const YEARS: int = 60
const LANDS: Dictionary = {
	"ordinary, a river": {},
	"dry steppe": {"wet": 0.2, "river": 0.0},
	"wet lowland, a river": {"wet": 0.8, "river": 1.0},
	"wooded hills, a river": {"hills": 0.5, "woods": 1.0},
	"mountain valley, a river": {"hills": 1.0, "river": 1.0, "warm": 0.35},
	"stormy coast": {"coast": 1.0, "wet": 0.6},
	"warm south": {"warm": 0.8},
}

func _init() -> void:
	var worlds: PackedStringArray = ["61", "62", "63"]
	var lands: bool = not OS.get_cmdline_user_args().has("--no-lands")
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--worlds="):
			worlds = argument.get_slice("=", 1).split(",", false)
	for name: String in (LANDS if lands else {}):
		survey(name, {"wet": 0.5, "warm": 0.5, "river": 0.5, "coast": 0.0, "woods": 0.2, "hills": 0.0}.merged(LANDS[name], true))
	for world: String in worlds:
		var built: WorldMapData = WorldMaker.build(int(world))
		law(int(world), built)
		weather(int(world), built)
		ground(int(world), built)
	quit()

func survey(name: String, land: Dictionary) -> void:
	var counts: Dictionary = {}
	var crops: float = 0.0
	var bad_years: int = 0
	var after_bad: int = 0
	var bad_after_bad: int = 0
	var fires: int = 0
	for country in range(COUNTRIES):
		land["country"] = [country, 7]
		var was_bad: bool = false
		for year in range(1, YEARS + 1):
			var bad: bool = false
			for season in range(4):
				var found: Dictionary = TroubledCountry.get_season(11, land, year * 4 + season)
				counts[found["kind"]] = int(counts.get(found["kind"], 0)) + 1
				fires += 1 if bool(found.get("fire", false)) else 0
				if season < 3:
					crops += float(EconomyBalance.WEATHER_CROPS.get(found["kind"], 0.7 if found["kind"] == TroubledCountry.FLOOD else 1.0)) / 3.0
				bad = bad or TownWeather.FAILS_CROPS.has(found["kind"]) or found["kind"] == TroubledCountry.FLOOD
			bad_years += 1 if bad else 0
			after_bad += 1 if was_bad else 0
			bad_after_bad += 1 if bad and was_bad else 0
			was_bad = bad
	var whole: float = COUNTRIES * YEARS
	var said: Array[String] = []
	for kind: String in ["late_frost", "flood", "early_spring", "drought", "wet_summer", "kind_summer", "storms", "golden_autumn", "hard_winter", "mild_winter"]:
		said.append("%s %d" % [kind, roundi(100.0 * int(counts.get(kind, 0)) / whole)])
	print("[LAND] %s: in 100 years %s; fires %d; crops %.3f of fair; failing years %d in 100, after a failing one %d" % [name, ", ".join(said), roundi(100.0 * fires / whole), crops / whole, roundi(100.0 * bad_years / whole), roundi(100.0 * bad_after_bad / maxf(1.0, after_bad))])

func law(world_seed: int, world: WorldMapData) -> void:
	var steps: Array[int] = [0, 0, 0, 0, 0]
	var hides: int = 0
	for region: WorldMapData.Region in world.regions:
		var land: Dictionary = TroubledCountry.read(world, region.centroid, {}, Vector2i.ZERO)
		steps[mini(4, int(float(land["lawless"]) * 5.0))] += 1
		hides += 1 if land["hides"] != "" else 0
	print("[LAW] world %d: %d regions; lawlessness 0-20%%: %d, 20-40: %d, 40-60: %d, 60-80: %d, 80 and over: %d; somewhere to hide in %d" % [world_seed, world.regions.size(), steps[0], steps[1], steps[2], steps[3], steps[4], hides])

# How alike two lists of numbers run, -1 to 1.
func alike(pairs: Array) -> float:
	var of: Vector2 = Vector2.ZERO
	for pair: Vector2 in pairs:
		of += pair / pairs.size()
	var both: float = 0.0
	var each: Vector2 = Vector2.ZERO
	for pair: Vector2 in pairs:
		both += (pair.x - of.x) * (pair.y - of.y)
		each += (pair - of) * (pair - of)
	return both / maxf(0.0001, sqrt(each.x * each.y))

# As RegionalTerrain.climate_at has it, near enough.
func get_climate(world: WorldMapData, at: Vector2) -> Dictionary:
	var ground: Color = world.terrain_at(at)
	return {"moisture": ground.g, "temperature": WorldFieldBuilder.temperature(world.latitude_at(at.y), maxf(0.0, ground.r))}

func weather(world_seed: int, world: WorldMapData) -> void:
	# By how wet the place is: dry, middling, wet.
	var kinds: Array = [{}, {}, {}]
	var failing: Array = [0, 0, 0]
	var lived: Array = [0, 0, 0]
	var bad_after: Vector2i = Vector2i.ZERO
	var heard: Dictionary = {}
	var spent: int = 0
	var places: Array = world.regions.filter(func(region: WorldMapData.Region) -> bool: return region.id % 3 == 0)
	for region: WorldMapData.Region in places:
		var land: Dictionary = TroubledCountry.read(world, region.centroid, get_climate(world, region.centroid), Vector2i(region.centroid))
		var from: int = Time.get_ticks_msec()
		land = TroubledCountry.read(world, region.centroid, get_climate(world, region.centroid), Vector2i(region.centroid), YEARS)
		spent += Time.get_ticks_msec() - from
		var group: int = clampi(int(float(land["wet"]) * 3.0), 0, 2)
		var was_bad: bool = false
		for year: int in range(1, YEARS):
			var bad: bool = false
			for season: int in range(4):
				var kind: String = TroubledCountry.get_season(world_seed, land, year * 4 + season)["kind"]
				kinds[group][kind] = int(kinds[group].get(kind, 0)) + 1
				bad = bad or TownWeather.FAILS_CROPS.has(kind) or kind == TroubledCountry.FLOOD
			failing[group] += 1 if bad else 0
			lived[group] += 1
			bad_after += Vector2i(1 if bad else 0, 1) if was_bad else Vector2i.ZERO
			was_bad = bad
			# Does what was heard at the end of last year come true in this? Against how often it is so in any year.
			for of: String in [WorldWeather.RAIN, WorldWeather.COLD, WorldWeather.WIND]:
				for sign: float in [-1.0, 1.0]:
					if of == WorldWeather.WIND and sign < 0.0:
						continue
					var name: String = "%s %s" % [of, "less" if sign < 0.0 else "more"]
					if not heard.has(name):
						heard[name] = [0, 0, 0, 0]
					var so: int = 1 if TroubledCountry.get_run(world_seed, land, of, year) * sign > 0.4 else 0
					heard[name][0] += so
					heard[name][1] += 1
					if (land["years"]["heard"][year - 1 - int(land["years"]["from"])] as Array).any(func(word: Dictionary) -> bool: return word["of"] == of and float(word["strength"]) * sign > 0.0):
						heard[name][2] += so
						heard[name][3] += 1
	for group: int in range(3):
		var said: Array[String] = []
		for kind: String in kinds[group]:
			said.append("%s %d" % [kind, roundi(100.0 * int(kinds[group][kind]) / maxf(1.0, lived[group]))])
		print("[WEATHER] world %d, %s places: failing years %d in 100; in 100 years %s" % [world_seed, ["dry", "middling", "wet"][group], roundi(100.0 * failing[group] / maxf(1.0, lived[group])), ", ".join(said)])
	print("[WEATHER] world %d: after a failing year %d in 100 fail; turnings %s; reading %d years of a place %d ms" % [world_seed, roundi(100.0 * bad_after.x / maxf(1.0, bad_after.y)), range(1, YEARS).filter(func(year: int) -> bool: return WorldWeather.is_turning(world, year)), YEARS, spent / places.size()])
	for name: String in heard:
		print("[HEARD] world %d, %s: so in %d of 100 years; when it was heard of, in %d of 100 (heard %d of 100 years)" % [world_seed, name, roundi(100.0 * heard[name][0] / heard[name][1]), roundi(100.0 * heard[name][2] / maxf(1.0, heard[name][3])), roundi(100.0 * heard[name][3] / heard[name][1])])
	# How alike the rains are near and far, and with last year's upwind and downwind.
	var near: Array = []
	var far: Array = []
	var upwind: Array = []
	var downwind: Array = []
	var pace: float = (EconomyBalance.SPELL_PACE.x + EconomyBalance.SPELL_PACE.y) * 0.5
	for index: int in range(places.size()):
		var at: Vector2 = places[index].centroid
		var wind: float = WorldWeather.get_wind(world.latitude_at(at.y))
		for year: int in range(1, 25):
			var here: float = WorldWeather.get_run(world, at, WorldWeather.RAIN, year)
			near.append(Vector2(here, WorldWeather.get_run(world, world.wrap_position(at + Vector2(200.0, 0.0)), WorldWeather.RAIN, year)))
			far.append(Vector2(here, WorldWeather.get_run(world, world.wrap_position(at + Vector2(world.world_size.x * 0.5, 0.0)), WorldWeather.RAIN, year)))
			if absf(wind) > 0.5:
				upwind.append(Vector2(here, WorldWeather.get_run(world, world.wrap_position(at - Vector2(wind * pace, 0.0)), WorldWeather.RAIN, year - 1)))
				downwind.append(Vector2(here, WorldWeather.get_run(world, world.wrap_position(at + Vector2(wind * pace, 0.0)), WorldWeather.RAIN, year - 1)))
	print("[DRIFT] world %d: rains alike with a neighbour's %.2f, with the far side's %.2f; with last year's upwind %.2f, downwind %.2f" % [world_seed, alike(near), alike(far), alike(upwind), alike(downwind)])

func ground(world_seed: int, world: WorldMapData) -> void:
	var kinds: Dictionary = {}
	for fault: Dictionary in world.faults:
		kinds[fault["kind"]] = int(kinds.get(fault["kind"], 0)) + 1
	var counts: Dictionary = {}
	var touched: Dictionary = {}
	for region: WorldMapData.Region in world.regions:
		var coast: float = TroubledCountry.read(world, region.centroid, {}, Vector2i.ZERO)["coast"]
		var seen: Dictionary = {}
		for shock: Dictionary in RestlessGround.get_shocks(world, region.centroid, coast, 1, YEARS):
			counts[shock["kind"]] = int(counts.get(shock["kind"], 0)) + 1
			seen[shock["kind"]] = true
		for kind: String in seen:
			touched[kind] = int(touched.get(kind, 0)) + 1
	var veils: Array = range(1, YEARS).filter(func(year: int) -> bool: return RestlessGround.get_veil(world, year) > 0.0)
	print("[GROUND] world %d: %d stretches of edge %s; fire mountains %d (%s)" % [world_seed, world.faults.size(), kinds, RestlessGround.get_mountains(world).size(), ", ".join(RestlessGround.get_mountains(world).slice(0, 3).map(func(mountain: Dictionary) -> String: return mountain["name"]))])
	print("[GROUND] world %d: in %d years, of %d regions touched by %s; times in all %s; veiled years %s" % [world_seed, YEARS, world.regions.size(), touched, counts, veils])
	# The places the game offers a first town (FirstCountry): what strikes them in their first years.
	var offered: Array[Dictionary] = FirstCountry.suggest(world)
	var struck: Dictionary = {3: 0, 10: 0, 30: 0, 60: 0}
	for place: Dictionary in offered:
		var region: WorldMapData.Region = world.get_region(int(place["region"]))
		var coast: float = TroubledCountry.read(world, region.centroid, {}, Vector2i.ZERO)["coast"]
		var first: int = RestlessGround.get_shocks(world, region.centroid, coast, 1, YEARS).reduce(func(least: int, shock: Dictionary) -> int: return mini(least, int(shock["year"])) if shock["kind"] != RestlessGround.TREMOR else least, YEARS + 1)
		for years: int in struck:
			struck[years] += 1 if first <= years else 0
	print("[FIRST] world %d: of %d places offered a first town, struck by quake, wave, fire or ash within so many years: %s" % [world_seed, offered.size(), struck])
