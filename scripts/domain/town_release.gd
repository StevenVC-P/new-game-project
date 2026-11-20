class_name TownRelease
extends RefCounted

# Taxing and giving back (owner, 2026-11-19; docs/TAX_AND_RELEASE.md). The compact (TownCompact) is
# the tax: the share of each holding's work that goes to the community. This is the other half:
# - how much of what the community holds the player makes available to families (city.release,
#   0..1). What is held back still feeds a family in danger: everyone tries to survive first;
# - how each family draws on what is available, from its values (get_stance):
#   hoarders take the community's food and fuel before their own, and keep their own;
#   ordinary families use their own first, the community's for the rest (the game before this);
#   proud families use their own, their larder, their neighbours and the market first, and take from
#   the community only when they would otherwise go without. Taking humbles them: they are less
#   content and endure less for a few months (advance_month, HouseholdMigration).
# Only under a compact: a pooled town has no own goods to draw first. Comparison meta
# "no_draw_stances" makes every family ordinary.

const ORDINARY: String = "ordinary"
const HOARDS: String = "hoards"
const PROUD: String = "proud"
const STANCE_NAMES: Dictionary = {ORDINARY: "Ordinary", HOARDS: "Takes from the stores first", PROUD: "Too proud to take from the stores"}
# Values leaning a family each way, with their weights (strengths 0-3, HouseholdCharacter).
const PRIDE_VALUES: Dictionary = {"proud": 1.0, "self_reliant": 1.0, "thrifty": 0.5, "adaptable": -1.0, "common_stores": -0.5}
const GRASP_VALUES: Dictionary = {"acquisitive": 1.0, "private_holdings": 1.0, "lavish": 0.5, "sharing": -1.0, "common_stores": -1.0}

static func is_on(city: City) -> bool:
	return TownCompact.is_set(city)

# --- The player's release ----------------------------------------------------------------------

static func get_release(city: City) -> float:
	return clampf(city.release, 0.0, 1.0)

static func change_release(city: City, steps: int) -> void:
	city.release = snappedf(clampf(city.release + float(steps) * EconomyBalance.RELEASE_STEP, 0.0, 1.0), 0.01)

# What the release holds back of a good the community holds: open only to families in danger.
static func get_held_back(city: City, good: String) -> int:
	if not is_on(city):
		return 0
	return int(ceil(float(TownLedger.get_community(city, good)) * (1.0 - get_release(city)) - 0.000001))

# --- Each family's way of drawing ----------------------------------------------------------------

static func get_lean(household: Household, weights: Dictionary) -> float:
	var lean: float = 0.0
	for value_id: String in weights.keys():
		lean += float(weights[value_id]) * float(HouseholdCharacter.get_strength(household, value_id))
	return lean

static func get_stance(city: City, household: Household) -> String:
	if household == null or not is_on(city) or city.has_meta("no_draw_stances"):
		return ORDINARY
	var pride: float = get_lean(household, PRIDE_VALUES)
	var grasp: float = get_lean(household, GRASP_VALUES)
	if pride >= EconomyBalance.DRAW_STANCE_THRESHOLD and pride >= grasp:
		return PROUD
	if grasp >= EconomyBalance.DRAW_STANCE_THRESHOLD:
		return HOARDS
	return ORDINARY

# A proud family took from the community today (food or fuel); counted for the month.
static func note_taken(household: Household) -> void:
	household.stores_taken_days_this_month += 1

# --- The month ---------------------------------------------------------------------------------

# Monthly (HouseholdMigration.advance_month, before departures): a proud family that had to take
# from the community this month is humbled, which fades over HUMBLED_MONTHS.
static func advance_month(city: City) -> void:
	var ordered: Array[Household] = city.households.duplicate()
	ordered.sort_custom(func(a: Household, b: Household) -> bool: return a.id < b.id)
	for household: Household in ordered:
		var taken: int = household.stores_taken_days_this_month
		household.stores_taken_days_this_month = 0
		if taken <= 0:
			household.humbled_months = maxi(0, household.humbled_months - 1)
			continue
		household.humbled_months = EconomyBalance.HUMBLED_MONTHS
		household.stores_taken_days += taken
		household.contentment = maxi(0, household.contentment - 1)
		var lesson: Array[String] = ["it is shameful to depend on the community"]
		HouseholdMemory.remember(city, household, "took_from_stores", "It had to take from the common stores (%d days)" % taken, null, 1.0, lesson)

# How much less a humbled family endures before leaving (HouseholdMigration.get_departure_threshold).
static func get_strain(household: Household) -> int:
	return EconomyBalance.HUMBLED_DEPARTURE_STRAIN if household.humbled_months > 0 else 0
