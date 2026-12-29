extends SceneTree

# The record of family lines (FamilyLines): every home that came and went, forebears back to the founders though the homes
# between are gone, children, what is forgotten in a very old town, the family's card, saves.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	for test: String in ["test_a_line", "test_the_card", "test_forgetting", "test_off", "test_saved"]:
		_check(call(test) == true, test + " ran to its end")
	if failure_count > 0:
		push_error("Family lines validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Family lines validation passed.")
	quit()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

func make_town() -> City:
	var city: City = ConstructionTest.make_city()
	TownRecord.turn_on(city)
	city.construction.day = 30
	FamilyLines.advance_month(city)
	return city

func add_child(city: City, parent: Household) -> Household:
	var child: Household = Household.new(city.get_next_household_id(), -1, parent.preference, 2, Household.RESIDENCE_HOUSED)
	child.set_values(parent.values.duplicate(true))
	child.parent_household_id = parent.id
	child.origin_household_id = city.get_lineage_origin_id(parent)
	child.generation = parent.generation + 1
	city.households.append(child)
	return child

# Four generations, of which only the last is left.
func make_line(city: City) -> Array[Household]:
	var line: Array[Household] = [city.households[0]]
	for step: int in range(3):
		city.construction.day += 20 * Calendar.DAYS_PER_YEAR
		line.append(add_child(city, line.back()))
		FamilyLines.advance_month(city)
		city.households.erase(line[-2])
		city.construction.day += 30
		FamilyLines.advance_month(city)
	return line

func test_a_line() -> bool:
	var city: City = make_town()
	var line: Array[Household] = make_line(city)
	var last: Household = line.back()
	_check(FamilyLines.get_forebears(city, last.id) == ([line[2].id, line[1].id, line[0].id] as Array[int]), "a home is followed back through homes that are gone")
	_check(FamilyLines.is_founder(city, line[0].id) and not FamilyLines.is_founder(city, line[1].id), "to one that came with the founders")
	_check(int(FamilyLines.get_homes(city)[line[1].id][FamilyLines.GONE]) > int(FamilyLines.get_homes(city)[line[1].id][FamilyLines.BEGAN]), "with when each began and was gone")
	_check(FamilyLines.name_home(city, last.id) == FamilyNames.get_full(city, last), "under its own name")
	_check(FamilyLines.describe_line(city, line[0].id) == "4 homes in 4 generations.", "and the line is counted: %s" % FamilyLines.describe_line(city, line[0].id))
	return true

func test_the_card() -> bool:
	var city: City = make_town()
	var line: Array[Household] = make_line(city)
	var page: String = str(SidebarFamiliesPage.get_household_blocks(city, line.back()))
	_check(page.contains("back through 1 more to %s, who came with the founders" % FamilyLines.name_home(city, line[0].id)), "the card tells it")
	_check(not page.contains("Lineage: "), "once")
	var child: Household = add_child(city, line.back())
	FamilyLines.advance_month(city)
	_check(str(FamilyLines.get_card_lines(city, line.back())).contains(FamilyNames.get_full(city, child)), "and names its children's homes")
	return true

func test_forgetting() -> bool:
	var city: City = make_town()
	var line: Array[Household] = make_line(city)
	var homes: Dictionary = FamilyLines.get_homes(city)
	for id: int in range(10000, 10000 + FamilyLines.FULL):
		homes[id] = [id, -1, -1, 0, 100, 200 + id]
	FamilyLines.advance_month(city)
	_check(homes.size() <= FamilyLines.FULL and not homes.has(10000), "a very old town forgets those longest gone")
	_check(FamilyLines.get_forebears(city, line.back().id).size() == 3, "but no one that someone here comes of")
	return true

func test_off() -> bool:
	var city: City = ConstructionTest.make_city()
	FamilyLines.advance_month(city)
	_check(city.record.is_empty() and FamilyLines.get_card_lines(city, city.households[0]).is_empty(), "a town that keeps no record keeps no lines")
	return true

func test_saved() -> bool:
	var city: City = make_town()
	var line: Array[Household] = make_line(city)
	var restored: City = GameState.restore_city(str_to_var(var_to_str(GameState.capture_city(city))))
	FamilyLines.advance_month(city)
	FamilyLines.advance_month(restored)
	_check(FamilyLines.get_homes(restored) == FamilyLines.get_homes(city) and FamilyLines.get_forebears(restored, line.back().id).size() == 3, "it is saved")
	return true
