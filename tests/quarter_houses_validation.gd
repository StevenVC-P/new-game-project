extends SceneTree

# Families of note in a city (QuarterHouses) and the count of everyone (TownDemographics.read; docs/CITY_QUARTERS.md):
# a line keeps its name in the quarters; a quarter brings a family forward with nothing made up; the quarter listens to
# it; it can fall; and a town of eight reads the same way as one of thousands.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")

var failures: int = 0

func _init() -> void:
	call_deferred("run")

func check(passed: bool, what: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", what])
	if not passed:
		push_error("FAILED: " + what)
	failures += 0 if passed else 1

func run() -> void:
	check_small_town()
	check_kin()
	check_rising(1.6)
	check_rising(0.2)
	check_rising(1.6, 6)
	check_voice()
	print("quarter_houses_validation: %s" % ("ok" if failures == 0 else "%d failures" % failures))
	quit(1 if failures > 0 else 0)

static func make_town() -> City:
	var town: City = ConstructionTest.make_city()
	town.influence.enabled = true
	town.social.set_enabled(true)
	TownCompact.set_preset(town, "shared")
	ProductLines.turn_on(town)
	TownQuarters.turn_on(town)
	for index: int in town.households.size():
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = index + 5
		town.households[index].set_values(CultureValues.make_random_profile(rng))
	return town

# A town with a quarter of so many toolmaking families, all alike, their homes on this rung.
static func make_city(families: int, rung: float, houses: int = 7) -> City:
	var town: City = make_town()
	var quarter: Dictionary = TownQuarters.add(town, "n")
	var cohort: Dictionary = TownQuarters.get_cohort(quarter, "tools")
	cohort["stages"][2] = [families, families, families / 2, 0]
	cohort["rung"] = rung * families
	cohort["trust"] = -2.0 * families
	cohort["callings"] = {"toolmaker": families}
	cohort["skill"] = 20.0 * families
	cohort["values"] = {"thrifty": families, "devout": families / 2}
	for good: String in QuarterLife.BOUGHT:
		cohort["goods"][good] = 10.0 * families
	quarter["homes"] = families
	for index: int in houses:
		town.add_building(Building.new(-1, Building.BUILDING_HOUSE, Vector2i(20 + index * 3, 30)))
	return town

func hold(town: City) -> Dictionary:
	var held: Dictionary = {"people": TownQuarters.get_town_people(town), "families": TownQuarters.get_town_families(town), "food": 0.0}
	for household: Household in town.households:
		held["food"] += household.larder
	for good: String in QuarterLife.BOUGHT:
		held[good] = float(held.get(good, 0.0)) + (float(town.resources.get(good, 0)) if good != "food" else 0.0)
		for cohort: Dictionary in QuarterLife.get_cohorts(town):
			held[good] += TownQuarters.get_goods(cohort, good)
	return held

func check_small_town() -> void:
	var town: City = make_town()
	var count: Dictionary = TownDemographics.read(town)
	var people: int = 0
	for household: Household in town.households:
		people += household.total_population
	check(count["families"] == town.households.size() and count["people"] == people, "the first families are counted from the first day")
	check(count["ages"].reduce(func(sum: int, each: int) -> int: return sum + each, 0) == people, "every person has an age")
	check(int(count["idle"]) + count["work"].values().reduce(func(sum: int, each: int) -> int: return sum + each, 0) == int(count["families"]), "and every family its work or none")
	var card: Dictionary = TownDemographics.get_card(town)
	check((card["lines"] as Array).size() >= 3 and not str(card["lines"]).contains("%"), "a small town is told in whole families: %s" % [card["lines"]])
	var large: City = make_city(4000, 1.3)
	var both: Dictionary = TownDemographics.read(large)
	check(both["families"] == 4000 + large.households.size() and absf(both["standing"].reduce(func(sum: float, each: float) -> float: return sum + each, 0.0) - both["families"]) < 0.01, "a city counts its quarters with its old town")
	check(str(TownDemographics.get_card(large)["lines"]).contains("%"), "and is told in shares: %s" % [TownDemographics.get_card(large)["lines"]])

func check_kin() -> void:
	var town: City = make_city(100, 1.0)
	var quarter: Dictionary = TownQuarters.get_newest(town)
	var line: int = town.households[0].id
	for index: int in 3:
		town.households[index].origin_household_id = line
	var alone: int = town.households[4].id
	TownQuarters.fold(town, town.households[4], quarter)
	check(QuarterHouses.count_kin(town, alone) == 0, "a family alone in its line is one among the rest")
	TownQuarters.fold(town, town.households[2], quarter)
	check(QuarterHouses.count_kin(town, line) == 1, "one of a line the town knows is remembered in the quarter")
	QuarterHouses.add_kin(town, line, int(quarter["id"]), 39)
	GreatFamilies.advance_month(town)
	check(GreatFamilies.get_known(town).has(line), "homes in the quarters count to a line's greatness")
	check(not str(GreatFamilies.get_card(town, line)["tag"]).contains("quarters"), "a small place isn't said to have quarters")
	town.settlement.stage = SettlementStage.TOWN
	check(str(GreatFamilies.get_card(town, line)["tag"]).contains("40 of them in the quarters"), "and its card says where they are: %s" % GreatFamilies.get_card(town, line)["tag"])
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4
	var before: int = int(TownQuarters.count_quarter(quarter)["families"])
	TownQuarters.split(quarter["cohorts"]["tools"], 60, rng)
	QuarterHouses.live_kin(town, quarter, before, rng)
	var left: int = QuarterHouses.count_kin(town, line)
	check(left > 5 and left < 30, "they shrink with their quarter (%d of 40 left)" % left)
	check(var_to_str(bytes_to_var(var_to_bytes(town.quarters))) == var_to_str(town.quarters), "it saves whole")

func check_rising(rung: float, houses: int = 7) -> void:
	var town: City = make_city(400, rung, houses)
	var twin: City = make_city(400, rung, houses)
	var quarter: Dictionary = TownQuarters.get_newest(town)
	var before: Dictionary = hold(town)
	var values: int = TownQuarters.count_values(quarter)["thrifty"]
	var month: int = 0
	var moved: int = 0
	var here: int = town.get_total_population()
	while QuarterHouses.get_voice(town, quarter) == null and month < 200:
		month += 1
		moved += QuarterHouses.advance_month(town, month)
		QuarterHouses.advance_month(twin, month)
	var voice: Household = QuarterHouses.get_voice(town, quarter)
	check(voice != null and town.households.has(voice) and voice.house_building_id >= 0, "a quarter brings a family forward, with a house in the old town (month %d)" % month)
	if voice == null:
		return
	var after: Dictionary = hold(town)
	var same: bool = true
	for key: String in before:
		same = same and absf(float(before[key]) - float(after[key])) < 0.01
	check(same and moved == town.get_total_population() - here, "nobody and nothing is made up: %s, then %s" % [before, after])
	if houses == 6:
		check(town.households.size() == 6 and town.households.all(func(h: Household) -> bool: return h.residence_building_id >= 0), "with no house empty it buys one, and the sellers go to the quarter")
		return
	check(int(TownQuarters.count_values(quarter)["thrifty"]) == values - 1 and voice.trust == -2, "it holds what its neighbours do, and feels as they do")
	var tools: int = TownLedger.get_share(voice, "tools")
	if rung >= 1.0:
		check(tools >= 70 and tools <= 85, "one grown rich holds many times what they do (%d tools to their 10)" % tools)
	else:
		check(tools == 10, "one they trust holds no more than they do (%d)" % tools)
	check(TownQuarters.is_needed(town, voice), "it stays in the old town while it speaks for them")
	check(var_to_str(town.quarters) == var_to_str(twin.quarters), "the same town plays the same")
	GreatFamilies.advance_month(town)
	check(GreatFamilies.get_known(town).has(town.get_lineage_origin_id(voice)), "and the town reckons with it as a great family")

func check_voice() -> void:
	var town: City = make_city(400, 1.6)
	var quarter: Dictionary = TownQuarters.get_newest(town)
	var month: int = 0
	while QuarterHouses.get_voice(town, quarter) == null and month < 200:
		month += 1
		QuarterHouses.advance_month(town, month)
	var voice: Household = QuarterHouses.get_voice(town, quarter)
	voice.trust = 3
	var cohort: Dictionary = quarter["cohorts"]["tools"]
	for index: int in 24:
		QuarterHouses.advance_month(town, month + index + 1)
	var feeling: float = float(cohort["trust"]) / TownQuarters.count_families(cohort)
	check(feeling > 1.0 and feeling < 3.0, "won over, it brings its quarter round in two years (%.1f from -2)" % feeling)
	check(QuarterHouses.describe(town, voice).contains("399 families") and QuarterHouses.describe_voice(town, quarter).contains("trust you"), "both cards say so")
	town.construction.day += Calendar.DAYS_PER_YEAR
	voice.ladder_rung = 0
	voice.hardship_points = 4
	QuarterHouses.advance_month(town, 900)
	check(QuarterHouses.get_voice(town, quarter) != voice and town.households.has(voice), "ruined, it speaks for nobody, and is one family among the rest")
