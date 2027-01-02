class_name HouseholdMigration
extends RefCounted

# M2: whole families arrive and leave (docs/SETTLEMENT_GROWTH_SCALE_MODEL.md, Growth Sources).
# Runs once per month from City.advance_household_lifecycle_month(). All numbers are tuning defaults.

const CultureValuesScript = preload("res://scripts/domain/culture_values.gd")
const CultureEffectsScript = preload("res://scripts/domain/culture_effects.gd")
const EconomyBalanceScript = preload("res://scripts/domain/economy_balance.gd")
const BuildingTiersScript = preload("res://scripts/domain/building_tiers.gd")

# Regional pool, counted in families. Departing families return to it.
const POOL_START_FAMILIES: int = 5
const POOL_MAX_FAMILIES: int = 8
const POOL_REFILL_MONTHS: int = 4

# Attractiveness becomes the monthly arrival chance (percent), capped.
const BASE_ATTRACTION: int = 20
const FOOD_STORED_GOOD_DAYS: float = 20.0
const FOOD_STORED_GOOD_BONUS: int = 20
const FOOD_STORED_OK_DAYS: float = 10.0
const FOOD_STORED_OK_BONUS: int = 10
const RECENT_SHORTAGE_PENALTY: int = 40
const SOFT_NEED_MET_BONUS: int = 5
const SOFT_NEED_UNMET_PENALTY: int = 5
const MAX_ARRIVAL_CHANCE: int = 60

const NEWLYWED_ARRIVAL_CHANCE: int = 60
const REGIONAL_CULTURE_SAMPLE: int = 24

# Hardship points per month; a family leaves once points reach its value-adjusted threshold.
const HARDSHIP_SHORTAGE_DAYS: int = 10
const HARDSHIP_SHORTAGE_POINTS: int = 2
const HARDSHIP_UNSHELTERED_POINTS: int = 2
const HARDSHIP_RECOVERY_POINTS: int = 1
const DEPARTURE_WARNING_MARGIN: int = 2
# A housed family larger than this is crowded in a single house.
const CROWDED_ABOVE_POPULATION: int = 5

const BLOCKER_POOL_EMPTY: String = "no_families_in_region"
const BLOCKER_NO_HOUSE: String = "no_empty_house"
const BLOCKER_FOOD_SHORTAGE: String = "food_shortage"
const BLOCKER_FOOD_NOT_SUSTAINABLE: String = "food_production_too_low"

static func make_starting_resources() -> Dictionary:
	return {
		"regional_migrant_families": POOL_START_FAMILIES,
		"arrived_households": 0,
		"departed_households": 0,
		"shortage_days_this_month": 0,
		"households_considering_departure": 0,
		"migration_month_index": 0
	}

static func advance_month(city, city_index: int = 0) -> void:
	DayRunner.run_all(get_month_parts(city, city_index))

# The month in parts, in the order it is lived (DayRunner).
static func get_month_parts(city: City, city_index: int = 0) -> Array:
	return [open_month.bind(city), OccupationReview.get_month_parts.bind(city), HouseholdEconomy.get_month_parts.bind(city),
		TownMarket.get_parts.bind(city), deal_abroad.bind(city), HouseholdEffort.get_month_parts.bind(city), weigh_hardship.bind(city, city_index),
		TownRegard.advance_month.bind(city), city.social.review_month, turn_town.bind(city), move_families.bind(city, city_index)]

static func open_month(city: City) -> Array:
	city.resources["migration_month_index"] = int(city.resources["migration_month_index"]) + 1
	return [FamilyAmbitions.advance_month.bind(city), HomeLadder.advance_month.bind(city), TownWater.dig_where_walks_are_long.bind(city), NextDoor.advance_month.bind(city)]

