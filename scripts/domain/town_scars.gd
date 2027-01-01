class_name TownScars
extends RefCounted

# What befell a town, for as long as it shows (docs/FAMILY_TO_WORLD.md, FW3). The world keeps a log of every town's hungry
# years, fevers and sacks (WorldTowns); here they become what a person would see walking through: the black shells of the
# first year, bare plots with the hearthstones still on them, houses in new timber among the old, doors nailed shut,
# fields gone to weed, and the burial ground, which stays longest.
#
# City.product_lines["scars"]: {"past": [{"kind", "day" (of the town's own count, before its first for what happened before it was
# the player's), "share" of its people it cost, "dead"}], "spots": [tiles of the old town where a house was lost]}. A town
# the player only looks round has the same, and is thrown away after. Nothing in play reads it.

const KEY: String = "scars"
const SHELL: String = "shell"
const BARE: String = "bare"
const RAW: String = "raw"
const SHUT: String = "shut"
const FALLOW: String = "fallow"
const GROWN: String = "grown"
const GRAVES: String = "graves"
# Which way it came from, in turns: what burned lies together, not sprinkled.
const FROM: String = "from"

# How much of a town goes for a given loss of people: a sack burns far more than it kills.
const SACK_LEAST: float = 0.22
const SACK_A_SHARE: float = 2.0
const SACK_MOST: float = 0.6
# In years: until the last shell is pulled down, until every plot is built on again, and how long new timber looks new.
const SHELLS_STAND: float = 3.5
const BUILT_AGAIN: float = 13.0
const TIMBER_GREYS: float = 6.0
const HUNGER_A_SHARE: float = 2.6
const HUNGER_MOST: float = 0.5
const HUNGER_SHOWS: float = 6.0
const FEVER_A_SHARE: float = 1.5
const FEVER_MOST: float = 0.25
const FEVER_SHOWS: float = 4.0
const GROWN_PART: float = 0.18
const GROWN_SHOWS: float = 4.0
const GRAVES_SHOW: float = 30.0
const DEAD_A_ROW: float = 30.0
const ROWS_MOST: int = 7

# What the world's log holds of one town, as the year `year` stands.
static func from_log(log: Array, id: int, year: int, people: float) -> Array:
	var past: Array = []
	for entry: Dictionary in log:
		if int(entry["town"]) != id or not str(entry["kind"]) in [WorldTowns.SACK, WorldTowns.HUNGER, WorldTowns.FEVER, WorldTowns.GREW] or year - int(entry["year"]) > int(GRAVES_SHOW):
			continue
		var lost: float = float(entry["people"]) if entry["kind"] != WorldTowns.GREW else 0.0
		past.append({"kind": str(entry["kind"]), "years": maxi(0, year - int(entry["year"])), "share": lost / maxf(1.0, people + lost), "dead": roundi(lost)})
	return past

static func note(city: City, past: Array) -> void:
	if past.is_empty():
		return
	city.product_lines[KEY] = {"past": past.map(func(one: Dictionary) -> Dictionary: return {"kind": one["kind"], "day": city.construction.day - int(float(one["years"]) * Calendar.DAYS_PER_YEAR), "share": one["share"], "dead": one["dead"]}), "spots": []}

static func get_past(city: City) -> Array:
	return (city.product_lines.get(KEY, {}) as Dictionary).get("past", [])

# What shows of it today, for one part of the town (`seed_value` tells them apart): the part of its homes in each state.
static func get_look(city: City, seed_value: int) -> Dictionary:
	var look: Dictionary = {SHELL: 0.0, BARE: 0.0, RAW: 0.0, SHUT: 0.0, FALLOW: 0.0, GROWN: 0.0, GRAVES: 0, FROM: 0.0}
	var shows: bool = false
	for one: Dictionary in get_past(city):
		var years: float = float(city.construction.day - int(one["day"])) / Calendar.DAYS_PER_YEAR
		var share: float = one["share"]
		# It didn't come down alike on every street.
		var luck: float = 0.7 + 0.6 * float(posmod(hash([seed_value, one["day"], one["kind"]]), 1000)) / 1000.0
		if years < 0.0 or years > GRAVES_SHOW:
			continue
		shows = true
		match str(one["kind"]):
			WorldTowns.SACK:
				var parts: Dictionary = get_burnt(years)
				var hit: float = clampf((SACK_LEAST + share * SACK_A_SHARE) * luck, 0.0, SACK_MOST)
				if hit * (float(parts[SHELL]) + float(parts[BARE])) > float(look[SHELL]) + float(look[BARE]):
					look[FROM] = snappedf(float(posmod(hash([seed_value, one["day"]]), 1000)) / 1000.0, 0.01)
				for part: String in parts:
					look[part] = maxf(look[part], hit * float(parts[part]))
			WorldTowns.HUNGER:
				var shut: float = minf(HUNGER_MOST, maxf(0.08, share * HUNGER_A_SHARE) * luck) * clampf(1.0 - years / HUNGER_SHOWS, 0.0, 1.0)
				look[SHUT] = maxf(look[SHUT], shut)
				look[FALLOW] = maxf(look[FALLOW], minf(0.8, shut * 1.6))
			WorldTowns.FEVER:
				look[SHUT] = maxf(look[SHUT], minf(FEVER_MOST, maxf(0.05, share * FEVER_A_SHARE) * luck) * clampf(1.0 - years / FEVER_SHOWS, 0.0, 1.0))
			WorldTowns.GREW:
				look[GROWN] = maxf(look[GROWN], GROWN_PART * luck * clampf(1.0 - years / GROWN_SHOWS, 0.0, 1.0))
		if int(one["dead"]) > 0:
			look[GRAVES] = mini(ROWS_MOST, int(look[GRAVES]) + ceili(float(one["dead"]) / DEAD_A_ROW))
	if not shows:
		return {}
	# Rounded, so a town is laid out again a few times a year and not each day.
	for part: String in [SHELL, BARE, RAW, SHUT, FALLOW, GROWN]:
		look[part] = snappedf(look[part], 0.02)
	return look

