class_name RestlessGround
extends RefCounted

# Where the plates that made the world still move (docs/PERILS.md; owner, 2026-12-31: "do tectonic plates"). WorldGeography drew its
# ranges, arcs and rifts from plates and then forgot them; it keeps their edges now (WorldMapData.faults), and what shakes the ground is
# worked out from those: strain gathers along each stretch of edge and lets go once in a lifetime or more; where a sea floor goes
# under a land, or a land draws apart, there are fire mountains; a great shock under the sea sends a wave to the coasts, and the
# greatest eruptions veil the sun and chill the whole world for a year or two (get_veil, which WorldWeather reads).
#
# A place far from an edge never feels any of it. A pure function of the world and the year. Numbers in EconomyBalance (Perils).

const COLLIDES: String = "collides"
const UNDER_LAND: String = "under_land"
const ARC: String = "arc"
const RIFT: String = "rift"
const RIDGE: String = "ridge"
const SLIDES: String = "slides"
# What each edge is, to someone who lives by it.
const WHY: Dictionary = {
	COLLIDES: "two lands grind together here", UNDER_LAND: "the sea floor slides under this coast", ARC: "one sea floor slides under another here",
	RIFT: "the land is drawing apart here", RIDGE: "the sea floor is drawing apart", SLIDES: "two lands slide past each other here",
}
const TREMOR: String = "tremor"
const QUAKE: String = "quake"
const WAVE: String = "wave"
const ERUPTION: String = "eruption"
const ASH: String = "ash"
const MOUNTAINS: String = "fire_mountains"
const VEILS: String = "veils"

static func part(world: WorldMapData, salt: Array) -> float:
	return float(posmod(hash([world.world_seed, "ground"] + salt), 100003)) / 100002.0

# --- The edges ---------------------------------------------------------------------------------------------------------------

# From the edges WorldGeography found, [x, y, plate, other, closing, sliding, land, other land] each, in its coarse cells: a stretch of each
# edge about FAULT_LONG across, standing where one of its own cells does. Generators without plates have none.
static func gather(edges: Array, cells: Vector2i, world_size: Vector2) -> Array[Dictionary]:
	var scale: Vector2 = world_size / Vector2(cells)
	var stretches: Dictionary = {}
	for edge: Array in edges:
		var at: Vector2 = (Vector2(edge[0], edge[1]) + Vector2(0.5, 0.5)) * scale
		var key: Array = [mini(edge[2], edge[3]), maxi(edge[2], edge[3]), floori(at.x / EconomyBalance.FAULT_LONG), floori(at.y / EconomyBalance.FAULT_LONG)]
		if not stretches.has(key):
			stretches[key] = []
		stretches[key].append([at, edge])
	var faults: Array[Dictionary] = []
	for key: Array in stretches:
		var cells_in: Array = stretches[key]
		var middle: Array = cells_in[cells_in.size() / 2]
		var push: float = middle[1][4]
		var slide: float = middle[1][5]
		var lands: int = int(middle[1][6]) + int(middle[1][7])
		var kind: String = RIDGE
		if slide > absf(push) * 1.6:
			kind = SLIDES
		elif push > 0.0:
			kind = [ARC, UNDER_LAND, COLLIDES][lands]
		elif lands == 2:
			kind = RIFT
		faults.append({"at": middle[0], "kind": kind, "motion": sqrt(push * push + slide * slide)})
	return faults

# --- Shocks ------------------------------------------------------------------------------------------------------------------

# The years in [first, last] when something that comes round every `span` years or so comes: strain needs its time.
static func get_times(world: WorldMapData, salt: Array, span: float, first: int, last: int) -> Array[int]:
	var times: Array[int] = []
	var from: float = part(world, salt + ["phase"]) * span
	for turn: int in range(floori((first - from) / span) - 1, ceili((last - from) / span) + 2):
		var year: int = floori(from + (turn + (part(world, salt + [turn, "late"]) - 0.5) * 0.5) * span)
		if year >= first and year <= last:
			times.append(year)
	return times

static func get_span(world: WorldMapData, index: int, fault: Dictionary) -> float:
	return lerpf(EconomyBalance.FAULT_YEARS.x, EconomyBalance.FAULT_YEARS.y, part(world, ["fault", index])) / maxf(0.3, float(fault["motion"]))

# The longer it has held, and the faster the plates, the harder it lets go: 0.5 to 3.
static func get_strength(fault: Dictionary, span: float) -> float:
	return clampf(0.4 + span * float(fault["motion"]) / 100.0 * float(EconomyBalance.FAULT_KINDS[fault["kind"]]), 0.5, 3.0)

