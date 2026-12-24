class_name TownHarvest
extends RefCounted

# The farming year as sowing and harvest (sprint S11, master roadmap Phase 2), behind the comparison
# switch "farming_year" (docs/phase2/OPEN_QUESTIONS.md, question 1). A proper grain field's work in
# spring and summer grows its standing crop rather than filling the store (TownLand gives it
# FARM_GROWTH_YIELD); in autumn its family brings the crop in, as fast as its hands and skill allow
# (HARVEST_PER_WORKER_DAY); what still stands when winter comes is lost. Forager's gardens keep their
# daily vegetables. Numbers in EconomyBalance (the farming year).

const SEASON_AUTUMN: int = 2

static func is_on(city: City) -> bool:
	return city.has_meta("farming_year") and not city.local_map.is_empty()

# A proper grain field, worked as a field (not a forager's garden).
static func is_grain_field(building: Building) -> bool:
	return building.type == Building.BUILDING_FARM

# The food a grain field puts in the store today, from what its work grew (amount): nothing while the
# crop grows, the harvest in autumn, and the loss of what stands at winter.
static func take(city: City, building: Building, amount: int) -> int:
	var season: int = city.get_season_index()
	if season < SEASON_AUTUMN:
		building.standing_crop += amount
		return 0
	if season > SEASON_AUTUMN:
		if building.standing_crop > 0.0:
			city.crop_lost += int(round(building.standing_crop))
			building.standing_crop = 0.0
		return 0
	var household: Household = city.get_household_by_id(building.assigned_household_id)
	if household == null:
		return 0
	var hands: float = EconomyBalance.HARVEST_PER_WORKER_DAY * household.get_fit_adults() * HouseholdEconomy.get_output_factor(city, household, building.type)
	var brought: float = minf(building.standing_crop, hands) + building.harvest_owed
	building.standing_crop = maxf(0.0, building.standing_crop - minf(building.standing_crop, hands))
	var whole: int = int(floor(brought + 0.000001))
	building.harvest_owed = brought - whole
	return whole
