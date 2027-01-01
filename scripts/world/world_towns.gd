class_name WorldTowns
extends RefCounted

# The world's other towns, lived a year at a time (docs/LIVING_WORLD.md). They live by the same causes as the player's:
# what their land bears in the year's weather, what comes by road from towns with more, war, fever and hunger. They
# grow, trade, starve, are sacked, empty and are settled again, and people carry their beliefs from one to another.
#
# Not saved. WorldWars.replay works it out with the wars, from the world itself and what the player's towns did, so the
# same game always has the same history. On for games whose towns began with it (front["living"], WholeWorld).
#
# A town in the replay's state["towns"], {settlement id: {
#   "people", "land" (people its fields and waters feed in a fair year), "craft" (0 to 1: what its trades have come to),
#   "folk" ({people id: part}), "food" (last year's food against its need), "empty" (the year it emptied, -1 while
#   lived in), "peak", "name", "at", "region", "port"}}. A town founded since the game began (found) comes after the
# world's own, in the order they were founded, and has its roads in state["links"]. What happened goes in state["town_log"]: [{"year", "town", "kind", "people", "to"}].

const HUNGER: String = "hunger"
const FEVER: String = "fever"
const SACK: String = "sack"
const EMPTIED: String = "emptied"
const SETTLED: String = "settled_again"
const GREW: String = "grew"
const FOUNDED: String = "founded"
# A trade there undone by the player's (TradeWake).
const UNDONE: String = "undone"

const FOUNDING_PEOPLE: String = "founding_people"
const LINKS: String = "town_links"
# How well a landscape feeds people, against the plains.
const FEEDS: Dictionary = {"Plains": 1.12, "Hills": 1.02, "Highlands": 0.92, "Mountains": 0.82, "Ice": 0.6, "desert": 0.75, "tundra": 0.75, "steppe": 0.95, "savanna": 0.98, "grassland": 1.05, "woodland": 1.05, "forest": 1.0, "jungle": 0.95}

# Kept in a town's product lines, as TradeLands is.
const KEY: String = "living_world"
# On the world, for the map's panel: the last state drawn.
const SHOWN: String = "town_state"

static func turn_on(city: City) -> void:
	city.product_lines[KEY] = true

static func is_on(city: City) -> bool:
	return bool(city.product_lines.get(KEY, false))

# --- The start ----------------------------------------------------------------------------------------------

# How many lived in each settlement when the world began, whatever the map shows now.
static func get_founding_people(world: WorldMapData) -> Dictionary:
	if not world.has_meta(FOUNDING_PEOPLE):
		var people: Dictionary = {}
		for settlement: WorldMapData.Settlement in world.settlements:
			if not settlement.is_new:
				people[settlement.id] = settlement.population
		world.set_meta(FOUNDING_PEOPLE, people)
	return world.get_meta(FOUNDING_PEOPLE)

static func begin(world: WorldMapData, state: Dictionary) -> void:
	state["towns"] = {}
	state["town_log"] = []
	state["links"] = {}
	var founding: Dictionary = get_founding_people(world)
	for settlement: WorldMapData.Settlement in world.settlements:
		var region: WorldMapData.Region = world.get_region(settlement.region_id)
		if region == null or settlement.is_new:
			continue
		var feeds: float = get_feeds(region, settlement.is_port)
		var people: float = float(founding[settlement.id])
		# A great city never fed itself: it lives by what its trades bring in.
		feeds *= 0.82 if people >= EconomyBalance.TRADE_CITY_PEOPLE else 1.0
		# A place goods come to easily needn't be where the bread grows: some live on poor ground by what is carted in, and
		# others have it to sell. Where the roads are bad a town is as big as its land.
		var ease: float = (get_links(world)[settlement.id] as Dictionary).values().reduce(func(most: float, link: float) -> float: return maxf(most, link), 0.0)
		var apart: float = EconomyBalance.WORLD_LANDS_APART * clampf(ease / 0.6, 0.0, 1.0)
		var luck: float = lerpf(0.92 - apart, 1.12 + apart, float(posmod(hash([world.world_seed, settlement.id, "land"]), 1000)) / 999.0)
		state["towns"][settlement.id] = {"people": people, "land": people * feeds * luck, "craft": 0.45 if people >= EconomyBalance.TRADE_CITY_PEOPLE else 0.2, "folk": {WorldPeoples.get_of_region(world, region.id): 1.0}, "food": 1.0, "empty": -1, "peak": people, "name": settlement.name, "at": settlement.position, "region": region.id, "port": settlement.is_port}

# How well a place feeds people, against a plain with no river.
static func get_feeds(region: WorldMapData.Region, port: bool) -> float:
	var feeds: float = 1.06 if port or region.has_river else 1.0
	for part: String in region.landscape.split(" and "):
		feeds *= float(FEEDS.get(part, 1.0))
	return feeds

