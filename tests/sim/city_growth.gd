extends SceneTree

# How large a city can the quarters grow, and what stops it? (docs/CITY_QUARTERS.md.) Forty families are folded into a
# first quarter and lived for a century by month, a new side opened whenever the last quarter fills. On land with a
# river on two sides, and on the same land without one. Nothing here is the core's; it is the quarters alone.
#
#   --years=100  --deals=3  --laws=none|best   (best: whatever law most people want when they ask, and great works too)
#   --say=<way>|best  --bread=<way>|best       (what a city and a great city settle, CitySay and CityBread; needs --laws=best)
#   --stalls=<way>|best                        (whose market it is, TownStalls; needs --laws=best)
#   --roads=2000                               (people a year who leave the world's towns for a village here, as many
#                                               more for each ten times its size, WorldTowns.count_on_the_roads; no end of them without)
#   --land=river|dry                           (one kind of land only)

var years: int = 100
var deals: int = 3
var with_laws: bool = false
var say: String = "best"
var bread: String = "best"
var stalls: String = "best"
var lands: Array = [true, false]
var roads: float = 0.0

func _init() -> void:
	call_deferred("run")

func run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--years="):
			years = int(argument.trim_prefix("--years="))
		elif argument.begins_with("--deals="):
			deals = int(argument.trim_prefix("--deals="))
		elif argument.begins_with("--laws="):
			with_laws = argument.trim_prefix("--laws=") == "best"
		elif argument.begins_with("--say="):
			say = argument.trim_prefix("--say=")
		elif argument.begins_with("--bread="):
			bread = argument.trim_prefix("--bread=")
		elif argument.begins_with("--stalls="):
			stalls = argument.trim_prefix("--stalls=")
		elif argument.begins_with("--roads="):
			roads = float(argument.trim_prefix("--roads="))
		elif argument.begins_with("--land="):
			lands = [argument.trim_prefix("--land=") == "river"]
	for river: bool in lands:
		for deal: int in deals:
			grow(river, deal)
	quit()

func make_town(river: bool, deal: int) -> City:
	var town: City = City.new("Growth", Vector2(5 + deal, 9))
	town.founding_seed = 1000 + deal
	town.households.clear()
	TownCompact.set_preset(town, "shared")
	var profile: SettlementSiteProfile = SettlementSiteProfile.new()
	profile.fertility = 0.35
	profile.sampled_bounds = Rect2i(0, 0, 14, 14)
	profile.directional_counts = profile.make_empty_directional_counts()
	for side: String in TownQuarters.SIDES:
		profile.directional_counts["forest_" + side] = 10
		profile.directional_counts["rough_" + side] = 5
	if river:
		profile.directional_counts["river_s"] = 5
		profile.directional_counts["river_e"] = 5
	town.site_profile = profile
	TownQuarters.turn_on(town)
	if with_laws:
		TownLaws.turn_on(town)
		GreatWorks.turn_on(town)
	# Eight more stay in the old town, for someone has to keep the laws.
	for index: int in 48:
		var household: Household = Household.new(index, -1, Household.WORK_PREF_NEUTRAL, 4, Household.RESIDENCE_TEMPORARY)
		household.lifecycle_stage = Household.LIFECYCLE_ESTABLISHED_FAMILY
		household.young_children = 1
		household.older_children = 1
		household.adult_children = 0
		household.working_adults = 2
		household.total_population = 4
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = hash([deal, index])
		household.set_values(CultureValues.make_random_profile(rng))
		household.family_trade = ["farming", "farming", "farming", "woodcraft", "toolmaking", "textile", "farming", "general"][index % 8]
		household.larder = 300.0
		town.households.append(household)
		for good: String in ["wood", "tools", "clothing"]:
			town.add_resource(good, 40, "test")
			TownLedger.set_share(household, good, 40)
		# Sixteen lines of three homes, two of each line in the first quarter.
		household.origin_household_id = index % 16
	town.influence.enabled = true
	town.social.set_enabled(true)
	ProductLines.turn_on(town)
	for index: int in 16:
		town.add_building(Building.new(-1, Building.BUILDING_HOUSE, Vector2i(index * 3, 0)))
	return town

func grow(river: bool, deal: int) -> void:
	var town: City = make_town(river, deal)
	var quarter: Dictionary = TownQuarters.add(town, "s")
	quarter["homes"] = 40
	for household: Household in town.households.slice(0, 40):
		TownQuarters.fold(town, household, quarter)
	var worst: int = 0
	for month: int in range(1, years * 12 + 1):
		town.day_of_year = (town.day_of_year + Calendar.DAYS_PER_MONTH - 1) % Calendar.DAYS_PER_YEAR + 1
		town.resources["migration_month_index"] = month
		town.construction.day = month * Calendar.DAYS_PER_MONTH
		if roads > 0.0:
			town.defense.front["on_the_roads"] = roads * (1.0 + maxf(0.0, log(TownQuarters.get_town_people(town) / EconomyBalance.WORLD_HEARD_OF) / log(10.0)))
		var began: int = Time.get_ticks_usec()
		TownLaws.advance_month(town)
		var law: String = TownLaws.get_best(town)
		if law != "":
			TownLaws.act(town, {"do": "make", "law": law})
		elif with_laws and not (town.laws["asked"] as Dictionary).is_empty():
			TownLaws.act(town, {"do": "leave"})
		QuarterLife.advance_month(town)
		CitySay.advance_month(town)
		if not CitySay.get_notices(town).is_empty():
			if CitySay.get_rising(town).is_empty() and say != "best":
				CitySay.choose(town, say)
			else:
				CitySay.rule(town, {})
		if TownStalls.is_asked(town):
			TownStalls.choose(town, TownStalls.get_best(town) if stalls == "best" else stalls)
		if CityBread.is_asked(town):
			CityBread.choose(town, CityBread.get_best(town) if bread == "best" else bread)
		GreatWorks.advance_month(town)
		GreatFamilies.advance_month(town)
		if not GreatWorks.get_notices(town).is_empty():
			var work: Array = GreatWorks.get_best(town)
			GreatWorks.act(town, {"do": "begin", "work": work[0], "quarter": work[1]} if not work.is_empty() else {"do": "later"})
		worst = maxi(worst, Time.get_ticks_usec() - began)
		for day: int in Calendar.DAYS_PER_MONTH:
			began = Time.get_ticks_usec()
			QuarterLife.advance_day(town)
			worst = maxi(worst, Time.get_ticks_usec() - began)
		while town.settlement.stage < SettlementStage.GREAT_CITY and TownQuarters.get_people(town) >= int(SettlementStage.SIZES.get(town.settlement.stage + 1, 0)):
			town.settlement.reach(town.settlement.stage + 1)
		if TownQuarters.is_wanted(town):
			TownQuarters.add(town, TownQuarters.get_best_side(town))
		if month % 120 == 0:
			report(town, river, deal, month, worst)
			if TownStalls.is_open(town):
				print("[STALLS] %s: strain %.2f, %s" % [TownStalls.get_way(town), TownStalls.get_strain(town), TownStalls.get_state(town)])
			if CitySay.is_open(town):
				report_say(town)