# After the market day, when families barter what they hold beyond their needs (TownMarket).
static func deal_abroad(city: City) -> Array:
	return [
		NationPolicy.advance_month.bind(city),
		ForeignCoin.advance_month.bind(city),
		NationTrade.advance_month.bind(city),
		# The community buys to its order, after families have dealt with each other (TownOrders).
		TownOrders.advance_month.bind(city),
		# A master's keep and teaching, and the ways families hold (TownMasters, CraftWays; nothing off).
		TownMasters.advance_month.bind(city),
		# Families leaning toward the community give more than the compact asks (TownCompact).
		TownCompact.advance_month.bind(city),
		# The commons' grants, by the player's rule (TownCommons).
		TownCommons.advance_month.bind(city),
		# Proud families that took from the community this month are humbled (TownRelease).
		TownRelease.advance_month.bind(city),
	]

# After each family has settled how hard it works next month, now the market has set its prices (HouseholdEffort).
static func weigh_hardship(city: City, city_index: int) -> void:
	# Neighbours may share their rations before the shortage's hardship falls (TownSocial).
	city.social.share_in_shortage()
	# Under "arrivals_read_hunger", the month's hungry families, kept for the arrival gate: their
	# short days are cleared below, before newcomers are weighed.
	if reads_hunger(city):
		city.resources[FAMILIES_SHORT_KEY] = count_short_families(city)
	update_hardship(city)
	# Sustained, severe hunger or cold can kill (sprint S3b).
	HouseholdMortality.advance_month(city, city_index)

static func turn_town(city: City) -> Array:
	return [
		# The winter options read the month's cold and warmth before the counters below clear (WinterOptions).
		WinterOptions.advance_month.bind(city),
		# The iron line's stage and its month's tallies (IronLine, C3a; nothing off).
		IronLine.advance_month.bind(city),
		# The product lines: wear, idle workplaces, and the trades open to families (nothing off).
		ProductLines.advance_month.bind(city),
		SecondCraft.advance_month.bind(city),
		WayOfLife.advance_month.bind(city),
		TownHalls.advance_month.bind(city),
		GreatFamilies.advance_month.bind(city),
		HouseInfluence.advance_month.bind(city),
		FamilyLines.advance_month.bind(city),
		TownMood.advance_month.bind(city),
		TownTenure.advance_month.bind(city),
		# What the month was lived by, before its hungry days are cleared.
		LivedBy.advance_month.bind(city),
		TownLife.advance_month.bind(city),
		TownExports.advance_month.bind(city),
		LandWays.advance_month.bind(city),
		LandCompanies.advance_month.bind(city),
		TownMonuments.advance_month.bind(city),
		TownAges.advance_month.bind(city),
		SettlersChest.review_month.bind(city),
		clear_month_counts.bind(city),
	]

static func clear_month_counts(city: City) -> void:
	for household: Household in city.households:
		household.shortage_hardship_adjust = 0
		household.long_weeks_this_month = 0
		household.short_days_this_month = 0
		household.cold_days_this_month = 0

static func move_families(city: City, city_index: int) -> void:
	var month_index: int = int(city.resources["migration_month_index"])
	resolve_departure(city, city_index)
	if GoodName.is_on(city):
		GoodName.advance_month(city)
	elif month_index % POOL_REFILL_MONTHS == 0 or WorldTowns.are_roads_full(city):
		city.resources["regional_migrant_families"] = min(POOL_MAX_FAMILIES, int(city.resources["regional_migrant_families"]) + 1)
	resolve_arrival(city, city_index, month_index)
	# Where people come for what is said of a town, more than one family may come in a month (GoodName).
	if GoodName.is_on(city):
		for more: int in range(1, int(city.resources["regional_migrant_families"]) + 1):
			resolve_arrival(city, city_index, month_index, more)

	city.resources["households_considering_departure"] = get_households_considering_departure(city).size()
	city.resources["shortage_days_this_month"] = 0

# Rough housing (temporary shelter or a hut) is crowding for births. It becomes hardship only
# after ROUGH_HOUSING_GRACE_MONTHS, so founders have time to build. Overcrowded homes, no shelter,
# and food shortage are hardship.
static func is_household_crowded(household: Household, city = null) -> bool:
	if household.housing_status == Household.RESIDENCE_TEMPORARY:
		return true
	if city != null and city.is_household_in_rough_housing(household):
		return true
	return household.housing_status == Household.RESIDENCE_HOUSED and household.total_population > CROWDED_ABOVE_POPULATION