# {settlement: {other settlement: how much of what it wants can come that way, 0 to 1}}, by road, and by sea between ports.
static func get_links(world: WorldMapData) -> Dictionary:
	if world.has_meta(LINKS):
		return world.get_meta(LINKS)
	var links: Dictionary = {}
	for settlement: WorldMapData.Settlement in world.settlements:
		if not settlement.is_new:
			links[settlement.id] = {}
	var ends: Callable = func(one: int, other: int, ease: float) -> void:
		if links.has(one) and links.has(other) and one != other:
			links[one][other] = maxf(ease, float(links[one].get(other, 0.0)))
			links[other][one] = links[one][other]
	for road: WorldMapData.Road in world.roads:
		ends.call(road.from_settlement_id, road.to_settlement_id, [0.35, 0.6, 0.9][clampi(road.road_class, 0, 2)])
	var ports: Array = world.settlements.filter(func(settlement: WorldMapData.Settlement) -> bool: return settlement.is_port and not settlement.is_new)
	for index: int in ports.size():
		for other: int in range(index + 1, ports.size()):
			var far: float = world.wrapped_distance(ports[index].position, ports[other].position)
			if far < EconomyBalance.WORLD_SEA_REACH:
				ends.call(ports[index].id, ports[other].id, 0.8 * (1.0 - far / EconomyBalance.WORLD_SEA_REACH) + 0.1)
	world.set_meta(LINKS, links)
	return links

# --- The year -----------------------------------------------------------------------------------------------

# After the year's wars (WorldWars.fight_year), which say whose land is whose and who fights whom.
static func live_year(world: WorldMapData, state: Dictionary, year: int) -> void:
	var towns: Dictionary = state["towns"]
	var links: Dictionary = get_all_links(world, state)
	var crowns: Dictionary = {}
	for id: int in towns:
		crowns[id] = state["owners"][int(towns[id]["region"])]
	var fought: Dictionary = get_fought_over(state, year)
	var spare: Dictionary = {}
	for id: int in towns:
		var town: Dictionary = towns[id]
		follow_lived(state, id, year)
		if int(town["empty"]) >= 0 or town.has("lived"):
			continue
		var region: int = town["region"]
		var made: float = float(town["land"]) * get_harvest(world, state, crowns[id], region, year) * (1.0 + EconomyBalance.WORLD_CRAFT_FEEDS * float(town["craft"])) * WorldAges.get_yield(state, town, year)
		town["made"] = made
		spare[id] = made - float(town["people"])
	trade(towns, links, crowns, state["foes"], spare)
	TradeWake.feed(state, year)
	for id: int in towns:
		var town: Dictionary = towns[id]
		if int(town["empty"]) >= 0 or town.has("lived"):
			continue
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = hash([world.world_seed, id, year, "town year"])
		live_town(state, id, year, float(fought.get(int(town["region"]), 0.0)), rng)
	TradeWake.undo(world, state, year)
	FarLand.turn(world, state, links, year)
	wander(state, links, crowns, year)
	WorldAges.live_year(world, state, links, crowns, fought, year)
	resettle(world, state, links, crowns, year)
	for region: int in state["people"].keys():
		state["people"][region] = 0
	for id: int in towns:
		var region: int = towns[id]["region"]
		state["people"][region] = int(state["people"].get(region, 0)) + roundi(towns[id]["people"])

# A town the player lives in is as they have made it; the record only counts its people (TakenTown).
static func follow_lived(state: Dictionary, id: int, year: int) -> void:
	var told: Dictionary = (state["facts"].get("lived", {}) as Dictionary).get(id, {})
	var last: int = told.keys().reduce(func(most: int, one: int) -> int: return maxi(most, one) if one <= year else most, -1)
	if last < 0:
		return
	var town: Dictionary = state["towns"][id]
	# Let go: it goes on from the people it had then.
	if (state["facts"].get("let_go", {}) as Dictionary).get(id, []).any(func(gone: int) -> bool: return gone <= year and gone >= last):
		town.erase("lived")
		if last < year:
			return
		# The fields and trades that fed them then are still there.
		town["land"] = maxf(float(town["land"]), float(told[last]) / (1.0 + EconomyBalance.WORLD_CRAFT_FEEDS * float(town["craft"])))
	else:
		town["lived"] = true
	town["people"] = float(told[last])
	town["food"] = 1.0
	town["empty"] = -1
	town["leaving"] = 0.0

