extends SceneTree

# How large a city can the quarters grow, and what stops it? (docs/CITY_QUARTERS.md.) Forty families are folded into a
# first quarter and lived for a century by month, a new side opened whenever the last quarter fills. On land with a
# river on two sides, and on the same land without one. Nothing here is the core's; it is the quarters alone.
#
#   --years=100  --deals=3

var years: int = 100
var deals: int = 3

func _init() -> void:
	call_deferred("run")

func run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--years="):
			years = int(argument.trim_prefix("--years="))
		elif argument.begins_with("--deals="):
			deals = int(argument.trim_prefix("--deals="))
	for river: bool in [true, false]:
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
	for index: int in 40:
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
	return town

func grow(river: bool, deal: int) -> void:
	var town: City = make_town(river, deal)
	var quarter: Dictionary = TownQuarters.add(town, "s")
	quarter["homes"] = 40
	for household: Household in town.households.duplicate():
		TownQuarters.fold(town, household, quarter)
	var worst: int = 0
	for month: int in range(1, years * 12 + 1):
		town.day_of_year = (town.day_of_year + Calendar.DAYS_PER_MONTH - 1) % Calendar.DAYS_PER_YEAR + 1
		town.resources["migration_month_index"] = month
		var began: int = Time.get_ticks_usec()
		QuarterLife.advance_month(town)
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
	print("[GROW] %s" % JSON.stringify({"river": river, "deal": deal, "month": month, "people": TownQuarters.get_people(town), "quarters": TownQuarters.get_list(town).size(), "work": work, "rung": snappedf(rung / families, 0.01), "born": tale["born"], "died": tale["died"], "came": tale["came"], "left": tale["left"], "prices": prices, "haul_e": snappedf(hauls["e_fields"], 0.01), "haul_n": snappedf(hauls["n_fields"], 0.01), "worst_ms": worst / 1000, "goods": get_stores(town)}, "", false))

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
