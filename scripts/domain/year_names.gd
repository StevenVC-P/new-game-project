class_name YearNames
extends RefCounted

# What a town calls a year. Nobody in a village says "year four": they say the year of the fire. At each year's end the
# town settles on what it will remember the year by, out of what happened in it, and what it remembers depends on who it
# is: with the same two events in a year, a town of soldiers remembers the raid and a town of merchants the first wagons.
# A year in which nothing stands out has no name.
#
# Kept with the year's tale (YearTale, City.year_tale["past"]): {"name", "scene" (ScenePictures), "event", "weight"}.

# Whose hearts a kind of event is close to: families holding any of these remember it the more.
const WAR: Array[String] = ["martial", "defenders", "honor_bound", "daring", "proud"]
const FAITH: Array[String] = ["devout", "omen_watchers", "ancestral", "fatalistic", "traditionalist"]
const TRADE: Array[String] = ["coin_minded", "acquisitive", "cosmopolitan", "worldly", "road", "fair_dealers"]
const CRAFT: Array[String] = ["keepers_of_craft", "perfectionist", "forge_bench", "loom", "proud"]
const KIN: Array[String] = ["close_knit", "many_children", "charitable", "sharing", "clannish"]
const JOY: Array[String] = ["festive", "hopeful", "welcoming", "sharing"]
const ORDER: Array[String] = ["lawful", "self_governing", "hierarchical", "reformist", "egalitarian"]
const LAND: Array[String] = ["soil", "landholding", "rooted", "cautious", "thrifty"]