# The year's crop against a fair one: the whole people's weather, the region's own, and what its crown says of the year.
static func get_harvest(world: WorldMapData, state: Dictionary, crown: int, region: int, year: int) -> float:
	# One weather for the player's towns and everyone else's, in games begun with it.
	if bool((state["facts"] as Dictionary).get(WorldWeather.SHARED, false)):
		return WorldWeather.get_crop(world, world.get_region(region).centroid, year) * get_climate(world, region, year)
	var wide: float = float(posmod(hash([world.world_seed, WorldPeoples.get_of_region(world, region), year, "weather"]), 1000)) / 999.0
	var near: float = float(posmod(hash([world.world_seed, region, year, "weather here"]), 1000)) / 999.0
	var crop: float = (1.0 + EconomyBalance.WORLD_WEATHER * (wide + near - 1.0)) * get_climate(world, region, year)
	match NationPolicy.get_event(state["nations"][crown], year) if (state["nations"] as Dictionary).has(crown) else NationPolicy.PEACE:
		NationPolicy.POOR_HARVEST: crop -= EconomyBalance.WORLD_POOR_YEAR
		NationPolicy.GOOD_YEARS: crop += EconomyBalance.WORLD_POOR_YEAR * 0.5
	return crop

# Lifetimes warmer or colder, wetter or drier than the last: a region's land bears more for a few generations, then less.
# 1 the year the game begins.
static func get_climate(world: WorldMapData, region: int, year: int) -> float:
	var lot: int = hash([world.world_seed, region, "climate"])
	var span: float = lerpf(110.0, 260.0, float(posmod(lot, 997)) / 996.0)
	var swing: float = EconomyBalance.WORLD_CLIMATE * (float(posmod(lot / 997, 1009)) / 504.0 - 1.0)
	return 1.0 + swing * sin(float(year) / span * TAU)

# {region: how hard war lay on it}: the land that changed hands, and less, both sides' borders where nothing did.
static func get_fought_over(state: Dictionary, year: int) -> Dictionary:
	var fought: Dictionary = {}
	for index: int in range((state["log"] as Array).size() - 1, -1, -1):
		var entry: Dictionary = state["log"][index]
		if int(entry["year"]) != year:
			break
		if entry["kind"] == "war" and int(entry["region"]) >= 0:
			fought[int(entry["region"])] = 1.0
	return fought

# Food goes where it is short, along the roads and over the sea, but not to a crown one's own is fighting. The hungrier
# ask first in no order: every town with some to spare shares it among those who can reach it by how much they lack.
static func trade(towns: Dictionary, links: Dictionary, crowns: Dictionary, foes: Dictionary, spare: Dictionary) -> void:
	var asked: Dictionary = {}
	for id: int in spare:
		if float(spare[id]) >= 0.0:
			continue
		for other: int in links[id]:
			if float(spare.get(other, 0.0)) > 0.0 and int(foes.get(crowns[id], -2)) != int(crowns[other]) and int(foes.get(crowns[other], -2)) != int(crowns[id]):
				asked[other] = float(asked.get(other, 0.0)) - float(spare[id]) * float(links[id][other])
	var came: Dictionary = {}
	for id: int in spare:
		var town: Dictionary = towns[id]
		var partners: int = 0
		for other: int in links[id]:
			if not spare.has(other) or int(foes.get(crowns[id], -2)) == int(crowns[other]) or int(foes.get(crowns[other], -2)) == int(crowns[id]):
				continue
			partners += 1
			if float(spare[id]) < 0.0 and float(spare[other]) > 0.0:
				var part: float = -float(spare[id]) * float(links[id][other])
				came[id] = float(came.get(id, 0.0)) + part * minf(1.0, float(spare[other]) * EconomyBalance.WORLD_SELLS / maxf(1.0, float(asked[other])))
		town["partners"] = partners
		# The most a place's trades can come to beside its neighbours: the greatest of them makes things for the rest.
		var rival: float = 0.0
		for other: int in links[id]:
			rival = maxf(rival, float(towns[other]["people"]) * float(links[id][other])) if towns.has(other) else rival
		town["reach"] = 0.0 if partners == 0 else float(town["people"]) / maxf(1.0, float(town["people"]) + rival)
	for id: int in spare:
		var people: float = maxf(1.0, float(towns[id]["people"]))
		towns[id]["food"] = (float(towns[id]["made"]) + minf(float(came.get(id, 0.0)), maxf(0.0, -float(spare[id])))) / people