static func get_monthly_hardship_points(city, household: Household) -> int:
	var points: int = 0
	if get_short_days(city, household) >= HARDSHIP_SHORTAGE_DAYS:
		# A family that shared its ration carries more of the shortage; one helped carries less.
		points += maxi(0, HARDSHIP_SHORTAGE_POINTS + household.shortage_hardship_adjust)
	# A cold hearth wears on a family too, half as hard as hunger (TownFuel).
	if household.cold_days_this_month >= EconomyBalance.HARDSHIP_COLD_DAYS:
		points += EconomyBalance.COLD_HARDSHIP_POINTS
	# Long days out of a family's rest (TownSocial.choose_hours) wear on it.
	if household.long_weeks_this_month >= EconomyBalance.OVERWORK_WEEKS:
		points += EconomyBalance.OVERWORK_HARDSHIP_POINTS
	if household.housing_status == Household.RESIDENCE_UNSHELTERED:
		points += HARDSHIP_UNSHELTERED_POINTS
	if household.housing_status == Household.RESIDENCE_HOUSED and household.total_population > CROWDED_ABOVE_POPULATION:
		points += CultureEffectsScript.get_crowding_hardship_points(household.values)
	if household.rough_housing_months > EconomyBalanceScript.ROUGH_HOUSING_GRACE_MONTHS:
		points += CultureEffectsScript.get_crowding_hardship_points(household.values)
	# What life is like here otherwise makes a hard month harder to bear, or easier (TownLife).
	return points if points <= 0 else maxi(1, points + TownLife.get_strain(city, household))

# Days this month the family went short: its own with household larders (HouseholdEconomy), else
# the town's.
static func get_short_days(city, household: Household) -> int:
	if HouseholdEconomy.is_on(city):
		return household.short_days_this_month
	return int(city.resources["shortage_days_this_month"])

# Hardship is capped just past the threshold, so once conditions improve a family recovers in a
# few months instead of carrying an old crisis indefinitely.
static func update_hardship(city) -> void:
	for household: Household in city.households:
		if city.is_household_in_rough_housing(household):
			household.rough_housing_months += 1
		else:
			household.rough_housing_months = 0
		var points: int = get_monthly_hardship_points(city, household)
		household.suffered_hardship_this_month = points > 0
		if points > 0:
			var cap: int = get_departure_threshold(household) + DEPARTURE_WARNING_MARGIN
			household.hardship_points = min(cap, household.hardship_points + points)
		else:
			household.hardship_points = max(0, household.hardship_points - HARDSHIP_RECOVERY_POINTS)

# Content families (FamilyAmbitions) and homes that live well (HomeLadder) endure more before
# leaving; a family whose wish has waited too long, or whose home is slipping, endures less.
static func get_departure_threshold(household: Household) -> int:
	return CultureEffectsScript.get_departure_threshold(household.values) + household.contentment - FamilyAmbitions.get_waiting_strain(household) + HomeLadder.get_endurance(household) - TownRelease.get_strain(household)

static func is_considering_departure(household: Household) -> bool:
	return household.hardship_points > 0 and household.hardship_points >= get_departure_threshold(household) - DEPARTURE_WARNING_MARGIN

static func get_households_considering_departure(city) -> Array[Household]:
	var result: Array[Household] = []
	for household: Household in city.households:
		if is_considering_departure(household):
			result.append(household)
	return result

# At most one family leaves per month: the one furthest past its threshold. Families leave while
# times are hard, not after a crisis has passed.
static func resolve_departure(city, city_index: int) -> void:
	var leaving: Household = null
	var worst_margin: int = -1
	for household: Household in city.households:
		if not household.suffered_hardship_this_month:
			continue
		var margin: int = household.hardship_points - get_departure_threshold(household)
		if margin >= 0 and margin > worst_margin:
			leaving = household
			worst_margin = margin
	# Or one that has taken what the land had and goes to look for more (LandWays).
	if leaving == null:
		leaving = LandWays.get_mover(city)
	# Or one that has found life here hard for too long, fed or not (TownLife).
	if leaving == null:
		leaving = TownLife.get_leaver(city)
	if leaving == null:
		return

	city.log_household_lifecycle_event(city_index, leaving.id, "HouseholdDeparted", "hardship=" + str(leaving.hardship_points) + " threshold=" + str(get_departure_threshold(leaving)))
	Partings.note_departure(city, leaving)
	release_departing_household_work(city, leaving, city_index)
	city.let_go_of(leaving)
	city.resources["departed_households"] = int(city.resources["departed_households"]) + 1
	city.resources["regional_migrant_families"] = min(POOL_MAX_FAMILIES, int(city.resources["regional_migrant_families"]) + 1)
	city.update_shelter_counts()
	# Remaining families take up the work the leavers left, so departures relieve a shortage
	# instead of deepening it.
	city.auto_assign_workers()

