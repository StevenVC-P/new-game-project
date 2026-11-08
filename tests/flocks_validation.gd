extends SceneTree

# Flocks (sprint S14, master roadmap Phase 2; TownLand): a fold's flock starts small and breeds in
# spring and summer toward what its pasture carries; its wool follows the flock; each autumn the heads
# above what the pasture carries comfortably are culled for meat, which joins the store as meat;
# fields near a fold recover their soil faster; the flock survives a save.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const HuntingTest = preload("res://tests/hunting_grounds_validation.gd")
const FOLD: Vector2i = Vector2i(30, 20)

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_a_flock_grows_and_is_culled()
	test_manure_feeds_the_soil()
	test_the_flock_is_saved()
	if failure_count > 0:
		push_error("Flocks validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Flocks validation passed.")
	quit()

func fold_town() -> Array:
	var city: City = ConstructionTest.make_city()
	city.local_map = HuntingTest.open_map([])
	city.logistics.mark_layout_changed()
	var fold: Building = Building.new(-1, "herder", FOLD, city.construction.get_size("herder"))
	city.add_building(fold, city.households[0])
	return [city, fold]

# Months of a fold's year: the flock's month at each month's first day.
func months(city: City, count: int) -> void:
	for _month in range(count):
		city.land.advance_soil_month()
		city.construction.day += Calendar.DAYS_PER_MONTH

func test_a_flock_grows_and_is_culled() -> void:
	var made: Array = fold_town()
	var city: City = made[0]
	var fold: Building = made[1]
	var capacity: float = city.land.get_flock_capacity(fold)
	var start_wool: float = city.land.get_output_factor(fold)
	_check(is_equal_approx(city.land.get_flock(fold), EconomyBalance.FLOCK_START), "a new fold starts with a small flock")
	months(city, 6)
	var summer: float = city.land.get_flock(fold)
	_check(summer > EconomyBalance.FLOCK_START and summer <= capacity, "it breeds through spring and summer (%.1f head of %.1f)" % [summer, capacity])
	_check(city.land.get_output_factor(fold) > start_wool, "and its wool grows with it")
	months(city, 6 * 12)
	print("[FLOCK] after six years: %.1f head (pasture carries %.1f), meat culled %d" % [city.land.get_flock(fold), capacity, city.meat_culled])
	_check(city.land.get_flock(fold) <= capacity + 0.01 and city.land.get_flock(fold) > capacity * 0.6, "the flock settles at what its pasture carries")
	_check(city.meat_culled > 0 and float(city.food_mix.get("meat", 0.0)) > 0.0, "autumn culls give meat to the store")

func test_manure_feeds_the_soil() -> void:
	var made: Array = fold_town()
	var city: City = made[0]
	var near: Vector2i = FOLD + Vector2i(-3, 0)
	var far: Vector2i = Vector2i(2, 2)
	for tile: Vector2i in [near, far]:
		city.local_map[tile.y][tile.x]["is_fertile"] = true
		city.local_map[tile.y][tile.x]["fertility"] = 0.5
	(made[1] as Building).flock = 20.0
	months(city, 6)
	var by_fold: float = TownLand.get_tile_fertility(city.local_map[near.y][near.x])
	var away: float = TownLand.get_tile_fertility(city.local_map[far.y][far.x])
	_check(by_fold > away, "soil by a fold recovers faster than soil away from one (%.3f against %.3f)" % [by_fold, away])

func test_the_flock_is_saved() -> void:
	var made: Array = fold_town()
	(made[1] as Building).flock = 23.5
	var restored: City = GameState.restore_city(GameState.capture_city(made[0]))
	_check(restored.buildings.any(func(b: Building) -> bool: return is_equal_approx(b.flock, 23.5)), "the flock survives a save")

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
