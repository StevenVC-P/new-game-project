class_name TownFuel
extends RefCounted

# Winter fuel (sprint S3, docs/ECONOMIC_FOUNDATIONS_ROADMAP.md; owner decision D5). In the cold
# seasons every household's hearth burns wood from the common store, more the colder the season at
# the town's site, the more people it keeps warm, and the rougher its shelter (EconomyBalance, Winter
# fuel). So winter fuel competes with building and toolmaking for the town's wood, and a timber-poor
# cold site pays for it. When the store can't cover the day's need, every hearth goes short alike
# (under the meta "hearths_warm_in_part", FUEL1, the wood burned warms the hearths it covers and only
# the rest go short): the families lose some working days and, after enough cold days in a month,
# hardship builds as it does in hunger (HouseholdMigration). Families answer it through their own reasoning: the town's
# coming fuel need counts in the wood they judge it will use (FamilyInitiative.get_use), and a
# family whose hearth went cold gives time to gathering wood (HouseholdEconomy).
#
# Only a town with a town map heats; comparisons can switch it off with the meta "no_winter_fuel".

# What a season's warmth is at the town, 0 (bitter) to 1.
static func get_warmth(city: City, season: int) -> float:
	var climate: Dictionary = city.site_profile.climate if city.site_profile != null else LocalCityMapGenerator.DEFAULT_CLIMATE
	return clampf(float(climate.get("temperature", 0.55)) + EconomyBalance.SEASON_TEMPERATURE_OFFSET[season] + TownWeather.get_warmth_change(city, season), 0.0, 1.0)

# 0 (no heating) to 1 (full cold).
static func get_coldness(city: City, season: int) -> float:
	return clampf((EconomyBalance.HEATING_BELOW_TEMPERATURE - get_warmth(city, season)) / EconomyBalance.HEATING_BELOW_TEMPERATURE, 0.0, 1.0)

static func is_on(city: City) -> bool:
	return not city.local_map.is_empty() and not city.has_meta("no_winter_fuel")

static func get_household_need(city: City, household: Household, season: int) -> float:
	return get_need_in(city, household, get_coldness(city, season))

static func get_need_in(city: City, household: Household, coldness: float) -> float:
	var need: float = float(household.total_population) * EconomyBalance.FUEL_PER_PERSON_DAY * coldness
	if need <= 0.0:
		return 0.0
	if household.housing_status != Household.RESIDENCE_HOUSED or city.is_household_in_rough_housing(household):
		need *= EconomyBalance.ROUGH_SHELTER_FUEL_FACTOR
	elif household.residence_building_id >= 0 and household.residence_building_id < city.buildings.size() and city.buildings[household.residence_building_id].is_stone():
		# A stone home holds its warmth (sprint S4).
		need *= EconomyBalance.STONE_HOME_FUEL_FACTOR
	return need

static func get_daily_need(city: City, season: int = -1) -> float:
	if not is_on(city):
		return 0.0
	if season < 0:
		season = city.get_season_index()
	if _held_city == city.get_instance_id() and _held.has(season):
		return _held[season]
	var need: float = count_daily_need(city, season)
	if _held_city == city.get_instance_id():
		_held[season] = need
	return need

# While the workplaces work their day nobody moves house, so every workshop that asks what the hearths need gets the
# same answer without its being counted again.
static var _held: Dictionary = {}
static var _held_city: int = 0

static func hold(city: City) -> void:
	_held = {}
	_held_city = city.get_instance_id()

static func let_go() -> void:
	_held = {}
	_held_city = 0

static func count_daily_need(city: City, season: int) -> float:
	var total: float = 0.0
	var coldness: float = get_coldness(city, season)
	if coldness <= 0.0:
		return 0.0
	for household: Household in city.households:
		total += get_need_in(city, household, coldness)
	return total

# The town's fuel need over the coming `days`, season by season from today, at today's families.
static func get_need_over(city: City, days: int) -> float:
	if not is_on(city):
		return 0.0
	var total: float = 0.0
	var day_of_year: int = city.get_day_of_year()
	var by_season: Array[float] = []
	for season in range(4):
		by_season.append(get_daily_need(city, season))
	for i in range(days):
		var day: int = posmod(day_of_year - 1 + i, Calendar.DAYS_PER_YEAR)
		total += by_season[clampi(day / Calendar.DAYS_PER_MONTH / 3, 0, 3)]
	return total

