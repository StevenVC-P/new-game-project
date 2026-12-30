class_name FarLand
extends RefCounted

# The land round the world's other towns: how much of its woods and fish is left, how its people see it (LandWays), what they
# carve over their doors, and what the player's town does to it from afar (docs/LAND_WAYS.md, LW2).
#
# Every town's woods thin or fill by its people's way with them. A city keeps its own country and has its timber brought
# from the towns its roads reach, so a village's woods go for a city that never sees them. On top of that comes what was
# taken there because of the player's towns: by a family of theirs (LandCompanies), or by a company they turned away.
#
# The far towns' years are worked out again from what the player's towns did (WorldWars.replay), so that enters as a fact, on
# the town's front: "land_felled" {"year:town": {"woods", "fish": thousandths of all there was, "by": name, "own": bool}}.
# Only such a fact changes a town's people, so a world where no one did is as it was. In the replay, on a town: "woods" and
# "fish" (0 to 1, -1 where there are none to speak of), "sees" (a LandWays way), "bare" {what: true}; on the state: "stripped",
# last year's, [{year, town, what, by, own, people}].

const FELLED: String = "land_felled"
const STRIPPED: String = "stripped"
const HEARD: String = "land_heard"
const WOODS: String = "woods"
const FISH: String = "fish"
const KINDS: Array[String] = [WOODS, FISH]
const WOODED: Array[String] = ["forest", "jungle", "woodland"]

# --- What was done ------------------------------------------------------------------------------------------------

static func note(city: City, id: int, what: String, thousandths: int, by: String, own: bool) -> void:
	var front: Dictionary = city.defense.front
	if thousandths <= 0 or not front.has("year"):
		return
	var felled: Dictionary = (front.get_or_add(FELLED, {}) as Dictionary).get_or_add("%d:%d" % [int(front["year"]), id], {})
	felled[what] = int(felled.get(what, 0)) + thousandths
	felled["by"] = by
	felled["own"] = own

# Several of the player's towns may have had a hand in one place in a year (TownFront.add_part).
static func add_felled(facts: Dictionary, part: Dictionary) -> void:
	for key: String in part.get(FELLED, {}):
		var sum: Dictionary = (facts.get_or_add(FELLED, {}) as Dictionary).get_or_add(key, {"by": part[FELLED][key]["by"], "own": part[FELLED][key]["own"]})
		for what: String in KINDS:
			if (part[FELLED][key] as Dictionary).has(what):
				sum[what] = int(sum.get(what, 0)) + int(part[FELLED][key][what])

# --- The year (WorldTowns.live_year) --------------------------------------------------------------------------------

static func is_city(town: Dictionary) -> bool:
	return float(town["people"]) >= float(EconomyBalance.TRADE_CITY_PEOPLE)

static func begin(world: WorldMapData, id: int, town: Dictionary) -> void:
	var region: WorldMapData.Region = world.get_region(int(town["region"]))
	var lot: float = float(posmod(hash([world.world_seed, id, "far land"]), 1000)) / 999.0
	var has_woods: bool = region != null and WOODED.any(func(kind: String) -> bool: return region.landscape.contains(kind))
	town[WOODS] = snappedf(lerpf(0.3, 0.5, lot) if is_city(town) else lerpf(0.6, 0.95, lot), 0.001) if has_woods else -1.0
	town[FISH] = snappedf(lerpf(0.75, 1.0, lot), 0.001) if bool(town["port"]) or region != null and region.has_river else -1.0

# How most of a people see the land, by the beliefs they are known for; "" where no way stands out.
static func get_way(world: WorldMapData, folk: Dictionary) -> String:
	var counts: Dictionary = WorldPeoples.mix(world, folk)
	var best: String = ""
	var most: float = EconomyBalance.FAR_WAY_LEAST
	for way: String in LandWays.WAYS:
		var pull: float = 0.0
		for value: String in LandWays.BORN[way]:
			pull += float(LandWays.BORN[way][value]) * float(counts.get(value, 0)) / 100.0
		if pull > most:
			most = pull
			best = way
	return best

