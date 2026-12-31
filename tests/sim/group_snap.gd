extends SceneTree

# The cheapest check on grouping families (docs/archive/GROUPED_FAMILIES_BRIEF.md, Risks), before any of it is built:
# 1. How many records a grown town would come to, by how alike families must be to share one.
# 2. The snap: each month every family that could fold has its circumstances set to its group's mean and nothing else
#    is changed. The town is then played a year three ways: as it is, with its luck dealt again, and snapped. If the
#    snapped town ends as near the first as the luckier one does, sharing circumstances is safe.
#
#   --towns=a.town,b.town   files in user://bench (divergence_check --meta=keep_town, or campaign.gd --keep); all by default
#   --deals=4               how many times luck is dealt for each

const MEASURES: Array[String] = ["people", "families", "food", "tools", "short_days", "left", "births", "settled_homes", "trades"]

var deals: int = 4

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var files: Array = []
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--towns="):
			files = Array(argument.trim_prefix("--towns=").split(","))
		elif argument.begins_with("--deals="):
			deals = int(argument.trim_prefix("--deals="))
	if files.is_empty():
		files = Array(DirAccess.get_files_at("user://bench"))
	var gaps: Dictionary = {"luck": {}, "snap": {}}
	for file: String in files:
		var town: City = load_town(file)
		if town.households.size() < 12:
			continue
		print("[SNAP] RECORDS %s" % JSON.stringify({"town": file, "families": town.households.size(), "plain": count(town, "plain"), "exact": count(town, "exact"), "strongest_two": count(town, "two"), "strongest_one": count(town, "one"), "trade_only": count(town, "trade"), "circumstance_only": count(town, "circumstance")}))
		if deals == 0:
			continue
		for deal in range(deals):
			var base: Dictionary = play(file, deal, "")
			var luck: Dictionary = play(file, deal + 100, "")
			var snapped: Dictionary = play(file, deal, "plain")
			# Every pair, so a mean that rests on one or two of them shows, and how much of the town was really grouped.
			print("[SNAP] PAIR %s" % JSON.stringify({"town": file, "deal": deal, "grouped_part": snappedf(float(snapped["grouped"]), 0.01), "people": [base["people"], luck["people"], snapped["people"]], "short_days": [base["short_days"], luck["short_days"], snapped["short_days"]], "families": [base["families"], luck["families"], snapped["families"]]}))
			for measure: String in MEASURES:
				for arm: Array in [["luck", luck], ["snap", snapped]]:
					var row: Array = gaps[arm[0]].get(measure, [])
					row.append(float(arm[1][measure]) - float(base[measure]))
					gaps[arm[0]][measure] = row
	for measure: String in MEASURES:
		var line: Dictionary = {"measure": measure}
		for arm: String in gaps:
			var row: Array = gaps[arm].get(measure, [])
			if row.is_empty():
				continue
			line[arm + "_mean"] = snappedf(row.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / row.size(), 0.01)
			line[arm + "_apart"] = snappedf(row.reduce(func(a: float, b: float) -> float: return a + absf(b), 0.0) / row.size(), 0.01)
			line["pairs"] = row.size()
		print("[SNAP] GAP %s" % JSON.stringify(line))
	quit()

func load_town(file: String) -> City:
	var state: Dictionary = FileAccess.open("user://bench/" + file, FileAccess.READ).get_var()
	var city: City = GameState.restore_city(state)
	for meta: String in state.get("bench_metas", []):
		city.set_meta(meta, true)
	return city

static func band(value: float, width: float) -> int:
	return floori(value / width)

static func get_values(household: Household) -> Array:
	var held: Array = household.value_strengths.keys().filter(func(value: String) -> bool: return int(household.value_strengths[value]) > 0)
	held.sort_custom(func(a: String, b: String) -> bool: return int(household.value_strengths[a]) > int(household.value_strengths[b]) or (int(household.value_strengths[a]) == int(household.value_strengths[b]) and a < b))
	return held

static func get_trade(city: City, household: Household) -> String:
	var holding: Building = FamilyInitiative.get_holding(city, household)
	return BuildingTiers.get_base_type(holding.type) if holding != null else "none"

