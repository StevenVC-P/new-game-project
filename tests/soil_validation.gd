extends SceneTree

# Soil (sprint S12, master roadmap Phase 2; TownLand): a field's soil tires while a family crops it
# and settles near RECOVERY / (RECOVERY + TIRING); land left fallow recovers toward new land's; a field
# yields by its soil; fertility is kept on the town map and survives a save.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const FIELD: Vector2i = Vector2i(28, 4)

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_cropping_tires_and_fallow_recovers()
	test_a_field_yields_by_its_soil()
	test_soil_is_saved()
	if failure_count > 0:
		push_error("Soil validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Soil validation passed.")
	quit()

func farmed() -> Array:
	var city: City = ConstructionTest.make_city()
	var farm: Building = Building.new(-1, "farm", FIELD, Vector2i(3, 3))
	city.add_building(farm, city.households[0])
	for y in range(FIELD.y, FIELD.y + 3):
		for x in range(FIELD.x, FIELD.x + 3):
			city.local_map[y][x]["is_fertile"] = true
	return [city, farm]

func months(city: City, count: int) -> void:
	for _month in range(count):
		city.land.advance_soil_month()

func test_cropping_tires_and_fallow_recovers() -> void:
	var made: Array = farmed()
	var city: City = made[0]
	var farm: Building = made[1]
	months(city, 120)
	var cropped: float = city.land.get_fertility_at(farm.tile, farm.size)
	var steady: float = EconomyBalance.SOIL_RECOVERY_PER_YEAR / (EconomyBalance.SOIL_RECOVERY_PER_YEAR + EconomyBalance.SOIL_TIRING_PER_YEAR)
	print("[SOIL] after ten years of cropping: %.3f (steady level %.3f)" % [cropped, steady])
	_check(cropped < 0.8 and absf(cropped - steady) < 0.08, "ten years of cropping tire the soil toward its steady level (%.3f)" % cropped)
	farm.assigned_household_id = -1
	months(city, 60)
	var rested: float = city.land.get_fertility_at(farm.tile, farm.size)
	print("[SOIL] after five years fallow: %.3f" % rested)
	_check(rested > cropped + 0.15, "five years fallow bring it back (%.3f)" % rested)

func test_a_field_yields_by_its_soil() -> void:
	var made: Array = farmed()
	var city: City = made[0]
	var farm: Building = made[1]
	var fresh: float = city.land.get_output_factor(farm)
	for y in range(FIELD.y, FIELD.y + 3):
		for x in range(FIELD.x, FIELD.x + 3):
			city.local_map[y][x]["fertility"] = 0.5
	_check(is_equal_approx(city.land.get_output_factor(farm), fresh * 0.5), "a field on soil half spent yields half (%.3f of %.3f)" % [city.land.get_output_factor(farm), fresh])

func test_soil_is_saved() -> void:
	var made: Array = farmed()
	var city: City = made[0]
	city.local_map[FIELD.y][FIELD.x]["fertility"] = 0.73
	var restored: City = GameState.restore_city(GameState.capture_city(city))
	_check(is_equal_approx(TownLand.get_tile_fertility(restored.local_map[FIELD.y][FIELD.x]), 0.73), "the soil's state survives a save")

func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
