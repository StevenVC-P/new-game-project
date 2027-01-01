class_name WorldWars
extends RefCounted

# The world's borders over the years (docs/MILITARY_UNITS_AND_BATTLES_PROPOSAL.md, M5b). Kingdoms at war fight
# one campaign a year with a neighbour, and the winner takes a region on the border; in good years a kingdom
# settles open land beside it. No capital's region ever falls, so no kingdom ends.
#
# Nothing of this is saved. The history is worked out from the world itself each time (replay): the same world
# always has the same wars, so a loaded game finds its borders where it left them. What the player's towns
# change is handed in as facts, which the towns keep (TownFront): regions that are theirs, and so never change
# hands without them ("guarded", {region: [[the year they came, the year they left]]}); those that did ("fates", {"year:region": the
# new holder}); fighters they sent ("help", {"year:kingdom": how many}); nations of the player's own ("founded",
# OwnNation) and what each does in a year ("plans", {"year:kingdom": a foe, or OwnNation.SETTLE}); and what stands
# between them and other crowns (ForeignAffairs): "pacts" ({"year:own:other": peace or alliance}) and "grudges"
# ({"year:kingdom": the nation it means to fight}); and "kin" ({"own:other": the year}, CrownMarriage);
# and "lived" ({settlement: {year: how many live there}}) and "let_go" ({settlement: [years]}): towns of the world the
# player has taken in hand, and stopped (TakenTown). A town that leaves the player leaves all of its part behind
# (TownFront.hand_over), or the years it was theirs would be worked out again without it.
#
# "ages" and "taught" are how far its towns have come and since when that counts (WorldAges).
#
# Years are the world's own, from 0. A kingdom is at war in the years NationPolicy says it is.

const FOUNDING_OWNERS: String = "founding_owners"
static var _neighbours: Dictionary = {}
# The last few years of history as they were worked out, newest first, to go on from: a game centuries old asks for it
# several times a year. More than one, because what the player does this year changes this year, and the ones before
# it still stand.
static var _told: Array[Dictionary] = []
const TOLD_KEPT: int = 4

static func forget() -> void:
	_told.clear()

# --- The land ------------------------------------------------------------------------------------------------

# Who held each region when the world began, whatever the map shows now.
static func get_founding_owners(world: WorldMapData) -> PackedInt32Array:
	if not world.has_meta(FOUNDING_OWNERS):
		var owners: PackedInt32Array = PackedInt32Array()
		for region: WorldMapData.Region in world.regions:
			owners.append(region.owner_kingdom_id)
		world.set_meta(FOUNDING_OWNERS, owners)
	return (world.get_meta(FOUNDING_OWNERS) as PackedInt32Array).duplicate()

# {region: [regions that touch it over land]}, worked out once for each world.
static func get_neighbours(world: WorldMapData) -> Dictionary:
	if _neighbours.get("world", 0) == world.get_instance_id():
		return _neighbours["regions"]
	var touching: Dictionary = {}
	for region: WorldMapData.Region in world.regions:
		touching[region.id] = {}
	var width: int = world.political_size.x
	for index in range(world.region_grid.size()):
		var here: int = world.region_grid[index]
		if here < 0:
			continue
		var right: int = world.region_grid[index + 1 if (index + 1) % width != 0 else index + 1 - width]
		var below: int = world.region_grid[index + width] if index + width < world.region_grid.size() else -1
		for there: int in [right, below]:
			if there >= 0 and there != here:
				touching[here][there] = true
				touching[there][here] = true
	var regions: Dictionary = {}
	for id: int in touching:
		var ids: Array = (touching[id] as Dictionary).keys()
		ids.sort()
		regions[id] = ids
	_neighbours = {"world": world.get_instance_id(), "regions": regions}
	return regions

static func get_capital_region(world: WorldMapData, kingdom: WorldMapData.Kingdom) -> int:
	var capital: WorldMapData.Settlement = world.get_settlement(kingdom.capital_settlement_id)
	return capital.region_id if capital != null else -1

# --- The years ----------------------------------------------------------------------------------------------

