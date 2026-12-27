class_name WorldCrowns
extends RefCounted

# Who rules the world's crowns, and what they want (docs/LIVING_WORLD.md). A ruler reigns some years and holds to one
# aim, which decides whom the crown marches on and which land it takes. The aim comes from what is true of the crown:
# land it has lost, kin under another's rule, its people's beliefs, a coast, a marriage. Ruling houses marry, which
# binds two crowns while both rulers live and leaves the heirs a claim. When a line dies out, whoever has a claim on it
# comes for part of its land.
#
# Not saved, as WorldTowns isn't: worked out by WorldWars.replay from the world and what the player's towns did, where
# the world's towns live. The player's own nation has no ruler here; the player rules it.
#
# A crown in state["crowns"], {kingdom id: {"ruler", "house", "since", "until", "aim", "toward" (the crown the aim is
# against, -1), "wed" ({kingdom id: the year}), "claims" ([kingdom ids])}}. What happens goes in state["log"], beside
# the wars, with a region of -1 or the land that passed.

const REIGN: String = "reign"
const WEDDING: String = "wedding"
const INHERITED: String = "inherited"

const REGAIN: String = "regain"
const CLAIM: String = "claim"
const KIN: String = "kin"
const RICHES: String = "riches"
const CONQUEST: String = "conquest"
const COAST: String = "coast"
const NEW_LAND: String = "new_land"
const QUIET: String = "quiet"

const AIMS: Dictionary = {
	REGAIN: "to win back the land its fathers lost", CLAIM: "to have what a marriage promised", KIN: "to bring its own people under one crown",
	RICHES: "to hold the richest towns", CONQUEST: "to rule its weakest neighbour", COAST: "to hold the harbours", NEW_LAND: "to settle empty land",
	QUIET: "to keep the peace",
}
# What leans a crown to an aim, among its people's values and its own character (NationPolicy).
const LEANS: Dictionary = {
	KIN: ["clannish", "strongest_line", "insular", "ancestral"], RICHES: ["acquisitive", "coin_minded", "lavish", "trading", "grasping"],
	CONQUEST: ["conquerors", "martial", "daring", "strongest_line", "grasping"], COAST: ["cosmopolitan", "coin_minded", "road", "trading"],
	NEW_LAND: ["soil", "adaptable", "free_spirited", "daring"], QUIET: ["peaceable", "devout", "charitable", "hard_money"],
}

# --- Reigns ---------------------------------------------------------------------------------------------------------

# As the year begins, before its wars.
static func begin_year(world: WorldMapData, state: Dictionary, year: int) -> void:
	if not state.has("crowns"):
		state["crowns"] = {}
	for kingdom: WorldMapData.Kingdom in world.kingdoms:
		if OwnNation.is_own(kingdom):
			continue
		var crown: Dictionary = state["crowns"].get(kingdom.id, {})
		if crown.is_empty() or int(crown["until"]) <= year:
			succeed(world, state, kingdom, year)
	for kingdom: WorldMapData.Kingdom in world.kingdoms:
		if not OwnNation.is_own(kingdom):
			marry(world, state, kingdom, year)

static func get_crown(state: Dictionary, kingdom: int) -> Dictionary:
	return (state.get("crowns", {}) as Dictionary).get(kingdom, {})

static func make_rng(world: WorldMapData, kingdom: WorldMapData.Kingdom, year: int, salt: String) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([world.world_seed, kingdom.id, kingdom.name, year, salt])
	return rng

# A ruler dies, or the game begins with one on the throne.
static func succeed(world: WorldMapData, state: Dictionary, kingdom: WorldMapData.Kingdom, year: int) -> void:
	var rng: RandomNumberGenerator = make_rng(world, kingdom, year, "reign")
	var before: Dictionary = get_crown(state, kingdom.id)
	var crown: Dictionary = {"ruler": FamilyNames.HEADS[rng.randi_range(0, FamilyNames.HEADS.size() - 1)], "house": before.get("house", ""), "since": year, "until": year + rng.randi_range(EconomyBalance.REIGN_YEARS[0], EconomyBalance.REIGN_YEARS[1]), "wed": {}, "claims": []}
	# The world was already going on: the first rulers are part way through.
	if before.is_empty():
		crown["until"] = year + rng.randi_range(2, EconomyBalance.REIGN_YEARS[1])
	# The heir of a marriage has a claim. The marriage itself died with the ruler.
	for other: int in before.get("wed", {}):
		if year - int(before["wed"][other]) >= EconomyBalance.WEDDING_CLAIM_YEARS:
			crown["claims"].append(other)
		(get_crown(state, other).get("wed", {}) as Dictionary).erase(kingdom.id)
	var line_ended: bool = not before.is_empty() and rng.randf() < EconomyBalance.LINE_ENDS
	if before.is_empty() or line_ended:
		crown["house"] = WorldNameGenerator.new(rng).base_name(posmod(hash([world.world_seed, kingdom.id, "tongue"]), 64))
	state["crowns"][kingdom.id] = crown
	var heir: int = -1
	if line_ended:
		heir = inherit(world, state, kingdom, year, rng)
	choose_aim(world, state, kingdom, crown, rng)
	if not before.is_empty():
		state["log"].append({"year": year, "kind": REIGN, "by": kingdom.id, "from": heir, "region": -1, "attacker": kingdom.id, "ruler": crown["ruler"], "house": crown["house"], "new_house": line_ended, "aim": crown["aim"]})