static func live_town(state: Dictionary, id: int, year: int, fought: float, rng: RandomNumberGenerator) -> void:
	var town: Dictionary = state["towns"][id]
	var before: float = town["people"]
	var food: float = town["food"]
	# Trades grow in peace among neighbours to sell to, and come apart in war and want.
	var craft: float = float(town["craft"])
	craft += EconomyBalance.WORLD_CRAFT_GROWS * minf(3.0, 1.0 + float(town["partners"])) * (float(town["reach"]) - craft) if food >= 1.0 and fought <= 0.0 else -EconomyBalance.WORLD_CRAFT_FALLS * (craft if food >= 0.9 else craft * 2.0)
	# Those who live by the plough owe part of the harvest away, in rent and for iron and salt, before there is bread for one
	# child more. So farm towns keep grain to sell, and those who live by their trades can grow on it.
	var owed: float = EconomyBalance.WORLD_FARMS_OWE * (1.0 - clampf(craft / EconomyBalance.WORLD_LIVES_BY_CRAFT, 0.0, 1.0))
	var people: float = before * (1.0 + EconomyBalance.WORLD_GROWTH * clampf((food - 0.92 - owed) / 0.16, 0.0, 1.0))
	town["leaving"] = 0.0
	if food < 0.95:
		var short: float = 0.95 - food
		people -= before * minf(0.2, short * EconomyBalance.WORLD_HUNGER_KILLS)
		town["leaving"] = minf(people * 0.3, before * short * EconomyBalance.WORLD_HUNGER_MOVES)
		if short >= EconomyBalance.WORLD_HUNGER_TOLD:
			tell(state, year, id, HUNGER, before - people + float(town["leaving"]))
	if rng.randf() < EconomyBalance.WORLD_FEVER * pow(before / 10000.0, 0.4) * (1.5 if food < 0.95 else 1.0):
		var died: float = people * rng.randf_range(0.03, EconomyBalance.WORLD_FEVER_MOST)
		people -= died
		tell(state, year, id, FEVER, died)
	if fought > 0.0:
		var lost: float = people * rng.randf_range(0.04, EconomyBalance.WORLD_SACK_MOST) * fought
		people -= lost
		town["leaving"] = float(town["leaving"]) + people * 0.06
		craft *= 0.7
		tell(state, year, id, SACK, lost)
	town["craft"] = clampf(craft, 0.0, 1.0)
	people -= float(town["leaving"])
	town["people"] = people
	if people >= float(town["peak"]) * 1.5:
		town["peak"] = people
		tell(state, year, id, GREW, people)
	# What it once was is forgotten in a lifetime.
	town["peak"] = maxf(people, float(town["peak"]) * 0.995)

# Those who leave go where there is bread and a road to it, and take what they hold to with them. The rest are on the
# roads: they are who comes to the player's towns.
static func wander(state: Dictionary, links: Dictionary, crowns: Dictionary, year: int) -> void:
	var towns: Dictionary = state["towns"]
	state["roads"] = {}
	for id: int in towns:
		var town: Dictionary = towns[id]
		var leaving: float = float(town.get("leaving", 0.0))
		if town.has("lived"):
			continue
		if int(town["empty"]) < 0 and is_given_up(town):
			leaving += float(town["people"])
			tell(state, year, id, EMPTIED, float(town["people"]))
			town["people"] = 0.0
			town["empty"] = year
		town["leaving"] = 0.0
		# In good years too the young go where there is more to do than here.
		var best: int = -1
		for other: int in links[id]:
			if towns.has(other) and int(towns[other]["empty"]) < 0 and float(towns[other]["people"]) > float(town["people"]) * 2.0 and float(towns[other]["craft"]) > float(town["craft"]) and float(towns[other]["food"]) >= 1.0 and (best < 0 or float(towns[other]["people"]) > float(towns[best]["people"])):
				best = other
		if best >= 0 and int(town["empty"]) < 0:
			var drawn: float = float(town["people"]) * EconomyBalance.WORLD_CITY_DRAWS * float(links[id][best])
			town["people"] = float(town["people"]) - drawn
			welcome(towns[best], drawn, town["folk"])
		if leaving <= 0.0:
			continue
		var total: float = 0.0
		var pull: Dictionary = {}
		for other: int in links[id]:
			var there: Dictionary = towns.get(other, {})
			if not there.is_empty() and int(there["empty"]) < 0 and float(there["food"]) > 1.0:
				pull[other] = float(links[id][other]) * sqrt(float(there["people"])) * (float(there["food"]) - 0.9) * (1.5 if crowns[other] == crowns[id] else 1.0)
				total += float(pull[other])
		var settled: float = leaving * EconomyBalance.WORLD_FIND_A_HOME if total > 0.0 else 0.0
		for other: int in pull:
			welcome(towns[other], settled * float(pull[other]) / total, town["folk"])
		state["roads"][id] = leaving - settled

# Too few to live there, or a village that has lost so many it can't keep its mill and its fields: in a hungry year the
# rest go too.
static func is_given_up(town: Dictionary) -> bool:
	var people: float = town["people"]
	return float(town["food"]) < 0.97 and (people < EconomyBalance.WORLD_EMPTY_BELOW or people < EconomyBalance.WORLD_VILLAGE and people < float(town["peak"]) * EconomyBalance.WORLD_GIVES_UP)