# The world after every year from `since` up to, not with, `until`: {"owners", "log": [{year, kind, by, from,
# region}], "threats": {guarded region: {by, from, kind}}, "foes": {kingdom: its foe}}, the last two for the
# last year only.
static func replay(world: WorldMapData, since: int, until: int, facts: Dictionary) -> Dictionary:
	var state: Dictionary = {"owners": get_founding_owners(world), "founding": get_founding_owners(world), "log": [], "threats": {}, "foes": {}, "facts": facts, "nations": {}, "people": {}}
	var founding_people: Dictionary = WorldTowns.get_founding_people(world)
	for settlement: WorldMapData.Settlement in world.settlements:
		state["people"][settlement.region_id] = int(state["people"].get(settlement.region_id, 0)) + int(founding_people.get(settlement.id, 0))
	var living: bool = facts.get("living", false)
	if living:
		WorldTowns.begin(world, state)
	var from: int = since
	if living:
		_told = _told.filter(func(told: Dictionary) -> bool: return told["world"] == world.get_instance_id() and int(told["since"]) == since and int(told["kingdoms"]) == world.kingdoms.size() and int(told["facts"]) == hash_facts(facts, int(told["until"])))
		for told: Dictionary in _told:
			if int(told["until"]) <= until:
				from = int(told["until"])
				state = (told["state"] as Dictionary).duplicate(true)
				state["facts"] = facts
				break
	state["nations"] = {}
	for kingdom: WorldMapData.Kingdom in world.kingdoms:
		state["nations"][kingdom.id] = NationCoin.describe(world.world_seed, kingdom)
		if bool(facts.get(WorldWeather.SHARED, false)):
			WorldWeather.give_harvests(world, state["nations"][kingdom.id], until)
	for year in range(from, until):
		state["threats"] = {}
		state["foes"] = {}
		# Home to the player's nation only once it is founded, or the wars before it would come out differently.
		for own: Dictionary in facts.get("founded", []):
			if int(own["year"]) < year:
				state["founding"][int(own["region"])] = int(own["id"])
		if living:
			WorldCrowns.begin_year(world, state, year)
		fight_year(world, state, year)
		apply_fates(state, year)
		if living:
			WorldTowns.live_year(world, state, year)
			if year + TOLD_KEPT >= until:
				var kept: Dictionary = state.duplicate()
				kept.erase("facts")
				_told.push_front({"world": world.get_instance_id(), "since": since, "until": year + 1, "kingdoms": world.kingdoms.size(), "facts": hash_facts(facts, year + 1), "state": kept.duplicate(true)})
	_told = _told.slice(0, TOLD_KEPT)
	return state

# What the player's towns had done before a year, as one number: a history is gone on from only while its past is the same.
static func hash_facts(facts: Dictionary, year: int) -> int:
	var past: Array[String] = []
	if bool(facts.get(WorldWeather.SHARED, false)):
		past.append(WorldWeather.SHARED)
	for part: String in ["fates", "help", "plans", "pacts", "grudges", TradeWake.DEALT, FarLand.FELLED, WorldAges.TAUGHT]:
		var known: Dictionary = facts.get(part, {})
		for key: String in known:
			if int(key.get_slice(":", 0)) < year:
				past.append(str([part, key, known[key]]))
	for key: String in facts.get("kin", {}):
		if int(facts["kin"][key]) < year:
			past.append(str(["kin", key, facts["kin"][key]]))
	for region: int in facts.get("guarded", {}):
		for span: Array in facts["guarded"][region]:
			if int(span[0]) < year:
				past.append(str(["guarded", region, span[0], mini(int(span[1]), year)]))
	for id: int in facts.get("let_go", {}):
		for gone: int in facts["let_go"][id]:
			if gone < year:
				past.append(str(["let_go", id, gone]))
	for id: int in facts.get("lived", {}):
		for lived: int in facts["lived"][id]:
			if lived < year:
				past.append(str(["lived", id, lived, facts["lived"][id][lived]]))
	past.sort()
	past.append(str(facts.get(WorldAges.SINCE, "")))
	return hash([past, (facts.get("founded", []) as Array).map(func(own: Dictionary) -> Array: return [own["id"], own["year"], own["region"]])])

