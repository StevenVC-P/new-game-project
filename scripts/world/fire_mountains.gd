class_name FireMountains
extends RefCounted

# The fire mountains of a living world (WorldMaker.LIVING; docs/WORLD_MAP.md): chosen from its plates before its rivers run, and raised
# as cones in the land itself, so water, rain, towns and borders go round them. They stand where a sea floor goes under a land or
# another sea floor, where a land draws apart, and over a few hot spots far from any edge, whose plate has drifted on and carried a
# line of older, colder cones away with it.
#
# What they are worth and what they cost: the ground round one is black and rich, living or dead (RegionalChunkGenerator.place_farmland),
# copper lies by them (OreCountry), and the living ones wake (RestlessGround). Numbers in EconomyBalance (Living worlds).

const HOT: String = "hot_spot"
# Beyond its foot, in the sea, a cone falls away to the floor over this share of its reach again.
const SKIRT: float = 1.0

# [{"cell" (terrain cells), "reach" (cells, its foot), "height", "alive", "why"}], from its own dice, so a world's other dice fall as they would.
static func choose(land: WorldGeography) -> Array[Dictionary]:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = hash([land.noise_base, "fires"])
	var chosen: Array[Dictionary] = []
	var size: Vector2 = Vector2(land.tw, land.th)
	for fault: Dictionary in RestlessGround.gather(land.edges, Vector2i(land.cw, land.ch), size * land.cell_units):
		var likely: float = float(EconomyBalance.FIRE_MOUNTAINS.get(fault["kind"], 0.0))
		if dice.randf() >= likely:
			continue
		var near: Vector2 = Vector2(fault["at"]) / land.cell_units
		# A rift's fires stand in it; the others a way back from the edge, where what went under melts.
		var within: float = EconomyBalance.FIRE_FROM_EDGE / land.cell_units * (0.3 if fault["kind"] == RestlessGround.RIFT else 1.0)
		var best: Vector2 = Vector2.INF
		var most: float = -0.45
		for look: int in range(24):
			var at: Vector2 = near + Vector2.from_angle(TAU * look / 24.0) * within * dice.randf_range(0.35, 1.0)
			at.x = fposmod(at.x, size.x)
			if at.y < size.y * EconomyBalance.FIRE_FROM_POLES or at.y > size.y * (1.0 - EconomyBalance.FIRE_FROM_POLES):
				continue
			var cell: int = int(at.y) * land.tw + int(at.x)
			var high: float = land.elevation[cell] + land.relief[cell] * 0.5
			if high > most:
				most = high
				best = at
		if best != Vector2.INF:
			add(chosen, land, best, dice.randf_range(EconomyBalance.FIRE_CONE.x, EconomyBalance.FIRE_CONE.y), dice.randf_range(0.34, 0.52), dice.randf() < EconomyBalance.FIRE_AWAKE, fault["kind"])
	for _spot: int in range(EconomyBalance.FIRE_ALONE):
		var at: Vector2 = Vector2(dice.randf(), dice.randf_range(0.2, 0.8)) * size
		var plate: WorldGeography.Plate = find_plate(land, at)
		var reach: float = dice.randf_range(EconomyBalance.FIRE_CONE.x, EconomyBalance.FIRE_CONE.y) * 1.15
		var bend: float = dice.randf_range(-0.12, 0.12)
		var way: Vector2 = plate.drift.normalized()
		for age: int in range(dice.randi_range(3, 5)):
			# The plate carries each cone off as the next is born: the farther, the older and lower.
			add(chosen, land, at, reach * (1.0 - 0.11 * age), 0.55 * (1.0 - 0.17 * age), age == 0, HOT)
			at += way * (EconomyBalance.FIRE_APART / land.cell_units) * dice.randf_range(0.62, 0.85)
			way = way.rotated(bend)
			at.x = fposmod(at.x, size.x)
	return chosen

static func add(chosen: Array[Dictionary], land: WorldGeography, at: Vector2, reach: float, height: float, alive: bool, why: String) -> void:
	if at.y < land.th * EconomyBalance.FIRE_FROM_POLES or at.y > land.th * (1.0 - EconomyBalance.FIRE_FROM_POLES):
		return
	var apart: float = EconomyBalance.FIRE_APART / land.cell_units * (0.6 if why == HOT else 1.0)
	for other: Dictionary in chosen:
		if Vector2(land.wrapped(at.x - other["cell"].x, land.tw), at.y - other["cell"].y).length() < apart:
			return
	chosen.append({"cell": at.floor() + Vector2(0.5, 0.5), "reach": reach, "height": height, "alive": alive, "why": why})