static func welcome(town: Dictionary, people: float, folk: Dictionary) -> void:
	var before: float = town["people"]
	var after: float = before + people
	if after <= 0.0:
		return
	var parts: Dictionary = {}
	for id: int in town["folk"]:
		parts[id] = float(town["folk"][id]) * before / after
	for id: int in folk:
		parts[id] = float(parts.get(id, 0.0)) + float(folk[id]) * people / after
	# A few families are soon as everyone else is.
	var most: int = parts.keys()[0]
	for id: int in parts:
		most = id if float(parts[id]) > float(parts[most]) else most
	for id: int in parts.keys():
		if float(parts[id]) < 0.01:
			parts[most] = float(parts[most]) + float(parts[id])
			parts.erase(id)
	town["folk"] = parts
	town["people"] = after

# Empty houses and cleared fields draw a crowded neighbour's younger children, once the bad years are forgotten.
static func resettle(world: WorldMapData, state: Dictionary, links: Dictionary, crowns: Dictionary, year: int) -> void:
	var towns: Dictionary = state["towns"]
	for id: int in towns:
		var town: Dictionary = towns[id]
		if int(town["empty"]) < 0 or year - int(town["empty"]) < EconomyBalance.WORLD_EMPTY_YEARS:
			continue
		if posmod(hash([world.world_seed, id, year, "settled again"]), 100) >= EconomyBalance.WORLD_RESETTLE_PERCENT:
			continue
		var from: int = -1
		for other: int in links[id]:
			if towns.has(other) and int(towns[other]["empty"]) < 0 and float(towns[other]["people"]) > EconomyBalance.WORLD_SENDS_FROM and (from < 0 or float(towns[other]["people"]) > float(towns[from]["people"])):
				from = other
		if from < 0:
			continue
		var sent: float = minf(float(towns[from]["people"]) * 0.1, maxf(EconomyBalance.WORLD_EMPTY_BELOW * 2.0, float(town["land"]) * 0.25))
		towns[from]["people"] = float(towns[from]["people"]) - sent
		town["empty"] = -1
		town["craft"] = 0.1
		town["peak"] = sent
		town["folk"] = {}
		town.erase("makers")
		welcome(town, sent, towns[from]["folk"])
		tell(state, year, id, SETTLED, sent, from)

# --- New towns -----------------------------------------------------------------------------------------------

# The roads and sea ways, with those of the towns founded since.
static func get_all_links(world: WorldMapData, state: Dictionary) -> Dictionary:
	var links: Dictionary = get_links(world)
	if (state["links"] as Dictionary).is_empty():
		return links
	links = links.duplicate()
	for id: int in state["links"]:
		links[id] = (links.get(id, {}) as Dictionary).merged(state["links"][id])
	return links

# A crown that settles empty land sends people to live there, from its greatest town within reach. Land with a town on
# it already has all it needs.
static func found(world: WorldMapData, state: Dictionary, crown: int, region: int, year: int) -> void:
	var towns: Dictionary = state["towns"]
	var from: int = -1
	for id: int in towns:
		if int(towns[id]["region"]) == region:
			return
		if int(towns[id]["empty"]) < 0 and state["owners"][int(towns[id]["region"])] == crown and float(towns[id]["people"]) > EconomyBalance.WORLD_SENDS_FROM and (from < 0 or float(towns[id]["people"]) > float(towns[from]["people"])):
			from = id
	if from < 0:
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([world.world_seed, region, "new town"])
	var place: Dictionary = choose_place(world, region, rng)
	if place.is_empty():
		return
	var land: WorldMapData.Region = world.get_region(region)
	var sent: float = minf(float(towns[from]["people"]) * EconomyBalance.WORLD_FOUNDS_PART, EconomyBalance.WORLD_FOUNDS_MOST)
	towns[from]["people"] = float(towns[from]["people"]) - sent
	var id: int = towns.keys().max() + 1
	id = maxi(id, get_founding_people(world).size())
	towns[id] = {"people": sent, "land": lerpf(EconomyBalance.WORLD_NEW_LAND[0], EconomyBalance.WORLD_NEW_LAND[1], pow(rng.randf(), 2.0)) * get_feeds(land, place["port"]), "craft": 0.05, "folk": (towns[from]["folk"] as Dictionary).duplicate(), "food": 1.0, "empty": -1, "peak": sent, "name": name_town(world, state, region, rng), "at": place["at"], "region": region, "port": place["port"]}
	# A track to the nearest towns, and the sea to any port in reach.
	var near: Array = towns.keys().filter(func(other: int) -> bool: return other != id)
	near.sort_custom(func(a: int, b: int) -> bool: return world.wrapped_distance(place["at"], towns[a]["at"]) < world.wrapped_distance(place["at"], towns[b]["at"]))
	for index: int in near.size():
		var far: float = world.wrapped_distance(place["at"], towns[near[index]]["at"])
		var ease: float = 0.35 if index < 3 else 0.0
		if place["port"] and towns[near[index]]["port"] and far < EconomyBalance.WORLD_SEA_REACH:
			ease = maxf(ease, 0.8 * (1.0 - far / EconomyBalance.WORLD_SEA_REACH) + 0.1)
		if ease > 0.0:
			for pair: Array in [[id, near[index]], [near[index], id]]:
				if not state["links"].has(pair[0]):
					state["links"][pair[0]] = {}
				state["links"][pair[0]][pair[1]] = ease
	tell(state, year, id, FOUNDED, sent, from)

