extends SceneTree

# Does a quarter live as its families would have? (docs/CITY_QUARTERS.md.) Each saved town is played on in full, with
# its luck dealt several times; the same families are also folded into one quarter and lived by month. What happens in
# a year per hundred families is put side by side, with the town's own spread from deal to deal.
#
#   --towns=a.town,b.town   files in user://bench; all by default
#   --years=3  --deals=3

const MEASURES: Array[String] = ["people", "families", "born", "died", "wed", "left", "food_days", "hungry"]

var deals: int = 3
var years: int = 3

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var files: Array = Array(DirAccess.get_files_at("user://bench"))
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--towns="):
			files = Array(argument.trim_prefix("--towns=").split(","))
		elif argument.begins_with("--deals="):
			deals = int(argument.trim_prefix("--deals="))
		elif argument.begins_with("--years="):
			years = int(argument.trim_prefix("--years="))
	for file: String in files:
		var lived: Array = []
		var folded: Array = []
		for deal: int in deals:
			if deals > 0:
				lived.append(play(file, deal))
		for deal: int in 20:
			folded.append(fold(file, deal))
		for arm: Array in [["lived", lived], ["folded", folded]]:
			var line: Dictionary = {"town": file.get_basename().right(12), "arm": arm[0], "began": load_town(file).get_total_population()}
			for measure: String in MEASURES:
				var values: Array = arm[1].map(func(row: Dictionary) -> float: return float(row[measure]))
				if values.is_empty():
					continue
				values.sort()
				line[measure] = "%.1f (%.1f-%.1f)" % [values.reduce(func(sum: float, each: float) -> float: return sum + each, 0.0) / values.size(), values[0], values[-1]]
			print("[QSNAP] %s" % JSON.stringify(line, "", false))
		print("[QSNAP] WORK %s" % JSON.stringify(folded[0]["work"]))
	quit()

func load_town(file: String) -> City:
	var state: Dictionary = FileAccess.open("user://bench/" + file, FileAccess.READ).get_var()
	var city: City = GameState.restore_city(state)
	for meta: String in state.get("bench_metas", []):
		city.set_meta(meta, true)
	return city

func deal_luck(town: City, deal: int) -> void:
	town.founding_seed += deal * 7919
	town.tile += Vector2(deal * 3, 0)

func play(file: String, deal: int) -> Dictionary:
	var town: City = load_town(file)
	deal_luck(town, deal)
	var calendar: Calendar = Calendar.new()
	var row: Dictionary = {"born": 0, "wed": 0, "hungry": 0.0}
	var family_months: float = 0.0
	var left: int = int(town.resources.get("departed_households", 0))
	var deaths: int = 0
	for day: int in range(1, years * Calendar.DAYS_PER_YEAR + 1):
		town.day_of_year = (town.day_of_year % Calendar.DAYS_PER_YEAR) + 1
		calendar.advance_day()
		town.tick()
		if day % Calendar.DAYS_PER_MONTH == 0:
			for household: Household in town.households:
				row["hungry"] += 1.0 if HouseholdMigration.get_short_days(town, household) >= 3 else 0.0
			family_months += town.households.size()
			var last: int = town.get_next_household_id()
			var arrived: int = int(town.resources.get("arrived_households", 0))
			town.advance_household_lifecycle_month()
			row["wed"] += town.get_next_household_id() - last - (int(town.resources.get("arrived_households", 0)) - arrived)
		if day % (Calendar.DAYS_PER_MONTH * 3) == 0:
			var before: int = town.get_total_population()
			town.advance_household_birth_rolls_season(calendar)
			row["born"] += town.get_total_population() - before
	for household: Household in town.households:
		deaths += household.hardship_deaths
	row["people"] = town.get_total_population()
	row["families"] = town.households.size()
	row["died"] = deaths
	row["left"] = int(town.resources.get("departed_households", 0)) - left
	row["food_days"] = HouseholdMigration.get_food_held(town) / maxf(1.0, float(town.get_food_consumption_for_population(town.get_total_population())))
	return per_year(row, family_months)

func per_year(row: Dictionary, family_months: float) -> Dictionary:
	for measure: String in ["born", "died", "wed", "left"]:
		row[measure] = float(row[measure]) * 1200.0 / maxf(1.0, family_months)
	row["hungry"] = float(row["hungry"]) * 100.0 / maxf(1.0, family_months)
	return row

func fold(file: String, deal: int) -> Dictionary:
	var town: City = load_town(file)
	deal_luck(town, deal)
	town.quarters.clear()
	TownQuarters.turn_on(town)
	var quarter: Dictionary = TownQuarters.add(town, "s")
	# The store the town held in common comes too: the chest is the quarter's common store.
	var common: Dictionary = {}
	for good: String in QuarterLife.BOUGHT:
		common[good] = float(TownLedger.get_community(town, good))
	for household: Household in town.households.duplicate():
		quarter["homes"] = int(quarter["homes"]) + (1 if household.housing_status == Household.RESIDENCE_HOUSED else 0)
		TownQuarters.fold(town, household, quarter)
	town.quarters["chest"] = common
	var row: Dictionary = {"born": 0, "wed": 0, "died": 0, "left": 0, "hungry": 0.0}
	var family_months: float = 0.0
	for month: int in years * 12:
		town.day_of_year = (town.day_of_year + Calendar.DAYS_PER_MONTH - 1) % Calendar.DAYS_PER_YEAR + 1
		town.resources["migration_month_index"] = int(town.resources.get("migration_month_index", 0)) + 1
		family_months += TownQuarters.get_families(town)
		QuarterLife.advance_month(town)
		QuarterLife.finish(town)
		var tale: Dictionary = town.quarters["last"]
		for measure: String in ["born", "wed", "died"]:
			row[measure] += int(tale[measure])
		row["left"] += int(tale["families_left"])
		for cohort: Dictionary in quarter["cohorts"].values():
			row["hungry"] += float(TownQuarters.count_families(cohort)) if int(cohort["hungry"]) > 0 else 0.0
	row["people"] = TownQuarters.get_people(town)
	row["families"] = TownQuarters.get_families(town)
	var food: float = float(town.quarters["chest"].get("food", 0.0))
	var work: Dictionary = {}
	for livelihood: String in quarter["cohorts"]:
		food += TownQuarters.get_goods(quarter["cohorts"][livelihood], "food")
		work[livelihood] = TownQuarters.count_families(quarter["cohorts"][livelihood])
	row["work"] = {"families": work, "prices": town.quarters["prices"], "chest": town.quarters["chest"], "homes": quarter["homes"]}
	row["food_days"] = food / maxf(1.0, float(town.get_food_consumption_for_population(int(row["people"]))))
	return per_year(row, family_months)