# Unlike City.cleanup_removed_household_assignments (used when an old couple passes on), this
# leaves the workplace open to auto-assignment: a family that leaves in hard times should not
# leave its farm idle while neighbors have labor to spare.
static func release_departing_household_work(city, household: Household, city_index: int) -> void:
	NationCoin.take_purse_away(city, household)
	WhoPlans.forget(city, household)
	for building: Building in city.buildings:
		if building.assigned_household_id != household.id:
			continue
		city.log_household_lifecycle_event(city_index, household.id, "AssignmentClearedByDeparture", "building=" + str(building.id))
		building.unassign_worker(false)
		city.record_work_succession_vacancy(household, building, city_index)
	household.assigned_workers = 0
	household.assigned_building_ids.clear()

static func get_arrival_blocker(city, family_size: int = 2) -> String:
	if int(city.resources["regional_migrant_families"]) <= 0:
		return BLOCKER_POOL_EMPTY
	if city.get_empty_house_building_ids().is_empty():
		return BLOCKER_NO_HOUSE
	if reads_hunger(city):
		return get_hunger_blocker(city, family_size)
	if city.resources["food_shortage"] == true:
		return BLOCKER_FOOD_SHORTAGE
	var consumption_after: int = city.get_food_consumption_for_population(city.get_total_population() + family_size)
	if estimate_daily_food_production(city) < float(consumption_after):
		return BLOCKER_FOOD_NOT_SUSTAINABLE
	return ""

# --- Arrivals read hunger (FOOD2, meta "arrivals_read_hunger"; docs/sprint/briefs/FOOD1_food_limit.md) ---
# On by default (SprintDefaults); with "no_arrivals_read_hunger" the gates read the commons table's
# flag and production alone, as before.
const ARRIVALS_READ_HUNGER: String = "arrivals_read_hunger"
# The month's hungry families, kept in city.resources only while the fix is on.
const FAMILIES_SHORT_KEY: String = "families_short_month"

static func reads_hunger(city) -> bool:
	return SprintDefaults.is_on(city, ARRIVALS_READ_HUNGER)

static func count_short_families(city) -> int:
	var count: int = 0
	for household: Household in city.households:
		count += 1 if get_short_days(city, household) > 0 else 0
	return count

# The food gates on a newcomer as families live them: blocked while families went short this month
# (the month just closed, or so far this month), not while the open table is bare and families eat
# their own; and the production test counts the newcomer's hands, and passes anyway while what the
# town holds carries its shortfall and the newcomer to its first harvest.
static func get_hunger_blocker(city, family_size: int) -> String:
	var short: int = maxi(int(city.resources.get(FAMILIES_SHORT_KEY, 0)), count_short_families(city))
	if TownCommons.is_town_hungry(city, short) if city.live_market else short > 0:
		return BLOCKER_FOOD_SHORTAGE
	var people: int = city.get_total_population()
	var eats_now: int = city.get_food_consumption_for_population(people)
	var eats_after: int = city.get_food_consumption_for_population(people + family_size)
	var made: float = estimate_daily_food_production(city)
	if made + get_newcomer_hands(city, made) >= float(eats_after):
		return ""
	var shortfall: float = maxf(0.0, float(eats_now) - made)
	if get_food_held(city) >= float(EconomyBalance.ARRIVAL_STORES_COVER_DAYS) * (shortfall + float(eats_after - eats_now)):
		return ""
	return BLOCKER_FOOD_NOT_SUSTAINABLE

