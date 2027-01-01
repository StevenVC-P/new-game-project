extends SceneTree

# What befell a town shows on it and mends (TownScars; docs/FAMILY_TO_WORLD.md, FW3).

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_a_sack_mends()
	test_the_log_is_read()
	test_homes_stand_as_it_left_them()
	test_looking_round_changes_nothing()
	if failure_count > 0:
		push_error("Town scars validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Town scars validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

func make_seat() -> City:
	var seat: City = City.new("Seat", Vector2(5, 5), City.ROLE_PLAYER, 0, 11)
	WholeWorld.turn_on(seat)
	return seat

func make_town(past: Array, people: int = 6000) -> City:
	var place: Dictionary = {"id": 3, "name": "Farholm", "people": people, "food": 1.0, "craft": 0.4, "folk": {}, "counts": {"devout": 3, "welcoming": 2}, "port": false, "woods": -1.0, "how": TakenTown.PEACEFUL, "past": past}
	return TakenTown.raise(make_seat(), place, Vector2(9, 9), 77, {})

func sack(years: float) -> Array:
	return [{"kind": WorldTowns.SACK, "years": years, "share": 0.12, "dead": 700}]

func test_a_sack_mends() -> void:
	var was: Dictionary = {}
	for years: float in [0.5, 1.0, 5.0, 10.0, 20.0]:
		was[years] = TownScars.get_look(make_town(sack(years)), 1)
	_check(float(was[1.0]["shell"]) > 0.15, "a year on, streets are black shells: %s" % was[1.0])
	_check(float(was[5.0]["shell"]) == 0.0 and float(was[5.0]["bare"]) > 0.08 and float(was[5.0]["raw"]) > 0.05, "five years on, cleared plots and new timber: %s" % was[5.0])
	_check(float(was[10.0]["bare"]) < float(was[5.0]["bare"]), "ten years on, fewer gaps")
	_check(float(was[20.0]["bare"]) + float(was[20.0]["raw"]) == 0.0 and int(was[20.0]["graves"]) > 0, "twenty years on only the burial ground tells: %s" % was[20.0])
	_check(TownScars.get_look(make_town([]), 1).is_empty() and TownScars.describe(make_town([])).is_empty(), "a town left in peace shows nothing")
	_check(TownScars.describe(make_town(sack(1.0))) != TownScars.describe(make_town(sack(5.0))), "and it is told as it stands")

func test_the_log_is_read() -> void:
	var log: Array = [
		{"year": 2, "town": 3, "kind": WorldTowns.SACK, "people": 90}, {"year": 8, "town": 4, "kind": WorldTowns.SACK, "people": 90},
		{"year": 9, "town": 3, "kind": WorldTowns.HUNGER, "people": 50}, {"year": 9, "town": 3, "kind": WorldTowns.EMPTIED, "people": 50}]
	var past: Array = TownScars.from_log(log, 3, 10, 910.0)
	_check(past.size() == 2 and past[0]["years"] == 8 and is_equal_approx(past[0]["share"], 0.09), "only what befell this town, how long ago and how hard: %s" % [past])
	_check(TownScars.from_log(log, 3, 60, 910.0).is_empty(), "and not what is out of memory")

func count_cells(plan: QuarterPlan, from: int, to: int) -> int:
	var found: int = 0
	for row: PackedFloat32Array in plan.rows:
		for at: int in range(0, row.size(), 4):
			found += 1 if int(row[at]) >= from and int(row[at]) <= to else 0
	return found

func lay_out(town: City) -> QuarterPlan:
	var plan: QuarterPlan = QuarterPlan.new()
	plan.town_seed = town.founding_seed
	plan.quarters = QuarterPlan.read(town)
	plan.chunks = QuarterPlan.get_chunks(plan.quarters)
	for y: int in range(plan.chunks.position.y, plan.chunks.end.y):
		for x: int in range(plan.chunks.position.x, plan.chunks.end.x):
			var chunk: Dictionary = {}
			QuarterPlan.pack(chunk, [], 0)
			plan.land[Vector2i(x, y)] = chunk
	plan.build()
	return plan

func test_homes_stand_as_it_left_them() -> void:
	var peace: QuarterPlan = lay_out(make_town([]))
	var sacked: QuarterPlan = lay_out(make_town(sack(1.0)))
	var later: QuarterPlan = lay_out(make_town(sack(5.0)))
	_check(count_cells(peace, QuarterPlan.CELL_SHELL, QuarterPlan.CELL_GRAVES) == 0, "a town in peace has no scar drawn")
	_check(count_cells(sacked, QuarterPlan.CELL_SHELL, QuarterPlan.CELL_SHELL + 1) >= 10, "the sacked one has burnt shells: %d" % count_cells(sacked, QuarterPlan.CELL_SHELL, QuarterPlan.CELL_SHELL + 1))
	_check(count_cells(later, QuarterPlan.CELL_BARE, QuarterPlan.CELL_BARE) >= 5 and count_cells(later, QuarterPlan.CELL_RAW, QuarterPlan.CELL_RAW + 1) >= 3, "and later bare plots and new timber")
	_check(count_cells(sacked, QuarterPlan.CELL_GRAVES, QuarterPlan.CELL_GRAVES) >= 1, "and a burial ground")

func test_looking_round_changes_nothing() -> void:
	var seat: City = make_seat()
	var before: int = hash(var_to_str([seat.product_lines, seat.resources, seat.weather, seat.perils, seat.compact, seat.defense.front, seat.realm]))
	var place: Dictionary = {"id": 3, "name": "Farholm", "people": 900, "food": 1.0, "craft": 0.4, "folk": {}, "counts": {"devout": 3}, "port": false, "woods": -1.0, "how": TakenTown.PEACEFUL, "past": sack(1.0)}
	var one: City = TakenTown.raise(seat, place, Vector2(9, 9), 77, {})
	var two: City = TakenTown.raise(seat, place, Vector2(9, 9), 77, {})
	_check(hash(var_to_str([seat.product_lines, seat.resources, seat.weather, seat.perils, seat.compact, seat.defense.front, seat.realm])) == before, "the player's town is as it was")
	_check(TownQuarters.get_town_people(one) == 900 and hash(var_to_str(one.quarters)) == hash(var_to_str(two.quarters)), "and the town is the same each time it is visited")
