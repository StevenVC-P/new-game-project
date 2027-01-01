class_name RegionFacts
extends RefCounted

# What a region's place on the map means for people who would live there, read from the finished world: its water, its landmarks,
# how far the sea and the nearest towns are, who its neighbours are. The land's part is surveyed once per world; whatever
# the crowns decide is read afresh. The atlas tells the player (WorldMapPanel), FirstCountry chooses by it, and later systems
# can read it (docs/WORLD_MAP.md, Geography As Data). It decides nothing and is never saved: the world gives it back.

const META: String = "region_facts"
# How far a neighbour may be and still be a market, in world units.
const MARKET_REACH: float = 260.0
const LONELY: float = 420.0
# A river this wide (world units) carries boats.
const BROAD_RIVER: float = 1.9
# How far inland a day's news of the sea still reaches.
const NEAR_SEA: float = 170.0

class Land:
	var river_width: float = 0.0
	var river_name: String = ""
	# From the region's middle to the sea.
	var to_sea: float = INF
	# The regions it borders on land.
	var neighbours: PackedInt32Array = PackedInt32Array()
	# {landmark kind: name}
	var landmarks: Dictionary = {}
	# How many regions can be reached from it overland, itself included.
	var landmass: int = 1

static func of(world: WorldMapData, region_id: int) -> Land:
	if not world.has_meta(META):
		world.set_meta(META, survey(world))
	return world.get_meta(META)[region_id]

static func survey(world: WorldMapData) -> Array[Land]:
	var w: int = world.political_size.x
	var h: int = world.political_size.y
	var grid: PackedInt32Array = world.region_grid
	var lands: Array[Land] = []
	var borders: Array[Dictionary] = []
	for _region: WorldMapData.Region in world.regions:
		lands.append(Land.new())
		borders.append({})
	for i: int in range(w * h):
		var here: int = grid[i]
		if here < 0:
			continue
		for n: int in [(i / w) * w + (i + 1) % w, i + w]:
			if n < w * h and grid[n] >= 0 and grid[n] != here:
				borders[here][grid[n]] = true
				borders[grid[n]][here] = true
	for river: WorldMapData.River in world.rivers:
		for index: int in range(0, river.points.size(), 3):
			var cell: Vector2i = world.political_cell_at(river.points[index])
			var region: int = grid[cell.y * w + cell.x]
			if region >= 0 and river.widths[index] > lands[region].river_width:
				lands[region].river_width = river.widths[index]
				lands[region].river_name = river.name
	for landmark: WorldMapData.Landmark in world.landmarks:
		if landmark.region_id >= 0:
			lands[landmark.region_id].landmarks[landmark.kind] = landmark.name
	# The sea's edge, thinned: near enough for a distance.
	var shore: PackedVector2Array = PackedVector2Array()
	var lake_cells: Dictionary = {}
	for lake: WorldMapData.Lake in world.lakes:
		lake_cells.merge(lake.cells)
	for y: int in range(1, h - 1, 2):
		for x: int in range(0, w, 2):
			var i: int = y * w + x
			if grid[i] < 0 and not lake_cells.has(i) and (grid[y * w + (x + 1) % w] >= 0 or grid[y * w + (x + w - 1) % w] >= 0 or grid[i + w] >= 0 or grid[i - w] >= 0):
				shore.append(world.political_cell_center(Vector2i(x, y)))
	for region: WorldMapData.Region in world.regions:
		var land: Land = lands[region.id]
		land.neighbours = PackedInt32Array(borders[region.id].keys())
		land.neighbours.sort()
		for at: Vector2 in shore:
			var dx: float = absf(at.x - region.centroid.x)
			land.to_sea = minf(land.to_sea, Vector2(minf(dx, world.world_size.x - dx), at.y - region.centroid.y).length())
	var seen: Dictionary = {}
	for start: int in range(lands.size()):
		if seen.has(start):
			continue
		var together: Array[int] = [start]
		seen[start] = true
		var head: int = 0
		while head < together.size():
			for n: int in lands[together[head]].neighbours:
				if not seen.has(n):
					seen[n] = true
					together.append(n)
			head += 1
		for region: int in together:
			lands[region].landmass = together.size()
	return lands

