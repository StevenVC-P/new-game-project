extends SceneTree

# What fully simulated towns do in a year, for the quarters that live by the same rates (docs/CITY_QUARTERS.md): births,
# deaths, new households, comings and goings a hundred families; what a family at each trade makes; what people eat, burn
# and wear out. Reads the towns kept in user://bench, plays each on, and changes nothing.
#
#   --towns=a.town,b.town   all by default
#   --years=2

const Snap = preload("res://tests/sim/group_snap.gd")

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var files: Array = Array(DirAccess.get_files_at("user://bench"))
	var years: int = 2
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--towns="):
			files = Array(argument.trim_prefix("--towns=").split(","))
		elif argument.begins_with("--years="):
			years = int(argument.trim_prefix("--years="))
	var loader: Object = Snap.new()
	for file: String in files:
		var town: City = loader.load_town(file)
		if town.households.size() < 12:
			continue
		watch(town, file, years)
	loader.free()
	quit()

func watch(town: City, file: String, years: int) -> void:
	var known: Dictionary = {}
	for household: Household in town.households:
		known[household.id] = household.total_population
	var count: Dictionary = {"born": 0, "died": 0, "formed": 0, "came": 0, "left": 0, "people_left": 0}
	var family_years: float = 0.0
	var worked: Dictionary = {}
	town._flows.clear()
	var calendar: Calendar = Calendar.new()
	for day: int in range(1, years * Calendar.DAYS_PER_YEAR + 1):
		town.day_of_year = (town.day_of_year % Calendar.DAYS_PER_YEAR) + 1
		calendar.advance_day()
		town.tick()
		if day % Calendar.DAYS_PER_MONTH == 0:
			town.advance_household_lifecycle_month()
		if day % (Calendar.DAYS_PER_MONTH * 3) == 0:
			town.advance_household_birth_rolls_season(calendar)
		family_years += float(town.households.size()) / Calendar.DAYS_PER_YEAR
		for building: Building in town.buildings:
			if building.has_worker():
				worked[building.type] = float(worked.get(building.type, 0.0)) + 1.0 / Calendar.DAYS_PER_YEAR
		var now: Dictionary = {}
		for household: Household in town.households:
			now[household.id] = household.total_population
			if not known.has(household.id):
				count["formed" if household.parent_household_id >= 0 else "came"] += 1
			elif household.total_population > int(known[household.id]):
				count["born"] += household.total_population - int(known[household.id])
			elif household.total_population < int(known[household.id]) and household.hardship_deaths > 0:
				count["died"] += 1
		for id: int in known:
			if not now.has(id):
				count["left"] += 1
				count["people_left"] += int(known[id])
		known = now
	for key: String in count:
		count[key] = snappedf(100.0 * float(count[key]) / family_years, 0.1)
	var made: Dictionary = {}
	for good: String in town._flows:
		var causes: Dictionary = {}
		for cause: String in town._flows[good]:
			causes[cause] = snappedf(float(town._flows[good][cause]) / years, 1.0)
		made[good] = causes
	for type: String in worked:
		worked[type] = snappedf(float(worked[type]) / years, 0.01)
	var stages: Dictionary = {}
	var adults: int = 0
	for household: Household in town.households:
		stages[household.lifecycle_stage] = int(stages.get(household.lifecycle_stage, 0)) + 1
		adults += household.working_adults
	print("[VITAL] %s" % JSON.stringify({"town": file, "families": town.households.size(), "people": town.get_total_population(), "adults": adults, "a_hundred_families_a_year": count, "worked_years": worked, "flows_a_year": made, "stages": stages, "fuel_a_year": int(TownFuel.get_need_over(town, Calendar.DAYS_PER_YEAR))}))