# What two families must share to be one record: "plain" is trade and circumstances, each group then carrying the
# spread of its families' values; the stricter ones match values too.
static func get_key(city: City, household: Household, how: String) -> String:
	var parts: Array = [get_trade(city, household)] if how != "circumstance" else []
	if how == "trade":
		return str(parts)
	parts.append_array([household.ladder_rung, band(household.larder / maxf(0.01, HouseholdEconomy.get_daily_need(household)), 60.0), mini(household.hardship_points, 3), band(household.trust, 3.0), household.house_building_id >= 0])
	if how == "circumstance" or how == "plain":
		return str(parts)
	var held: Array = get_values(household)
	if how == "two" or how == "one":
		held = held.slice(0, 2 if how == "two" else 1)
	held.sort()
	parts.append(held)
	return str(parts)

static func count(city: City, how: String) -> int:
	var keys: Dictionary = {}
	for household: Household in city.households:
		keys[get_key(city, household, how)] = true
	return keys.size()

# Who could never fold: a founder, the only few at a trade, a family with a role now (the brief, What stays individual).
static func may_fold(city: City, household: Household, at_trade: Dictionary) -> bool:
	return household.generation > 0 and int(at_trade[get_trade(city, household)]) >= 3 and household.backed_activity == "" and household.helping_project_id < 0

# Every group's circumstances set to their mean. Goods are only moved, never made or lost.
static func snap(city: City, how: String) -> int:
	var at_trade: Dictionary = {}
	for household: Household in city.households:
		var trade: String = get_trade(city, household)
		at_trade[trade] = int(at_trade.get(trade, 0)) + 1
	var groups: Dictionary = {}
	for household: Household in city.households:
		if may_fold(city, household, at_trade):
			var key: String = get_key(city, household, how)
			var group: Array = groups.get(key, [])
			group.append(household)
			groups[key] = group
	var folded: int = 0
	for key: String in groups:
		var group: Array = groups[key]
		if group.size() < 2:
			continue
		folded += group.size()
		var people: float = group.reduce(func(sum: float, h: Household) -> float: return sum + h.total_population, 0.0)
		var larder: float = group.reduce(func(sum: float, h: Household) -> float: return sum + h.larder, 0.0)
		for field: String in ["trust_progress", "standing_progress"]:
			var mean: float = group.reduce(func(sum: float, h: Household) -> float: return sum + float(h.get(field)), 0.0) / group.size()
			for household: Household in group:
				household.set(field, mean)
		for field: String in ["trust", "standing", "contentment", "hardship_points", "ladder_ready_months", "ladder_short_months"]:
			var mean: int = roundi(group.reduce(func(sum: float, h: Household) -> float: return sum + float(h.get(field)), 0.0) / group.size())
			for household: Household in group:
				household.set(field, mean)
		for household: Household in group:
			household.larder = larder * household.total_population / maxf(1.0, people)
		# Goods held, split by people, what is left over in order.
		var goods: Dictionary = {}
		for household: Household in group:
			for good: String in household.stores_share:
				goods[good] = int(goods.get(good, 0)) + int(household.stores_share[good])
		for good: String in goods:
			var left: int = int(goods[good])
			for household: Household in group:
				var part: int = floori(float(goods[good]) * household.total_population / maxf(1.0, people))
				household.stores_share[good] = part
				left -= part
			for household: Household in group:
				if left <= 0:
					break
				household.stores_share[good] = int(household.stores_share[good]) + 1
				left -= 1
	return folded

func play(file: String, deal: int, how: String) -> Dictionary:
	var city: City = load_town(file)
	city.founding_seed += deal
	var known: Dictionary = {}
	for household: Household in city.households:
		known[household.id] = true
	var started: int = city.households.size()
	var left: int = int(city.resources.get("departed_households", 0))
	var short_days: int = 0
	var births: int = 0
	var grouped: float = 0.0
	for day in range(1, 361):
		city.day_of_year = (city.day_of_year % Calendar.DAYS_PER_YEAR) + 1
		city.tick()
		for household: Household in city.households:
			short_days += 1 if household.short_today else 0
		if day % Calendar.DAYS_PER_MONTH == 0:
			city.advance_household_lifecycle_month()
			if how != "":
				grouped += float(snap(city, how)) / maxf(1.0, city.households.size()) / 12.0
	for household: Household in city.households:
		if not known.has(household.id):
			births += 1
	var trades: Dictionary = {}
	for household: Household in city.households:
		trades[get_trade(city, household)] = true
	return {"grouped": grouped, "people": city.get_total_population(), "families": city.households.size(), "food": int(city.resources["food"]), "tools": int(city.resources["tools"]), "short_days": short_days, "left": int(city.resources.get("departed_households", 0)) - left, "births": births, "settled_homes": city.households.filter(func(h: Household) -> bool: return h.ladder_rung > 0).size(), "trades": trades.size()}