static func turn(world: WorldMapData, state: Dictionary, links: Dictionary, year: int) -> void:
	var towns: Dictionary = state["towns"]
	state[STRIPPED] = []
	var sent: Dictionary = {}
	for id: int in towns:
		var town: Dictionary = towns[id]
		if not town.has(WOODS):
			begin(world, id, town)
		if not town.has("sees") or year % EconomyBalance.FAR_WAY_YEARS == 0:
			town["sees"] = get_way(world, town["folk"])
		if int(town["empty"]) < 0 and is_city(town):
			for other: int in links.get(id, {}):
				sent[other] = float(sent.get(other, 0.0)) + float(links[id][other]) * EconomyBalance.FAR_CITY_DRAWS
	var facts: Dictionary = state["facts"].get(FELLED, {})
	for id: int in towns:
		var town: Dictionary = towns[id]
		var felled: Dictionary = facts.get("%d:%d" % [year, id], {})
		for what: String in KINDS:
			if float(town[what]) < 0.0:
				continue
			var change: float = float(EconomyBalance.FAR_GROWS[what])
			if int(town["empty"]) < 0:
				change = float(EconomyBalance.FAR_CITY_KEEPS if is_city(town) else EconomyBalance.FAR_WAY_GROWS.get(town["sees"], 0.0))
				if what == WOODS and not is_city(town):
					change -= float(sent.get(id, 0.0)) * (0.3 if town["sees"] in [LandWays.HOLY, LandWays.KEEP] else 1.0)
			var taken: float = float(felled.get(what, 0)) / 1000.0
			town[what] = snappedf(clampf(float(town[what]) + change - taken, EconomyBalance.FAR_LEAST, 1.0), 0.0001)
			var bare: Dictionary = town.get("bare", {})
			if taken > 0.0 and float(town[what]) < EconomyBalance.FAR_BARE and not bare.has(what) and TradeWake.is_lived_there(town):
				strip(state, year, id, what, felled)
			elif bare.has(what) and float(town[what]) > EconomyBalance.FAR_BARE * 2.0:
				bare.erase(what)

# The last of it went for someone far away: those who lived by it leave, and what fed the rest feeds fewer from then on.
static func strip(state: Dictionary, year: int, id: int, what: String, felled: Dictionary) -> void:
	var town: Dictionary = state["towns"][id]
	(town.get_or_add("bare", {}) as Dictionary)[what] = true
	var people: float = float(town["people"]) * EconomyBalance.FAR_BARE_LEAVE
	town["people"] = float(town["people"]) - people
	town["leaving"] = float(town["leaving"]) + people
	town["land"] = float(town["land"]) * EconomyBalance.FAR_BARE_FEEDS
	WorldTowns.tell(state, year, id, STRIPPED, people)
	(state["town_log"][-1] as Dictionary).merge({"what": what, "by": felled["by"]})
	(state[STRIPPED] as Array).append({"year": year, "town": id, "what": what, "by": felled["by"], "own": felled["own"], "people": people})

static func describe_stripped(name: String, entry: Dictionary) -> String:
	return "%s %s are gone, taken by %s. %d people left to look for a living." % [name + "'s", "woods" if entry["what"] == WOODS else "fish", entry["by"], int(entry["people"])]

# --- What the player's towns hear of it (WorldTowns.reach) ------------------------------------------------------------

static func hear(city: City, world: WorldMapData, state: Dictionary, year: int) -> void:
	if not LandCompanies.is_on(city):
		return
	var front: Dictionary = city.defense.front
	for town: Dictionary in NationTrade.get_towns(city):
		var there: Dictionary = (state["towns"] as Dictionary).get(int(town["id"]), {})
		if there.is_empty() or not there.has(WOODS) or not TradeWake.is_lived_there(there):
			town.erase("far")
		else:
			town["far"] = {WOODS: there[WOODS], FISH: there[FISH], "sees": there["sees"], "city": is_city(there)}
	if int(front.get(HEARD, -1)) == year:
		return
	front[HEARD] = year
	for stripped: Dictionary in state.get(STRIPPED, []):
		if int(stripped["year"]) != year - 1 or not (front.get(FELLED, {}) as Dictionary).has("%d:%d" % [year - 1, int(stripped["town"])]):
			continue
		var there: Dictionary = state["towns"][int(stripped["town"])]
		city.settlement.record("stripped_%d_%d" % [year, int(stripped["town"])], describe_stripped(there["name"], stripped).trim_suffix("."))
		for _family: int in EconomyBalance.FAR_COME:
			(front.get_or_add(TradeWake.COMING, []) as Array).append({"town": int(stripped["town"]), "name": there["name"], "trade": "wood", "land": stripped["what"], "by": stripped["by"], "own": stripped["own"], "counts": WorldPeoples.mix(world, there["folk"]), "until": year + EconomyBalance.WAKE_COMES_WITHIN_YEARS})
		LandCompanies.on_stripped(city, int(stripped["town"]), stripped["what"], there["name"])

