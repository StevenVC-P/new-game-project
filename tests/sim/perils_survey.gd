extends SceneTree

# What TroubledCountry makes of the land (docs/PERILS.md), without playing: how often each season goes wrong on different lands over
# a great many years, whether bad years come together, what they take from the fields against what good ones give, and how
# lawless the regions of some generated worlds are. Seconds, but for the worlds. -- [--worlds=61,62,63]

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
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--worlds="):
			worlds = argument.get_slice("=", 1).split(",", false)
	for name: String in LANDS:
		survey(name, {"wet": 0.5, "warm": 0.5, "river": 0.5, "coast": 0.0, "woods": 0.2, "hills": 0.0}.merged(LANDS[name], true))
	for world: String in worlds:
		law(int(world))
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

func law(world_seed: int) -> void:
	var world: WorldMapData = WorldMaker.build(world_seed)
	var steps: Array[int] = [0, 0, 0, 0, 0]
	var hides: int = 0
	for region: WorldMapData.Region in world.regions:
		var land: Dictionary = TroubledCountry.read(world, region.centroid, {}, Vector2i.ZERO)
		steps[mini(4, int(float(land["lawless"]) * 5.0))] += 1
		hides += 1 if land["hides"] != "" else 0
	print("[LAW] world %d: %d regions; lawlessness 0-20%%: %d, 20-40: %d, 40-60: %d, 60-80: %d, 80 and over: %d; somewhere to hide in %d" % [world_seed, world.regions.size(), steps[0], steps[1], steps[2], steps[3], steps[4], hides])
