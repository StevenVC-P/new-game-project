class_name WorldAges
extends RefCounted

# How far each crown has come, and by whom (docs/AGES.md; owner, 2026-12-30: "Kingdoms should be able to advance in multiple
# directions, but how it comes about comes back to those leading families and the towns/cities they live in").
#
# There are four ways to come on: making, trading, arms and learning. No crown chooses one and nothing is researched. What is
# known lives in towns. Each town of the world has a house that leads it, and the house leans to one way, by its people's
# beliefs, its land and what the town has lived through. Its town comes on in that way while the house lasts, as far as a
# town of its size can, and slips back when the house is gone and no one keeps it up. Knowledge goes by road: a town
# learns from a neighbour that knows more, best from one under its own crown, and not from one its crown is fighting.
#
# What a crown's people know, taken together, is the crown's. When it passes a rung the crown enters an age, named for the
# way it is furthest in, and the house and town that did the most for it are told of. It can fall back out of it.
# The player's towns count in their crown's like any other, with their own houses (TownAges). They are small beside a kingdom,
# so what they do reaches further by the road: a town they trade with learns from them what it knows less of, others learn
# it from that town, and the player's family is named for it (a town's "shown").
#
# Not saved, as WorldTowns isn't: worked out by WorldWars.replay from the world and the facts the player's towns keep in
# their front: "ages" (the year they began: before it nothing here moves the world, so an older game keeps its history) and
# "taught" ({"year:kingdom (-1: none):town:place": {"people", "knows" {way: how far}, "houses" {way: name}, "met" [towns it dealt with]}}).
# In the replay, on a town: "knows" {way: 0 to about 3.2}, "roots" (the same, over generations), "house" {"name", "way", "until", "strength"} "drums" (how lately it
# knew war) and "shown" {way: {"town", "house", "until"}}, what it had from a town of the player's. On the state: "ages" {kingdom: {"knows", "rungs" {way: 0-3}, "way" ("" before its first age), "since", "by" {way: {"town", "house"}}}}.

const MAKING: String = "making"
const TRADING: String = "trading"
const ARMS: String = "arms"
const LEARNING: String = "learning"
const WAYS: Array[String] = [MAKING, TRADING, ARMS, LEARNING]
const WAY_NAMES: Dictionary = {MAKING: "Making", TRADING: "Trading", ARMS: "Arms", LEARNING: "Learning"}
# What an age is called, by the way that led to it and how far it has gone.
const NAMES: Dictionary = {
	MAKING: ["the age of workshops", "the age of guilds", "the age of great works"],
	TRADING: ["the age of fairs", "the age of merchants", "the age of far markets"],
	ARMS: ["the age of watchtowers", "the age of castles", "the age of standing armies"],
	LEARNING: ["the age of written law", "the age of schools", "the age of scholars"],
}
const FIRST: String = "the time of first hearths"
# The values that lean a house to each way.
const LEANS: Dictionary = {
	MAKING: ["keepers_of_craft", "forge_bench", "loom", "perfectionist", "stone", "deep_earth", "industrious"],
	TRADING: ["coin_minded", "acquisitive", "cosmopolitan", "road", "lavish", "worldly", "fair_dealers"],
	ARMS: ["martial", "conquerors", "defenders", "shield", "honor_bound", "strongest_line", "daring"],
	LEARNING: ["lawful", "devout", "self_governing", "egalitarian", "reformist", "elder_reverence", "ancestral"],
}

const ENTERED: String = "age"
const LEFT: String = "age_over"
const TAUGHT: String = "taught"
const SINCE: String = "ages"

static func is_on(state: Dictionary) -> bool:
	return (state["facts"] as Dictionary).has(SINCE)

# Whether ages move the world yet.
static func is_felt(state: Dictionary, year: int) -> bool:
	return is_on(state) and year >= int(state["facts"][SINCE])

# --- What a town can come to ----------------------------------------------------------------------------------------

# How far a place of so many people can come by itself: a hamlet hardly at all, a city as far as anyone.
static func get_reach(people: float) -> float:
	return clampf(log(maxf(1.0, people / EconomyBalance.AGE_LEAST_PEOPLE)) / log(10.0) * EconomyBalance.AGE_BY_SIZE, 0.0, EconomyBalance.AGE_MOST)