# The plate under a place, after the sheet was turned.
static func find_plate(land: WorldGeography, at: Vector2) -> WorldGeography.Plate:
	var nearest: WorldGeography.Plate = land.plates[0]
	var least: float = INF
	for plate: WorldGeography.Plate in land.plates:
		var away: float = Vector2(land.wrapped(at.x / WorldGeography.COARSE - plate.at.x, land.cw), at.y / WorldGeography.COARSE - plate.at.y).length() - plate.size
		if away < least:
			least = away
			nearest = plate
	return nearest

# Raises the cones: steep at the top and long in the foot, with a hollow in the crown. No two are round alike: each leans and is notched
# its own way, and the finer shape of the shore is the ground's own.
static func raise(land: WorldGeography) -> void:
	var fray: PackedFloat32Array = land.noises["fray"]
	var ragged: PackedFloat32Array = land.noises["ragged"]
	for index: int in range(land.fires.size()):
		var fire: Dictionary = land.fires[index]
		var middle: Vector2 = fire["cell"]
		var reach: float = fire["reach"]
		var height: float = fire["height"]
		var turns: Array = range(3).map(func(salt: int) -> float: return float(posmod(hash([land.noise_base, "lean", index, salt]), 1000)) / 1000.0 * TAU)
		var out: int = ceili(reach * (1.0 + SKIRT) * 1.4)
		for dy: int in range(-out, out + 1):
			var y: int = int(middle.y) + dy
			if y < 0 or y >= land.th:
				continue
			for dx: int in range(-out, out + 1):
				var i: int = y * land.tw + posmod(int(middle.x) + dx, land.tw)
				var angle: float = atan2(dy, dx)
				var lean: float = 1.0 + 0.20 * sin(angle + turns[0]) + 0.15 * sin(angle * 2.0 + turns[1]) + 0.09 * sin(angle * 3.0 + turns[2])
				var away: float = Vector2(dx, dy).length() / (reach * lean) * (1.0 + (fray[i] - 0.5) * 0.9 + (ragged[i] - 0.5) * 0.5)
				var here: float = land.elevation[i]
				if away >= 1.0 and (here > 0.0 or away >= 1.0 + SKIRT):
					continue
				var up: float = maxf(0.0, 1.0 - away)
				if here > 0.0:
					# Low by the water, as every shore is.
					var inland: float = lerpf(0.3, 1.0, smoothstep(0.0, 0.05, here))
					land.elevation[i] = minf(1.0, here + height * up * up * inland)
					land.relief[i] = maxf(land.relief[i], smoothstep(0.08, 0.62, up) * 0.96 * inland)
				elif away < EconomyBalance.FIRE_ISLAND:
					# Out of the sea: an island as wide as this share of the cone's foot.
					var ashore: float = 1.0 - away / EconomyBalance.FIRE_ISLAND
					land.elevation[i] = 0.005 + height * ashore * ashore
					land.relief[i] = maxf(land.relief[i], smoothstep(0.22, 0.72, ashore) * 0.96)
				else:
					land.elevation[i] = maxf(here, lerpf(-0.008, here, smoothstep(EconomyBalance.FIRE_ISLAND, 1.0 + SKIRT, away)))
		# The crown has fallen in.
		var crown: int = int(middle.y) * land.tw + posmod(int(middle.x), land.tw)
		land.elevation[crown] = maxf(0.01, land.elevation[crown] - height * 0.16)
		land.relief[crown] = maxf(land.relief[crown], 0.9)

# --- For those who live by one ---------------------------------------------------------------------------------------------------

# How black and rich the ground is there, 0 to 1: most at the foot of the cone.
static func get_soil(world: WorldMapData, position: Vector2, fires: Array[Dictionary]) -> float:
	var best: float = 0.0
	for fire: Dictionary in fires:
		var away: float = world.wrapped_distance(position, fire["at"])
		best = maxf(best, (1.0 - smoothstep(float(fire["reach"]), float(fire["reach"]) + EconomyBalance.FIRE_SOIL_REACH, away)) * (1.0 if fire["alive"] else EconomyBalance.FIRE_SOIL_OLD))
	return best

static func get_near(world: WorldMapData, position: Vector2, within: float) -> Array[Dictionary]:
	return world.fires.filter(func(fire: Dictionary) -> bool: return world.wrapped_distance(position, fire["at"]) < within + float(fire["reach"]) + EconomyBalance.FIRE_SOIL_REACH)
