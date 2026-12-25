extends SceneTree

# What families are called (FamilyNames): one name to a lineage, one head to a home, the same every time.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_the_lists", "test_names"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Family names validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Family names validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

func test_the_lists() -> bool:
	for names: Array[String] in [FamilyNames.LINEAGES, FamilyNames.HEADS]:
		var seen: Dictionary = {}
		for entry: String in names:
			_check(not seen.has(entry), "%s is listed once" % entry)
			seen[entry] = true
		for part in range(2, names.size()):
			_check(names.size() % part != 0, "a list's length, %d, is prime" % names.size())
	return true

func test_names() -> bool:
	var city: City = ConstructionTest.make_city()
	var lineages: Dictionary = {}
	var homes: Dictionary = {}
	for household: Household in city.households:
		lineages[FamilyNames.get_lineage(city, household)] = true
		homes[city.get_household_label(household.id)] = true
	_check(lineages.size() == city.households.size() and homes.size() == city.households.size(), "founders each have a name of their own: %s" % [homes.keys()])
	var parent: Household = city.households[0]
	var child: Household = city.households[1]
	child.origin_household_id = parent.id
	_check(FamilyNames.get_lineage(city, child) == FamilyNames.get_lineage(city, parent), "a child's home keeps its lineage's name")
	_check(city.get_household_label(child.id) != city.get_household_label(parent.id), "but is told apart from its parents'")
	_check(city.get_household_label(9999).ends_with("now gone"), "a family that has left is still spoken of")
	var before: String = city.get_household_label(parent.id)
	city.households.erase(child)
	_check(city.get_household_label(parent.id) == before, "a name doesn't change as others come and go")
	return true