# Where in a region people would build: near its heart, low and green, by the water if there is any. {"at", "port"}.
static func choose_place(world: WorldMapData, region: int, rng: RandomNumberGenerator) -> Dictionary:
	var land: WorldMapData.Region = world.get_region(region)
	var width: int = world.political_size.x
	var spread: int = ceili(sqrt(float(land.cell_count)))
	var heart: Vector2i = world.political_cell_at(land.centroid)
	var best: Dictionary = {}
	var most: float = -INF
	for step: int in 60:
		var cell: Vector2i = Vector2i(posmod(heart.x + rng.randi_range(-spread, spread), width), clampi(heart.y + rng.randi_range(-spread, spread), 1, world.political_size.y - 2))
		var at: Vector2 = world.political_cell_center(cell)
		if world.region_grid[cell.y * width + cell.x] != region or not world.is_land_at(at):
			continue
		var ground: Color = world.terrain_at(at)
		var port: bool = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].any(func(by: Vector2i) -> bool: return world.region_grid[(cell.y + by.y) * width + posmod(cell.x + by.x, width)] < 0)
		var worth: float = ground.g - ground.r - ground.a * 2.0 + (0.6 if port else 0.0)
		if worth > most:
			most = worth
			best = {"at": at, "port": port}
	return best

# Named in the tongue of whoever's homeland it is, and like no other town.
static func name_town(world: WorldMapData, state: Dictionary, region: int, rng: RandomNumberGenerator) -> String:
	var names: WorldNameGenerator = WorldNameGenerator.new(rng)
	for id: int in state["towns"]:
		names.used[state["towns"][id]["name"]] = true
	return names.place_name(posmod(hash([world.world_seed, WorldPeoples.get_of_region(world, region), "tongue"]), 64))

# Puts the towns founded since on the world map. Whether there were any it lacked. A loaded game, or another one on the
# same world, starts from the world's own.
static func show_new(world: WorldMapData, state: Dictionary) -> bool:
	var own: int = get_founding_people(world).size()
	var many: int = maxi(own, (state["towns"] as Dictionary).keys().max() + 1) if not (state.get("towns", {}) as Dictionary).is_empty() else own
	var changed: bool = world.settlements.size() != many
	world.settlements.resize(mini(world.settlements.size(), many))
	for id: int in range(own, many):
		var town: Dictionary = state["towns"][id]
		if id < world.settlements.size() and world.settlements[id].name == town["name"]:
			world.settlements[id].kingdom_id = state["owners"][int(town["region"])]
			continue
		var settlement: WorldMapData.Settlement = WorldMapData.Settlement.new()
		settlement.id = id
		settlement.name = town["name"]
		settlement.position = town["at"]
		settlement.region_id = town["region"]
		settlement.kingdom_id = state["owners"][int(town["region"])]
		settlement.is_port = town["port"]
		settlement.is_new = true
		if id < world.settlements.size():
			world.settlements[id] = settlement
		else:
			world.settlements.append(settlement)
		changed = true
	return changed

static func tell(state: Dictionary, year: int, id: int, kind: String, people: float, to: int = -1) -> void:
	state["town_log"].append({"year": year, "town": id, "kind": kind, "people": roundi(people), "to": to, "name": state["towns"][id]["name"], "to_name": state["towns"][to]["name"] if to >= 0 else ""})

# --- What the game takes from it -----------------------------------------------------------------------------

# Shows how many live where on the world map. Whether anything changed.
static func draw(world: WorldMapData, state: Dictionary) -> bool:
	var founding: Dictionary = get_founding_people(world)
	var changed: bool = false
	world.set_meta(SHOWN, {"towns": state.get("towns", {}), "town_log": state.get("town_log", []), "crowns": state.get("crowns", {}), "ages": state.get("ages", {})})
	changed = show_new(world, state)
	for settlement: WorldMapData.Settlement in world.settlements:
		var people: int = roundi((state["towns"] as Dictionary)[settlement.id]["people"]) if state.has("towns") and (state["towns"] as Dictionary).has(settlement.id) else int(founding.get(settlement.id, 0))
		if settlement.population != people:
			settlement.population = people
			settlement.tier = get_tier(people)
			changed = true
	if changed:
		world.notify_changed(WorldMapData.LAYER_SETTLEMENTS)
	return changed

