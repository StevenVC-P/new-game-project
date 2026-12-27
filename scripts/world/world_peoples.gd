class_name WorldPeoples
extends RefCounted

# The peoples of the world (docs/LIVING_WORLD.md): who was living where when the game begins, and what they hold to.
# A handful to a world, each with a homeland of several regions. Borders are drawn over them: a crown may rule three
# peoples, and one people may have two crowns. Worked out from the world's seed, so nothing of it is saved.
#
# A people: {"id", "name", "home" (the region it is named for), "regions", "counts" ({value: how strongly it leans that
# way}, as CultureValues.inherit_profile reads a town's), "values" (what it is known for, strongest first)}.

const META: String = "peoples"
# What the land teaches those who live on it, by what TradeLands reads in it.
const CALLINGS: Dictionary = {"Mountains": "deep_earth", "Highlands": "stone", "Hills": "stone", "Plains": "soil", "forest": "forest", "jungle": "forest", "woodland": "forest", "grassland": "road", "steppe": "road", "savanna": "road", "desert": "road", "tundra": "shield", "Ice": "shield"}
# The sides of life a people is known by. The rest its families settle each for itself.
const KNOWN_BY: Array[String] = [CultureValues.CATEGORY_WEALTH, CultureValues.CATEGORY_AUTHORITY, CultureValues.CATEGORY_FAITH, CultureValues.CATEGORY_COMMUNITY, CultureValues.CATEGORY_KIN, CultureValues.CATEGORY_CONFLICT, CultureValues.CATEGORY_TRADE_COIN]

# What no people is known for at once, beyond what no family can hold together.
const CONTRARY: Array[Array] = [["insular", "welcoming"], ["cosmopolitan", "clannish"], ["austere", "lavish"], ["austere", "acquisitive"], ["egalitarian", "clannish"], ["peaceable", "strongest_line"], ["devout", "coin_minded"], ["conquerors", "charitable"], ["sharing", "each_to_their_own"], ["common_stores", "each_to_their_own"]]

static func get_all(world: WorldMapData) -> Array:
	if not world.has_meta(META):
		world.set_meta(META, make(world))
	return world.get_meta(META)

static func get_people(world: WorldMapData, id: int) -> Dictionary:
	var all: Array = get_all(world)
	return all[id] if id >= 0 and id < all.size() else {}

# Whose homeland a region is.
static func get_of_region(world: WorldMapData, region_id: int) -> int:
	for people: Dictionary in get_all(world):
		if (people["regions"] as Array).has(region_id):
			return people["id"]
	return -1

static func make(world: WorldMapData) -> Array:
	var regions: Array[WorldMapData.Region] = []
	for region: WorldMapData.Region in world.regions:
		if region.cell_count > 0:
			regions.append(region)
	if regions.is_empty():
		return []
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([world.world_seed, regions.size(), "peoples"])
	# Homes as far apart as they will go, the first by lot among land that isn't ice.
	var lived: Array[WorldMapData.Region] = regions.filter(func(region: WorldMapData.Region) -> bool: return not world.is_frozen_region(region))
	if lived.is_empty():
		lived = regions
	var homes: Array[WorldMapData.Region] = [lived[rng.randi_range(0, lived.size() - 1)]]
	var many: int = clampi(regions.size() / EconomyBalance.PEOPLE_REGIONS, EconomyBalance.PEOPLES_LEAST, EconomyBalance.PEOPLES_MOST)
	while homes.size() < mini(many, lived.size()):
		var next: WorldMapData.Region = null
		var farthest: float = 0.0
		for region: WorldMapData.Region in lived:
			var near: float = homes.reduce(func(least: float, home: WorldMapData.Region) -> float: return minf(least, world.wrapped_distance(region.centroid, home.centroid)), INF)
			if near > farthest:
				farthest = near
				next = region
		if next == null:
			break
		homes.append(next)
	var peoples: Array = []
	for home: WorldMapData.Region in homes:
		peoples.append(make_people(home, peoples.size(), rng))
	for region: WorldMapData.Region in regions:
		var best: int = 0
		for index: int in homes.size():
			if world.wrapped_distance(region.centroid, homes[index].centroid) < world.wrapped_distance(region.centroid, homes[best].centroid):
				best = index
		(peoples[best]["regions"] as Array).append(region.id)
	return peoples

static func make_people(home: WorldMapData.Region, id: int, rng: RandomNumberGenerator) -> Dictionary:
	var counts: Dictionary = {}
	var values: Array[String] = []
	for part: String in home.landscape.split(" and "):
		if CALLINGS.has(part):
			counts[CALLINGS[part]] = EconomyBalance.PEOPLE_LEAN
	var known: Array[String] = KNOWN_BY.duplicate()
	for step: int in EconomyBalance.PEOPLE_VALUES:
		var category: String = known[rng.randi_range(0, known.size() - 1)]
		known.erase(category)
		var of: Array = CultureValues.CATEGORY_VALUES[category]
		var fitting: Array = of.filter(func(one: String) -> bool: return not CONTRARY.any(func(pair: Array) -> bool: return pair.has(one) and values.any(func(held: String) -> bool: return held != one and pair.has(held))))
		var value: String = fitting[rng.randi_range(0, fitting.size() - 1)]
		# The first is what it is most known for.
		counts[value] = EconomyBalance.PEOPLE_LEAN * (EconomyBalance.PEOPLE_VALUES - step)
		values.append(value)
	return {"id": id, "name": home.name.get_slice(" ", 0), "home": home.id, "regions": [], "counts": counts, "values": values}

static func describe(people: Dictionary) -> String:
	var named: PackedStringArray = []
	for value: String in people["values"]:
		named.append(CultureValues.get_display_name(value).to_lower())
	return "The %s people: %s." % [people["name"], ", ".join(named)]

# How a mixed crowd leans, {value: count}, from each people's part in it.
static func mix(world: WorldMapData, parts: Dictionary) -> Dictionary:
	var whole: float = parts.values().reduce(func(sum: float, part: float) -> float: return sum + part, 0.0)
	var counts: Dictionary = {}
	for id: int in parts:
		var people: Dictionary = get_people(world, id)
		for value: String in people.get("counts", {}):
			counts[value] = float(counts.get(value, 0.0)) + float(people["counts"][value]) * float(parts[id]) / maxf(0.001, whole)
	for value: String in counts:
		counts[value] = roundi(counts[value])
	return counts