# The day's burning (City.tick, after eating). Whole units come from the store; the fraction is
# carried to the next day (City.fuel_carry).
static func burn(city: City) -> void:
	for household: Household in city.households:
		household.cold_today = false
	if not is_on(city):
		return
	note_reserve_ahead(city)
	var season: int = city.get_season_index()
	# Under a compact (TownCompact) each hearth burns its family's own wood first; the community's
	# wood warms the rest, and only hearths it can't warm go cold.
	# How each family draws (TownRelease): a hoarder burns the community's wood before its own; a
	# proud family takes the community's only for what its own can't warm, and is humbled. The
	# player's release holds back part of the community's wood for hearths in danger.
	var from_store: Dictionary = {}
	var hoarders: Array[Household] = []
	var store_need: float = get_daily_need(city)
	var danger_need: float = 0.0
	if TownCompact.is_set(city):
		store_need = 0.0
		for household: Household in city.households:
			var hearth: float = get_household_need(city, household, season)
			var stance: String = TownRelease.get_stance(city, household)
			if stance == TownRelease.HOARDS:
				hoarders.append(household)
				from_store[household.id] = hearth
			else:
				from_store[household.id] = burn_own_share(city, household, hearth)
				household.warmth_own_month += hearth - float(from_store[household.id])
			# Count-only (WinterOptions): the warmth read as from the store; short days take back the part
			# that did not warm (below).
			household.warmth_store_month += float(from_store[household.id])
			store_need += float(from_store[household.id])
			if TownCommons.is_in_danger(household):
				danger_need += float(from_store[household.id])
			if stance == TownRelease.PROUD and float(from_store[household.id]) > 0.0 and TownLedger.get_community(city, "wood") > 0:
				TownRelease.note_taken(household)
	else:
		for household: Household in city.households:
			household.warmth_store_month += get_household_need(city, household, season)
	var need: float = store_need + city.fuel_carry
	var whole: int = int(floor(need))
	city.fuel_carry = need - float(whole)
	if whole <= 0:
		return
	var available: int = whole
	if TownCompact.is_set(city):
		var held_back: int = TownRelease.get_held_back(city, "wood")
		var community: int = TownLedger.get_community(city, "wood")
		available = mini(whole, community - held_back + mini(held_back, int(ceil(danger_need - 0.000001))))
	var burned: int = city.consume_need_bucket(GoodsNeedBucketHelper.BUCKET_FUEL, maxi(0, available))
	city.fuel_burned += burned
	if burned >= whole:
		return
	# Short of the community's wood: hoarders burn their own for what it didn't warm.
	var fed: float = float(burned) / float(whole)
	for household: Household in hoarders:
		var unfed: float = float(from_store[household.id]) * (1.0 - fed)
		from_store[household.id] = burn_own_share(city, household, unfed)
		household.warmth_store_month -= unfed
		household.warmth_own_month += unfed - float(from_store[household.id])
	# Short: the warmth missed today is gone, not owed, so nothing is carried; every hearth that needs
	# fuel from the store goes cold today (S3), or, under "hearths_warm_in_part", only those the burned
	# wood couldn't warm.
	city.fuel_carry = 0.0
	city.fuel_short_days += 1
	var cold: Array[Household] = []
	var cold_need: Array[float] = []
	for household: Household in city.households:
		var hearth: float = float(from_store[household.id]) if TownCompact.is_set(city) else get_household_need(city, household, season)
		if hearth > 0.0:
			cold.append(household)
			cold_need.append(hearth)
	if city.has_meta(HEARTHS_WARM_IN_PART) or city.has_meta(WARM_BY_STANCE):
		var warmth: Dictionary = warm_in_part(cold, cold_need, hoarders, fed, city)
		cold = warmth["cold"]
		# What it warmed no one with stays in the store for tomorrow (the fuel bucket is wood alone).
		var back: int = mini(int(floor(float(warmth["left"]) + 0.000001)), burned)
		if back > 0:
			city.resources["wood"] = int(city.resources["wood"]) + back
			city.record_flow("wood", "need_" + GoodsNeedBucketHelper.BUCKET_FUEL, back)
			city.fuel_burned -= back
	for household: Household in cold:
		household.cold_today = true
		household.cold_days_this_month += 1
		# What the store would have warmed it with did not (count-only). A hoarder's unfed share was
		# taken back above; its hearth's rest, still short, was never warmed by the store.
		var unmet: float = 0.0
		if not hoarders.has(household):
			unmet = float(from_store[household.id]) if TownCompact.is_set(city) else get_household_need(city, household, season)
		household.warmth_store_month = maxf(0.0, household.warmth_store_month - unmet)