# The year the player's town that stood in a region that year came to it; -1 where none did.
static func get_guard(facts: Dictionary, region: int, year: int) -> int:
	for span: Array in (facts.get("guarded", {}) as Dictionary).get(region, []):
		if year >= int(span[0]) and year < int(span[1]):
			return int(span[0])
	return -1

static func apply_fates(state: Dictionary, year: int) -> void:
	for key: String in state["facts"].get("fates", {}):
		if int(key.get_slice(":", 0)) == year:
			state["owners"][int(key.get_slice(":", 1))] = int(state["facts"]["fates"][key])

static func fight_year(world: WorldMapData, state: Dictionary, year: int) -> void:
	# The player's own nation does what the player said, before the others choose.
	for kingdom: WorldMapData.Kingdom in world.kingdoms:
		var plan: Variant = (state["facts"].get("plans", {}) as Dictionary).get("%d:%d" % [year, kingdom.id], null) if OwnNation.is_own(kingdom) else null
		if plan != null and int(plan) == OwnNation.SETTLE:
			settle(world, state, kingdom, year)
		elif plan != null:
			campaign(world, state, kingdom, year, int(plan))
	for kingdom: WorldMapData.Kingdom in world.kingdoms:
		if OwnNation.is_own(kingdom):
			continue
		match NationPolicy.get_event(state["nations"][kingdom.id], year):
			NationPolicy.WAR:
				if not state["foes"].has(kingdom.id):
					campaign(world, state, kingdom, year)
			NationPolicy.GOOD_YEARS:
				settle(world, state, kingdom, year)

# Regions of `from` (-1: open land) that touch the kingdom's own, in order.
static func get_border(world: WorldMapData, owners: PackedInt32Array, kingdom_id: int, from: int) -> Array[int]:
	var border: Array[int] = []
	var touching: Dictionary = get_neighbours(world)
	for region: int in touching:
		if owners[region] == from and (touching[region] as Array).any(func(other: int) -> bool: return owners[other] == kingdom_id):
			border.append(region)
	return border

# Regions of any other crown that touch the kingdom's own, in order.
static func get_foreign_border(world: WorldMapData, owners: PackedInt32Array, kingdom_id: int) -> Array[int]:
	var border: Array[int] = []
	var touching: Dictionary = get_neighbours(world)
	for region: int in touching:
		if owners[region] >= 0 and owners[region] != kingdom_id and (touching[region] as Array).any(func(other: int) -> bool: return owners[other] == kingdom_id):
			border.append(region)
	return border

static func campaign(world: WorldMapData, state: Dictionary, kingdom: WorldMapData.Kingdom, year: int, chosen: int = -1) -> void:
	var foes: Array[int] = []
	# Whom it hates it marches on whatever else they are fighting that year.
	var hated: int = -1 if chosen >= 0 else int((state["facts"].get("grudges", {}) as Dictionary).get("%d:%d" % [year, kingdom.id], -1))
	for other: WorldMapData.Kingdom in world.kingdoms:
		if other != kingdom and (chosen < 0 or other.id == chosen) and (other.id == hated or not state["foes"].has(other.id)) and (chosen >= 0 or get_pact(state, year, kingdom.id, other.id) == "") and not get_border(world, state["owners"], kingdom.id, other.id).is_empty():
			foes.append(other.id)
	# Its ruler's aim says which of them (WorldCrowns). What it hates, it marches on whatever its ruler wants.
	if state.has("crowns") and chosen < 0 and not foes.has(hated):
		foes = WorldCrowns.choose_foes(world, state, kingdom, foes, year)
	if foes.is_empty():
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([world.world_seed, kingdom.id, kingdom.name, year, "campaign"])
	var foe: int = foes[rng.randi_range(0, foes.size() - 1)]
	if foes.has(hated):
		foe = hated
	state["foes"][kingdom.id] = foe
	if not state["foes"].has(foe):
		state["foes"][foe] = kingdom.id
	var luck: float = 1.0 + rng.randf_range(-EconomyBalance.WAR_FORTUNE, EconomyBalance.WAR_FORTUNE)
	var odds: float = get_strength(state, kingdom.id, year) * luck / ((get_strength(state, foe, year) + get_allied_strength(world, state, foe, kingdom.id, year)) * EconomyBalance.WAR_HOME_GROUND)
	var winner: int = kingdom.id if odds >= EconomyBalance.WAR_WON_FROM else (foe if odds <= 1.0 / EconomyBalance.WAR_WON_FROM else -1)
	var loser: int = foe if winner == kingdom.id else kingdom.id
	var entry: Dictionary = {"year": year, "kind": "war", "by": winner, "from": loser if winner >= 0 else foe, "region": -1, "attacker": kingdom.id}
	state["log"].append(entry)
	if winner < 0:
		entry["by"] = kingdom.id
		entry["kind"] = "stalemate"
		return
	var capital: int = get_capital_region(world, world.get_kingdom(loser))
	var land: Array[int] = get_border(world, state["owners"], winner, loser).filter(func(region: int) -> bool: return region != capital)
	take(state, entry, WorldCrowns.choose_land(world, state, world.get_kingdom(winner), land) if state.has("crowns") else land, rng, year)