# Where a way settles with so much practice (0-1) and a house of such strength (0-1) leading in it.
# `roots`: what the generations before left, which the living build on.
static func get_target(people: float, practice: float, house: float, roots: float) -> float:
	return get_reach(people) * (EconomyBalance.AGE_UNPRACTISED + EconomyBalance.AGE_PRACTISED * clampf(practice, 0.0, 1.0) + EconomyBalance.AGE_HOUSE * house) + EconomyBalance.AGE_ROOTS * roots

# What is known for long enough becomes what everyone's grandparents knew. As slow to go.
static func take_root(roots: float, how_far: float, years: float = 1.0) -> float:
	return roots + (how_far - roots) * EconomyBalance.AGE_ROOTS_GROW * years

# A year's move toward it. It is learned faster than it is lost.
static func move(from: float, to: float, years: float = 1.0) -> float:
	return clampf(from + (to - from) * (EconomyBalance.AGE_LEARNS if to > from else EconomyBalance.AGE_FORGETS) * years, 0.0, EconomyBalance.AGE_MOST)

static func get_rung(how_far: float, held: int = 0) -> int:
	var rung: int = 0
	for index: int in EconomyBalance.AGE_RUNGS.size():
		# One already entered isn't over the first bad year.
		if how_far >= float(EconomyBalance.AGE_RUNGS[index]) - (EconomyBalance.AGE_HOLDS if index < held else 0.0):
			rung = index + 1
	return rung

static func name_age(way: String, rung: int) -> String:
	return FIRST if way == "" or rung <= 0 else str(NAMES[way][mini(rung, 3) - 1])

# --- The world's year (WorldTowns.live_year) ------------------------------------------------------------------------

static func live_year(world: WorldMapData, state: Dictionary, links: Dictionary, crowns: Dictionary, fought: Dictionary, year: int) -> void:
	if not is_on(state):
		return
	var towns: Dictionary = state["towns"]
	var starting: bool = not state.has("ages")
	var before: Dictionary = {}
	for id: int in towns:
		before[id] = (towns[id].get("knows", {}) as Dictionary).duplicate()
	var shown: Dictionary = get_shown(state, year)
	for id: int in towns:
		var town: Dictionary = towns[id]
		if int(town["empty"]) >= 0 or town.has("lived"):
			continue
		var war: float = maxf(float(fought.get(int(town["region"]), 0.0)), 0.3 if (state["foes"] as Dictionary).has(crowns[id]) else 0.0)
		town["drums"] = minf(1.0, float(town.get("drums", 0.0)) * 0.9 + war * 0.4)
		lead(world, town, id, year, float(fought.get(int(town["region"]), 0.0)))
		var is_first: bool = not town.has("knows")
		var knows: Dictionary = town.get_or_add("knows", {})
		var roots: Dictionary = town.get_or_add("roots", {})
		var helped: float = 1.0 + EconomyBalance.AGE_LEARNING_HELPS * float((before[id] as Dictionary).get(LEARNING, 0.0))
		var targets: Dictionary = {}
		for way: String in WAYS:
			targets[way] = get_target(float(town["people"]), get_practice(town, way) * helped, float(town["house"]["strength"]) if town["house"]["way"] == way else 0.0, float(roots.get(way, 0.0)))
		var foe: int = int((state["foes"] as Dictionary).get(crowns[id], -2))
		for other: int in links[id] if not is_first else {}:
			var there: Dictionary = before.get(other, {})
			if there.is_empty() or foe == int(crowns[other]):
				continue
			var ease: float = float(links[id][other]) * (EconomyBalance.AGE_FROM_OWN if crowns[other] == crowns[id] else EconomyBalance.AGE_FROM_OTHERS)
			for way: String in WAYS:
				if float(there[way]) > float(targets[way]):
					targets[way] = lerpf(targets[way], there[way], ease)
		for part: Dictionary in shown.get(id, []) if not is_first else []:
			learn_from(town, part, targets, foe, year)
		for way: String in WAYS:
			knows[way] = move(float(knows[way]), targets[way]) if not is_first else float(targets[way])
			if way != ARMS and fought.has(int(town["region"])):
				knows[way] = float(knows[way]) * EconomyBalance.AGE_SACKED
			roots[way] = take_root(float(roots.get(way, 0.0)), knows[way])
	reckon(world, state, crowns, year, starting)