# Everything the ground does to a place in these years, in order: [{"year", "season", "kind", "felt" (0 to 3), "why", "name"}].
# `coast`: how near the sea it is (TroubledCountry.read).
static func get_shocks(world: WorldMapData, position: Vector2, coast: float, first: int, count: int) -> Array:
	var shocks: Array = []
	for index: int in range(world.faults.size()):
		var fault: Dictionary = world.faults[index]
		var far: float = world.wrapped_distance(position, fault["at"])
		if far > EconomyBalance.WAVE_REACH:
			continue
		var span: float = get_span(world, index, fault)
		var strength: float = get_strength(fault, span)
		var felt: float = strength * (1.0 - far / (EconomyBalance.QUAKE_REACH * strength))
		var wave: float = strength * (1.0 - far / EconomyBalance.WAVE_REACH) if fault["kind"] in [UNDER_LAND, ARC] and strength >= EconomyBalance.WAVE_FROM and coast > 0.7 else 0.0
		if felt < EconomyBalance.TREMOR_FELT and wave < EconomyBalance.QUAKE_FELT:
			continue
		# The ground mutters in the years before it lets go, if anyone is there to feel it.
		for year: int in get_times(world, ["fault", index], span, first, first + count + EconomyBalance.TREMOR_BEFORE):
			var season: int = int(part(world, ["fault", index, year, "season"]) * 3.99)
			if felt >= EconomyBalance.QUAKE_FELT:
				for before: int in [year - EconomyBalance.TREMOR_BEFORE, year - 1]:
					shocks.append({"year": before, "season": season, "kind": TREMOR, "felt": 0.2, "why": WHY[fault["kind"]], "name": ""})
			if felt >= EconomyBalance.TREMOR_FELT:
				shocks.append({"year": year, "season": season, "kind": QUAKE if felt >= EconomyBalance.QUAKE_FELT else TREMOR, "felt": snappedf(felt, 0.01), "why": WHY[fault["kind"]], "name": ""})
			if wave >= EconomyBalance.QUAKE_FELT:
				shocks.append({"year": year, "season": season, "kind": WAVE, "felt": snappedf(wave, 0.01), "why": "the sea floor shook far out", "name": ""})
	for mountain: Dictionary in get_mountains(world):
		for year: int in get_times(world, ["mountain", mountain["id"]], mountain["span"], first, first + count):
			var strength: float = get_eruption(world, mountain, year)
			var felt: float = get_ash(world, position, mountain["at"], strength)
			var far: float = world.wrapped_distance(position, mountain["at"])
			if felt >= EconomyBalance.ASH_FELT:
				shocks.append({"year": year, "season": int(part(world, ["mountain", mountain["id"], year, "season"]) * 3.99), "kind": ERUPTION if far < EconomyBalance.ERUPTION_NEAR else ASH, "felt": snappedf(felt, 0.01), "why": "%s woke" % mountain["name"], "name": mountain["name"]})
	shocks = shocks.filter(func(shock: Dictionary) -> bool: return int(shock["year"]) >= first and int(shock["year"]) < first + count)
	shocks.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return [int(a["year"]) * 4 + int(a["season"]), a["kind"], a["felt"]] < [int(b["year"]) * 4 + int(b["season"]), b["kind"], b["felt"]])
	return shocks

# --- Fire mountains -------------------------------------------------------------------------------------------------------------

# [{"id", "at", "name", "span", "why"}]: on land, on the highest ground near the edges that make them, and a few that stand alone.
static func get_mountains(world: WorldMapData) -> Array:
	if world.has_meta(MOUNTAINS):
		return world.get_meta(MOUNTAINS)
	var mountains: Array = []
	# A living world raised its own (FireMountains), and only those not yet cold can wake.
	if world.generation >= WorldMaker.LIVING:
		for fire: Dictionary in world.fires:
			if fire["alive"]:
				mountains.append({"id": fire["id"], "at": fire["at"], "name": fire["name"], "span": lerpf(EconomyBalance.FIRE_YEARS.x, EconomyBalance.FIRE_YEARS.y, part(world, ["fires", fire["id"], "span"]))})
	elif not world.faults.is_empty():
		for index: int in range(world.faults.size()):
			var fault: Dictionary = world.faults[index]
			if part(world, ["fires", index]) < float(EconomyBalance.FIRE_MOUNTAINS.get(fault["kind"], 0.0)):
				add_mountain(world, mountains, index, fault["at"], EconomyBalance.FIRE_FROM_EDGE)
		for lone: int in range(EconomyBalance.FIRE_ALONE):
			add_mountain(world, mountains, -1 - lone, Vector2(part(world, ["lone", lone, "x"]), lerpf(0.1, 0.9, part(world, ["lone", lone, "y"]))) * world.world_size, EconomyBalance.FIRE_FROM_EDGE)
	world.set_meta(MOUNTAINS, mountains)
	return mountains