# What stands between two crowns in a year, "" for nothing: a treaty of the player's nation, or a marriage between two
# ruling houses (WorldCrowns).
static func get_pact(state: Dictionary, year: int, one: int, other: int) -> String:
	if WorldCrowns.are_wed(state, one, other):
		return ForeignAffairs.ALLIANCE
	var pacts: Dictionary = state["facts"].get("pacts", {})
	return "" if pacts.is_empty() else str(pacts.get("%d:%d:%d" % [year, one, other], pacts.get("%d:%d:%d" % [year, other, one], "")))

# What its allies bring to its defence.
static func get_allied_strength(world: WorldMapData, state: Dictionary, defender: int, attacker: int, year: int) -> float:
	var help: float = 0.0
	if (state["facts"].get("pacts", {}) as Dictionary).is_empty() and not state.has("crowns"):
		return help
	for kingdom: WorldMapData.Kingdom in world.kingdoms:
		if kingdom.id != defender and kingdom.id != attacker and get_pact(state, year, defender, kingdom.id) == ForeignAffairs.ALLIANCE:
			help += EconomyBalance.ALLY_STRENGTH * get_strength(state, kingdom.id, year)
	return help

# A kingdom's weight in a war: its people, its character, and fighters the player's towns sent it. Taken land
# gives it less than its own, and stretches it; land it has lost makes it fight the harder. So conquerors
# overreach, and the beaten come back.
static func get_strength(state: Dictionary, kingdom_id: int, year: int) -> float:
	var people: float = 0.0
	var taken: int = 0
	var lost: int = 0
	for region in range((state["owners"] as PackedInt32Array).size()):
		var is_home: bool = state["founding"][region] == kingdom_id
		if state["owners"][region] == kingdom_id:
			people += float(state["people"].get(region, 0)) * (1.0 if is_home else EconomyBalance.WAR_TAKEN_PEOPLE)
			taken += 0 if is_home else 1
		elif is_home:
			lost += 1
	var own: bool = OwnNation.is_own_id(state, kingdom_id)
	if own:
		people += EconomyBalance.OWN_PEOPLE
	var help: int = int((state["facts"].get("help", {}) as Dictionary).get("%d:%d" % [year, kingdom_id], 0))
	return pow(maxf(1.0, people), EconomyBalance.WAR_PEOPLE_WEIGHT) * maxf(EconomyBalance.WAR_STRETCHED_LEAST, 1.0 + EconomyBalance.WAR_REVENGE * float(lost) - EconomyBalance.WAR_STRETCH * float(taken)) * float(EconomyBalance.WAR_CHARACTER[NationPolicy.get_character(state["nations"][kingdom_id])]) * (1.0 + (EconomyBalance.OWN_HELP if own else EconomyBalance.WAR_HELP) * float(help)) * WorldAges.get_might(state, kingdom_id, year)

