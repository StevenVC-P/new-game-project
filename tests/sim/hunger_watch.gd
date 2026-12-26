class_name HungerWatch
extends RefCounted

# Why families go hungry (docs/HUNGRY_FAMILIES.md, Step 1). It only reads the town (--meta=watch_hunger). Each day,
# each family left short is put down to one cause, by what was in the town that evening:
#
#   none_in_town      everyone's food together is under LOW_DAYS of the town's eating
#   common_store      the community holds food it did not give
#   should_have_sold  a neighbour could buy and the family had goods to offer, and still it went short
#   goods_kept_back   a neighbour could buy, and all the family's goods are kept for its own needs
#   nothing_to_sell   a neighbour could buy, and the family has nothing
#   food_kept_back    neighbours hold food, but none more than they keep for themselves
#
# With each: the work the family does. Each month: what the hungry who looked at their work again decided, and why.

const META: String = "watch_hunger"
const DATA: String = "hunger_watch_data"
const LOW_DAYS: float = 10.0
const COMMON_DAYS: float = 3.0
const SAMPLES: int = 150

static func is_on(city: City) -> bool:
	return city.has_meta(META)

static func get_data(city: City) -> Dictionary:
	if not city.has_meta(DATA):
		city.set_meta(DATA, {"causes": {}, "work": {}, "cause_work": {}, "by_year": {}, "reviews": {}, "stayed_for": {}, "changed_to": {}, "tempted_by": {}, "margins": [], "family_days": 0, "kept_days": [], "last_review": -1, "hungry_months": {}, "waits": {}, "samples": []})
	return city.get_meta(DATA)

static func count(table: Dictionary, key: String, by: int = 1) -> void:
	table[key] = int(table.get(key, 0)) + by

static func get_work(city: City, household: Household) -> String:
	if household.labor_capacity <= 0:
		return "no hands"
	var holding: Building = FamilyInitiative.get_holding(city, household)
	if holding == null:
		return "no work"
	return BuildingTiers.get_base_type(holding.type) + (" by hand" if holding.is_tier0() else "")

static func get_cause(city: City, household: Household) -> String:
	var eats: float = maxf(1.0, float(city.get_food_consumption_for_population(city.get_total_population())))
	var community: float = float(TownLedger.get_community(city, "food"))
	var all: float = community
	var could_buy: float = 0.0
	for other: Household in city.households:
		all += HouseholdEconomy.get_own_food(other)
		if other != household:
			could_buy += TownMarket.get_food_budget(city, other)
	if all < LOW_DAYS * eats:
		return "none_in_town"
	if community >= COMMON_DAYS * eats:
		return "common_store"
	if could_buy < 1.0:
		return "food_kept_back"
	if not TownMarket.get_offers(city, household).is_empty():
		return "should_have_sold"
	for good: String in household.stores_share.keys():
		if good != "food" and TownLedger.get_share(household, good) > 0:
			return "goods_kept_back"
	return "nothing_to_sell"

static func observe_day(city: City, day: int) -> void:
	if not is_on(city):
		return
	var data: Dictionary = get_data(city)
	data["family_days"] = int(data["family_days"]) + city.households.size()
	var year: String = str(day / Calendar.DAYS_PER_YEAR + 1)
	for household: Household in city.households:
		if not household.short_today:
			continue
		var cause: String = get_cause(city, household)
		var work: String = get_work(city, household)
		count(data["causes"], cause)
		count(data["work"], work)
		count(data["cause_work"], cause + "/" + ("food" if FamilyInitiative.get_activity(work.trim_suffix(" by hand")) == TownInfluence.ACTIVITY_FOOD else "other" if work not in ["no hands", "no work"] else work))
		if not (data["by_year"] as Dictionary).has(year):
			data["by_year"][year] = {}
		count(data["by_year"][year], cause)
	if day % Calendar.DAYS_PER_MONTH == Calendar.DAYS_PER_MONTH - 2:
		observe_month(city, data)