static func add_mountain(world: WorldMapData, mountains: Array, id: int, near: Vector2, within: float) -> void:
	var best: Vector2 = Vector2.INF
	var most: float = -INF
	for look: int in range(16):
		var at: Vector2 = world.wrap_position(near + Vector2.from_angle(TAU * look / 16.0) * within * (0.4 + 0.6 * part(world, ["fires", id, look])))
		var ground: Color = world.terrain_at(at)
		if ground.r > 0.0 and world.region_id_at(at) >= 0 and ground.a + ground.r > most:
			most = ground.a + ground.r
			best = at
	if best == Vector2.INF or mountains.any(func(other: Dictionary) -> bool: return world.wrapped_distance(other["at"], best) < EconomyBalance.FIRE_APART):
		return
	var name: String = "the fire mountain of %s" % world.get_region(world.region_id_at(best)).name
	for landmark: WorldMapData.Landmark in world.landmarks:
		if landmark.kind == WorldLandmarks.PEAK and world.wrapped_distance(landmark.position, best) < EconomyBalance.FIRE_APART:
			name = landmark.name
	if mountains.any(func(other: Dictionary) -> bool: return other["name"] == name):
		name = name.replace("the fire mountain", "the other fire mountain")
	mountains.append({"id": id, "at": best, "name": name, "span": lerpf(EconomyBalance.FIRE_YEARS.x, EconomyBalance.FIRE_YEARS.y, part(world, ["fires", id, "span"]))})

# 1, 2 or 3: one that has slept long wakes harder.
static func get_eruption(world: WorldMapData, mountain: Dictionary, year: int) -> float:
	var die: float = part(world, ["mountain", mountain["id"], year, "size"]) + 0.25 * inverse_lerp(EconomyBalance.FIRE_YEARS.x, EconomyBalance.FIRE_YEARS.y, float(mountain["span"]))
	return 3.0 if die > 1.05 else 2.0 if die > 0.65 else 1.0

# The ash goes with the wind: far down it, and only a little way up it.
static func get_ash(world: WorldMapData, position: Vector2, from: Vector2, strength: float) -> float:
	var wind: float = WorldWeather.get_wind(world.latitude_at(from.y))
	var along: float = world.wrapped_delta_x(from.x, position.x) * signf(wind)
	var aside: float = absf(position.y - from.y)
	var far: float = world.wrapped_distance(position, from)
	var reach: float = EconomyBalance.ERUPTION_NEAR if along <= 0.0 or aside > along * 0.7 else lerpf(EconomyBalance.ERUPTION_NEAR, EconomyBalance.ASH_REACH * strength, absf(wind))
	return strength * maxf(0.0, 1.0 - far / reach)

# How much colder a year is all over the world, for the greatest eruptions of that year and the one before.
static func get_veil(world: WorldMapData, year: int) -> float:
	if not world.has_meta(VEILS):
		world.set_meta(VEILS, {})
	var veils: Dictionary = world.get_meta(VEILS)
	if not veils.has(year):
		var veil: float = 0.0
		for mountain: Dictionary in get_mountains(world):
			for woke: int in get_times(world, ["mountain", mountain["id"]], mountain["span"], year - 1, year):
				if get_eruption(world, mountain, woke) >= 3.0:
					veil += EconomyBalance.VEIL if woke == year - 1 else EconomyBalance.VEIL * 0.5
		veils[year] = minf(veil, 0.8)
	return veils[year]

# --- What can be told of a place ------------------------------------------------------------------------------------------------

# What those who know the country say of the ground there, "" where it is still. Never when anything will come.
static func describe(world: WorldMapData, position: Vector2) -> String:
	for mountain: Dictionary in get_mountains(world):
		if world.wrapped_distance(position, mountain["at"]) < EconomyBalance.ERUPTION_NEAR:
			return "%s stands near, and smokes" % (str(mountain["name"]).left(1).to_upper() + str(mountain["name"]).substr(1))
	var most: float = 0.0
	var why: String = ""
	for index: int in range(world.faults.size()):
		var fault: Dictionary = world.faults[index]
		var strength: float = get_strength(fault, get_span(world, index, fault))
		var felt: float = strength * (1.0 - world.wrapped_distance(position, fault["at"]) / (EconomyBalance.QUAKE_REACH * strength))
		if felt > most:
			most = felt
			why = WHY[fault["kind"]]
	if most >= EconomyBalance.QUAKE_FELT:
		return "%s: %s" % ["It has shaken hard before" if most >= 1.5 else "It shakes now and then", why]
	return ""
