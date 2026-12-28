class_name FamilyWood
extends RefCounted

# How far ahead a family plans, and the wood its hearth needs over that time. The live market reads both
# (FamilyMarket): a family keeps back from sale what it will burn, less what its own cutting will bring.
#
# Until December 2026 this file also held a whole reckoning of make, buy, work for or draw, and cutting on
# shares at a woodcutter's camp. Measured three times (docs/sprint/results/WOOD2_measure.md, WOOD3, WOOD4),
# it changed nothing about who went cold, so it was removed.

# Months a family plans over: 1, 3, 6 or 12, from its values (EconomyBalance.WOOD_HORIZON_LONG
# and _SHORT, a one-line why for each). Net strength of the long values less the short ones moves it from
# the neutral step; nothing random, so the same values always plan the same horizon.
static func get_horizon_months(household: Household) -> int:
	var net: int = 0
	for value_id: String in EconomyBalance.WOOD_HORIZON_LONG.keys():
		net += HouseholdCharacter.get_strength(household, value_id)
	for value_id: String in EconomyBalance.WOOD_HORIZON_SHORT.keys():
		net -= HouseholdCharacter.get_strength(household, value_id)
	var last: int = EconomyBalance.WOOD_HORIZON_MONTHS.size() - 1
	return EconomyBalance.WOOD_HORIZON_MONTHS[clampi(EconomyBalance.WOOD_HORIZON_NEUTRAL_STEP + net, 0, last)]

static func get_horizon_days(household: Household) -> int:
	return get_horizon_months(household) * Calendar.DAYS_PER_MONTH

# Why the horizon is what it is: the values that moved it, "" for a family with none of them.
static func describe_horizon(household: Household) -> String:
	var reasons: Array[String] = []
	for table: Dictionary in [EconomyBalance.WOOD_HORIZON_LONG, EconomyBalance.WOOD_HORIZON_SHORT]:
		for value_id: String in table.keys():
			if HouseholdCharacter.get_strength(household, value_id) > 0:
				reasons.append(str(table[value_id]))
	return "; ".join(reasons)

# The days of each season (spring..winter) within the next `days` days, today included. The year wraps:
# a 12-month planner counts the coming winter and the seasons after it.
static func get_season_days(city: City, days: int) -> Array[int]:
	var today: int = city.get_day_of_year() - 1
	var length: int = 3 * Calendar.DAYS_PER_MONTH
	var counted: Array[int] = []
	for season in range(4):
		var total: int = 0
		for lap in range(2):
			var start: int = season * length + lap * Calendar.DAYS_PER_YEAR
			var end: int = start + length
			total += maxi(0, mini(end, today + days) - maxi(start, today))
		counted.append(total)
	return counted

# Its hearth's wood over its planning horizon, season by season at each season's pace.
static func get_need(city: City, household: Household) -> float:
	return get_need_over(city, household, get_horizon_days(household))

static func get_need_over(city: City, household: Household, horizon: int) -> float:
	var days: Array[int] = get_season_days(city, horizon)
	var need: float = 0.0
	for season in range(4):
		if days[season] > 0:
			need += TownFuel.get_household_need(city, household, season) * float(days[season])
	return need

# What its own cutting brings it over its planning horizon: its kept share of a woodcutter's work, through
# felling's seasons. Nothing for a family whose holding makes something else.
static func get_expected_cutting(city: City, household: Household) -> float:
	return get_cutting_over(city, household, get_horizon_days(household))

static func get_cutting_over(city: City, household: Household, horizon: int) -> float:
	var holding: Building = FamilyInitiative.get_holding(city, household)
	if holding == null or not holding.can_produce() or HouseholdEconomy.get_holding_output(holding) != TownInfluence.ACTIVITY_WOOD:
		return 0.0
	var days: Array[int] = get_season_days(city, horizon)
	var felling: float = 0.0
	for season in range(4):
		felling += float(days[season]) * EconomyBalance.WOOD_SEASON_YIELD[season]
	return FamilyInitiative.get_building_output(city, holding) * felling * (1.0 - TownCompact.get_rate(city, "wood"))

# The wood a family keeps back from market (TownMarket.get_keep): its hearth's need over its planning
# horizon less what its own cutting will bring. A woodcutter offers what it holds beyond that.
static func get_keep(city: City, household: Household) -> float:
	return maxf(0.0, get_need(city, household) - get_expected_cutting(city, household))
