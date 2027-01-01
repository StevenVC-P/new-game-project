class_name Robbery
extends RefCounted

# Robbery as a trade with a going rate (docs/PERILS.md; owner, 2026-12-31: "where bandits exist should be a mix of security vs wealth.
# wealthy towns encourage more bandits, well defended towns and higher security dissuades bandits. like the market think risk/reward").
#
# - What a place pays a robber: what can be got at there, shared among those already robbing it, by the odds of getting past its
#   guard; less what a beating costs, and what the law takes. More robbers are poorer each, but only a large band gets past a guard:
#   so a well-guarded place holds a large band or none.
# - Who will rob: more the better it pays over an honest living, which hunger, neighbours' failed harvests and war cut down.
# - The going rate settles the two, over every place near enough to walk to. So guarding one town sends its robbers to the next, and
#   a rich town with no guard draws them from all round.
#
# Pay is counted in honest livings: 1 is what a fair year gives. A place is {"worth" (grain that can be got at), "guard" (men), "law" (0 to 1)}.
# Pure functions; Perils says what comes of it. Numbers in EconomyBalance (Robbery).

const STEP: float = 0.25

# What each of `men` robbers makes of a place.
static func get_pay(place: Dictionary, men: float) -> float:
	var odds: float = men / (men + EconomyBalance.ROB_GUARD_TELLS * float(place["guard"]))
	var take: float = minf(EconomyBalance.ROB_CARRIES, float(place["worth"]) / (EconomyBalance.ROB_LIVING * men))
	return take * odds - (1.0 - odds) * EconomyBalance.ROB_BEATEN - EconomyBalance.ROB_LAW_TAKES * float(place["law"])

# What a place pays each of every number of robbers it could hold, a STEP at a time.
static func get_pays(place: Dictionary) -> PackedFloat32Array:
	var pays: PackedFloat32Array = []
	for step: int in range(int(EconomyBalance.ROB_MOST / STEP)):
		pays.append(get_pay(place, (step + 1) * STEP))
	return pays

# The most men a place pays at least this much each, from what it pays each number of them.
static func get_most(pays: PackedFloat32Array, rate: float) -> float:
	for step: int in range(pays.size() - 1, -1, -1):
		if pays[step] >= rate:
			return (step + 1) * STEP
	return 0.0

# What an honest living is worth in a country this hungry, with this part of the towns near by failing, at war or not.
static func get_honest(want: float, failing: float, war: bool) -> float:
	return maxf(EconomyBalance.ROB_HONEST_LEAST, 1.0 - EconomyBalance.ROB_WANT * want - EconomyBalance.ROB_FAILING * failing - (EconomyBalance.ROB_WAR if war else 0.0))

# How many robbers live off each place, in order, and the going rate: {"men": [...], "rate"}.
static func settle(places: Array, honest: float) -> Dictionary:
	var pays: Array[PackedFloat32Array] = []
	for place: Dictionary in places:
		pays.append(get_pays(place))
	var willing: float = EconomyBalance.ROB_FOLK.x + EconomyBalance.ROB_FOLK.y * (places.size() - 1)
	var low: float = 0.0
	var high: float = EconomyBalance.ROB_CARRIES
	for _look: int in range(14):
		var rate: float = (low + high) * 0.5
		var wanted: float = 0.0
		for of: PackedFloat32Array in pays:
			wanted += get_most(of, rate)
		if wanted > willing * maxf(0.0, rate - honest):
			low = rate
		else:
			high = rate
	return {"men": pays.map(func(of: PackedFloat32Array) -> float: return get_most(of, high)), "rate": high}

# --- The towns of a generated world -------------------------------------------------------------------------------------------

# The towns within a robber's walk of a point, nearest first, as places: with "name" too.
static func get_places(world: WorldMapData, position: Vector2) -> Array:
	var near: Array = world.settlements.filter(func(town: WorldMapData.Settlement) -> bool: return not town.is_new and world.wrapped_distance(town.position, position) < EconomyBalance.WORLD_WALK * 2.0)
	near.sort_custom(func(a: WorldMapData.Settlement, b: WorldMapData.Settlement) -> bool: return [world.wrapped_distance(a.position, position), a.id] < [world.wrapped_distance(b.position, position), b.id])
	return near.slice(0, WorldWeather.TOWNS_NEAR).map(func(town: WorldMapData.Settlement) -> Dictionary: return get_place(world, town))

static func get_place(world: WorldMapData, town: WorldMapData.Settlement) -> Dictionary:
	return {
		"name": town.name,
		"worth": roundf(town.population * EconomyBalance.ROB_HEAD * (EconomyBalance.ROB_PORT if town.is_port else 1.0)),
		"guard": roundf(float(EconomyBalance.ROB_GUARDS[town.tier]) * (EconomyBalance.ROB_CAPITAL if town.is_capital else 1.0)),
		"law": 1.0 - float(TroubledCountry.read(world, town.position, {}, Vector2i.ZERO)["lawless"]),
	}