# FUEL1 (fix 3 of docs/sprint/briefs/BOOM1_boom_bust.md; director's call, behind the city meta
# "hearths_warm_in_part", off by default): on a short day the wood the store gave warms the hearths it
# covers, one by one, instead of none. Hoarders already made up their own (above), so the wood that
# reached the others is their share `fed` of what they needed. The order is the one families sharing
# fuel would keep (FUEL1 review): hearths in danger (TownCommons.is_in_danger) first, then those cold on
# the most days this month, then the largest needs, then by family id; so the shortfall rotates among
# the families and the same state warms the same hearths. A hearth the wood left can't cover is passed
# over for smaller ones after it, unless it has been cold more than HARDSHIP_COLD_DAYS this month: then
# no hearth after it is warmed today, and the wood stays in store so it is first in line tomorrow.
# The trade (an owner call before any default): fewer cold deaths, more families with some cold days.
# Returns {"cold": the hearths that stay cold, in town order, "left": the wood that warmed no one}.
const HEARTHS_WARM_IN_PART: String = "hearths_warm_in_part"

# WIN1 (meta "hearths_warm_by_stance", which also turns warming in part on): the wood that is open to
# everyone is taken as families' natures lead (TownRelease.get_stance): those who take first, then the
# ordinary, the proud last; the danger first order and FUEL1's rotation hold within a stance. The wood
# the release holds back for hearths in danger is already theirs (burn's `available`).
const WARM_BY_STANCE: String = "hearths_warm_by_stance"
const STANCE_RANK: Dictionary = {TownRelease.HOARDS: 0, TownRelease.ORDINARY: 1, TownRelease.PROUD: 2}

static func warm_in_part(needy: Array[Household], needs: Array[float], hoarders: Array[Household], fed: float, city: City = null) -> Dictionary:
	var by_stance: bool = city != null and city.has_meta(WARM_BY_STANCE)
	var order: Array = []
	var others: float = 0.0
	for i in range(needy.size()):
		if hoarders.has(needy[i]):
			continue
		order.append([needy[i], needs[i]])
		others += needs[i]
	var left: float = others * fed
	order.sort_custom(func(a: Array, b: Array) -> bool:
		var danger_a: bool = TownCommons.is_in_danger(a[0])
		var danger_b: bool = TownCommons.is_in_danger(b[0])
		if danger_a != danger_b:
			return danger_a
		if by_stance:
			var rank_a: int = int(STANCE_RANK[TownRelease.get_stance(city, a[0])])
			var rank_b: int = int(STANCE_RANK[TownRelease.get_stance(city, b[0])])
			if rank_a != rank_b:
				return rank_a < rank_b
		var cold_a: int = (a[0] as Household).cold_days_this_month
		var cold_b: int = (b[0] as Household).cold_days_this_month
		if cold_a != cold_b:
			return cold_a > cold_b
		if float(a[1]) != float(b[1]):
			return float(a[1]) > float(b[1])
		return (a[0] as Household).id < (b[0] as Household).id)
	var warmed: Dictionary = {}
	for entry: Array in order:
		# The small epsilon keeps a hearth whose need the wood exactly covers from going cold by rounding.
		if float(entry[1]) <= left + 0.000001:
			left -= float(entry[1])
			warmed[(entry[0] as Household).id] = true
		elif (entry[0] as Household).cold_days_this_month > EconomyBalance.HARDSHIP_COLD_DAYS:
			break
	var cold: Array[Household] = []
	for household: Household in needy:
		if not warmed.has(household.id):
			cold.append(household)
	return {"cold": cold, "left": maxf(0.0, left)}

# Burns what it can of a family's own wood (TownLedger) for its hearth's need today; returns what
# it still needs from the store. Whole units leave the store as the fractions add up.
static func burn_own_share(city: City, household: Household, need: float) -> float:
	var own: float = float(TownLedger.get_share(household, "wood")) - household.share_fuel_owed
	var take: float = clampf(need, 0.0, maxf(0.0, own))
	if take <= 0.0:
		return need
	household.share_fuel_owed += take
	var whole: int = int(floor(household.share_fuel_owed + 0.000001))
	if whole > 0:
		city.remove_resource("wood", whole, "need_fuel")
		TownLedger.charge(household, "wood", whole)
		household.share_fuel_owed = maxf(0.0, household.share_fuel_owed - float(whole))
	city.fuel_burned += whole
	return need - take

# Whether a cold family loses today's work: one day in COLD_SKIP_TICK_INTERVAL, on other days than
# hunger's (City.skips_work_today).
static func skips_work(city: City, household: Household) -> bool:
	if household == null or not household.cold_today:
		return false
	var interval: int = EconomyBalance.COLD_SKIP_TICK_INTERVAL
	return int(city.resources["production_tick_count"]) % interval == interval / 2

