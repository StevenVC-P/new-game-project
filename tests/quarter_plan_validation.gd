extends SceneTree

# Where quarters stand on the map (QuarterPlan, TownQuartersLayer; docs/CITY_QUARTERS.md): no two take the same
# ground, nothing is built on the core map, on water or on another home, a home keeps its place as the quarter
# grows, the same town always looks the same, and thirty quarters are laid out in a time a worker thread can spare.

var failures: int = 0

func _init() -> void:
	call_deferred("run")

func check(passed: bool, what: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", what])
	failures += 0 if passed else 1

# Open ground with a river running down it, twelve tiles east of the core.
func make_plan(quarters: Array[Dictionary]) -> QuarterPlan:
	var plan: QuarterPlan = QuarterPlan.new()
	plan.town_seed = 77
	plan.quarters = quarters
	plan.chunks = QuarterPlan.get_chunks(quarters)
	for y: int in range(plan.chunks.position.y, plan.chunks.end.y):
		for x: int in range(plan.chunks.position.x, plan.chunks.end.x):
			var chunk: Dictionary = {}
			QuarterPlan.pack(chunk, [], 0)
			var flags: PackedByteArray = chunk["flags"]
			for i: int in flags.size():
				var column: int = x * QuarterPlan.CHUNK.x + i % QuarterPlan.CHUNK.x
				flags[i] = QuarterPlan.WATER if column >= 76 and column < 80 else QuarterPlan.TREES if (i * 7) % 5 == 0 else QuarterPlan.FERTILE
			chunk["flags"] = flags
			plan.land[Vector2i(x, y)] = chunk
	plan.build()
	return plan

func make_quarter(side: String, slot: int, roofs: int) -> Dictionary:
	return {"id": 1, "name": "Longfield", "center": QuarterPlan.get_slot(side, slot), "roofs": roofs, "shops": ["toolmaker", "weaver"] as Array[String], "farms": 8, "standing": 1.0}

# Every picture that isn't a tree or a rock: cell, x, y.
func get_buildings(plan: QuarterPlan) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for row: PackedFloat32Array in plan.rows:
		for at: int in range(0, row.size(), 4):
			if int(row[at]) < QuarterPlan.CELL_TREE:
				found.append(Vector3(row[at], row[at + 1], row[at + 2]))
	return found

# What makes a quarter look like a city (CityPainter): each tall thing for a reason, on ground of its own, round a paved
# square with town houses next to it and room to spare at the edge.
func check_city() -> void:
	check(QuarterPlan.choose_marks(200, {"crafts": 0.2, "tools": 0.2}, true) == QuarterPlan.MARKS, "a large, devout quarter of makers has everything a city is known by")
	check(",".join(QuarterPlan.choose_marks(200, {"fields": 1.0}, false)) == "belfry,inn", "one of godless farmers has a bell and an inn, and no temple or guildhall")
	check(QuarterPlan.choose_marks(20, {"crafts": 1.0}, true).is_empty(), "and a hamlet has none of it")
	var quarter: Dictionary = make_quarter("e", 0, 200)
	quarter["marks"] = QuarterPlan.MARKS.duplicate()
	var plan: QuarterPlan = make_plan([quarter])
	var tall: Array[Vector2] = []
	var near: Array[float] = []
	var loose: Array[float] = []
	for row: PackedFloat32Array in plan.rows:
		for at: int in range(0, row.size(), 4):
			var cell: int = int(row[at])
			if cell >= QuarterPlan.CELL_MARK:
				tall.append(Vector2(row[at + 1], row[at + 2] + QuarterPlan.SPAN_MARK * QuarterPlan.LIFT_MARK))
			elif cell >= QuarterPlan.CELL_ROW and cell < QuarterPlan.CELL_GREAT_HOUSE:
				near.append(plan.centers[0].distance_to(Vector2(row[at + 1], row[at + 2])))
			elif cell < QuarterPlan.CELL_FARM:
				loose.append(plan.centers[0].distance_to(Vector2(row[at + 1], row[at + 2])))
	check(tall.size() == QuarterPlan.MARKS.size(), "all five stand (%d)" % tall.size())
	var closest: float = INF
	for first: int in tall.size():
		for second: int in first:
			closest = minf(closest, tall[first].distance_to(tall[second]))
	check(closest > 2.4, "none on another's ground (closest %.1f tiles)" % closest)
	var mean: Callable = func(all: Array[float]) -> float: return all.reduce(func(sum: float, one: float) -> float: return sum + one, 0.0) / maxf(1.0, all.size())
	check(near.size() > 60 and not loose.is_empty() and mean.call(near) + 2.0 < mean.call(loose), "town houses by the square, others farther out (%d at %.1f tiles, %d at %.1f)" % [near.size(), mean.call(near), loose.size(), mean.call(loose)])
	var centre: Vector2 = (plan.centers[0] - Vector2(plan.origin)) * 2.0
	check(plan.paved[roundi(centre.y) * (plan.size.x * 2 + 1) + roundi(centre.x)] == 255, "the square is paved")
	check(make_plan([make_quarter("e", 0, 20)]).paved.count(0) == make_plan([make_quarter("e", 0, 20)]).paved.size(), "and a hamlet's green isn't")

func run() -> void:
	var centers: Array[Vector2] = []
	for side: String in TownQuarters.SIDES:
		for slot: int in 9:
			centers.append(QuarterPlan.get_slot(side, slot))
	var nearest: float = INF
	for first: int in centers.size():
		for second: int in first:
			nearest = minf(nearest, centers[first].distance_to(centers[second]))
	check(nearest >= 30.0, "every quarter has ground of its own, on whatever side they are opened (nearest %.0f tiles)" % nearest)

	var small: QuarterPlan = make_plan([make_quarter("e", 0, 20), make_quarter("n", 0, 60)])
	var buildings: Array[Vector3] = get_buildings(small)
	check(small.homes_placed[0] == 20 and small.homes_placed[1] == 60, "every home finds a plot (%s)" % str(small.homes_placed))
	var over: QuarterPlan = make_plan([make_quarter("e", 0, 20), make_quarter("e", 1, 20), make_quarter("e", 2, 20)])
	check(over.crossings.size() >= 1 and over.crossings.all(func(crossing: Dictionary) -> bool: return over.flag_at(crossing["at"]) & QuarterPlan.WATER == 0 and over.flag_at(crossing["to"]) & QuarterPlan.WATER == 0 and over.flag_at((crossing["at"] + crossing["to"]) * 0.5) & QuarterPlan.WATER != 0), "a road goes over the river on timber, bank to bank: %s, quarters at %s" % [over.crossings, over.centers])
	check(buildings.all(func(at: Vector3) -> bool: return not small.is_in_core(Vector2(at.y, at.z), 0.0)), "nothing is drawn over the town's own map")
	check(buildings.all(func(at: Vector3) -> bool: return int(at.x) >= QuarterPlan.CELL_FARM or small.flag_at(Vector2(at.y, at.z)) & QuarterPlan.WATER == 0), "no home stands in the river")
	var homes: Array[Vector3] = buildings.filter(func(at: Vector3) -> bool: return at.x < QuarterPlan.CELL_FARM)
	var closest: float = INF
	for first: int in homes.size():
		for second: int in first:
			closest = minf(closest, Vector2(homes[first].y, homes[first].z).distance_to(Vector2(homes[second].y, homes[second].z)))
	check(closest > 0.8, "no two homes share a plot (closest %.2f tiles)" % closest)
	check(get_buildings(make_plan([make_quarter("e", 0, 20), make_quarter("n", 0, 60)])) == buildings, "the same town looks the same")

	var grown: Array[Vector3] = get_buildings(make_plan([make_quarter("e", 0, 40), make_quarter("n", 0, 60)]))
	var kept: int = homes.filter(func(at: Vector3) -> bool: return grown.has(at)).size()
	check(kept == homes.size(), "homes keep their places as a quarter grows (%d of %d)" % [kept, homes.size()])

	check(QuarterPlan.count_roofs(40) == 40 and QuarterPlan.count_roofs(12000) > QuarterPlan.count_roofs(1500) and QuarterPlan.count_roofs(12000) < 1000, "a roof stands for more families in a bigger quarter (12,000 families: %d roofs)" % QuarterPlan.count_roofs(12000))
	# Great works: a shrine by the green, a bridge over the river, and walls round both quarters with a gate on each road.
	check_city()
	var one: Dictionary = make_quarter("e", 0, 200)
	var two: Dictionary = make_quarter("n", 0, 200)
	two["id"] = 2
	one["works"] = ["bridge"]
	two["works"] = ["shrine"]
	one["walled"] = true
	two["walled"] = true
	var built: QuarterPlan = make_plan([one, two] as Array[Dictionary])
	check(built.works.size() == 2, "each great work finds ground")
	var span: Dictionary = built.works[0]
	check(built.flag_at(span["at"]) & QuarterPlan.WATER == 0 and built.flag_at(span["to"]) & QuarterPlan.WATER == 0 and built.flag_at((span["at"] + span["to"]) * 0.5) & QuarterPlan.WATER != 0, "a bridge goes from bank to bank (%s to %s)" % [span["at"], span["to"]])
	var hall: Rect2 = Rect2(built.works[1]["at"] - GreatWorkSites.HALL_SIZE * 0.5, GreatWorkSites.HALL_SIZE)
	check(not get_buildings(built).any(func(home: Vector3) -> bool: return hall.has_point(Vector2(home.y, home.z))), "no home stands in the shrine")
	check(built.wall.size() > 200 and built.gates.size() == 4 and built.wall_open.count(1) > 0, "the walls go round both quarters, with a gate on each side, open over the river (%d half tiles, %d open)" % [built.wall.size(), built.wall_open.count(1)])
	check(built.homes_placed[0] >= 195 and built.homes_placed[1] >= 190, "homes fit round the works (%s of 200 each)" % str(built.homes_placed))

	var many: Array[Dictionary] = []
	for side: String in TownQuarters.SIDES:
		for slot: int in 8 if side == "n" or side == "s" else 7:
			many.append(make_quarter(side, slot, 600))
	var started: int = Time.get_ticks_msec()
	var city: QuarterPlan = make_plan(many)
	var spent: int = Time.get_ticks_msec() - started
	var total: int = 0
	for placed: int in city.homes_placed:
		total += placed
	print("[PLAN] %d quarters, %s tiles, %d homes, %d pictures, %d ms" % [many.size(), str(city.size), total, city.sprite_count, spent])
	check(total >= many.size() * 150, "a great city's quarters are dense with homes")
	check(spent < 15000, "thirty quarters are laid out in good time")

	var town: City = City.new("Test", Vector2(3, 4))
	town.founding_seed = 77
	TownQuarters.turn_on(town)
	town.local_map = []
	for y: int in QuarterPlan.CHUNK.y:
		var row: Array = []
		for x: int in QuarterPlan.CHUNK.x:
			row.append({"type": "ground", "has_trees": false, "is_fertile": true, "occupied": false, "water_kind": "", "resource": "none", "has_road": false, "is_hill": false})
		town.local_map.append(row)
	var view: TownMapView = TownMapView.new()
	root.add_child(view)
	view.set_city(town)
	view.quarters_layer.advance()
	check(view.board == Rect2(Vector2.ZERO, view.map_extent()), "a town with no quarter shows its own map")
	TownQuarters.add(town, "e", "Longfield")
	view.quarters_layer.finish_now()
	check(view.board.size.x > view.map_extent().x and view.board.has_point(QuarterPlan.get_slot("e", 0) * TownMapStyle.TILE), "opening a quarter widens the land the camera can reach")
	check(view.quarters_layer.quarter_at(view.quarters_layer.shown_plan.centers[0] * TownMapStyle.TILE) == 1, "a click on its ground finds the quarter")
	check(view.quarters_layer.quarter_at(view.map_extent() * 0.5) == 0, "a click on the town itself doesn't")
	view.queue_free()
	print("%s quarter_plan_validation (%d failures)" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(1 if failures > 0 else 0)