static func get_tier(people: int) -> int:
	if people >= 40000:
		return WorldMapData.TIER_GREAT_CITY
	if people >= 12000:
		return WorldMapData.TIER_CITY
	return WorldMapData.TIER_TOWN if people >= 2000 else WorldMapData.TIER_VILLAGE

# Where a town's newcomers set out from, nearest and worst off weighing most: [{"town", "name", "part", "why", "folk"}].
static func get_sources(world: WorldMapData, state: Dictionary, position: Vector2, year: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for id: int in state.get("towns", {}):
		var town: Dictionary = state["towns"][id]
		var far: float = world.wrapped_distance(position, town["at"]) / EconomyBalance.WORLD_WALK
		if far > 4.0:
			continue
		# Someone always leaves a town; many leave a bad year.
		var set_out: float = float(town["people"]) * 0.002 + float((state.get("roads", {}) as Dictionary).get(id, 0.0))
		var part: float = sqrt(set_out) * exp(-far)
		if part > 0.0:
			found.append({"town": id, "name": town["name"], "part": part, "why": get_why(state, id, year), "folk": (town["folk"] as Dictionary).duplicate()})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["town"]) < int(b["town"]) if is_equal_approx(a["part"], b["part"]) else float(a["part"]) > float(b["part"]))
	return found.slice(0, 6)

# How many people a year leave the world's towns and could come to this one. A greater town is heard of farther off, but
# there are only so many people out there: a city can't go on growing by newcomers as fast as a village does.
static func count_on_the_roads(world: WorldMapData, state: Dictionary, position: Vector2, people: int) -> float:
	var heard_to: float = 1.0 + maxf(0.0, log(float(people) / EconomyBalance.WORLD_HEARD_OF) / log(10.0))
	var total: float = 0.0
	for id: int in state.get("towns", {}):
		var town: Dictionary = state["towns"][id]
		var far: float = world.wrapped_distance(position, town["at"]) / EconomyBalance.WORLD_WALK
		total += (float(town["people"]) * EconomyBalance.WORLD_LEAVES + float((state.get("roads", {}) as Dictionary).get(id, 0.0))) * exp(-far / heard_to)
	return total

# How much of a town's draw is met by the people there are to answer it: all of it while few are wanted, 1 where the
# world isn't lived. `families` are those who would come in a month if there were no end of them.
static func get_answered(city: City, families: float) -> float:
	if not city.defense.front.has("on_the_roads") or families <= 0.0:
		return 1.0
	var able: float = get_able(city) / 12.0
	return able / (able + families)

# Families a year who leave the country round about and could come to this town rather than another of the player's.
static func get_able(city: City) -> float:
	return float(city.defense.front.get("on_the_roads", 0.0)) * GoodName.get_share(city) / EconomyBalance.TAKEN_FAMILY

# What a year in the world brings one of the player's towns (TownFront.turn): how many live in the towns it trades with, who
# may come to it and what they hold to, and what was heard from near by. Kept in the town's front, so it is saved.
static func reach(city: City, world: WorldMapData, state: Dictionary, position: Vector2, year: int, on: Array[Dictionary] = []) -> Array[String]:
	for town: Dictionary in NationTrade.get_towns(city):
		if (state["towns"] as Dictionary).has(int(town["id"])):
			town["people"] = maxi(1, roundi(state["towns"][int(town["id"])]["people"]))
	TradeWake.hear(city, world, state, year, on)
	FarLand.hear(city, world, state, year)
	var sources: Array[Dictionary] = get_sources(world, state, position, year)
	var whole: Dictionary = {}
	for source: Dictionary in sources:
		for id: int in source["folk"]:
			whole[id] = float(whole.get(id, 0.0)) + float(source["folk"][id]) * float(source["part"])
		source["counts"] = WorldPeoples.mix(world, source["folk"])
		var most: int = -1
		for id: int in source["folk"]:
			most = id if most < 0 or float(source["folk"][id]) > float(source["folk"][most]) else most
		source["people"] = WorldPeoples.get_people(world, most).get("name", "")
	city.defense.front["sources"] = sources
	city.defense.front["on_the_roads"] = count_on_the_roads(world, state, position, TownQuarters.get_town_people(city))
	if not whole.is_empty():
		city.regional_value_counts = WorldPeoples.mix(world, whole)
	var known: Array = NationTrade.get_towns(city).map(func(town: Dictionary) -> int: return int(town["id"])) + sources.slice(0, 3).map(func(source: Dictionary) -> int: return int(source["town"]))
	var heard: Array[String] = []
	for index: int in range((state["town_log"] as Array).size() - 1, -1, -1):
		var entry: Dictionary = state["town_log"][index]
		if int(entry["year"]) < year - 1:
			break
		if known.has(int(entry["town"])):
			heard.append(describe(world, entry))
	return heard