# What an arriving family's hands would add, at the town's food work per working adult today.
static func get_newcomer_hands(city, made: float) -> float:
	var adults: int = 0
	for household: Household in city.households:
		adults += household.working_adults
	return made * float(EconomyBalance.ARRIVAL_WORKING_ADULTS) / float(adults) if adults > 0 else 0.0

# All the food the town holds: the store (the community's and families' shares in it) and larders.
static func get_food_held(city) -> float:
	var held: float = float(int(city.resources["food"]))
	for household: Household in city.households:
		held += household.larder
	return held

static func get_attractiveness(city) -> int:
	var score: int = BASE_ATTRACTION
	var food_days: float = city.get_food_days_stored()
	if food_days >= FOOD_STORED_GOOD_DAYS:
		score += FOOD_STORED_GOOD_BONUS
	elif food_days >= FOOD_STORED_OK_DAYS:
		score += FOOD_STORED_OK_BONUS
	if int(city.resources["shortage_days_this_month"]) > 0:
		score -= RECENT_SHORTAGE_PENALTY

	for result in city.soft_need_results.values():
		if not (result is Dictionary):
			continue
		var status: String = str(result.get("status", ""))
		if status == "met":
			score += SOFT_NEED_MET_BONUS
		elif status == "unmet":
			score -= SOFT_NEED_UNMET_PENALTY

	var profiles: Array = []
	var content_families: int = 0
	for household: Household in city.households:
		profiles.append(household.values)
		content_families += 1 if household.contentment > 0 else 0
	score += CultureEffectsScript.get_community_attraction(profiles)
	# Word of content families travels.
	score += mini(EconomyBalanceScript.CONTENT_ATTRACTION_MAX, content_families * EconomyBalanceScript.CONTENT_ATTRACTION)
	# And word of homes that live well (HomeLadder).
	score += HomeLadder.get_attraction(city) + CraftWays.get_draw(city) + TownCharter.get_draw(city)
	return clampi(roundi(score * TownLaws.get_factor(city, "arrivals")), 0, MAX_ARRIVAL_CHANCE)

# Expected daily food from every worked workplace that makes food (farms, fishers, hunters),
# including value modifiers, upkeep, travel, and what the land within reach allows; seasons
# average out over a year and are left out.
static func estimate_daily_food_production(city) -> float:
	var total: float = 0.0
	for building: Building in city.buildings:
		var chain: Dictionary = EconomyBalanceScript.PRODUCTION.get(BuildingTiersScript.get_base_type(building.type), {})
		if str(chain.get("output", "")) != "food" or not building.can_produce():
			continue
		var percent: int = 0
		var household: Household = city.get_household_by_id(building.assigned_household_id)
		if household != null and household.has_values():
			percent = CultureEffectsScript.get_work_output_percent(household.values, building.type)
		total += float(city.get_base_building_output_amount(building.type)) * city.get_family_labor_factor(household) * float(100 + percent) / 100.0 * get_maintenance_output_factor(building.maintenance_level) * (1.0 - city.logistics.get_travel_share(building)) * city.land.get_reach_factor(building)
	return total

static func get_maintenance_output_factor(maintenance_level: int) -> float:
	if maintenance_level >= 100:
		return 1.0
	if maintenance_level >= 75:
		return 0.75
	if maintenance_level >= 50:
		return 0.5
	if maintenance_level >= 25:
		return 0.25
	return 0.0

