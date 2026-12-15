extends SceneTree

# The farming year as sowing and harvest (sprint S11; TownHarvest), under the comparison switch
# "farming_year": off, a field yields as before; on, a grain field grows its crop through spring and
# summer, puts nothing in the store until autumn, is brought in as fast as its family can, and what
# stands at winter is lost; the year's total is unchanged; forager's gardens keep their daily food.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_off_is_unchanged()
	test_the_year_on()
	test_too_few_hands()
	if failure_count > 0:
		push_error("Farming year validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Farming year validation passed.")
	quit()

func farm_town(on: bool) -> Array:
	var city: City = ConstructionTest.make_city()
	if on:
		city.set_meta("farming_year", true)
	var farm: Building = Building.new(-1, "farm", Vector2i(28, 4), Vector2i(3, 3))
	city.add_building(farm, city.households[0])
	return [city, farm]

# A year of one farm's work, day by day: food put in the store each season.
func year(city: City, farm: Building) -> Array:
	var by_season: Array[int] = [0, 0, 0, 0]
	for _day in range(Calendar.DAYS_PER_YEAR):
		var season: int = city.get_season_index()
		var before: int = int(city.resources["food"])
		city.apply_building_production(farm)
		by_season[season] += int(city.resources["food"]) - before
		city.construction.day += 1
	return by_season

func test_off_is_unchanged() -> void:
	var made: Array = farm_town(false)
	var seasons: Array = year(made[0], made[1])
	_check(seasons.all(func(food: int) -> bool: return food > 0), "without the switch a field yields every season, as before: %s" % str(seasons))

func test_the_year_on() -> void:
	var off: Array = farm_town(false)
	var on: Array = farm_town(true)
	var before: Array = year(off[0], off[1])
	var after: Array = year(on[0], on[1])
	print("[YEAR] food into the store by season, off %s, on %s; crop lost %d" % [str(before), str(after), (on[0] as City).crop_lost])
	_check(after[0] == 0 and after[1] == 0 and after[3] == 0 and after[2] > 0, "the grain comes in only at the autumn harvest")
	var total_off: int = before[0] + before[1] + before[2] + before[3]
	var total_on: int = after[2] + (on[0] as City).crop_lost
	# Within 15%: help that adds a whole unit on some days (older children) counts on growing days only.
	_check(absf(float(total_on) / total_off - 1.0) < 0.15, "the year's crop is about what the field grew before (%d against %d)" % [total_on, total_off])

# The crop grows with the family's hands, so it can bring in what it grew; a family that loses a
# worker after the crop has grown can't, and what it can't bring in is lost at winter.
func test_too_few_hands() -> void:
	var on: Array = farm_town(true)
	var city: City = on[0]
	var farm: Building = on[1]
	var brought: int = 0
	for day in range(Calendar.DAYS_PER_YEAR):
		if city.get_season_index() == TownHarvest.SEASON_AUTUMN:
			city.households[0].working_adults = 1
		var before: int = int(city.resources["food"])
		city.apply_building_production(farm)
		brought += int(city.resources["food"]) - before
		city.construction.day += 1
	print("[YEAR] a worker lost at harvest: %d brought in, %d lost at winter" % [brought, city.crop_lost])
	_check(city.crop_lost > 0 and brought > 0, "a family that loses a worker at harvest can't bring in the whole crop")

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
