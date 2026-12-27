extends SceneTree

# The town's figures season by season (TownRecord): kept, thinned when full, and never read by the town.

var failures: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	var city: City = City.new("Record Town", Vector2(6, 6), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)
	TownRecord.advance_day(city)
	_check(city.record.is_empty() and TownRecord.get_blocks(city).is_empty(), "off, nothing is kept")
	TownRecord.turn_on(city)
	for season: int in range(TownRecord.FULL + 1):
		city.construction.day = 1 + season * 90
		TownRecord.advance_day(city)
		city.construction.day += 1
		TownRecord.advance_day(city)
	var days: Array = city.record["days"]
	_check(days.size() == TownRecord.FULL / 2 + 1 and int(city.record["every"]) == 180, "a full record keeps every other season: %d" % days.size())
	_check(int(days[0]) == 1 and int(days[-1]) == 1 + TownRecord.FULL * 90, "from the first day to the last")
	for measure: String in TownRecord.MEASURES:
		_check((city.record[measure] as Array).size() == days.size(), "%s keeps step" % measure)
	_check(float(city.record["people"][-1]) == float(city.get_total_population()), "and says what is so")
	var blocks: Array = TownRecord.get_blocks(city)
	_check(blocks.size() == 5, "five charts where no belief is sworn to")
	var painter: SidebarPainter = SidebarPainter.new()
	var laid: Dictionary = painter.layout(blocks, 0.0, 0.0, 280.0, {})
	_check((laid["prims"] as Array).filter(func(prim: Dictionary) -> bool: return prim["p"] == "chart").size() == 5, "all drawn")
	if failures > 0:
		push_error("Town record validation failed: %d failure(s)" % failures)
		quit(1)
		return
	print("Town record validation passed")
	quit()

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error(what)
