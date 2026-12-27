extends SceneTree

# Where a loaded town first parts from the one it was saved from, day by day and property by property: what to run when
# "a loaded town goes on the same" fails (tests/whole_world_validation.gd). --saved-on= the day it is saved.

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	var saved_on: int = 200
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--saved-on="):
			saved_on = int(argument.get_slice("=", 1))
		elif argument.begins_with("--only="):
			only = argument.get_slice("=", 1)
	var city: City = load("res://tests/whole_world_validation.gd").new().town()
	WholeWorld.turn_on(city)
	for _day: int in range(saved_on):
		city.tick()
	var copy: City = GameState.restore_city(bytes_to_var(var_to_bytes(GameState.capture_city(city))))
	for day: int in range(201):
		var a: Dictionary = GameState.capture_city(city)
		var b: Dictionary = GameState.capture_city(copy)
		if var_to_str(a) != var_to_str(b):
			print("[PARTS] parted %d days after the save" % day)
			compare(a, b, "")
			quit()
			return
		tell_output(city, copy, day)
		city.tick()
		copy.tick()
	print("[PARTS] never parted")
	quit()

# What goes into each workplace's day, where the two disagree.
func tell_output(city: City, copy: City, day: int) -> void:
	for index: int in range(city.buildings.size()):
		var a: Dictionary = read_output(city, city.buildings[index])
		var b: Dictionary = read_output(copy, copy.buildings[index])
		for what: String in a:
			if a[what] != b[what]:
				print("[PARTS] day %d, building %d (%s), %s: %s | %s" % [day, index, city.buildings[index].type, what, str(a[what]), str(b[what])])

func read_output(city: City, building: Building) -> Dictionary:
	var household: Household = city.get_household_by_id(building.assigned_household_id)
	if household == null or not building.is_production_building():
		return {}
	var reads: Dictionary = {"learned": func() -> Variant: return HouseholdEconomy.get_output_factor(city, household, building.type), "home": func() -> Variant: return HomeLadder.get_output_factor(city, household),
		"effort": func() -> Variant: return HouseholdEffort.get_output_factor(city, household), "trample": func() -> Variant: return city.logistics.get_field_trample_loss(building), "land": func() -> Variant: return city.land.get_output_factor(building),
		"gear": func() -> Variant: return ProductLines.get_gear_factor(city, building), "carts": func() -> Variant: return FamilyCarts.get_hands_left(city, household), "glut": func() -> Variant: return FamilyMarket.get_glut_pace(city, building),
		"hired": func() -> Variant: return HiredHands.get_output_factor(city, household), "time": func() -> Variant: return city.get_work_time_factor(building), "travel": func() -> Variant: return city.logistics.get_travel(building),
		"percent": func() -> Variant: return city.get_worker_output_percent(building), "water": func() -> Variant: return TownWater.get_share_of(city, household.id), "search": func() -> Variant: return FoodSearch.get_share_of(city, household.id)}
	var found: Dictionary = {}
	for what: String in reads:
		if only == "" or only == what:
			found[what] = (reads[what] as Callable).call()
	return found

# Reading can itself settle what the two would have disagreed over: --only= reads one factor, --only=none none.
var only: String = "none"

var told: int = 0

func compare(a: Variant, b: Variant, path: String) -> void:
	if told >= 25 or var_to_str(a) == var_to_str(b):
		return
	if a is Dictionary and b is Dictionary:
		if (a as Dictionary).keys() != (b as Dictionary).keys():
			told += 1
			print("[PARTS] %s keys: %s | %s" % [path, str((a as Dictionary).keys()).left(300), str((b as Dictionary).keys()).left(300)])
		for key: Variant in a:
			if (b as Dictionary).has(key):
				compare(a[key], b[key], path + "/" + str(key))
	elif a is Array and b is Array and (a as Array).size() == (b as Array).size():
		for index: int in range((a as Array).size()):
			compare(a[index], b[index], path + "/" + str(index))
	else:
		told += 1
		print("[PARTS] %s: %s | %s" % [path, var_to_str(a).left(200), var_to_str(b).left(200)])