# Of what burned: {still a black shell, an empty plot, a house in new timber}. The rest is as it was before.
static func get_burnt(years: float) -> Dictionary:
	var shell: float = clampf(1.0 - maxf(0.0, years - 0.4) / (SHELLS_STAND - 0.4), 0.0, 1.0)
	var again: float = clampf((years - 0.5) / (BUILT_AGAIN - 0.5), 0.0, 1.0)
	var greyed: float = clampf((years - 0.5 - TIMBER_GREYS) / (BUILT_AGAIN - 0.5), 0.0, 1.0)
	return {SHELL: minf(shell, 1.0 - again), BARE: maxf(0.0, 1.0 - again - shell), RAW: again - greyed}

# What state a home stands in, by where it lies and a roll of its own. `away` is how far round from where the trouble came, 0 to
# 1. "" for one untouched.
static func get_state(look: Dictionary, away: float, luck: float, out: float) -> String:
	var lost: float = float(look[SHELL]) + float(look[BARE]) + float(look[RAW])
	if away < lost:
		var pick: float = luck * lost
		if pick < float(look[SHELL]):
			return SHELL
		return BARE if pick < float(look[SHELL]) + float(look[BARE]) else RAW
	if luck < float(look[SHUT]):
		return SHUT
	return RAW if out > 0.7 and luck > 1.0 - float(look[GROWN]) / 0.3 else ""

# The old town lost houses too: where, among the homes that stand there.
static func mark_old_town(city: City) -> void:
	if get_past(city).is_empty():
		return
	var homes: Array = city.buildings.filter(func(building: Building) -> bool: return building.is_house())
	var spots: Array = city.product_lines[KEY]["spots"]
	for one: Dictionary in get_past(city):
		if one["kind"] != WorldTowns.SACK:
			continue
		for _house: int in ceili(homes.size() * clampf(SACK_LEAST + float(one["share"]) * SACK_A_SHARE, 0.0, SACK_MOST) * 0.6):
			var beside: Building = homes[posmod(hash([city.founding_seed, one["day"], _house]), homes.size())]
			for step: int in 24:
				var at: Vector2i = beside.tile + Vector2i(posmod(hash([_house, step, "x"]), 7) - 3, posmod(hash([_house, step, "y"]), 7) - 3)
				if KeptCatch.is_open(city, at) and not spots.any(func(spot: Array) -> bool: return spot[0] == at.x and spot[1] == at.y):
					spots.append([at.x, at.y, int(one["day"])])
					break

# [{"at", "state"}] for the map: what stands on each of them now.
static func get_spots(city: City) -> Array:
	var found: Array = []
	for spot: Array in (city.product_lines.get(KEY, {}) as Dictionary).get("spots", []):
		var parts: Dictionary = get_burnt(float(city.construction.day - int(spot[2])) / Calendar.DAYS_PER_YEAR)
		var pick: float = float(posmod(hash([spot[0], spot[1]]), 1000)) / 1000.0
		var at: Vector2i = Vector2i(int(spot[0]), int(spot[1]))
		if not KeptCatch.is_open(city, at):
			continue
		if pick < float(parts[SHELL]):
			found.append({"at": at, "state": SHELL})
		elif pick < float(parts[SHELL]) + float(parts[BARE]):
			found.append({"at": at, "state": BARE})
	return found

# In words, what a person sees there, worst first: for the page beside it.
static func describe(city: City) -> Array[String]:
	var lines: Array[String] = []
	var look: Dictionary = get_look(city, 0)
	if look.is_empty():
		return lines
	if float(look[SHELL]) > 0.0:
		lines.append("Whole streets are black shells. The soldiers were here not long ago.")
	elif float(look[BARE]) > 0.0:
		lines.append("Hearthstones stand in the grass where houses were, and new timber beside them.")
	elif float(look[RAW]) > 0.0 and get_past(city).any(func(one: Dictionary) -> bool: return one["kind"] == WorldTowns.SACK):
		lines.append("Too many of its houses are of one age: it has been built again.")
	if float(look[SHUT]) >= 0.06:
		lines.append("Doors are nailed shut%s." % (", and fields have gone to weed" if float(look[FALLOW]) >= 0.1 else ""))
	if float(look[GROWN]) > 0.0:
		lines.append("New houses are going up at its edge.")
	if int(look[GRAVES]) > 0:
		lines.append("Its burial ground is %s." % ("larger than the town should need" if int(look[GRAVES]) >= 4 else "newly widened"))
	return lines