# {the start of an event's key in the chronicle: [weight, scene, hearts, its name, its name when a year already has it]}.
# The longest start that fits counts. No second name: the first is enough, and the event isn't named again.
const KINDS: Dictionary = {
	"fire_": [7.0, "fire", KIN, "the year of the fire", "the year it burned again"],
	"quake_": [8.5, "fire", KIN, "the year the ground shook", "the year it shook again"],
	"wave_": [9.0, "flood", FAITH, "the year of the great wave", "the year of another great wave"],
	"eruption_": [9.0, "fire", FAITH, "the year of the burning mountain", "the year the mountain burned again"],
	"ash_": [7.0, "fire", FAITH, "the year of the ash", "the year the ash came back"],
	"wildfire_": [5.5, "fire", LAND, "the year the woods burned", "the year the woods burned again"],
	"fever_": [7.5, "fever", FAITH, "the year of the fever", "the year the fever came back"],
	"held_": [9.0, "battle", WAR, "the year the town held", "the year it held again"],
	"rose_": [9.0, "battle", WAR, "the year the town rose", "the year it rose again"],
	"fell_": [9.5, "lost", WAR, "the year the army came", "the year the army came back"],
	"passed_to_": [9.5, "lost", WAR, "the year the soldiers rode in", "the year other soldiers rode in"],
	"nation_crushed_": [9.0, "lost", WAR, "the year of the beaten rising", "the year of another beaten rising"],
	"rising_crushed_": [9.0, "lost", WAR, "the year of the beaten rising", "the year of another beaten rising"],
	"sent_to_war_": [6.0, "battle", WAR, "the year they went to the war", "the year they went to war again"],
	"camp_burned_": [6.5, "battle", WAR, "the year the raiders' camp burned", "the year another camp burned"],
	"first_raid": [6.0, "raid", WAR, "the year of the raiders", ""],
	"raid_driven_off": [5.5, "raid", WAR, "the year the raiders ran", ""],
	"nation_": [10.0, "oath", ORDER, "the year the nation was founded", "the year it was founded anew"],
	"joined_": [7.0, "oath", ORDER, "the year the town took a crown", "the year it changed crowns"],
	"treaty_": [5.5, "oath", ORDER, "the year of the treaty", "the year of another treaty"],
	"law_": [4.5, "oath", ORDER, "the year of the law", ""],
	"law_struck_": [0.0, "", ORDER, "", ""],
	"law_keeper_": [0.0, "", ORDER, "", ""],
	"say_": [6.5, "oath", ORDER, "the year they settled who speaks", ""],
	"charter_known_": [6.5, "oath", ORDER, "the year their word was known", ""],
	"daughter_": [8.0, "leaving", KIN, "the year the wagons left", "the year more wagons left"],
	"crown_marriage_": [8.5, "wedding", KIN, "the year of the royal wedding", "the year of another royal wedding"],
	"feud_wedding_": [7.5, "wedding", KIN, "the year of the unlikely wedding", "the year of another unlikely wedding"],
	"new_family": [4.5, "wedding", KIN, "the year of the first wedding", ""],
	"feud_": [6.5, "feud", KIN, "the year of the feud", "the year of the new feud"],
	"feud_over_": [5.5, "feast", KIN, "the year the feud ended", "the year another feud ended"],
	"work_done_": [8.0, "building", CRAFT, "the year the great work was finished", "the year another great work was finished"],
	"quarter_": [6.0, "building", LAND, "the year the town outgrew itself", ""],
	"bars_": [7.5, "gates", ORDER, "the year of the barred gates", "the year the gates were barred again"],
	"bars_broken_": [8.5, "gates", ORDER, "the year the gates were broken", "the year the gates were broken again"],
	"bars_fed_": [6.0, "gates", ORDER, "the year bread opened the gates", ""],
	"seats_taken_": [8.0, "gates", ORDER, "the year the quarters took their seats", ""],
	"debt_taken_": [6.5, "gates", LAND, "the year they came for the debt", "the year they came for the debt again"],
	"first_wagon_train": [5.5, "wagons", TRADE, "the year of the first wagons", ""],
	"first_trade": [4.5, "wagons", TRADE, "the year of the first trade", ""],
	"stalls_": [5.0, "wagons", TRADE, "the year the market was settled", ""],
	"coin_first": [6.5, "coin", TRADE, "the year of the first coin", ""],
	"coin_doubted_": [6.5, "coin", TRADE, "the year of the thin coin", "the year the coin went thin again"],
	"coin_famed": [7.0, "coin", TRADE, "the year their coin was asked for", ""],
	"master_": [5.0, "craft", CRAFT, "the year the master came", "the year another master came"],
	"master_stays_": [5.0, "craft", CRAFT, "the year the master stayed", ""],
	"way_": [5.5, "craft", CRAFT, "the year strangers began to speak of them", ""],
	"way_lost_": [0.0, "", CRAFT, "", ""],
	"way_gone_": [6.0, "craft", CRAFT, "the year the old way of working died", "the year another old way died"],
	"age_": [7.0, "craft", CRAFT, "the year the new ways took hold", "the year newer ways took hold"],
	"age_over_": [5.0, "craft", FAITH, "the year the old skill was gone", ""],
	"feast_": [3.5, "feast", JOY, "the year of the feast", ""],
	"first_winter": [5.0, "snow", LAND, "the first winter", ""],
	"stage_2": [6.0, "stage_2", LAND, "the year it became a village", ""],
	"stage_3": [8.0, "stage_3", TRADE, "the year it became a market town", ""],
	"stage_4": [9.0, "stage_4", ORDER, "the year it became a city", ""],
	"stage_5": [10.0, "stage_5", ORDER, "the year it became a great city", ""],
}
# The weather's events all have one kind of key; what it was is in their words (TownWeather.NAMES).
const WEATHER: Dictionary = {
	TownWeather.DROUGHT: [6.0, "drought", FAITH, "the dry year", "the second dry year"],
	TownWeather.WET_SUMMER: [6.0, "flood", FAITH, "the drowned year", "the second drowned year"],
	TownWeather.FLOOD: [6.0, "flood", LAND, "the year the river rose", "the year the river rose again"],
	TownWeather.STORMS: [5.5, "flood", FAITH, "the year of the storms", "the year the storms came back"],
	TownWeather.HARD_WINTER: [6.0, "snow", FAITH, "the hard winter", "the other hard winter"],
	TownWeather.LATE_FROST: [5.0, "snow", LAND, "the year of the late frost", ""],
	TownWeather.GOLDEN_AUTUMN: [4.5, "feast", JOY, "the golden year", ""],
}
# People lost to hunger or cold, for each in a hundred of the town, on top of a base. Nothing else has to have happened.
const HUNGER: Array = [5.5, "hunger", KIN, "the hungry year", "the year the hunger came back"]
const HUNGER_EACH: float = 0.5
# At most this much heavier, when every family holds an event close.
const CLOSE_TO_HEART: float = 0.6
# Lighter than this, nobody names the year for it.
const LEAST: float = 4.8

