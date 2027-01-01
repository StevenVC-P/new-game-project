extends RefCounted

# What a town has become, for telling towns apart (docs/DEFINITION_OF_DONE.md, lines 4 and 13; read by
# scripts/dev/tell_towns_apart.py). "rules" is what its leader set and is kept apart from the rest, so that a town can be
# judged by its people and its story alone: a leader's own settings would give the leader away.

# Events that matter this much in the realm's telling are a town's main ones.
const MAIN_EVENT: float = 5.0
# What an event was, where one kind covers several: a hall for the dead isn't a hall for song, nor a drought a flood. Told by
# the part of its key that isn't a number, or by its words, where those name no one.
const TOLD_BY_KEY: Array[String] = ["hall_", "hall_closed_", "hall_age_", "work_done_", "law_", "law_struck_", "law_keeper_", "tradition_", "charter_known_", "right_", "way_old_", "way_gone_", "belief_", "belief_lost_"]
const TOLD_BY_WORDS: Array[String] = ["weather_", "tenure_", "tenure_limit_", "stalls_", "mood_", "demand_", "honours_"]

static func read(towns: Array[City]) -> Dictionary:
	var town: City = towns[0]
	var whole: Dictionary = TownDemographics.read(town)
	var families: float = maxf(1.0, float(whole["families"]))
	var standing: Array = whole["standing"]
	var events: Array = []
	for entry: Dictionary in RealmTelling.get_events(town):
		var kind: String = RealmTelling.get_kind(entry["key"])
		if float(RealmTelling.WEIGHTS.get(kind, 0.0)) >= MAIN_EVENT and int(entry["day"]) > 0:
			events.append("%s%s@%d" % [kind, get_detail(kind, entry), int(entry["day"]) / Calendar.DAYS_PER_YEAR])
	return {
		"alive": not town.households.is_empty(),
		"size": {
			"people": log(1.0 + float(whole["people"])),
			"towns": float(towns.size()),
			"food_days": minf(720.0, town.get_food_days_stored()) / 100.0,
			"wood": float(int(town.resources["wood"])) / families / 10.0,
			"tools": float(int(town.resources["tools"])) / families,
			"trust": town.households.reduce(func(sum: float, h: Household) -> float: return sum + h.trust, 0.0) / maxf(1.0, town.households.size()),
			"common": get_common_part(town),
			"uneven": get_unevenness(town),
			"idle": float(whole["idle"]) / families,
			"settled": float(standing[1]) / families,
			"prosperous": float(standing[2]) / families,
			"left": float(int(town.resources.get("departed_households", 0))) / families,
			"trades": float((whole["work"] as Dictionary).size()),
			"own_crown": 1.0 if OwnNation.is_ruled(town) else 0.0,
		},
		"work": share(whole["work"]),
		"life": (TownLife.get_state(town).get("town", {}) as Dictionary).duplicate(),
		"harsh": TownLife.is_harsh(town),
		"values": whole["values"].keys().reduce(func(made: Dictionary, value: String) -> Dictionary:
			made[value] = snappedf(float(whole["values"][value]) / families, 0.001)
			return made, {}),
		"events": events,
		"rules": {
			"release": TownRelease.get_release(town),
			"compact": TownCompact.get_rate(town, "food") if TownCompact.is_set(town) else 0.0,
			"wisdoms": Array(town.social.wisdoms),
			"laws": TownLaws.get_book(town).map(func(law: Dictionary) -> String: return str(law["id"])),
			"charter": TownCharter.get_aims(town).map(func(aim: Dictionary) -> String: return str(aim["id"])),
		},
	}

static func get_detail(kind: String, entry: Dictionary) -> String:
	if kind == "way_":
		return ":" + str(entry["text"]).get_slice(", for ", 1)
	if kind == "feud_":
		return ":" + str(entry["text"]).get_slice(", over ", 1)
	if TOLD_BY_WORDS.has(kind):
		return ":" + str(entry["text"])
	if TOLD_BY_KEY.has(kind):
		return ":" + "_".join(Array(str(entry["key"]).trim_prefix(kind).split("_")).filter(func(part: String) -> bool: return not part.is_valid_int()))
	return ""

static func share(table: Dictionary) -> Dictionary:
	var all: float = 0.0
	for key: String in table:
		all += float(table[key])
	var made: Dictionary = {}
	for key: String in table:
		made[key] = snappedf(float(table[key]) / maxf(1.0, all), 0.001)
	return made

const STORED: Array[String] = ["food", "wood", "tools"]

# How much of what is in the store is everyone's.
static func get_common_part(town: City) -> float:
	var common: float = 0.0
	var all: float = 0.0
	for good: String in STORED:
		var held: float = float(int(town.resources.get(good, 0)))
		if held > 0.0:
			common += float(TownLedger.get_community(town, good)) / held
			all += 1.0
	return common / all if all > 0.0 else 0.0

# How unevenly families hold goods, 0 (alike) to 1 (one holds all).
static func get_unevenness(town: City) -> float:
	var held: Array = town.households.map(func(household: Household) -> float:
		return float(household.larder) + STORED.reduce(func(sum: float, good: String) -> float: return sum + float(TownLedger.get_share(household, good)) * (5.0 if good == "tools" else 1.0), 0.0))
	held.sort()
	var all: float = held.reduce(func(sum: float, one: float) -> float: return sum + one, 0.0)
	var uneven: float = 0.0
	for index: int in held.size():
		uneven += (2.0 * (index + 1) - held.size() - 1.0) * float(held[index])
	return uneven / (held.size() * all) if all > 0.0 else 0.0
