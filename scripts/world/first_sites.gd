class_name FirstSites
extends RefCounted

# Three good places to found a town, flagged on the regional map with what each is good for. A new player's country opens
# on a thousand dots a town could stand on, with nothing to say which are kind; anyone who can read the land may still
# choose any of them. Worked out a little a frame as the map is looked at, and again when the player has moved on
# from the land they lie on.
# Reads the land only: it takes nothing from the game's chances (main.rng) and changes nothing.

# What a place may be good for, in the order it is told, each with how it is scored (get_score).
const KINDS: Array[String] = ["water", "fields", "works"]
const NAMES: Dictionary = {"water": "By the water", "fields": "On good soil", "works": "Timber and stone"}
const LOOKS_FOR: Dictionary = {
	"water": "Fish, reeds and clay, and fields that drink.",
	"fields": "The easiest place to feed many.",
	"works": "Much to build with, and to sell.",
}
# Tiles each way from the middle of the view that are looked over, and every how many of them.
const REACH: Vector2i = Vector2i(34, 24)
const EVERY: int = 3
const APART: float = 7.0
const LOOKED_AT_A_FRAME: int = 4
const SURVEYS_EACH: int = 6
# A place that would burn its woods sooner than this is not one to send a stranger to.
const FIREWOOD_LEAST: float = 12.0

var land_seen: Array = []
# {"kind", "tile", "global", "why"} for each place found.
var found: Array[Dictionary] = []
var to_look_at: Array[Vector2i] = []
var looked: Array[Dictionary] = []
var kinds_left: Array[String] = []
var tries: int = 0

# One frame's work. True when there is something new to show.
func step(main: Node2D) -> bool:
	var land: Array = [main.neighbourhood_origin, main.region_founding_sites.size()]
	if land != land_seen:
		if not stay_flagged(main, land):
			begin(main, land)
		return true
	if not to_look_at.is_empty():
		for look in range(mini(LOOKED_AT_A_FRAME, to_look_at.size())):
			var tile: Vector2i = to_look_at.pop_back()
			looked.append({"tile": tile, "profile": SettlementSiteProfile.analyze(Vector2(tile), main.tiles, main.CITY_RESOURCE_RANGE)})
		return false
	return not kinds_left.is_empty() and survey_next(main)

# Going to look at one place shifts the land in reach, and the others must still be there to compare it with: the same
# three stay as long as they are all on the land in reach.
func stay_flagged(main: Node2D, land: Array) -> bool:
	if found.is_empty() or not to_look_at.is_empty() or not kinds_left.is_empty():
		return false
	var moved: Array = found.map(func(place: Dictionary) -> Vector2i: return main.global_to_local_tile(place["global"]))
	if not moved.all(func(tile: Vector2i) -> bool: return main.is_inside_map(tile.x, tile.y)):
		return false
	land_seen = land
	for index in range(found.size()):
		found[index]["tile"] = moved[index]
	return true

func begin(main: Node2D, land: Array) -> void:
	land_seen = land
	found.clear()
	looked.clear()
	to_look_at.clear()
	kinds_left = KINDS.duplicate()
	tries = 0
	var middle: Vector2i = main.global_to_local_tile(Vector2i(main.region_map_view.camera_global_tile().floor()))
	for site: Vector2i in main.region_founding_sites:
		if site.x % EVERY == 0 and site.y % EVERY == 0 and absi(site.x - middle.x) <= REACH.x and absi(site.y - middle.y) <= REACH.y:
			to_look_at.append(site)

# The likeliest place left for the next kind, looked over as the founding window would.
func survey_next(main: Node2D) -> bool:
	var kind: String = kinds_left[0]
	var best: Dictionary = {}
	for place: Dictionary in looked:
		if not is_apart(place["tile"]) or place.has("refused"):
			continue
		if best.is_empty() or get_score(place["profile"], kind) > get_score(best["profile"], kind):
			best = place
	if best.is_empty() or get_score(best["profile"], kind) <= 0.0 or tries >= SURVEYS_EACH:
		next_kind()
		return kinds_left.is_empty()
	tries += 1
	var profile: SettlementSiteProfile = main.analyze_site(best["tile"])
	var read: Dictionary = SiteSurvey.get_assessment(main.make_town_map(best["tile"], profile), profile)
	if SiteSurvey.is_deadly(read) or (float(read["fuel_years"]) >= 0.0 and float(read["fuel_years"]) < FIREWOOD_LEAST):
		best["refused"] = true
		return false
	found.append({"kind": kind, "tile": best["tile"], "global": main.local_to_global_tile(best["tile"]), "why": describe(read, kind)})
	next_kind()
	return true

func is_looking() -> bool:
	return not to_look_at.is_empty() or not kinds_left.is_empty() or land_seen.is_empty() or int(land_seen[1]) == 0

func next_kind() -> void:
	kinds_left.pop_front()
	tries = 0

func is_apart(tile: Vector2i) -> bool:
	return found.all(func(place: Dictionary) -> bool: return Vector2(tile).distance_to(Vector2(place["tile"])) >= APART)

static func get_score(profile: SettlementSiteProfile, kind: String) -> float:
	match kind:
		"water":
			return 0.0 if profile.nearest_river_distance < 0 else minf(profile.river_influence, 0.25) * 2.0 + profile.fertility + minf(profile.forest_density, 0.2)
		"fields":
			return profile.fertility * 2.0 + profile.openness * 0.5 + minf(profile.forest_density, 0.2)
	var rock: float = minf(profile.stone_access, 0.06) + minf(profile.iron_access, 0.04)
	return 0.0 if rock <= 0.0 else rock * 6.0 + minf(profile.forest_density, 0.35) + profile.fertility * 0.5

static func describe(read: Dictionary, kind: String) -> String:
	var years: float = float(read["fuel_years"])
	var wood: String = "firewood to last" if years < 0.0 or years >= 30.0 else "firewood for %d years" % roundi(years)
	return "%s Food in reach for about %d people, and %s." % [LOOKS_FOR[kind], roundi(float(read["people_fed_near"])), wood]
