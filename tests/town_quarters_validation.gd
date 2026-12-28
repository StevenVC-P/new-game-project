extends SceneTree

# The quarters (TownQuarters, QuarterLife; docs/CITY_QUARTERS.md): folding a household in and out conserves people, goods
# and values; a month accounts for everyone and everything; the same town plays the same; ground and water decide how
# far a side can feed the town; couples without a home go where the player opened.

var failures: int = 0

func _init() -> void:
	call_deferred("run")

func check(passed: bool, what: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", what])
	failures += 0 if passed else 1

func make_town(families: int = 12) -> City:
	var town: City = City.new("Test", Vector2(3, 4))
	town.founding_seed = 77
	town.households.clear()
	TownCompact.set_preset(town, "shared")
	TownQuarters.turn_on(town)
	for index: int in families:
		var household: Household = Household.new(index, -1, Household.WORK_PREF_NEUTRAL, 4, Household.RESIDENCE_TEMPORARY)
		household.lifecycle_stage = TownQuarters.STAGES[index % 5]
		household.young_children = index % 3
		household.older_children = (index + 1) % 2
		household.adult_children = 1 if index % 4 == 0 else 0
		household.working_adults = 2
		household.total_population = 2 + household.get_total_child_count()
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = index + 5
		household.set_values(CultureValues.make_random_profile(rng))
		household.family_trade = ["farming", "farming", "farming", "farming", "woodcraft", "toolmaking", "textile", "general"][index % 8]
		household.larder = 150.0 + index
		town.households.append(household)
		for good: String in ["wood", "tools", "clothing", "pottery"]:
			town.add_resource(good, 10 + index, "test")
			TownLedger.set_share(household, good, 10 + index)
	return town

# Everyone and everything families hold, wherever they live.
func count_all(town: City) -> Dictionary:
	var all: Dictionary = {"people": TownQuarters.get_town_people(town), "families": TownQuarters.get_town_families(town), "larder": 0.0, "values": {}}
	for good: String in ["wood", "tools", "clothing", "pottery"]:
		all[good] = float(town.resources.get(good, 0))
	var profiles: Array = []
	for household: Household in town.households:
		all["larder"] += household.larder
		profiles.append(household.values)
	all["values"] = CultureValues.count_values(profiles)
	for cohort: Dictionary in QuarterLife.get_cohorts(town):
		all["larder"] += TownQuarters.get_goods(cohort, "food")
		for good: String in ["wood", "tools", "clothing", "pottery"]:
			all[good] += TownQuarters.get_goods(cohort, good)
		for value: String in cohort["values"]:
			all["values"][value] = int(all["values"].get(value, 0)) + int(cohort["values"][value])
	return all

func same(first: Dictionary, second: Dictionary) -> bool:
	for key: String in first:
		if first[key] is Dictionary:
			if not same(first[key], second[key]) or (first[key] as Dictionary).size() != (second[key] as Dictionary).size():
				return false
		elif absf(float(first[key]) - float(second.get(key, -1.0))) > 0.001:
			print("  %s: %s, then %s" % [key, first[key], second.get(key)])
			return false
	return true

func fold_all(town: City, side: String = "n") -> Dictionary:
	var quarter: Dictionary = TownQuarters.add(town, side)
	for household: Household in town.households.duplicate():
		TownQuarters.fold(town, household, quarter)
	return quarter

func run() -> void:
	check_folding()
	check_first_quarter()
	check_months()
	check_ground()
	check_opening()
	check_kept_town()
	print("town_quarters_validation: %s" % ("ok" if failures == 0 else "%d failures" % failures))
	quit(1 if failures > 0 else 0)

# In a realm of many towns, one left to its keeper keeps fewer of its families by name, and loses nobody by it.
func check_kept_town() -> void:
	var town: City = make_town(30)
	town.realm["towns"] = 20
	check(TownQuarters.get_core_most(town) == EconomyBalance.QUARTER_CORE_MOST, "where the player rules the old town holds as many as ever")
	town.steward = {"id": town.households[0].id, "charge": TownSteward.FREE}
	var most: int = TownQuarters.get_core_most(town)
	check(most == maxi(EconomyBalance.QUARTER_CORE_LEAST, EconomyBalance.QUARTER_CORES_IN_ALL / 20) and most < 30 and TownQuarters.is_wanted(town), "a keeper's town in a realm of twenty holds %d by name, and wants ground for the rest" % most)
	TownQuarters.add(town, "n")
	var people: int = TownQuarters.get_town_people(town)
	for _month: int in 40:
		TownQuarters.leave_old_town(town)
	var larder: Dictionary = TownQuarters.get_larder(town)
	check(absf(float(larder["food"]) - float(town.resources["food"]) - QuarterLife.get_cohorts(town).reduce(func(sum: float, cohort: Dictionary) -> float: return sum + TownQuarters.get_goods(cohort, "food"), 0.0)) < 1.0 and larder["eaten"] > town.get_food_consumption_for_population(town.get_total_population()), "the town's food is the old town's and the quarters': %s" % [larder])
	check(town.households.size() == most and TownQuarters.get_town_people(town) == people, "the rest go to it over the months, and nobody is lost: %d by name" % town.households.size())
	check(TownSteward.get_keeper(town) != null, "the keeper stays")

func check_folding() -> void:
	var town: City = make_town()
	var before: Dictionary = count_all(town)
	var quarter: Dictionary = fold_all(town)
	check(town.households.is_empty() and TownQuarters.get_families(town) == 12, "every household is in the quarter")
	check(same(before, count_all(town)), "folding keeps every person, good and value")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 9
	var valid: bool = true
	for livelihood: String in quarter["cohorts"].keys():
		while TownQuarters.count_families(quarter["cohorts"][livelihood]) > 0:
			var household: Household = TownQuarters.unfold(town, quarter, livelihood, rng)
			valid = valid and household.has_values() and household.total_population == household.working_adults + household.get_total_child_count()
	check(valid, "a family brought back is a whole family")
	var after: Dictionary = count_all(town)
	for good: String in ["wood", "tools", "clothing", "pottery"]:
		# Part pieces wait with the neighbours, and with no neighbours left lie in the empty quarter.
		for cohort: Dictionary in quarter["cohorts"].values():
			after[good] += TownQuarters.get_goods(cohort, good)
	before.erase("values")
	after.erase("values")
	check(town.households.size() == 12 and same(before, after), "bringing them back keeps every person and good")

	# Parting a cohort by lot.
	var large: City = make_town(40)
	var whole: Dictionary = fold_all(large)
	var cohort: Dictionary = whole["cohorts"]["fields"]
	var count: int = TownQuarters.count_families(cohort)
	var people: int = TownQuarters.count_people(cohort)
	var part: Dictionary = TownQuarters.split(cohort, 7, rng)
	check(TownQuarters.count_families(part) == 7 and TownQuarters.count_families(cohort) == count - 7 and TownQuarters.count_people(part) + TownQuarters.count_people(cohort) == people, "seven families leave with their own")
	check(sum_of(part["callings"]) == 7 and sum_of(cohort["callings"]) == count - 7, "each with one calling")

func sum_of(table: Dictionary) -> int:
	return table.values().reduce(func(sum: int, each: int) -> int: return sum + each, 0)

# The first quarter of a grown town starts with a family or two. The town draws people there by what the whole of it is.
func check_first_quarter() -> void:
	var grown: Dictionary = {}
	for fed: bool in [true, false]:
		var town: City = make_town(48)
		TownQuarters.fold(town, town.households[0], TownQuarters.add(town, "n"))
		for month: int in range(1, 121):
			town.resources["migration_month_index"] = month
			town.resources["food"] = 200000 if fed else 0
			for household: Household in town.households:
				household.larder = 200.0 if fed else 0.0
			QuarterLife.advance_month(town)
			QuarterLife.finish(town)
		grown[fed] = TownQuarters.get_families(town)
	check(int(grown[true]) >= 25, "ten years on, a fed town's first quarter has filled: %d families" % grown[true])
	check(int(grown[false]) < int(grown[true]) / 2, "and a hungry town's hasn't: %d" % grown[false])
	check_one_market()

# A quarter of growers and the old town deal both ways, and nothing is made or lost by it.
func check_one_market() -> void:
	var town: City = make_town(24)
	var quarter: Dictionary = TownQuarters.add(town, "n")
	TownQuarters.fold(town, town.households[0], quarter, "fields")
	var grower: Dictionary = quarter["cohorts"]["fields"]
	grower["goods"] = {"food": 2000.0}
	town.add_resource("tools", 400, "test")
	TownLedger.set_share(town.households[3], "tools", TownLedger.get_share(town.households[3], "tools") + 400)
	var before: Dictionary = weigh(town)
	QuarterLife.trade_with_core(town)
	check(TownQuarters.get_goods(grower, "tools") > 0.0, "a quarter with food to spare buys its tools of the old town: %.1f" % TownQuarters.get_goods(grower, "tools"))
	check(TownLedger.get_shares_total(town, "food") > 0, "and who sold it has the food: %d" % TownLedger.get_shares_total(town, "food"))
	var after: Dictionary = weigh(town)
	check(before.keys().all(func(good: String) -> bool: return absf(float(before[good]) - float(after[good])) < 0.01), "and nothing is made or lost")
	grower["goods"] = {}
	town.resources["food"] = int(town.resources["food"]) + 100000
	before = weigh(town)
	QuarterLife.trade_with_core(town)
	after = weigh(town)
	check(float(town.quarters["chest"].get("food", 0.0)) > 0.0 and absf(float(before["food"]) - float(after["food"])) < 0.01, "a full common store feeds the quarter's hungry")

func weigh(town: City) -> Dictionary:
	var all: Dictionary = {}
	for good: String in QuarterLife.BOUGHT:
		all[good] = float(town.resources.get(good, 0)) + float(town.quarters["chest"].get(good, 0.0))
		for cohort: Dictionary in QuarterLife.get_cohorts(town):
			all[good] += TownQuarters.get_goods(cohort, good)
	return all

func check_months() -> void:
	var town: City = make_town(40)
	fold_all(town)
	var twin: City = make_town(40)
	fold_all(twin)
	var people_ok: bool = true
	var goods_ok: bool = true
	var purses_ok: bool = true
	var none_below: bool = true
	for month: int in range(1, 121):
		var before: int = TownQuarters.get_people(town)
		var held: Dictionary = hold(town)
		for each: City in [town, twin]:
			each.resources["migration_month_index"] = month
			QuarterLife.advance_month(each)
			QuarterLife.finish(each)
		var tale: Dictionary = town.quarters["last"]
		people_ok = people_ok and TownQuarters.get_people(town) == before + int(tale["born"]) + int(tale["came"]) - int(tale["died"]) - int(tale["left"])
		if TownQuarters.get_people(town) != before + int(tale["born"]) + int(tale["came"]) - int(tale["died"]) - int(tale["left"]):
			print("  month %d: %d then %d, %s" % [month, before, TownQuarters.get_people(town), tale])
		var now: Dictionary = hold(town)
		if int(tale["families_left"]) == 0:
			for good: String in QuarterLife.BOUGHT:
				var expected: float = float(held[good]) + float(tale["made"].get(good, 0.0)) - float(tale["used"].get(good, 0.0)) - (float(tale["spoiled"]) if good == "food" else 0.0)
				goods_ok = goods_ok and absf(expected - float(now[good])) < 0.01
		purses_ok = purses_ok and absf(float(now["purse"])) < 0.01
		for cohort: Dictionary in QuarterLife.get_cohorts(town):
			for stage: Array in cohort["stages"]:
				none_below = none_below and stage.all(func(each: int) -> bool: return each >= 0)
			none_below = none_below and cohort["goods"].values().all(func(each: float) -> bool: return each > -0.001)
			none_below = none_below and sum_of(cohort["callings"]) == TownQuarters.count_families(cohort)
			none_below = none_below and cohort["values"].values().all(func(each: int) -> bool: return each > 0 and each <= TownQuarters.count_families(cohort))
	check(people_ok, "ten years account for every person")
	check(goods_ok, "and every good")
	check(purses_ok, "what one family owes another is owed")
	check(none_below, "and no count goes wrong")
	check(var_to_str(town.quarters) == var_to_str(twin.quarters), "the same town plays the same")
	check(TownQuarters.get_people(town) > 0, "%d people after ten years" % TownQuarters.get_people(town))
	var saved: Dictionary = bytes_to_var(var_to_bytes(town.quarters))
	check(var_to_str(saved) == var_to_str(town.quarters), "it saves whole")

func hold(town: City) -> Dictionary:
	var held: Dictionary = {"purse": 0.0}
	for good: String in QuarterLife.BOUGHT:
		held[good] = float(town.quarters["chest"].get(good, 0.0))
	for quarter: Dictionary in TownQuarters.get_list(town):
		for cohort: Dictionary in quarter["cohorts"].values():
			held["purse"] += float(cohort["purse"])
			for good: String in QuarterLife.BOUGHT:
				held[good] += TownQuarters.get_goods(cohort, good)
	return held

func check_ground() -> void:
	var near: float = QuarterLife.get_haul(0.4, "fields", 20.0, false)
	var far: float = QuarterLife.get_haul(0.4, "fields", 8000.0, false)
	var by_water: float = QuarterLife.get_haul(0.4, "fields", 8000.0, true)
	check(near > 0.95 and far < 0.75 and by_water > 0.85, "a large town's fields lie far out, and water brings them nearer (%.2f, %.2f, %.2f)" % [near, far, by_water])
	check(QuarterLife.get_haul(0.0, "water", 5.0, false) == 0.0, "no one fishes dry land")

func check_opening() -> void:
	var town: City = make_town(EconomyBalance.QUARTER_CORE)
	check(not TownQuarters.is_wanted(town) and TownQuarters.get_blocks(town).is_empty(), "nothing is asked while everyone has a home")
	for month: int in EconomyBalance.QUARTER_ASKED_AT:
		town.resources["migration_month_index"] = month + 1
		TownQuarters.note_waiting(town)
		TownQuarters.note_waiting(town)
	check(int(town.quarters["waiting"]) == EconomyBalance.QUARTER_ASKED_AT and TownQuarters.is_wanted(town), "months without a home are counted once each")
	for good: String in EconomyBalance.QUARTER_COST:
		town.add_resource(good, int(EconomyBalance.QUARTER_COST[good]), "test")
	var card: Dictionary = TownQuarters.get_opening_card(town)
	check((card["buttons"] as Array).size() == 4 and card["buttons"][0]["enabled"], "the player may open any side")
	TownQuarters.act(town, card["buttons"][2]["action"])
	check(TownQuarters.is_open(town) and TownQuarters.get_newest(town)["side"] == "s", "and it opens")
	var couple: Household = town.households[4]
	check(TownQuarters.settle(town, couple) and not town.households.has(couple) and TownQuarters.get_families(town) == 1, "a couple without a home goes there")
	check(TownQuarters.get_blocks(town).size() == 3, "and the town page shows it")
	# A full quarter sends those without a home to one with room, and asks for more ground when none has.
	var quarter: Dictionary = TownQuarters.get_newest(town)
	var cohort: Dictionary = TownQuarters.get_cohort(quarter, "crafts")
	cohort["stages"][1][0] = TownQuarters.get_room(town) + 50
	cohort["callings"][""] = TownQuarters.count_families(cohort) - 1
	check(TownQuarters.is_wanted(town) and not TownQuarters.get_notices(town).is_empty(), "a full town asks for more ground")
	var next: Dictionary = TownQuarters.add(town, TownQuarters.get_best_side(town))
	check(not TownQuarters.is_wanted(town) and TownQuarters.get_roomiest(town) == next, "until there is some")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3
	var before: int = TownQuarters.get_families(town)
	QuarterLife.move_out(town, rng)
	check(int(TownQuarters.count_quarter(next)["families"]) > 0 and TownQuarters.get_families(town) == before, "and those without a home move there")

	# The old town past what it holds: the ones with least to leave go first, and everyone is still somewhere.
	var crowded: City = make_town(EconomyBalance.QUARTER_CORE_MOST + 20)
	TownQuarters.add(crowded, "e")
	var people: int = TownQuarters.get_town_people(crowded)
	var kept: Household = crowded.households[-1]
	TownLaws.turn_on(crowded)
	crowded.laws["book"] = [{"id": "night_watch", "day": 0, "after": "", "keeper": kept.id}]
	var months: int = 0
	while crowded.households.size() > EconomyBalance.QUARTER_CORE_MOST and months < 60:
		TownQuarters.leave_old_town(crowded)
		months += 1
	check(crowded.households.size() == EconomyBalance.QUARTER_CORE_MOST and months > 3, "a crowded old town empties a little each month (%d months)" % months)
	check(TownQuarters.get_town_people(crowded) == people, "nobody is lost on the way")
	check(crowded.households.has(kept), "the captain of the watch stays")