# {world town: [what a town of the player's that dealt with it knows]} in a year.
static func get_shown(state: Dictionary, year: int) -> Dictionary:
	var shown: Dictionary = {}
	var taught: Dictionary = state["facts"].get(TAUGHT, {})
	var keys: Array = taught.keys().filter(func(key: String) -> bool: return int(key.get_slice(":", 0)) == year)
	keys.sort()
	for key: String in keys:
		for id: int in taught[key].get("met", []):
			(shown.get_or_add(id, []) as Array).append({"crown": int(key.get_slice(":", 1)), "town": key.get_slice(":", 2), "knows": taught[key]["knows"], "houses": taught[key]["houses"]})
	return shown

# A town learns from one of the player's what that one knows better, and remembers whose it was for a generation.
static func learn_from(town: Dictionary, part: Dictionary, targets: Dictionary, foe: int, year: int) -> void:
	if int(part["crown"]) >= 0 and int(part["crown"]) == foe:
		return
	for way: String in WAYS:
		var far: float = float(part["knows"].get(way, 0.0))
		if far <= float(town["knows"][way]) or far <= float(targets[way]):
			continue
		targets[way] = lerpf(targets[way], far, EconomyBalance.AGE_SHOWS)
		if part["houses"].has(way):
			(town.get_or_add("shown", {}) as Dictionary)[way] = {"town": part["town"], "house": part["houses"][way], "until": year + EconomyBalance.AGE_SHOWN_YEARS}

# Whose doing each way is in a town: its own house's, or a family's of the player's that it had it from. {way: {"town", "house"}}
static func get_makers(town: Dictionary, year: int) -> Dictionary:
	var makers: Dictionary = {town["house"]["way"]: {"town": str(town["name"]), "house": town["house"]["name"]}}
	for way: String in town.get("shown", {}):
		if int(town["shown"][way]["until"]) > year:
			makers[way] = {"town": town["shown"][way]["town"], "house": town["shown"][way]["house"]}
	return makers

# How much a town does of each, 0-1.
static func get_practice(town: Dictionary, way: String) -> float:
	match way:
		MAKING: return float(town["craft"]) / 0.9
		TRADING: return 0.07 * float(town.get("partners", 0)) + (0.2 if town["port"] else 0.0)
		ARMS: return 0.1 + float(town["drums"])
	# Learning is kept where there has been bread and quiet.
	return clampf(0.5 - float(town["drums"]) * 0.4, 0.0, 1.0) * clampf(float(town["food"]), 0.0, 1.0)

# The house that leads a town: it lasts some generations, less in war and hunger, and its heirs mostly go its way.
static func lead(world: WorldMapData, town: Dictionary, id: int, year: int, fought: float) -> void:
	var house: Dictionary = town.get("house", {})
	var is_shaken: bool = fought > 0.0 or float(town["food"]) < 0.9
	if not house.is_empty() and year < int(house["until"]) and not is_shaken:
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([world.world_seed, id, year, "leading house"])
	if not house.is_empty() and year < int(house["until"]) and rng.randf() >= EconomyBalance.AGE_HOUSE_FALLS:
		return
	var weights: Dictionary = {}
	var total: float = 0.0
	var held: Array = []
	for people: int in town["folk"]:
		if float(town["folk"][people]) >= 0.3:
			held.append_array(WorldPeoples.get_people(world, people).get("values", []))
	for way: String in WAYS:
		weights[way] = 0.5 + get_practice(town, way) + EconomyBalance.AGE_LEAN * held.filter(func(value: String) -> bool: return (LEANS[way] as Array).has(value)).size() + (EconomyBalance.AGE_SAME_WAY if house.get("way", "") == way else 0.0)
		total += float(weights[way])
	var pick: float = rng.randf() * total
	var chosen: String = LEARNING
	for way: String in WAYS:
		pick -= float(weights[way])
		if pick < 0.0:
			chosen = way
			break
	var span: Array = EconomyBalance.AGE_HOUSE_YEARS
	town["house"] = {"name": FamilyNames.LINEAGES[rng.randi_range(0, FamilyNames.LINEAGES.size() - 1)], "way": chosen, "until": year + (rng.randi_range(5, span[1]) if house.is_empty() else rng.randi_range(span[0], span[1])), "strength": rng.randf_range(0.35, 1.0)}

