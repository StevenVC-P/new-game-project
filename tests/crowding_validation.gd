extends SceneTree

# How many at a trade is too many (FamilyInitiative.CROWDING_BY_SIZE): counted against the town's size, so
# two toolmakers are plenty for six families and too few for thirty.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.resources["tools"] = 100
	for index in range(2):
		city.add_building(Building.new(-1, "toolmaker", Vector2i(28 + 6 * index, 4), Vector2i(2, 2)), city.households[index])
	var chooser: Household = city.households[2]
	var off: String = SprintDefaults.get_off_meta(FamilyInitiative.CROWDING_BY_SIZE)
	city.set_meta(off, true)
	var founding: float = others_weight(city, chooser)
	check(founding < 0.0, "others at the trade put a family off")
	city.remove_meta(off)
	check(city.households.size() > EconomyBalance.FOUNDING_FAMILIES or is_equal_approx(others_weight(city, chooser), founding), "as much as ever in a founding town")
	while city.households.size() < EconomyBalance.FOUNDING_FAMILIES * 5:
		city.households.append(city.households[3])
	check(is_equal_approx(FamilyInitiative.get_crowding(city), 0.2), "a fifth as much in one five times its size")
	check(others_weight(city, chooser) > founding * 0.25, "so a grown town's families take the trade up")
	city.set_meta(off, true)
	check(is_equal_approx(others_weight(city, chooser), founding), "off, the count alone decides")
	if failure_count > 0:
		push_error("Crowding validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Crowding validation passed.")
	quit()

func others_weight(city: City, household: Household) -> float:
	for term: Dictionary in FamilyInitiative.get_work_desire(city, household, "toolmaker")["terms"]:
		if str(term["reason"]) == "others already make tools":
			return float(term["weight"])
	return 0.0

func check(condition: bool, message: String) -> void:
	if condition:
		return
	failure_count += 1
	push_error(message)