# Land no one holds beside the kingdom, that people could live on.
static func get_open_land(world: WorldMapData, owners: PackedInt32Array, kingdom_id: int) -> Array[int]:
	return get_border(world, owners, kingdom_id, -1).filter(func(region: int) -> bool: return not world.is_frozen_region(world.get_region(region)))

static func settle(world: WorldMapData, state: Dictionary, kingdom: WorldMapData.Kingdom, year: int) -> void:
	var founding: PackedInt32Array = state["founding"]
	var held: int = (state["owners"] as PackedInt32Array).count(kingdom.id)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([world.world_seed, kingdom.id, kingdom.name, year, "settle"])
	var eager: float = EconomyBalance.AIM_SETTLES if WorldCrowns.is_settling(state, kingdom.id) else 1.0
	if not OwnNation.is_own(kingdom) and (rng.randf() >= EconomyBalance.WAR_SETTLE_CHANCE * eager or float(held) >= maxf(float(founding.count(kingdom.id)) * EconomyBalance.WAR_SETTLE_MOST, 2.0) * eager):
		return
	var open: Array[int] = get_open_land(world, state["owners"], kingdom.id)
	var claimed: Array[int] = open.filter(func(region: int) -> bool: return world.get_region(region).claimant_kingdom_ids.has(kingdom.id))
	var entry: Dictionary = {"year": year, "kind": "settled", "by": kingdom.id, "from": -1, "region": -1, "attacker": kingdom.id}
	take(state, entry, claimed if not claimed.is_empty() else open, rng, year)
	if int(entry["region"]) >= 0:
		state["log"].append(entry)
		if state.has("towns"):
			WorldTowns.found(world, state, kingdom.id, int(entry["region"]), year)

# One of these regions passes to whoever won it. One the player's town stands in doesn't: it is threatened.
static func take(state: Dictionary, entry: Dictionary, regions: Array[int], rng: RandomNumberGenerator, year: int) -> void:
	if regions.is_empty():
		return
	var region: int = regions[rng.randi_range(0, regions.size() - 1)]
	var came: int = get_guard(state["facts"], region, year)
	if came >= 0:
		# A town new to its land has its first year in peace.
		if year > came:
			state["threats"][region] = {"by": entry["by"], "from": entry["from"], "kind": entry["kind"]}
		return
	state["owners"][region] = entry["by"]
	entry["region"] = region

# --- The map -------------------------------------------------------------------------------------------------

# Shows these holders on the world map. Whether anything changed.
static func draw(world: WorldMapData, owners: PackedInt32Array) -> bool:
	get_founding_owners(world)
	var changed: bool = false
	for region: WorldMapData.Region in world.regions:
		if region.owner_kingdom_id != owners[region.id]:
			region.owner_kingdom_id = owners[region.id]
			changed = true
	if not changed:
		return false
	for settlement: WorldMapData.Settlement in world.settlements:
		if settlement.region_id >= 0:
			settlement.kingdom_id = owners[settlement.region_id]
	world.notify_changed(WorldMapData.LAYER_POLITICAL)
	world.notify_changed(WorldMapData.LAYER_SETTLEMENTS)
	return true

static func describe(world: WorldMapData, entry: Dictionary) -> String:
	if entry["kind"] in [WorldCrowns.REIGN, WorldCrowns.WEDDING, WorldCrowns.INHERITED]:
		return WorldCrowns.describe(world, entry)
	if entry["kind"] in [WorldAges.ENTERED, WorldAges.LEFT]:
		return WorldAges.describe(world, entry)
	var by: String = world.get_kingdom(int(entry["by"])).name
	var place: String = world.get_region(int(entry["region"])).name if int(entry["region"]) >= 0 else ""
	if entry["kind"] == "settled":
		return "%s settled %s." % [by, place]
	var from: String = world.get_kingdom(int(entry["from"])).name
	if entry["kind"] == "stalemate":
		return "%s and %s fought all year, and neither gained." % [by, from]
	return "%s beat %s%s." % [by, from, " and took %s" % place if place != "" else ", but took no land"]