# What stands between a family hungry this month and a look at other work, and what those who looked decided.
static func observe_month(city: City, data: Dictionary) -> void:
	for household: Household in city.households:
		if household.short_days_this_month < OccupationReview.HUNGRY_DAYS_IN_MONTH:
			continue
		var holding: Building = FamilyInitiative.get_holding(city, household)
		var how: String = "free to look"
		if household.labor_capacity <= 0:
			how = "no hands"
		elif holding == null:
			how = "no work"
		elif household.work_change_from >= 0 or FamilyInitiative.has_own_project(city, household):
			how = "already building something"
		elif int(household.work_strain.get(OccupationReview.HUNGER, 0)) < OccupationReview.HUNGRY_MONTHS:
			how = "not hungry long enough"
		elif not OccupationReview.is_due_in_danger(city, household):
			how = "looked within the season"
		count(data["waits"], how)
		var food_work: bool = holding != null and FamilyInitiative.get_activity(holding.type) == TownInfluence.ACTIVITY_FOOD
		count(data["hungry_months"], "food work" if food_work else "other work")
		if (data["samples"] as Array).size() < SAMPLES:
			(data["samples"] as Array).append(describe(city, household, holding))
	for entry: Dictionary in city.influence._work_review_log:
		if int(entry["day"]) <= int(data["last_review"]) or not entry.has("triggers") or not (entry["triggers"] as Array).has(OccupationReview.HUNGER):
			continue
		var to_food: bool = FamilyInitiative.get_activity(str(entry["to"])) == TownInfluence.ACTIVITY_FOOD
		count(data["reviews"], ("changed" if bool(entry["changed"]) else "stayed") + (", food work best" if to_food else ", other work best"))
		if bool(entry["changed"]):
			count(data["changed_to"], "%s to %s" % [entry["from"], entry["to"]])
		else:
			for reason: String in entry["against"]:
				count(data["stayed_for"], reason.split(" (")[0])
			(data["margins"] as Array).append(snappedf(float(entry["margin"]), 0.1))
	data["last_review"] = city.construction.day

# One hungry family's month in full: what it has, what it keeps it for, and who had food.
static func describe(city: City, household: Household, holding: Building) -> Dictionary:
	var goods: Dictionary = {}
	for good: String in household.stores_share.keys():
		if TownLedger.get_share(household, good) > 0:
			goods[good] = [TownLedger.get_share(household, good), TownMarket.get_keep(city, household, good)]
	var budgets: Array = []
	for other: Household in city.households:
		if other != household and TownMarket.get_food_budget(city, other) >= 1.0:
			budgets.append(roundi(TownMarket.get_food_budget(city, other)))
	budgets.sort()
	budgets.reverse()
	return {"day": city.construction.day, "id": household.id, "people": household.total_population, "hands": household.labor_capacity, "work": get_work(city, household), "since": household.work_since, "output": 0.0 if holding == null else snappedf(FamilyInitiative.get_building_output(city, holding), 0.01), "short": household.short_days_this_month, "goods_and_keep": goods, "community": {"food": TownLedger.get_community(city, "food"), "wood": TownLedger.get_community(city, "wood"), "tools": TownLedger.get_community(city, "tools")}, "neighbours_can_spend": budgets, "tool_price": TownMarket.get_price(city, "tools"), "wood_price": TownMarket.get_price(city, "wood"), "trust": household.trust, "note": household.work_review_note.left(200), "side": household.secondary_activity}

static func get_summary(city: City) -> Dictionary:
	var summary: Dictionary = get_data(city).duplicate(true)
	summary.erase("last_review")
	summary["search_days"] = float(city.influence.secondary_share_days.get(FoodSearch.KEY, 0.0)) / EconomyBalance.FOOD_SEARCH_SHARE
	summary["bought_by_neighbours"] = int(city.nation.get("bought_by_neighbours", 0))
	summary["search_found"] = float(city.influence.secondary_output.get(FoodSearch.KEY, 0.0))
	return summary
