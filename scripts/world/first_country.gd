class_name FirstCountry
extends RefCounted

# Countries to begin in, for a player who has only just met the world (WorldMapPanel, before the first founding). They
# differ in kind, not only in ease: watered land with neighbours to trade with, a crown's settled country, empty land no one
# claims, and then, where the world has them, a haven on the sea, a gate between lands, and ground claimed by a crown that doesn't hold it.
# The rest of the world stays as open to them as ever.

const MARKET_REACH: float = RegionFacts.MARKET_REACH
const LONELY: float = RegionFacts.LONELY
# The later ones are looked for this far from those already offered, so the choice shows more of the world.
const APART: float = 1100.0

# [{"region", "title", "why"}], three to six, never the same region twice.
static func suggest(data: WorldMapData) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var taken: Array[int] = []
	for kind: Dictionary in [
		{"title": "Easier: a river and neighbours", "score": score_gentle, "why": why_gentle},
		{"title": "Trade: under a crown", "score": score_crown, "why": why_crown},
		{"title": "Harder: on your own", "score": score_alone, "why": why_alone},
		{"title": "The sea: a natural haven", "score": score_haven, "why": why_haven},
		{"title": "Passage: a gate between lands", "score": score_gate, "why": why_gate},
		{"title": "Disputed: claimed, held by none", "score": score_disputed, "why": why_disputed},
	]:
		var best: WorldMapData.Region = null
		var most: float = 0.0
		for region: WorldMapData.Region in data.regions:
			if taken.has(region.id) or region.cell_count == 0 or data.is_frozen_region(region):
				continue
			var score: float = float((kind["score"] as Callable).call(data, region)) * get_kindness(region)
			# An islet is a hard place to begin, and a poor view of the world.
			if RegionFacts.of(data, region.id).landmass <= 3:
				score *= 0.35
			if taken.size() >= 3 and score > 0.0:
				var nearest: float = taken.reduce(func(least: float, id: int) -> float: return minf(least, data.wrapped_distance(region.centroid, data.get_region(id).centroid)), INF)
				score *= lerpf(0.25, 1.0, clampf(nearest / APART, 0.0, 1.0))
			if score > most:
				most = score
				best = region
		if best != null:
			taken.append(best.id)
			found.append({"region": best.id, "title": kind["title"], "why": (kind["why"] as Callable).call(data, best)})
	return found

# How well the land itself feeds and warms a few families, 0 to 1.
static func get_kindness(region: WorldMapData.Region) -> float:
	var worth: float = 0.2
	if region.climate.begins_with("Warm temperate"):
		worth = 1.0
	elif region.climate.begins_with("Cool temperate"):
		worth = 0.9
	elif region.climate.begins_with("Tropical"):
		worth = 0.6
	if region.climate.ends_with("arid"):
		worth *= 0.15
	elif region.climate.ends_with("dry"):
		worth *= 0.6
	if region.landscape.begins_with("Mountains"):
		worth *= 0.3
	elif region.landscape.begins_with("Highlands"):
		worth *= 0.6
	# Homes, hearths and tools all begin with trees.
	if region.landscape.ends_with("woodland") or region.landscape.ends_with("forest"):
		worth *= 1.25
	return worth * (1.0 if region.has_river else 0.55)

static func score_gentle(data: WorldMapData, region: WorldMapData.Region) -> float:
	if region.owner_kingdom_id >= 0:
		return 0.0
	# Water first: a newcomer without a river learns what drought is before anything else.
	return (1.0 if get_nearest(data, region)["distance"] < MARKET_REACH else 0.4) * (1.0 if region.has_river else 0.2)

static func score_crown(data: WorldMapData, region: WorldMapData.Region) -> float:
	if region.owner_kingdom_id < 0:
		return 0.0
	var towns: Array[WorldMapData.Settlement] = data.get_settlements_in_region(region.id)
	return 0.2 + minf(3.0, towns.size()) * 0.4 + (0.3 if region.has_coast else 0.0)

static func score_alone(data: WorldMapData, region: WorldMapData.Region) -> float:
	if not region.is_unclaimed():
		return 0.0
	return clampf(float(get_nearest(data, region)["distance"]) / LONELY, 0.1, 1.5)

static func score_haven(data: WorldMapData, region: WorldMapData.Region) -> float:
	if not RegionFacts.of(data, region.id).landmarks.has(WorldLandmarks.HARBOUR):
		return 0.0
	return 0.5 + minf(4.0, RegionFacts.count_towns_near(data, region)) * 0.15 + (0.3 if region.owner_kingdom_id < 0 else 0.0)

static func score_gate(data: WorldMapData, region: WorldMapData.Region) -> float:
	var landmarks: Dictionary = RegionFacts.of(data, region.id).landmarks
	if not landmarks.has(WorldLandmarks.PASS) and not landmarks.has(WorldLandmarks.STRAIT):
		return 0.0
	# A pass lies in high country, which get_kindness holds against it.
	return (2.0 if landmarks.has(WorldLandmarks.PASS) else 1.0) * (0.5 + minf(4.0, RegionFacts.count_towns_near(data, region)) * 0.15)

static func score_disputed(_data: WorldMapData, region: WorldMapData.Region) -> float:
	return 0.0 if not region.is_contested() else 1.0 if region.claimant_kingdom_ids.size() > 1 else 0.3

static func get_nearest(data: WorldMapData, region: WorldMapData.Region) -> Dictionary:
	return RegionFacts.get_nearest_town(data, region)

static func describe_land(region: WorldMapData.Region) -> String:
	return "%s, %s%s." % [region.landscape, region.climate.to_lower(), ", with a river" if region.has_river else ""]

static func why_gentle(data: WorldMapData, region: WorldMapData.Region) -> String:
	var nearest: Dictionary = get_nearest(data, region)
	return describe_land(region) + (" No crown rules it. %s is near enough to trade with." % nearest["name"] if float(nearest["distance"]) < MARKET_REACH else " No crown rules it.")

static func why_crown(data: WorldMapData, region: WorldMapData.Region) -> String:
	return describe_land(region) + " %s holds it: there are coins and customers here from the first day, and a crown to answer to." % data.get_kingdom(region.owner_kingdom_id).name

static func why_alone(data: WorldMapData, region: WorldMapData.Region) -> String:
	var nearest: Dictionary = get_nearest(data, region)
	return describe_land(region) + " No one claims it, and " + ("no one is near" if float(nearest["distance"]) > LONELY else "the nearest town, %s, is some way off" % nearest["name"]) + ". What you don't make, you go without."

static func why_haven(data: WorldMapData, region: WorldMapData.Region) -> String:
	return describe_land(region) + " Ships lie safe at %s." % RegionFacts.of(data, region.id).landmarks[WorldLandmarks.HARBOUR]

static func why_gate(data: WorldMapData, region: WorldMapData.Region) -> String:
	var landmarks: Dictionary = RegionFacts.of(data, region.id).landmarks
	return describe_land(region) + (" %s leads through the mountains here." % landmarks[WorldLandmarks.PASS] if landmarks.has(WorldLandmarks.PASS) else " Ships between two seas pass the %s." % landmarks[WorldLandmarks.STRAIT])

static func why_disputed(data: WorldMapData, region: WorldMapData.Region) -> String:
	return describe_land(region) + " Claimed by %s, held by no one." % " and ".join(Array(region.claimant_kingdom_ids).map(func(id: int) -> String: return data.get_kingdom(id).name))