# What each crown's people know between them, whose doing it is, and whether that is a new age.
static func reckon(world: WorldMapData, state: Dictionary, crowns: Dictionary, year: int, starting: bool) -> void:
	var sums: Dictionary = {}
	var add: Callable = func(crown: int, people: float, knows: Dictionary, makers: Dictionary) -> void:
		if crown < 0 or people <= 0.0:
			return
		var sum: Dictionary = sums.get_or_add(crown, {"people": 0.0, "knows": {}, "by": {}, "most": {}})
		var weight: float = pow(people, EconomyBalance.AGE_WEIGHT)
		sum["people"] = float(sum["people"]) + weight
		for way: String in WAYS:
			var part: float = weight * float(knows.get(way, 0.0))
			sum["knows"][way] = float(sum["knows"].get(way, 0.0)) + part
			# A house of that way before a larger town with none.
			if makers.has(way) and part > float(sum["most"].get(way, 0.0)):
				sum["most"][way] = part
				sum["by"][way] = makers[way]
	for id: int in state["towns"]:
		var town: Dictionary = state["towns"][id]
		if int(town["empty"]) < 0 and not town.has("lived") and town.has("knows"):
			add.call(int(crowns[id]), float(town["people"]), town["knows"], get_makers(town, year))
	var taught: Dictionary = state["facts"].get(TAUGHT, {})
	var told: Array = taught.keys()
	told.sort()
	for key: String in told:
		if int(key.get_slice(":", 0)) == year:
			var makers: Dictionary = {}
			for way: String in taught[key]["houses"]:
				makers[way] = {"town": key.get_slice(":", 2), "house": taught[key]["houses"][way]}
			add.call(int(key.get_slice(":", 1)), float(taught[key]["people"]), taught[key]["knows"], makers)
	var ages: Dictionary = state.get_or_add("ages", {})
	for crown: int in sums:
		var is_new: bool = not ages.has(crown)
		var age: Dictionary = ages.get_or_add(crown, {"knows": {}, "rungs": {}, "way": "", "since": year, "by": {}})
		age["by"] = sums[crown]["by"]
		for way: String in WAYS:
			age["knows"][way] = snappedf(float(sums[crown]["knows"][way]) / float(sums[crown]["people"]), 0.001)
			var held: int = int(age["rungs"].get(way, 0))
			age["rungs"][way] = get_rung(age["knows"][way], held)
		# Nothing is told of the years before ages counted: an older game has already had their news.
		turn_age(state, crown, age, year, starting or is_new or not is_felt(state, year))

# The age is named for the way it is furthest in, and keeps its name until another way has gone a rung, or
# AGE_APART, further.
static func turn_age(state: Dictionary, crown: int, age: Dictionary, year: int, quietly: bool) -> void:
	var was: String = age["way"]
	var was_rung: int = int(age.get("rung", 0))
	var best: String = was if was != "" else MAKING
	for way: String in WAYS:
		var ahead: float = float(age["knows"][way]) - float(age["knows"][best])
		if int(age["rungs"][way]) > int(age["rungs"][best]) or (int(age["rungs"][way]) == int(age["rungs"][best]) and ahead > (0.0 if was == "" else EconomyBalance.AGE_APART)):
			best = way
	var rung: int = int(age["rungs"][best])
	age["way"] = best if rung > 0 else ""
	age["rung"] = rung
	if age["way"] == was and rung == was_rung:
		return
	age["since"] = year
	if quietly:
		return
	var by: Dictionary = (age["by"] as Dictionary).get(best, {})
	state["log"].append({"year": year, "kind": ENTERED if rung >= was_rung else LEFT, "by": crown, "from": -1, "region": -1, "attacker": crown, "way": age["way"], "rung": rung, "was": name_age(was, was_rung), "town": by.get("town", ""), "house": by.get("house", "")})