static func get_nearest_town(world: WorldMapData, region: WorldMapData.Region) -> Dictionary:
	var nearest: Dictionary = {"name": "", "distance": INF}
	for settlement: WorldMapData.Settlement in world.settlements:
		var away: float = world.wrapped_distance(region.centroid, settlement.position)
		if away < float(nearest["distance"]):
			nearest = {"name": settlement.name, "distance": away}
	return nearest

static func count_towns_near(world: WorldMapData, region: WorldMapData.Region) -> int:
	return world.settlements.reduce(func(sum: int, town: WorldMapData.Settlement) -> int: return sum + (1 if world.wrapped_distance(region.centroid, town.position) < MARKET_REACH else 0), 0)

# The crowns holding land on its borders, in a fixed order.
static func get_neighbour_crowns(world: WorldMapData, region: WorldMapData.Region) -> Array[WorldMapData.Kingdom]:
	var crowns: Array[WorldMapData.Kingdom] = []
	for neighbour: int in of(world, region.id).neighbours:
		var crown: WorldMapData.Kingdom = world.get_kingdom(world.get_region(neighbour).owner_kingdom_id)
		if crown != null and crown.id != region.owner_kingdom_id and not crowns.has(crown):
			crowns.append(crown)
	return crowns

# {"good": [lines], "bad": [lines], "conditions": [[label, words]]}: what speaks for living here, what against, and on what
# terms. Three of each at most, the weightiest first.
static func describe(world: WorldMapData, region: WorldMapData.Region) -> Dictionary:
	var land: Land = of(world, region.id)
	var good: Array[String] = []
	var bad: Array[String] = []
	var nearest: Dictionary = get_nearest_town(world, region)
	var near: int = count_towns_near(world, region)
	var frozen: bool = world.is_frozen_region(region)
	var dry: bool = region.climate.ends_with("arid") or region.climate.ends_with("dry")
	var wooded: bool = region.landscape.ends_with("woodland") or region.landscape.ends_with("forest") or region.landscape.ends_with("jungle")
	var steep: bool = region.landscape.begins_with("Mountains")
	if frozen:
		bad.append("Frozen ground: no town can be founded here.")
	if land.landmarks.has(WorldLandmarks.HARBOUR):
		good.append("Sheltered water for ships at %s." % land.landmarks[WorldLandmarks.HARBOUR])
	if land.landmarks.has(WorldLandmarks.STRAIT):
		good.append("Ships between two seas pass through the %s." % land.landmarks[WorldLandmarks.STRAIT])
	if land.landmarks.has(WorldLandmarks.PASS):
		good.append("%s is a way through the mountains." % land.landmarks[WorldLandmarks.PASS])
	if land.river_width >= BROAD_RIVER:
		good.append("%s is broad enough for boats." % ("The river " + land.river_name if land.river_name != "" else "The river"))
	elif region.has_river:
		good.append("A river waters it.")
	else:
		bad.append("No river: a dry year will be felt at once.")
	if land.landmarks.has(WorldLandmarks.DELTA):
		good.append("Low, rich ground at the river's mouth.")
	var soil: Array[Dictionary] = world.fires.filter(func(fire: Dictionary) -> bool: return world.region_id_at(fire["at"]) == region.id or world.wrapped_distance(region.centroid, fire["at"]) < float(fire["reach"]) + EconomyBalance.FIRE_SOIL_REACH)
	if not soil.is_empty() and not frozen:
		good.insert(0, "Black, rich soil round %s." % (land.landmarks[WorldLandmarks.FIRE] if land.landmarks.has(WorldLandmarks.FIRE) else str(soil[0]["name"]) if soil[0]["alive"] else "an old fire mountain, long cold"))
	if land.landmarks.has(WorldLandmarks.FIRE):
		bad.insert(0, "%s may wake." % land.landmarks[WorldLandmarks.FIRE])
	if FirstCountry.get_kindness(region) >= 0.85:
		good.append("Mild weather and good soil.")
	if wooded:
		good.append("Timber close at hand.")
	elif not frozen:
		bad.append("Little timber: homes and hearths need wood from afar.")
	if region.landscape.begins_with("Plains") and not frozen:
		good.append("Open, level ground.")
	if near >= 3:
		good.append("%d towns near enough to trade with." % near)
	elif float(nearest["distance"]) > LONELY:
		bad.append("No town within reach. What you don't make, you go without.")
	if dry:
		bad.append("Little rain: grain is a gamble." if region.climate.ends_with("arid") else "Dry summers.")
	if region.climate.begins_with("Subarctic") or region.climate.begins_with("Polar"):
		bad.append("Long winters, and a short season to grow in.")
	if steep:
		bad.append("Mountains leave little ground to plough.")
	if region.is_contested():
		bad.append("More than one crown claims this land." if region.claimant_kingdom_ids.size() > 1 else "%s claims this land." % world.get_kingdom(region.claimant_kingdom_ids[0]).name)
	if land.to_sea > 520.0:
		bad.append("Deep inland, far from any port.")
	if land.landmass <= 3:
		bad.append("An island: everything from outside comes by sea.")
	# Every land has two sides, if only whose it is.
	if good.is_empty():
		good.append("No crown to answer to." if region.owner_kingdom_id < 0 else "%s's towns and coin are here already." % world.get_kingdom(region.owner_kingdom_id).name)
	if bad.is_empty():
		bad.append("No crown stands behind you here." if region.owner_kingdom_id < 0 else "%s rules here: a town of yours belongs to it." % world.get_kingdom(region.owner_kingdom_id).name)

	var conditions: Array = [["Climate", region.climate], ["Land", region.landscape]]
	var older: bool = world.has_meta(WorldWeather.OLDER)
	var ground: String = RestlessGround.describe(world, region.centroid) if not older else ""
	if ground != "":
		conditions.append(["Ground", ground])
	var ores: String = OreCountry.describe(world, region.centroid)
	if ores != "":
		conditions.append(["Ores", ores])
	var law: Dictionary = TroubledCountry.read(world, region.centroid, {}, Vector2i.ZERO)
	if not older and float(law["lawless"]) >= EconomyBalance.ROB_LAWLESS and not (law["law"] as Array).is_empty():
		conditions.append(["Robbers", "Likely: %s" % str(law["law"][0])])
	var kingdom: WorldMapData.Kingdom = world.get_kingdom(region.owner_kingdom_id)
	if kingdom != null:
		conditions.append(["Allegiance", "To %s, in its coin" % kingdom.name])
	elif region.is_contested():
		conditions.append(["Allegiance", "None, though claimed by " + " and ".join(Array(region.claimant_kingdom_ids).map(func(id: int) -> String: return world.get_kingdom(id).name))])
	else:
		var crowns: Array[WorldMapData.Kingdom] = get_neighbour_crowns(world, region)
		conditions.append(["Allegiance", "None" + ("; next to " + " and ".join(crowns.slice(0, 2).map(func(crown: WorldMapData.Kingdom) -> String: return crown.name)) if not crowns.is_empty() else "")])
	conditions.append(["Trade", "%s is nearest, %s" % [nearest["name"], "close by" if float(nearest["distance"]) < MARKET_REACH * 0.5 else "some days off" if float(nearest["distance"]) < LONELY else "a long way off"] if nearest["name"] != "" else "No towns at all"])
	conditions.append(["Sea", "On the coast" if region.has_coast else "Near" if land.to_sea < NEAR_SEA else "Far"])
	return {"good": good.slice(0, 3), "bad": bad.slice(0, 3), "conditions": conditions}
