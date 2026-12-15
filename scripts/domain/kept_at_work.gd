class_name KeptAtWork
extends RefCounted

# Keeping a family at its work (docs/FOUNDING_AND_LEADERSHIP.md): the player names a family the town
# keeps at the work it does, a toolmaker or woodcutter the town can't lose to the fields. In a
# shortage the store feeds kept families first (HouseholdEconomy.feed, TownCommons.feed_from_table),
# and the family weighs that support in its choice of work, so hunger doesn't drive it back to food
# while the store holds any. The cost falls on the others, who are fed after it; when the store is
# empty the support is gone and the family's own hunger decides. The step before offices: a household
# the player designates and the town backs.

# Its pull on staying at the work it does, while the store has food (as strong as a calling).
const KEPT_WEIGHT: float = 3.0

static func set_kept(household: Household, on: bool) -> void:
	household.kept_at_work = on

static func any_kept(city: City) -> bool:
	return city.households.any(func(h: Household) -> bool: return h.kept_at_work)

# The share of its need from the store each family gets when `available` falls short of the total:
# kept families first, the rest alike from what remains. household id -> share fed (0-1).
static func get_fed_shares(city: City, from_store: Dictionary, available: float) -> Dictionary:
	var kept_need: float = 0.0
	var other_need: float = 0.0
	for household: Household in city.households:
		if household.kept_at_work:
			kept_need += float(from_store[household.id])
		else:
			other_need += float(from_store[household.id])
	var kept_fed: float = clampf(available / kept_need, 0.0, 1.0) if kept_need > 0.0 else 1.0
	var other_fed: float = clampf((available - kept_need) / other_need, 0.0, 1.0) if other_need > 0.0 else 1.0
	var shares: Dictionary = {}
	for household: Household in city.households:
		shares[household.id] = kept_fed if household.kept_at_work else other_fed
	return shares

# In a family's choice of work: the town keeps it at the work it does, while the store holds food.
static func add_kept_term(city: City, household: Household, occupation: String, own: Building, prosperity: float, terms: Array) -> void:
	if not household.kept_at_work or own == null or BuildingTiers.get_base_type(own.type) != BuildingTiers.get_base_type(occupation):
		return
	var store_has_food: bool = TownLedger.get_community(city, "food") > 0
	terms.append({"weight": KEPT_WEIGHT * (1.0 if store_has_food else prosperity), "reason": "the town keeps it at this work and feeds it first" if store_has_food else "the town would keep it at this work, but the store is empty"})