# The year that began on day `from`, by what is on record of it and how many hunger and cold took; {} for a year like others.
static func name_year(city: City, from: int, died: int, people: int, used: Array) -> Dictionary:
	var hearts: Dictionary = {}
	var best: Dictionary = {}
	var found: Array = RealmTelling.get_events(city).filter(func(event: Dictionary) -> bool: return int(event["day"]) >= from and int(event["day"]) < city.construction.day).map(func(event: Dictionary) -> Array: return [find_kind(event), str(event["text"]), 0.0])
	if died > 0:
		found.append([HUNGER, "Hunger and cold took %d" % died, HUNGER_EACH * 100.0 * died / maxf(1.0, people)])
	for one: Array in found:
		var kind: Array = one[0]
		if kind.is_empty():
			continue
		var name: String = str(kind[3]) if not used.has(kind[3]) else str(kind[4])
		var weight: float = (float(kind[0]) + float(one[2])) * (1.0 + CLOSE_TO_HEART * get_part_holding(city, kind[2], hearts))
		if name != "" and not used.has(name) and weight >= LEAST and weight > float(best.get("weight", 0.0)):
			best = {"name": name, "scene": kind[1], "event": RealmTelling.end(one[1]), "weight": snappedf(weight, 0.01)}
	return best

static func find_kind(event: Dictionary) -> Array:
	var key: String = event["key"]
	if key.begins_with("weather_") and not key.begins_with("weather_answer_"):
		var sort: Variant = TownWeather.NAMES.find_key(str(event["text"]))
		return WEATHER.get(sort, [])
	var longest: String = ""
	for start: String in KINDS:
		if key.begins_with(start) and start.length() > longest.length():
			longest = start
	return KINDS.get(longest, [])

# The part of the town's families who hold any of these values.
static func get_part_holding(city: City, values: Array, known: Dictionary) -> float:
	var key: int = hash(values)
	if not known.has(key):
		var holding: int = 0
		for household: Household in city.households:
			for category: String in household.values:
				if (household.values[category] as Array).any(func(value: String) -> bool: return values.has(value)):
					holding += 1
					break
		known[key] = float(holding) / maxf(1.0, city.households.size())
	return known[key]

# The picture that goes with it (ScenePictures): a year's own, or the size the town reached in it.
static func get_scene(called: Dictionary) -> String:
	var scene: String = str(called.get("scene", ""))
	return scene if scene.begins_with("stage_") or scene == "" else "year_" + scene

# The names already given, so no two years are called the same.
static func get_used(city: City) -> Array:
	return (city.year_tale.get("past", []) as Array).map(func(entry: Dictionary) -> String: return str((entry.get("called", {}) as Dictionary).get("name", ""))).filter(func(name: String) -> bool: return name != "")

# "in the year of the fire" for a day in a year with a name, else "".
static func tell_when(city: City, day: int) -> String:
	var year: int = day / Calendar.DAYS_PER_YEAR + 1
	for entry: Dictionary in city.year_tale.get("past", []):
		if int(entry["year"]) == year and entry.has("called"):
			return "in " + str(entry["called"]["name"])
	return ""

# For the town's telling: the years people still speak of, in their order.
static func get_remembered(city: City, most: int) -> Array:
	var named: Array = (city.year_tale.get("past", []) as Array).filter(func(entry: Dictionary) -> bool: return entry.has("called"))
	if named.is_empty():
		return []
	named.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return [-float(a["called"]["weight"]), int(a["year"])] < [-float(b["called"]["weight"]), int(b["year"])])
	named = named.slice(0, most)
	named.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["year"]) < int(b["year"]))
	return ["Nobody there counts the years. They say: %s." % ", ".join(named.map(func(entry: Dictionary) -> String: return str(entry["called"]["name"])))]