# A line has died out. Whoever has the best claim to it takes the land on its own border, if there is any: a crown that
# married into it, or whose ruler is the child of one who did. Returns who, or -1.
static func inherit(world: WorldMapData, state: Dictionary, kingdom: WorldMapData.Kingdom, year: int, rng: RandomNumberGenerator) -> int:
	var capital: int = WorldWars.get_capital_region(world, kingdom)
	for other: WorldMapData.Kingdom in world.kingdoms:
		if OwnNation.is_own(other):
			# A child of the player's own families married there (CrownMarriage).
			if year - int((state["facts"].get("kin", {}) as Dictionary).get("%d:%d" % [other.id, kingdom.id], year)) < EconomyBalance.WEDDING_CLAIM_YEARS:
				continue
		else:
			var claims: Array = get_crown(state, other.id).get("claims", [])
			if not claims.has(kingdom.id):
				continue
			claims.erase(kingdom.id)
		var land: Array[int] = WorldWars.get_border(world, state["owners"], other.id, kingdom.id).filter(func(region: int) -> bool: return region != capital and not (state["facts"].get("guarded", {}) as Dictionary).has(region))
		if land.is_empty():
			continue
		var entry: Dictionary = {"year": year, "kind": INHERITED, "by": other.id, "from": kingdom.id, "region": -1, "attacker": other.id}
		WorldWars.take(state, entry, land, rng, year)
		state["log"].append(entry)
		return other.id
	return -1

static func choose_aim(world: WorldMapData, state: Dictionary, kingdom: WorldMapData.Kingdom, crown: Dictionary, rng: RandomNumberGenerator) -> void:
	var held: Array = [NationPolicy.get_character(state["nations"][kingdom.id])] + (WorldPeoples.get_people(world, get_people(world, kingdom)).get("values", []) as Array)
	var weights: Dictionary = {QUIET: EconomyBalance.AIM_WEIGHTS[QUIET]}
	for aim: String in [REGAIN, CLAIM, KIN, RICHES, COAST]:
		crown["aim"] = aim
		if not get_wanted(world, state, kingdom, WorldWars.get_foreign_border(world, state["owners"], kingdom.id)).is_empty():
			weights[aim] = float(EconomyBalance.AIM_WEIGHTS[aim])
	if not WorldWars.get_foreign_border(world, state["owners"], kingdom.id).is_empty():
		weights[CONQUEST] = float(EconomyBalance.AIM_WEIGHTS[CONQUEST])
	if not WorldWars.get_open_land(world, state["owners"], kingdom.id).is_empty():
		weights[NEW_LAND] = float(EconomyBalance.AIM_WEIGHTS[NEW_LAND])
	var total: float = 0.0
	for aim: String in weights:
		for value: String in LEANS.get(aim, []):
			weights[aim] = float(weights[aim]) + (EconomyBalance.AIM_LEAN if held.has(value) else 0.0)
		total += float(weights[aim])
	var pick: float = rng.randf() * total
	for aim: String in weights:
		crown["aim"] = aim
		pick -= float(weights[aim])
		if pick < 0.0:
			break

# The people a crown was made by: whose homeland its capital stands in.
static func get_people(world: WorldMapData, kingdom: WorldMapData.Kingdom) -> int:
	return WorldPeoples.get_of_region(world, WorldWars.get_capital_region(world, kingdom))

# --- Marriages --------------------------------------------------------------------------------------------------------

static func marry(world: WorldMapData, state: Dictionary, kingdom: WorldMapData.Kingdom, year: int) -> void:
	var crown: Dictionary = get_crown(state, kingdom.id)
	if not (crown["wed"] as Dictionary).is_empty():
		return
	var rng: RandomNumberGenerator = make_rng(world, kingdom, year, "wedding")
	if rng.randf() >= EconomyBalance.WEDDING_CHANCE:
		return
	var matches: Array[int] = []
	for region: int in WorldWars.get_foreign_border(world, state["owners"], kingdom.id):
		var other: int = state["owners"][region]
		var theirs: Dictionary = get_crown(state, other)
		# No house marries where it means to take land.
		if not theirs.is_empty() and (theirs["wed"] as Dictionary).is_empty() and not matches.has(other) and not is_against(world, state, kingdom.id, other) and not is_against(world, state, other, kingdom.id):
			matches.append(other)
	if matches.is_empty():
		return
	matches.sort()
	var other: int = matches[rng.randi_range(0, matches.size() - 1)]
	crown["wed"][other] = year
	get_crown(state, other)["wed"][kingdom.id] = year
	state["log"].append({"year": year, "kind": WEDDING, "by": kingdom.id, "from": other, "region": -1, "attacker": kingdom.id, "house": crown["house"], "other_house": get_crown(state, other)["house"]})

