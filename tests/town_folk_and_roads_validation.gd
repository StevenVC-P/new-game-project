extends SceneTree

# How people and roads are drawn (TownFolkPainter, TownRoadTracks; docs/TOWN_MAP.md): every look a person can have is
# whole and keeps to its place, and a road's track runs along its road ground, joins up, fades where it gives out, and
# is the same each time. A great bridge has a road to it (GreatWorkSites). None of it is the simulation's.

const SIZE: Vector2i = Vector2i(40, 24)

var failures: int = 0

func _init() -> void:
	call_deferred("run")

func check(passed: bool, what: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", what])
	failures += 0 if passed else 1

func make_ground(roads: Array[Rect2i], water: Array[Rect2i] = []) -> PackedByteArray:
	var ground: PackedByteArray = PackedByteArray()
	ground.resize(SIZE.x * SIZE.y)
	for kind: Array in [[roads, TownRoadTracks.ROAD], [water, TownRoadTracks.WATER]]:
		for rect: Rect2i in kind[0]:
			for y: int in range(rect.position.y, rect.end.y):
				for x: int in range(rect.position.x, rect.end.x):
					ground[y * SIZE.x + x] = kind[1]
	return ground

# How near a track is at a place (0 on it, 255 two tiles off) and how plain it is there (255 wholly).
func read(field: PackedByteArray, tile: Vector2, channel: int) -> int:
	var at: Vector2i = Vector2i(tile * TownRoadTracks.FINE)
	return field[(at.y * SIZE.x * TownRoadTracks.FINE + at.x) * 2 + channel]

func check_people() -> void:
	var broken: Array[String] = []
	var tallest: float = 0.0
	var widest: float = 0.0
	var count: int = 0
	for who: int in [TownFolkPainter.MAN, TownFolkPainter.WOMAN, TownFolkPainter.CHILD, TownFolkPainter.OLD_MAN, TownFolkPainter.OLD_WOMAN]:
		for facing: int in 4:
			for gear: int in range(TownFolkPainter.NOTHING, TownFolkPainter.LAST_GEAR + 1):
				for variant: int in 8:
					var look: int = TownFolkPainter.get_look(who, facing, variant % TownFolkPainter.STEPS, gear, variant * 9 + gear, variant & 1 == 1, variant & 2 == 2, variant & 4 == 4)
					var figure: Array = TownFolkPainter.get_figure(look, Color(0.5, 0.3, 0.2))
					var points: PackedVector2Array = figure[0]
					count += 1
					if points.is_empty() or points.size() % TownFolkPainter.SIDES != 0 or (figure[1] as PackedColorArray).size() != points.size() or Array(points).any(func(point: Vector2) -> bool: return not point.is_finite()):
						broken.append("%d/%d/%d/%d" % [who, facing, gear, variant])
						continue
					for point: Vector2 in points:
						tallest = maxf(tallest, -point.y)
						widest = maxf(widest, absf(point.x))
	check(broken.is_empty(), "every look is whole: %d looks, broken %s" % [count, broken.slice(0, 5)])
	check(tallest > 3.0 and tallest < TownMapStyle.TILE and widest < TownMapStyle.TILE, "a person is smaller than a tile, load and all: %.1f tall, %.1f to a side" % [tallest, widest])
	var look: int = TownFolkPainter.get_look(0, 0, 0, 0, 1, false, false, false)
	var mesh: ArrayMesh = TownFolkPainter.get_mesh(look, Color.RED)
	check(mesh == TownFolkPainter.get_mesh(look, Color.RED) and mesh != TownFolkPainter.get_mesh(look, Color.BLUE), "a look is made once for each colour of cloth")
	check(TownFolkPainter.get_facing(Vector2(3, 1)) == TownFolkPainter.EAST and TownFolkPainter.get_facing(Vector2(-3, 1)) == TownFolkPainter.WEST and TownFolkPainter.get_facing(Vector2(0, -2)) == TownFolkPainter.NORTH and TownFolkPainter.get_facing(Vector2(0, 2)) == TownFolkPainter.SOUTH, "people face the way they walk")

# Every workplace there is has its trade's dress, no two trades look alike in any climate, and every dress is whole in every
# climate (TownFolkDress).
func check_dress() -> void:
	var undressed: Array[String] = []
	for type: String in EconomyBalance.PRODUCTION:
		if not TownFolkDress.WORN_BY.has(type):
			undressed.append(type)
	for base_type: String in LineSpecialties.BY_TRADE:
		for specialty: String in LineSpecialties.BY_TRADE[base_type]:
			if not TownFolkDress.WORN_BY.has(specialty):
				undressed.append(specialty)
	check(undressed.is_empty(), "every workplace and specialty has its dress: %s" % [undressed])
	var unknown: Array = TownFolkDress.WORN_BY.values().filter(func(called: String) -> bool: return TownFolkDress.get_outfit(called) == 0)
	check(unknown.is_empty() and TownFolkDress.OUTFITS.size() <= 64, "and every dress named is there to wear: %d, unknown %s" % [TownFolkDress.OUTFITS.size(), unknown])
	var broken: Array[String] = []
	var alike: Array[String] = []
	var widest: float = 0.0
	var tallest: float = 0.0
	for clime: int in TownFolkDress.CLIMES.size():
		for who: int in [TownFolkPainter.MAN, TownFolkPainter.WOMAN]:
			var seen: Dictionary = {}
			for trade: int in TownFolkDress.OUTFITS.size():
				for variant: int in 8:
					var look: int = TownFolkPainter.get_look(who, variant % 4, 0, TownFolkPainter.NOTHING, 5, variant >= 4, false, variant % 2 == 0, trade, clime)
					var figure: Array = TownFolkPainter.get_figure(look, Color(0.5, 0.3, 0.2))
					var points: PackedVector2Array = figure[0]
					if points.is_empty() or points.size() % TownFolkPainter.SIDES != 0 or (figure[1] as PackedColorArray).size() != points.size() or Array(points).any(func(point: Vector2) -> bool: return not point.is_finite()):
						broken.append("%s/%s/%d" % [TownFolkDress.CLIMES[clime], TownFolkDress.OUTFITS[trade][0], variant])
					for point: Vector2 in points:
						tallest = maxf(tallest, -point.y)
						widest = maxf(widest, absf(point.x))
					# As seen from far off, from the front and from behind.
					if variant == 1:
						var seen_as: int = hash(figure)
						if seen.has(seen_as):
							alike.append("%s: %s, %s" % [TownFolkDress.CLIMES[clime], seen[seen_as], TownFolkDress.OUTFITS[trade][0]])
						seen[seen_as] = TownFolkDress.OUTFITS[trade][0]
	check(broken.is_empty(), "every dress is whole in every climate: broken %s" % [broken.slice(0, 5)])
	check(alike.is_empty(), "no two trades look alike, even from behind: %s" % [alike.slice(0, 5)])
	check(tallest < TownMapStyle.TILE * 0.75 and widest < TownMapStyle.TILE * 0.5, "nobody's hat or coat is too big for the town: %.1f tall, %.1f to a side" % [tallest, widest])
	var climates: Array = [[0.55, "temperate"], [0.2, "cold"], [0.72, "temperate"], [0.45, "arid"], [0.8, "arid"], [0.85, "tropical"]]
	var climes: Array = climates.map(func(climate: Array) -> int: return TownFolkDress.get_clime({"temperature": climate[0], "family": climate[1]}))
	check(climes == [0, 1, 2, 3, 4, 5], "each climate has its own way of dressing: %s" % [climes])
	var keys: Dictionary = {}
	for trade: int in TownFolkDress.OUTFITS.size():
		for clime: int in TownFolkDress.CLIMES.size():
			keys[TownFolkPainter.get_look(4, 3, 3, 31, 63, true, true, true, trade, clime)] = true
	check(keys.size() == TownFolkDress.OUTFITS.size() * TownFolkDress.CLIMES.size() and keys.keys().max() < 1 << TownFolkPainter.LOOK_BITS, "and no look is taken for another")

func check_tracks() -> void:
	var none: PackedByteArray = TownRoadTracks.bake(make_ground([]), SIZE)
	check(none.size() == SIZE.x * SIZE.y * TownRoadTracks.FINE * TownRoadTracks.FINE * 2 and none.count(255) == none.size(), "ground without a road has no track")
	# A road right across the map, four tiles deep.
	var across: PackedByteArray = make_ground([Rect2i(0, 10, 40, 4)])
	var field: PackedByteArray = TownRoadTracks.bake(across, SIZE)
	check(field == TownRoadTracks.bake(across, SIZE), "the same road has the same track")
	var gaps: int = 0
	for x: int in range(1, SIZE.x - 1):
		var nearest: int = 255
		for y: int in range(10 * TownRoadTracks.FINE, 14 * TownRoadTracks.FINE):
			nearest = mini(nearest, read(field, Vector2(x + 0.5, float(y) / TownRoadTracks.FINE), 0))
		gaps += 1 if nearest > 50 else 0
	check(gaps == 0, "its track runs the whole way, along the road: %d gaps" % gaps)
	check(read(field, Vector2(20.5, 4.5), 0) == 255, "and nowhere else")
	# One that stops in a field fades; the map's edge doesn't count as stopping.
	var stub: PackedByteArray = TownRoadTracks.bake(make_ground([Rect2i(0, 10, 20, 4)]), SIZE)
	var at_edge: int = 0
	var last: int = 255
	for y: int in range(10 * TownRoadTracks.FINE, 14 * TownRoadTracks.FINE):
		var row: float = float(y) / TownRoadTracks.FINE
		if read(stub, Vector2(0.6, row), 0) < 60:
			at_edge = maxi(at_edge, read(stub, Vector2(0.6, row), 1))
	for line: PackedVector2Array in TownRoadTracks.find_lines(make_ground([Rect2i(0, 10, 20, 4)]), SIZE):
		var end: Vector2 = line[0] if line[0].x > line[-1].x else line[-1]
		last = mini(last, read(stub, end, 1))
	check(at_edge > 200 and last < 90, "a track fades where it gives out and not at the map's edge: %d at the edge, %d at its end" % [at_edge, last])
	# Two pieces a few tiles apart are one road; with a lake between them they are two.
	var joined: PackedByteArray = TownRoadTracks.bake(make_ground([Rect2i(0, 10, 15, 4), Rect2i(21, 10, 19, 4)]), SIZE)
	var parted: PackedByteArray = TownRoadTracks.bake(make_ground([Rect2i(0, 10, 14, 4), Rect2i(22, 10, 18, 4)], [Rect2i(15, 0, 6, 24)]), SIZE)
	var nearest_dry: int = 255
	for y: int in range(9 * TownRoadTracks.FINE, 15 * TownRoadTracks.FINE):
		nearest_dry = mini(nearest_dry, read(joined, Vector2(18.0, float(y) / TownRoadTracks.FINE), 0))
	check(nearest_dry < 50, "two pieces of one road are joined over dry ground: %d" % nearest_dry)
	check(parted.size() == joined.size(), "a road with a lake across it is still drawn")

func check_bridge_road() -> void:
	var plan: QuarterPlan = QuarterPlan.new()
	plan.town_seed = 77
	plan.quarters = [{"id": 1, "name": "Longfield", "center": QuarterPlan.get_slot("e", 0), "roofs": 60, "shops": [] as Array[String], "farms": 4, "standing": 1.0, "works": ["bridge", "conduit"]}] as Array[Dictionary]
	plan.chunks = QuarterPlan.get_chunks(plan.quarters)
	for y: int in range(plan.chunks.position.y, plan.chunks.end.y):
		for x: int in range(plan.chunks.position.x, plan.chunks.end.x):
			var chunk: Dictionary = {}
			QuarterPlan.pack(chunk, [], 0)
			var flags: PackedByteArray = chunk["flags"]
			for i: int in flags.size():
				var column: int = x * QuarterPlan.CHUNK.x + i % QuarterPlan.CHUNK.x
				flags[i] = QuarterPlan.WATER if column >= 76 and column < 80 else QuarterPlan.FERTILE
			chunk["flags"] = flags
			plan.land[Vector2i(x, y)] = chunk
	plan.build()
	var bridge: Array[Dictionary] = plan.works.filter(func(site: Dictionary) -> bool: return site["id"] == "bridge")
	check(bridge.size() == 1, "the quarter's bridge has its place")
	if bridge.is_empty():
		return
	var to_green: bool = plan.spurs.any(func(line: PackedVector2Array) -> bool: return line[0].distance_to(bridge[0]["at"]) < 0.1 and line[-1].distance_to(plan.centers[0]) < 0.1)
	var is_dry: bool = plan.spurs.all(func(line: PackedVector2Array) -> bool: return Array(line).all(func(point: Vector2) -> bool: return not GreatWorkSites.is_water(plan, point)))
	check(to_green and is_dry, "and a dry road to it from the green")
	# No home under the conduit's arches: every plot it crosses is held.
	var conduit: Array[Dictionary] = plan.works.filter(func(site: Dictionary) -> bool: return site["id"] == "conduit")
	var built: int = 0
	for site: Dictionary in conduit:
		for step: int in range(4, 60):
			built += 1 if plan.taken_at((site["at"] as Vector2).lerp(site["to"], step / 60.0)) == QuarterPlan.BUILT else 0
	check(conduit.size() == 1 and built == 0, "no home stands under the conduit: %d plots" % built)

func run() -> void:
	check_people()
	check_dress()
	check_tracks()
	check_bridge_road()
	print("TOWN FOLK AND ROADS VALIDATION: %s" % ("ok" if failures == 0 else "%d failed" % failures))
	quit(1 if failures > 0 else 0)