# Wood kept back for the hearths (sprint S3 review): while hearths burn, workshops that use wood
# take only what lies beyond FUEL_RESERVE_DAYS of the hearths' need, so the day's wood warms families
# before it becomes tools. Survival first, as the protected reserve keeps tools for upkeep. Builders
# are not held back: a better woodcutter or a proper home is how a cold town gets warm. Nothing kept
# of other goods, or when nothing burns. Under "fuel_reserve_ahead" (below) it is at least the coming
# winter's shortfall from autumn on. Readers: City.apply_input_output_production (workshops),
# TownMarket (what the community can sell a workshop, and what it buys under "community_buys_wood").
static func get_reserve(city: City, good: String) -> int:
	if good != "wood" or not is_on(city):
		return 0
	var days_reserve: int = int(ceil(get_daily_need(city) * EconomyBalance.FUEL_RESERVE_DAYS))
	if not WinterOptions.is_on(city, WinterOptions.W4) or city.get_season_index() < AHEAD_FROM_SEASON:
		return days_reserve
	var noted: Array = _ahead.get(city.get_instance_id(), [])
	var ahead: int = int(noted[1]) if not noted.is_empty() and int(noted[0]) == city.construction.day else get_reserve_ahead(city)
	return maxi(days_reserve, ahead)

# FUEL1 (fix 4 of docs/sprint/briefs/BOOM1_boom_bust.md; behind the city meta "fuel_reserve_ahead",
# off by default): from autumn the hearths' reserve grows to the coming winter's expected shortfall, so
# workshops leave a winter's wood in store as it comes in (BOOM1: nothing banked wood for the winter,
# under either compact). The shortfall: what the hearths will need from the community to winter's end
# (each family's own wood warms its own hearth first, as TownFuel.burn burns it), less what the town's
# wood work is expected to bring the community meanwhile (today's pace, felling's seasons, the compact's
# wood rate), capped at FUEL_RESERVE_AHEAD_CAP_DAYS of the hearths' winter need. Builders and upkeep
# are still not held back.
const FUEL_RESERVE_AHEAD: String = "fuel_reserve_ahead"
const AHEAD_FROM_SEASON: int = 2

# The day's reserve ahead, worked out once a day by burn (before the day's production) and read by
# get_reserve: {city instance id: [construction day, reserve]}. Not saved: the next day's burn works it
# out again from the town's state, and a read before that (a town just loaded) works it out itself.
static var _ahead: Dictionary = {}

static func note_reserve_ahead(city: City) -> void:
	if WinterOptions.is_on(city, WinterOptions.W4) and city.get_season_index() >= AHEAD_FROM_SEASON:
		_ahead[city.get_instance_id()] = [city.construction.day, get_reserve_ahead(city)]
	else:
		_ahead.erase(city.get_instance_id())

static func get_reserve_ahead(city: City) -> int:
	var day_of_year: int = city.get_day_of_year()
	var days: int = Calendar.DAYS_PER_YEAR - (day_of_year - 1)
	# Days left in each season to winter's end.
	var season_days: Array[int] = [0, 0, 0, 0]
	for i in range(days):
		var season: int = clampi((day_of_year - 1 + i) / Calendar.DAYS_PER_MONTH / 3, 0, 3)
		season_days[season] += 1
	var hearths: float = 0.0
	var winter_need: float = 0.0
	for household: Household in city.households:
		var need: float = 0.0
		for season in range(4):
			if season_days[season] > 0:
				need += get_household_need(city, household, season) * float(season_days[season])
		var own: float = maxf(0.0, float(TownLedger.get_share(household, "wood")) - household.share_fuel_owed) if TownCompact.is_set(city) else 0.0
		hearths += maxf(0.0, need - own)
		winter_need += get_household_need(city, household, 3)
	var coming: float = get_coming_wood(city)
	var cap: float = winter_need * EconomyBalance.FUEL_RESERVE_AHEAD_CAP_DAYS
	return int(ceil(clampf(hearths - coming, 0.0, cap)))

# What the town's wood work is expected to bring the community to winter's end: today's pace through
# felling's seasons, at the compact's wood rate (also read by FamilyWood for the draw's cover).
static func get_coming_wood(city: City) -> float:
	var day_of_year: int = city.get_day_of_year()
	var felling: float = 0.0
	for i in range(Calendar.DAYS_PER_YEAR - (day_of_year - 1)):
		felling += EconomyBalance.WOOD_SEASON_YIELD[clampi((day_of_year - 1 + i) / Calendar.DAYS_PER_MONTH / 3, 0, 3)]
	return FamilyInitiative.get_working_output(city, TownInfluence.ACTIVITY_WOOD) * felling * TownCompact.get_rate(city, "wood")

# Days of fuel the store holds at today's need (INF when nothing burns now).
static func get_fuel_days(city: City) -> float:
	var need: float = get_daily_need(city)
	if need <= 0.0:
		return INF
	return float(int(city.resources.get("wood", 0))) / need