func report_say(town: City) -> void:
	var trust: float = 0.0
	var hungry: int = 0
	for cohort: Dictionary in QuarterLife.get_cohorts(town):
		trust += float(cohort["trust"])
		hungry += TownQuarters.count_families(cohort) if int(cohort["hungry"]) > 0 else 0
	var families: float = maxf(1.0, TownQuarters.get_families(town))
	var count: Callable = func(start: String) -> int: return town.settlement.recorded.keys().filter(func(key: String) -> bool: return key.begins_with(start)).size()
	print("[SAY] %s, bread from %s; feeling %.2f a family, %d%% hungry; %d risings, %d seats taken, %d works done; bread %s" % [CitySay.get_way(town), CityBread.get_way(town), trust / families, roundi(100.0 * hungry / families), count.call("bars_"), count.call("seats_taken_"), GreatWorks.get_list(town).filter(GreatWorks.is_done).size(), str(CityBread.get_state(town).get("last", {}))])

func report(town: City, river: bool, deal: int, month: int, worst: int) -> void:
	var work: Dictionary = {}
	var rung: float = 0.0
	for quarter: Dictionary in TownQuarters.get_list(town):
		for livelihood: String in quarter["cohorts"]:
			work[livelihood] = int(work.get(livelihood, 0)) + TownQuarters.count_families(quarter["cohorts"][livelihood])
			rung += float(quarter["cohorts"][livelihood]["rung"])
	var families: float = maxf(1.0, float(TownQuarters.get_families(town)))
	for livelihood: String in work:
		work[livelihood] = roundi(100.0 * float(work[livelihood]) / families)
	var tale: Dictionary = town.quarters["last"]
	var prices: Dictionary = {}
	for good: String in town.quarters["prices"]:
		prices[good] = snappedf(town.quarters["prices"][good], 0.01)
	var hauls: Dictionary = QuarterLife.get_hauls(town)
	var voices: Dictionary = QuarterHouses.get_table(town, "voices")
	print("[NOTE] year %d: %d quarters, %d with a voice (%d rich), %d ever rose, %d fell; old town %d families; of note: %s" % [month / 12, TownQuarters.get_list(town).size(), voices.size(), voices.values().filter(func(voice: Dictionary) -> bool: return voice["how"] == QuarterHouses.RICH).size(), count_told(town, "took a house"), count_told(town, "came down"), town.households.size(), ", ".join(TownDemographics.get_leading(town))])
	print("[GROW] %s" % JSON.stringify({"river": river, "deal": deal, "month": month, "people": TownQuarters.get_people(town), "quarters": TownQuarters.get_list(town).size(), "work": work, "rung": snappedf(rung / families, 0.01), "born": tale["born"], "died": tale["died"], "came": tale["came"], "left": tale["left"], "prices": prices, "haul_e": snappedf(hauls["e_fields"], 0.01), "haul_n": snappedf(hauls["n_fields"], 0.01), "worst_ms": worst / 1000, "goods": get_stores(town), "ill": QuarterTroubles.get_ill(town).size(), "laws": TownLaws.get_book(town).map(func(law: Dictionary) -> String: return "%s@%d" % [law["id"], int(law["day"]) / Calendar.DAYS_PER_YEAR]) + GreatWorks.get_list(town).map(func(work: Dictionary) -> String: return "%s@%d-%d" % [work["id"], int(work["begun"]) / Calendar.DAYS_PER_YEAR, int(work["done"]) / Calendar.DAYS_PER_YEAR])}, "", false))

func count_told(town: City, words: String) -> int:
	return town.settlement.get_chronicle_lines().filter(func(line: String) -> bool: return line.contains(words)).size()

func get_stores(town: City) -> Dictionary:
	var held: Dictionary = {}
	for good: String in QuarterLife.BOUGHT:
		var sum: float = 0.0
		for cohort: Dictionary in QuarterLife.get_cohorts(town):
			sum += TownQuarters.get_goods(cohort, good)
		held[good] = roundi(sum)
	held["homes"] = TownQuarters.get_list(town).reduce(func(sum: int, quarter: Dictionary) -> int: return sum + int(quarter["homes"]), 0)
	held["hungry"] = QuarterLife.get_cohorts(town).filter(func(cohort: Dictionary) -> bool: return int(cohort["hungry"]) > 0).size()
	return held