# `more`: which of the month's families after the first.
static func resolve_arrival(city, city_index: int, month_index: int, more: int = 0) -> void:
	if SentFor.keeps_the_house(city):
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([city.founding_seed, int(city.tile.x), int(city.tile.y), month_index, "arrival"] + ([] if more == 0 else [more]))
	var newlywed: bool = rng.randi_range(0, 99) < NEWLYWED_ARRIVAL_CHANCE
	var young_children: int = 0 if newlywed else rng.randi_range(1, 2)
	var family_size: int = 2 + young_children

	var blocker: String = get_arrival_blocker(city, family_size)
	if blocker != "":
		if more > 0:
			return
		if blocker == BLOCKER_NO_HOUSE:
			TownQuarters.note_waiting(city)
		# A family would have come but for want of a house: where families lead, it asks the player
		# for one (TownPetitions). The roll is this month's own, so it changes no other draw.
		if blocker == BLOCKER_NO_HOUSE and TownPetitions.is_on(city) and rng.randi_range(0, 99) < get_attractiveness(city):
			TownPetitions.on_settler_blocked(city)
		return
	if rng.randi_range(0, 99) >= get_attractiveness(city) and not TradeWake.is_anyone_coming(city):
		return

	var house_id: int = int(city.get_empty_house_building_ids()[0])
	var household: Household = Household.new(city.get_next_household_id(), house_id, Household.WORK_PREF_NEUTRAL, family_size, Household.RESIDENCE_HOUSED)
	household.working_adults = 2
	household.young_children = young_children
	household.lifecycle_stage = Household.LIFECYCLE_NEWLYWED if newlywed else Household.LIFECYCLE_YOUNG_FAMILY
	household.origin_household_id = household.id
	household.generation = 0
	# One whose trade ours ended comes before anyone else (TradeWake), and on no one's word.
	var undone: Dictionary = TradeWake.take_next(city)
	var source: Dictionary = WorldTowns.choose_source(city, month_index + more * 1000) if undone.is_empty() else TradeWake.get_source(undone)
	var caller: Household = WordHome.choose_caller(city, month_index, more) if undone.is_empty() else null
	household.set_values(CultureValuesScript.inherit_profile([] if caller == null else [caller.values], rng, LivedBy.lean(city, TownHalls.lean(city, TownLife.lean(city, WayOfLife.get_drawn(city, source.get("counts", get_regional_value_counts(city))))))))
	WorldTowns.remember_origin(city, household, source)
	household.family_trade = get_family_trade_for_calling(household.values)
	household.move_to_house(house_id)
	household.update_labor_capacity()
	city.households.append(household)
	WordHome.greet(city, household, caller)
	if not undone.is_empty():
		TradeWake.settle_in(city, household, undone)
	NationCoin.give_purse(city, household)

	city.resources["regional_migrant_families"] = int(city.resources["regional_migrant_families"]) - 1
	city.resources["arrived_households"] = int(city.resources["arrived_households"]) + 1
	city.log_household_lifecycle_event(city_index, household.id, "HouseholdArrived", "size=" + str(family_size) + " stage=" + household.lifecycle_stage + " family_trade=" + household.family_trade)
	city.update_shelter_counts()
	city.update_worker_counts()
	city.auto_assign_workers()
	# Where families lead, the newcomer asks the player to let it stay (TownPetitions).
	TownPetitions.on_arrival(city, household)

# Newcomers bring the culture of the region they come from, except those who follow a family already here (WordHome).
static func get_regional_value_counts(city) -> Dictionary:
	if not city.regional_value_counts.is_empty():
		return city.regional_value_counts
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([city.founding_seed, int(city.tile.x), int(city.tile.y), "region"])
	var profiles: Array = []
	for index in range(REGIONAL_CULTURE_SAMPLE):
		profiles.append(CultureValuesScript.make_random_profile(rng))
	city.regional_value_counts = CultureValuesScript.count_values(profiles)
	return city.regional_value_counts

static func get_family_trade_for_calling(profile: Dictionary) -> String:
	var callings: Array = profile.get(CultureValuesScript.CATEGORY_CALLING, [])
	if callings.has("soil"):
		return "farming"
	if callings.has("forest") or callings.has("forge_bench"):
		return "woodcraft"
	if callings.has("stone"):
		return "stonework"
	return "general"

static func get_arrival_blocker_text(blocker: String) -> String:
	if blocker == BLOCKER_POOL_EMPTY:
		return "no families looking to move"
	if blocker == BLOCKER_NO_HOUSE:
		return "no empty house"
	if blocker == BLOCKER_FOOD_SHORTAGE:
		return "food shortage"
	if blocker == BLOCKER_FOOD_NOT_SUSTAINABLE:
		return "farms can't feed more"
	return "families may arrive"