# --- What it does in the world --------------------------------------------------------------------------------------

static func get_knows(state: Dictionary, crown: int, way: String) -> float:
	return float((((state.get("ages", {}) as Dictionary).get(crown, {}) as Dictionary).get("knows", {}) as Dictionary).get(way, 0.0))

# How much harder a crown's soldiers fight for what it knows of war (WorldWars.get_strength).
static func get_might(state: Dictionary, crown: int, year: int) -> float:
	return 1.0 + EconomyBalance.AGE_MIGHT * get_knows(state, crown, ARMS) if is_felt(state, year) else 1.0

# How much more a town's land and trades feed for what it knows of making (WorldTowns.live_year).
static func get_yield(state: Dictionary, town: Dictionary, year: int) -> float:
	return 1.0 + EconomyBalance.AGE_YIELD * float((town.get("knows", {}) as Dictionary).get(MAKING, 0.0)) if is_felt(state, year) else 1.0

# --- What is said of it ----------------------------------------------------------------------------------------------

static func get_age(state: Dictionary, crown: int) -> Dictionary:
	return (state.get("ages", {}) as Dictionary).get(crown, {})

static func name_of(age: Dictionary) -> String:
	return name_age(str(age.get("way", "")), int(age.get("rung", 0)))

# "the house of Harrow in Quillport", "" when no house leads that way.
static func name_makers(by: Dictionary) -> String:
	return "the house of %s in %s" % [by["house"], by["town"]] if not by.is_empty() else ""

# A crown, for the world map's panel.
static func get_lines(state: Dictionary, crown: int) -> Array[String]:
	var age: Dictionary = get_age(state, crown)
	if age.is_empty():
		return []
	var way: String = age["way"]
	var makers: String = name_makers((age["by"] as Dictionary).get(way, {}))
	var lines: Array[String] = ["In %s%s." % [name_of(age), ", through " + makers if makers != "" else ""]]
	var others: Array = WAYS.filter(func(other: String) -> bool: return other != way and int(age["rungs"][other]) > 0).map(func(other: String) -> String: return str(WAY_NAMES[other]).to_lower())
	if not others.is_empty():
		lines.append("It has also come some way in %s." % " and ".join(others))
	return lines

# A settlement, for the same panel: who leads it, and how it stands beside its crown.
static func get_town_lines(state: Dictionary, town: Dictionary, crown: int) -> Array[String]:
	if not town.has("house") or int(town["empty"]) >= 0 or town.has("lived"):
		return []
	var way: String = town["house"]["way"]
	var lines: Array[String] = ["The house of %s leads here, by %s." % [town["house"]["name"], {MAKING: "what it makes", TRADING: "what it trades", ARMS: "its swords", LEARNING: "its learning"}[way]]]
	var age: Dictionary = get_age(state, crown)
	if str(age.get("way", "")) != "":
		var apart: float = float(town["knows"].get(age["way"], 0.0)) - float(age["knows"][age["way"]])
		if apart <= -EconomyBalance.AGE_APART:
			lines.append("%s has hardly reached it." % TownHalls.capitalize(name_of(age)))
		elif apart >= EconomyBalance.AGE_APART:
			lines.append("Ahead of most of its crown's towns in %s." % str(WAY_NAMES[age["way"]]).to_lower())
	return lines

static func describe(world: WorldMapData, entry: Dictionary) -> String:
	var crown: String = world.get_kingdom(int(entry["by"])).name
	var makers: String = name_makers({"house": entry["house"], "town": entry["town"]} if str(entry["house"]) != "" else {})
	if entry["kind"] == LEFT:
		return "In %s %s is over. What was known there is being forgotten." % [crown, entry["was"]]
	return "%s has entered %s%s." % [crown, name_age(entry["way"], int(entry["rung"])), ", through " + makers if makers != "" else ""]