# Hard times near by put more families on the roads.
static func are_roads_full(city: City) -> bool:
	return (city.defense.front.get("sources", []) as Array).filter(func(source: Dictionary) -> bool: return source["why"] != "").size() >= 2

# Which of them this month's newcomers left, {} where the world isn't lived.
static func choose_source(city: City, month: int) -> Dictionary:
	var sources: Array = city.defense.front.get("sources", [])
	var total: float = sources.reduce(func(sum: float, source: Dictionary) -> float: return sum + float(source["part"]), 0.0)
	var pick: float = float(posmod(hash([city.founding_seed, month, "left home"]), 10000)) / 10000.0 * total
	for source: Dictionary in sources:
		pick -= float(source["part"])
		if pick < 0.0:
			return source
	return {}

# Where a family came from, for as long as it lives here.
static func remember_origin(city: City, household: Household, source: Dictionary) -> void:
	var origins: Dictionary = city.defense.front.get("origins", {})
	# An id can be a gone family's.
	origins.erase(household.id)
	household.came_from = str(source.get("name", TownOrigins.AWAY))
	if source.is_empty():
		return
	for id: int in origins.keys():
		if city.get_household_by_id(id) == null:
			origins.erase(id)
	origins[household.id] = "from %s%s" % [source["name"], " " + str(source["why"]) if source["why"] != "" else ""]
	city.defense.front["origins"] = origins

static func get_origin(city: City, household: Household) -> String:
	return str((city.defense.front.get("origins", {}) as Dictionary).get(household.id, ""))

# What the map's panel says of a settlement: whose people live there, and the last thing that befell it.
static func get_map_lines(world: WorldMapData, settlement: WorldMapData.Settlement) -> Array[String]:
	var lines: Array[String] = []
	var state: Dictionary = world.get_meta(SHOWN, {})
	var town: Dictionary = (state.get("towns", {}) as Dictionary).get(settlement.id, {})
	var folk: Dictionary = town.get("folk", {WorldPeoples.get_of_region(world, settlement.region_id): 1.0})
	var ids: Array = folk.keys()
	ids.sort_custom(func(a: int, b: int) -> bool: return float(folk[a]) > float(folk[b]))
	var first: Dictionary = WorldPeoples.get_people(world, ids[0]) if not ids.is_empty() else {}
	if not first.is_empty():
		lines.append(WorldPeoples.describe(first))
		if ids.size() > 1 and float(folk[ids[1]]) >= 0.1:
			lines.append("One in %d is of the %s people." % [roundi(1.0 / float(folk[ids[1]])), WorldPeoples.get_people(world, ids[1])["name"]])
	lines.append_array(TownLife.describe_far(world, state, settlement.id))
	lines.append_array(WorldAges.get_town_lines(state, town, settlement.kingdom_id))
	lines.append_array(FarLand.get_map_lines(world, settlement, town))
	var log: Array = state.get("town_log", [])
	var before: int = lines.size()
	for index: int in range(log.size() - 1, -1, -1):
		if int(log[index]["town"]) == settlement.id:
			lines.append("Year %d: %s" % [int(log[index]["year"]) + 1, describe(world, log[index])])
			if lines.size() >= before + 3:
				break
	return lines

# What a family says it left behind, from the last three years there.
static func get_why(state: Dictionary, id: int, year: int) -> String:
	for index: int in range((state["town_log"] as Array).size() - 1, -1, -1):
		var entry: Dictionary = state["town_log"][index]
		if int(entry["year"]) < year - 3:
			break
		if int(entry["town"]) == id and (entry["kind"] as String) in [HUNGER, FEVER, SACK, EMPTIED]:
			return {HUNGER: "after a hungry year", FEVER: "after the fever", SACK: "when soldiers took it", EMPTIED: "when the last families left it"}[entry["kind"]]
	return ""

static func describe(world: WorldMapData, entry: Dictionary) -> String:
	var name: String = entry["name"]
	var people: String = "%d" % int(entry["people"])
	match str(entry["kind"]):
		HUNGER: return "%s went hungry, and lost %s people." % [name, people]
		FEVER: return "Fever killed %s people in %s." % [people, name]
		SACK: return "Soldiers sacked %s. %s people died." % [name, people]
		EMPTIED: return "The last families left %s. It stands empty." % name
		SETTLED: return "%s people from %s settled the empty houses of %s." % [people, entry["to_name"], name]
		UNDONE: return TradeWake.describe_undone(name, entry["trade"], entry["fate"], int(entry["families"])) + "."
		FarLand.STRIPPED: return FarLand.describe_stripped(name, entry)
		FOUNDED: return "%s people from %s founded %s." % [people, entry["to_name"], name]
	return "%s has grown to %s people." % [name, people]