static func are_wed(state: Dictionary, one: int, other: int) -> bool:
	return (get_crown(state, one).get("wed", {}) as Dictionary).has(other)

# Whether a crown's aim is on another's land.
static func is_against(world: WorldMapData, state: Dictionary, one: int, other: int) -> bool:
	var kingdom: WorldMapData.Kingdom = world.get_kingdom(one)
	return str(get_crown(state, one).get("aim", QUIET)) in [REGAIN, CLAIM, KIN] and not get_wanted(world, state, kingdom, WorldWars.get_border(world, state["owners"], one, other)).is_empty()

# --- What an aim does -------------------------------------------------------------------------------------------------

# Which of these regions the crown's aim is on.
static func get_wanted(world: WorldMapData, state: Dictionary, kingdom: WorldMapData.Kingdom, regions: Array[int]) -> Array[int]:
	var crown: Dictionary = get_crown(state, kingdom.id)
	match str(crown.get("aim", "")):
		REGAIN:
			return regions.filter(func(region: int) -> bool: return state["founding"][region] == kingdom.id)
		CLAIM:
			return regions.filter(func(region: int) -> bool: return (crown["claims"] as Array).has(state["owners"][region]))
		KIN:
			var kin: int = get_people(world, kingdom)
			return regions.filter(func(region: int) -> bool: return kin >= 0 and WorldPeoples.get_of_region(world, region) == kin)
		COAST:
			return regions.filter(func(region: int) -> bool: return world.get_region(region).has_coast)
		RICHES:
			var most: int = regions.reduce(func(best: int, region: int) -> int: return maxi(best, int(state["people"].get(region, 0))), 0)
			return regions.filter(func(region: int) -> bool: return most > 0 and int(state["people"].get(region, 0)) * 2 >= most)
	return []

# Whom it marches on, among those it could: [] when it means to march on no one.
static func choose_foes(world: WorldMapData, state: Dictionary, kingdom: WorldMapData.Kingdom, foes: Array[int], year: int) -> Array[int]:
	var aim: String = str(get_crown(state, kingdom.id).get("aim", ""))
	if aim == QUIET or foes.is_empty():
		return []
	if aim == CONQUEST:
		var weakest: int = foes.reduce(func(least: int, foe: int) -> int: return foe if least < 0 or WorldWars.get_strength(state, foe, year) < WorldWars.get_strength(state, least, year) else least, -1)
		return [weakest]
	var wanted: Array[int] = foes.filter(func(foe: int) -> bool: return not get_wanted(world, state, kingdom, WorldWars.get_border(world, state["owners"], kingdom.id, foe)).is_empty())
	return foes if wanted.is_empty() else wanted

# The land it takes when it wins: what it came for, where it can have it.
static func choose_land(world: WorldMapData, state: Dictionary, kingdom: WorldMapData.Kingdom, regions: Array[int]) -> Array[int]:
	var wanted: Array[int] = get_wanted(world, state, kingdom, regions)
	return regions if wanted.is_empty() else wanted

static func is_settling(state: Dictionary, kingdom: int) -> bool:
	return get_crown(state, kingdom).get("aim", "") == NEW_LAND

# --- What is said of it -----------------------------------------------------------------------------------------------

static func describe_ruler(crown: Dictionary) -> String:
	return "%s, of the house of %s" % [crown["ruler"], crown["house"]]

# A crown, for the map's panel and its card: who rules it, what they want, and whose house theirs is tied to.
static func get_lines(world: WorldMapData, state: Dictionary, kingdom: int) -> Array[String]:
	var crown: Dictionary = get_crown(state, kingdom)
	if crown.is_empty():
		return []
	var lines: Array[String] = ["%s rules, and means %s." % [describe_ruler(crown), AIMS[crown["aim"]]]]
	for other: int in crown["wed"]:
		lines.append("Married into the house of %s, which rules %s." % [get_crown(state, other).get("house", ""), world.get_kingdom(other).name])
	if not (crown["claims"] as Array).is_empty():
		lines.append("Has a claim by blood on %s." % ", ".join((crown["claims"] as Array).map(func(other: int) -> String: return world.get_kingdom(other).name)))
	return lines

static func describe(world: WorldMapData, entry: Dictionary) -> String:
	var by: String = world.get_kingdom(int(entry["by"])).name
	match str(entry["kind"]):
		REIGN:
			return "%s of the house of %s rules %s now%s, and means %s." % [entry["ruler"], entry["house"], by, ", the old line having died out" if entry["new_house"] else "", AIMS[entry["aim"]]]
		WEDDING:
			return "The houses of %s and %s have married. %s and %s stand together while both rulers live." % [entry["house"], entry["other_house"], by, world.get_kingdom(int(entry["from"])).name]
	return "The line that ruled %s died out, and %s took %s by right of marriage." % [world.get_kingdom(int(entry["from"])).name, by, world.get_region(int(entry["region"])).name if int(entry["region"]) >= 0 else "nothing"]