# --- What it looks like ------------------------------------------------------------------------------------------------

# What a far town carves over its doors, by its land and, in the woods and the cold, its country's beast.
static func get_sign(world: WorldMapData, settlement: WorldMapData.Settlement) -> String:
	var land: Array[String] = TradeLands.read(world, settlement)
	var lot: int = posmod(hash([world.world_seed, settlement.id, "sign"]), 12)
	if land.has("Ice") or land.has("tundra") or land.has("Polar") or land.has("Subarctic"):
		return "fish" if land.has("coast") and lot % 2 == 0 else ["elk", "bear"][lot % 2]
	if land.has("coast"):
		return "fish"
	if land.has("Mountains"):
		return ["pick", "hammer", "pick", "bear"][lot % 4]
	if land.has("forest") or land.has("woodland"):
		return ["tree", "stag", "boar", "tree"][lot % 4]
	if land.has("jungle"):
		return ["heron", "tree", "boar"][lot % 3]
	if land.has("river") and lot % 3 == 0:
		return ["fish", "heron"][lot % 2]
	if land.has("desert"):
		return "pot"
	if land.has("Highlands") or land.has("Hills") or land.has("steppe") or land.has("grassland") or land.has("savanna"):
		return "ram" if lot % 4 != 0 else "shuttle"
	return "sheaf"

static func describe_left(share: float, what: String) -> String:
	var of: String = "woods" if what == WOODS else "fish"
	if share < EconomyBalance.FAR_BARE:
		return "Its %s are all but gone." % of
	return "About %s in ten of its %s are left." % [["two", "three", "four", "five", "six", "seven", "eight", "nine"][clampi(roundi(share * 10.0), 2, 9) - 2], of] if share < 0.9 else "Its %s are whole." % of

# For the world map's panel (WorldTowns.get_map_lines) and, from `far`, a town's card on the Trade page.
static func get_lines(there: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	if not there.has(WOODS):
		return lines
	var way: String = str(there.get("sees", ""))
	if bool(there.get("city", false)) or there.has("people") and is_city(there):
		lines.append("A city: it keeps its own woods, and burns other places'." if float(there[WOODS]) >= 0.0 else "A city: its timber comes from other places' woods.")
	elif way != "":
		lines.append("Most there %s." % LandWays.NAMES[way])
	for what: String in KINDS:
		if float(there[what]) >= 0.0:
			lines.append(describe_left(float(there[what]), what))
	return lines

static func get_map_lines(world: WorldMapData, settlement: WorldMapData.Settlement, there: Dictionary) -> Array[String]:
	var lines: Array[String] = ["%s over its doors." % str(LandWays.SIGN_NAMES[get_sign(world, settlement)]).capitalize()]
	lines.append_array(get_lines(there))
	return lines

# The places the player's towns took the last of something from, for the map.
static func get_marked(world: WorldMapData) -> Array[int]:
	var towns: Dictionary = (world.get_meta(WorldTowns.SHOWN, {}) as Dictionary).get("towns", {})
	var marked: Array[int] = []
	for id: int in towns:
		if not (towns[id].get("bare", {}) as Dictionary).is_empty():
			marked.append(id)
	return marked

# A town taken in hand (TakenTown.make) is found as its people and the player's own carts left it: the woods nearest its heart
# went first, up to what is gone, and no more than most of them.
static func thin(town: City, standing: float) -> void:
	if standing < 0.0 or standing >= 1.0 or not town.woodland.has_map():
		return
	var middle: Vector2 = Vector2(town.logistics.map_size()) * 0.5
	var trees: Array[Vector2i] = []
	for y: int in town.local_map.size():
		for x: int in (town.local_map[y] as Array).size():
			if town.woodland.is_wooded(Vector2i(x, y)):
				trees.append(Vector2i(x, y))
	trees.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da: float = (Vector2(a) - middle).length_squared()
		var db: float = (Vector2(b) - middle).length_squared()
		return da < db or da == db and TownWoodland.is_before(a, b))
	for tile: Vector2i in trees.slice(0, int(float(trees.size()) * minf(1.0 - standing, EconomyBalance.FAR_THIN_MOST))):
		town.woodland.fell(tile)
	town.woodland.land_version += 1
	town.logistics.mark_layout_changed()
