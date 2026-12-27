extends SceneTree

# The player's towns live their days side by side, each on a thread (DayRunner.add_abreast). Whatever the threads do, the
# towns must come out exactly as when they are lived one after another. Run as in docs/TESTING.md.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const TOWNS: int = 6
const DAYS: int = 400

var failures: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_same_towns_either_way()
	test_nothing_waits_on_nothing()
	test_nothing_new_is_shared()
	if failures > 0:
		push_error("Towns abreast validation failed: %d failure(s)" % failures)
		quit(1)
		return
	print("Towns abreast validation passed.")
	quit(0)

# A static variable is every town's at once, and towns on threads would write it over each other. The ones here are filled
# before any town starts (DayRunner.fill_tables), or belong to pages, the world's turn, tests or founding.
const SHARED: Array[String] = [
	"building.gd:_is_workplace", "culture_values.gd:_category_of", "line_specialties.gd:_reach", "town_market.gd:_workshop_inputs",
	"family_initiative.gd:_rings", "horse_country.gd:_noise", "local_city_map_generator.gd:noise_quantiles",
	"family_initiative.gd:check_memo", "family_initiative.gd:memo_misses", "focused_appeal.gd:in_passing", "focused_appeal.gd:_likely",
	"tool_outlook.gd:_cache", "tool_outlook.gd:_cache_key", "town_battle.gd:_forecast", "town_march.gd:_forecast",
	"town_commissions.gd:_sites_memo", "town_land_opening.gd:_offers_memo", "site_survey.gd:water_time_on",
	"mineral_deposits.gd:_districts", "world_wars.gd:_neighbours", "world_wars.gd:_told",
]

func test_nothing_new_is_shared() -> void:
	for folder: String in ["res://scripts/domain/", "res://scripts/world/"]:
		for file: String in DirAccess.get_files_at(folder):
			if not file.ends_with(".gd"):
				continue
			for line: String in FileAccess.get_file_as_string(folder + file).split("\n"):
				if line.begins_with("static var "):
					var named: String = "%s:%s" % [file, line.trim_prefix("static var ").get_slice(":", 0).get_slice("=", 0).strip_edges()]
					_check(SHARED.has(named), "%s is shared by every town, and they live their days on threads: keep it in City._notes, or fill it in DayRunner.fill_tables and list it here" % named)

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error(what)

func found(index: int) -> City:
	var city: City = ConstructionTest.make_city()
	city.name = "Town %d" % index
	city.founding_seed = 1000 + index
	WholeWorld.turn_on(city)
	city.influence.enabled = true
	city.influence.self_sufficiency = true
	city.social.set_enabled(true)
	TownCompact.set_preset(city, EconomyBalance.DEFAULT_COMPACT_PRESET)
	return city

# As main.gd lays out a day: the month's turn, the day, and each town's end of it. Slices of `ms`, or whole days for 0.
func live(ms: float) -> Array:
	var towns: Array = range(TOWNS).map(found)
	for day: int in range(DAYS):
		var runner: DayRunner = DayRunner.new()
		if day > 0 and day % Calendar.DAYS_PER_MONTH == 0:
			runner.add_abreast(range(TOWNS).map(func(index: int) -> Array: return towns[index].get_month_parts(index)))
		runner.add_abreast(towns.map(func(city: City) -> Array:
			city.day_of_year = day % Calendar.DAYS_PER_YEAR + 1
			return [city.get_day_parts]))
		for city: City in towns:
			runner.add([city.get_last_parts])
		while not runner.is_idle():
			runner.run(-1 if ms <= 0.0 else Time.get_ticks_usec() + int(ms * 1000.0))
	return towns.map(func(city: City) -> String: return JSON.stringify(GameState.capture_city(city)))

func test_same_towns_either_way() -> void:
	DayRunner.in_turn = true
	var began: int = Time.get_ticks_msec()
	var in_turn: Array = live(0.0)
	var took: int = Time.get_ticks_msec() - began
	DayRunner.in_turn = false
	began = Time.get_ticks_msec()
	var abreast: Array = live(0.0)
	print("[ABREAST] %d towns, %d days: %d ms one after another, %d ms abreast" % [TOWNS, DAYS, took, Time.get_ticks_msec() - began])
	var sliced: Array = live(2.0)
	for index: int in range(TOWNS):
		_check(abreast[index] == in_turn[index], "town %d comes out the same lived abreast" % index)
		_check(sliced[index] == in_turn[index], "town %d comes out the same lived abreast a slice at a time" % index)
	_check(in_turn[0] != in_turn[1], "the towns are not all one town")

func test_nothing_waits_on_nothing() -> void:
	var runner: DayRunner = DayRunner.new()
	runner.add_abreast([])
	_check(runner.is_idle(), "no towns, nothing to wait for")
